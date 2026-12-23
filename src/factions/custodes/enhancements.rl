import board
import source_effects
import muster_rules
import factions.custodes.types
import factions.custodes.effects

# Detachments, enhancements and upgrades: who can have them, and choosing
# them. What they do is where the rule they change is.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

# ---- detachments

# An army has at most one of the detachments tagged "Unique: Shield Host".
fun custodes_detachment_selection_valid(ArmyConfiguration army, CustodesDetachment detachment) -> Bool:
    if army.faction != ArmyFaction::adeptus_custodes or detachment.value <= 0 or detachment.value > max(detachment) or !army.custodes_detachments.has_capacity() or army.has_detachment(detachment):
        return false
    return !detachment.is_shield_host() or custodes_shield_host(army) == CustodesDetachment::none

# The shield host of the army, or none.
fun custodes_shield_host(ArmyConfiguration army) -> CustodesDetachment:
    for index in range(army.custodes_detachments.size()):
        if army.custodes_detachments[index].is_shield_host():
            return army.custodes_detachments[index]
    return CustodesDetachment::none

# A saved army obeys the same limits.
fun custodes_army_configuration_valid(ArmyConfiguration army) -> Bool:
    if army.faction != ArmyFaction::adeptus_custodes:
        return army.custodes_detachments.empty()
    let hosts = 0
    for index in range(army.custodes_detachments.size()):
        let detachment = army.custodes_detachments[index]
        if detachment.value <= 0 or detachment.value > max(detachment):
            return false
        hosts = hosts + int(detachment.is_shield_host())
        for earlier in range(index):
            if army.custodes_detachments[earlier] == detachment:
                return false
    return hosts <= 1

act select_custodes_detachments(ctx Board board, frm Bool detachment_player) -> SelectCustodesDetachments:
    if board.armies[int(detachment_player)].faction != ArmyFaction::adeptus_custodes:
        return
    board.current_decision_maker = detachment_player
    frm detachment_finished = false
    while !detachment_finished and board.armies[int(detachment_player)].custodes_detachments.has_capacity():
        actions:
            act finish_custodes_detachments()
                detachment_finished = true
            act choose_custodes_detachment(CustodesDetachment custodes_detachment) {board.armies[int(detachment_player)].detachment_selection_valid(custodes_detachment)}
                assert(board.armies[int(detachment_player)].record_detachment(custodes_detachment), "legal detachment selection must be recorded")
    if board.armies[int(detachment_player)].has_detachment(CustodesDetachment::null_maiden_vigil):
        allow_sister_warlords(board, detachment_player)

# Whether the player of a unit chose the detachment.
fun custodes_detachment_active(Board board, Unit unit, CustodesDetachment detachment) -> Bool:
    return board.armies[int(unit.owned_by_player1)].has_detachment(detachment)

# Most detachment rules are about ADEPTUS CUSTODES units.
fun custodes_unit_in(Board board, Unit unit, CustodesDetachment detachment) -> Bool:
    return custodes_detachment_active(board, unit, detachment) and unit.has_keyword(Keyword::adeptus_custodes)

# Silent Sisterhood: a character of the sisters can be the Warlord, and
# Prosecutor Squads are Battleline.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Null-Maiden-Vigil
fun allow_sister_warlords(Board board, Bool owner):
    for index in range(board.reserve_units.size()):
        ref unit = board.reserve_units[index]
        if unit.owned_by_player1 == owner:
            allow_sister_warlord(unit)

fun allow_sister_warlord(Unit unit):
    for member in range(unit.models.size()):
        if unit[member].has_keyword(Keyword::anathema_psykana):
            unit[member].cannot_be_warlord = false

fun custodes_warlord_exception(Board board, Unit unit) -> Bool:
    return custodes_detachment_active(board, unit, CustodesDetachment::null_maiden_vigil) and unit.has_keyword(Keyword::anathema_psykana)

fun custodes_force_battleline(Board board, Unit unit) -> Bool:
    return custodes_detachment_active(board, unit, CustodesDetachment::null_maiden_vigil) and unit_matches_datasheet(unit, CustodesDatasheet::prosecutor_squad)

fun register_custodes_force_dispositions(Board board):
    let bank : SourceBank
    for bank_index in range(3):
        bank.value = bank_index
        for index in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, index)
            if !custodes_force_battleline(board, unit):
                continue
            for member in range(unit.models.size()):
                if !unit[member].has_keyword(Keyword::battleline):
                    unit[member].keywords.append(Keyword::battleline)

# ---- enhancements

# The detachment that offers an enhancement, in the order of the enum.
fun custodes_enhancement_detachment(CustodesEnhancement option) -> CustodesDetachment:
    let last = [0, 4, 6, 8, 10, 12, 14, 16, 18, 21, 23, 25, 27, 29]
    let detachment : CustodesDetachment
    for index in range(14):
        if option.value > last[index]:
            detachment.value = index + 1
    if option.value <= 0 or detachment.value > max(detachment):
        return CustodesDetachment::none
    return detachment

# Whether one living model has an enhancement. The bearer of a rule can fight
# on after it was destroyed, so a retained model counts.
fun model_has_custodes_enhancement(Model model, CustodesEnhancement option) -> Bool:
    return model.custodes_enhancement == option and (model.is_alive() or model.state == ModelState::fight_on_death)

# Whether a unit has an enhancement of its bearer, or an upgrade.
fun unit_has_custodes_enhancement(Unit unit, CustodesEnhancement option) -> Bool:
    for member in range(unit.models.size()):
        if model_has_custodes_enhancement(unit[member], option):
            return true
    return false

fun has_any_custodes_enhancement(Unit unit) -> Bool:
    for member in range(unit.models.size()):
        if unit[member].custodes_enhancement != CustodesEnhancement::none:
            return true
    return false

# The words before "model only" or "unit only" on each enhancement.
fun custodes_enhancement_bearer_valid(Unit unit, Model model, CustodesEnhancement option) -> Bool:
    if option == CustodesEnhancement::oblivion_knight or option == CustodesEnhancement::huntress_eye:
        return model.has_keyword(Keyword::anathema_psykana)
    if option == CustodesEnhancement::anti_gravitic_mobility:
        return unit.has_keyword(Keyword::grav_assault)
    if option == CustodesEnhancement::combat_deployment:
        return model.has_keyword(Keyword::grav_assault) and model.has_keyword(Keyword::transport)
    if option == CustodesEnhancement::celeritous_sentries:
        return unit.has_keyword(Keyword::trusted_sentinel)
    if !model.has_keyword(Keyword::adeptus_custodes):
        return false
    if option == CustodesEnhancement::auric_eagle:
        return (unit.has_keyword(Keyword::infantry) or unit.has_keyword(Keyword::mounted)) and !unit.has_keyword(Keyword::terminator)
    if option == CustodesEnhancement::memento_moritoi or option == CustodesEnhancement::augury_uplink:
        return model.has_keyword(Keyword::dreadnought)
    if option == CustodesEnhancement::sally_forth:
        return model.has_keyword(Keyword::shield_captain)
    if option == CustodesEnhancement::lightning_descent or option == CustodesEnhancement::leonine_ferocity:
        return model_matches_datasheet(model, CustodesDatasheet::shield_captain_in_allarus_terminator_armour)
    if option == CustodesEnhancement::not_a_shell_wasted or option == CustodesEnhancement::radiant_mantle or option == CustodesEnhancement::unstoppable_destroyer or option == CustodesEnhancement::arae_shrike or option == CustodesEnhancement::superior_creation or option == CustodesEnhancement::inspirational_exemplar:
        return model.has_keyword(Keyword::infantry)
    return true

# The common limits are those of the core rules: four enhancements, each
# once, one for a unit, none for Epic Heroes.
# https://wahapedia.ru/wh40k11ed/the-rules/core-rules/
fun custodes_enhancement_valid(Board board, UnitID unit_id, ModelID bearer, CustodesEnhancement option, Bool owner) -> Bool:
    if unit_id.get() >= board.reserve_units.size() or option.value <= 0 or option.value > max(option):
        return false
    ref unit = board.reserve_units[unit_id.get()]
    if unit.owned_by_player1 != owner or bearer.get() >= unit.models.size() or has_any_custodes_enhancement(unit) or !custodes_detachment_active(board, unit, custodes_enhancement_detachment(option)):
        return false
    if !enhancement_recipient_valid(unit, unit[bearer], option.is_upgrade()) or !custodes_enhancement_bearer_valid(unit, unit[bearer], option):
        return false
    # An upgrade is of the unit, so asking for its bearer would be idle.
    if option.is_upgrade() and bearer.get() > 0:
        return false
    let counter : EnhancementSelectionCounter
    for index in range(board.reserve_units.size()):
        ref existing = board.reserve_units[index]
        if existing.owned_by_player1 != owner:
            continue
        for member in range(existing.models.size()):
            if existing[member].custodes_enhancement.value != 0:
                counter.record_choice(existing[member].custodes_enhancement.value)
        counter.record_unit_copy(unit_has_custodes_enhancement(existing, option))
    return counter.permits(option.value, option.is_upgrade() and !option.is_once_per_army())

fun custodes_enhancement_unit_valid(Board board, UnitID unit, CustodesEnhancement option, Bool owner) -> Bool:
    if unit.get() >= board.reserve_units.size():
        return false
    let bearer : ModelID
    for member in range(board.reserve_units[unit.get()].models.size()):
        bearer = member
        if custodes_enhancement_valid(board, unit, bearer, option, owner):
            return true
    return false

fun custodes_enhancement_available(Board board, CustodesEnhancement option, Bool owner) -> Bool:
    if !board.armies[int(owner)].has_detachment(custodes_enhancement_detachment(option)):
        return false
    let unit : UnitID
    for index in range(board.reserve_units.size()):
        unit = index
        if custodes_enhancement_unit_valid(board, unit, option, owner):
            return true
    return false

fun any_custodes_enhancement_available(Board board, Bool owner) -> Bool:
    let option : CustodesEnhancement
    for index in range(max(option)):
        option.value = index + 1
        if custodes_enhancement_available(board, option, owner):
            return true
    return false

# Gives the enhancement, and at once what it changes for the whole battle.
fun apply_custodes_enhancement(Board board, UnitID unit_id, ModelID bearer, CustodesEnhancement option):
    ref unit = board.reserve_units[unit_id.get()]
    ref model = unit[bearer]
    if option.is_upgrade():
        for member in range(unit.models.size()):
            unit[member].custodes_enhancement = option
    else:
        model.custodes_enhancement = option
    if option == CustodesEnhancement::emperors_light:
        equip_weapon(model, Weapon::custodes_emperors_light, 0)
    if option == CustodesEnhancement::auriferous_orb:
        equip_weapon(model, Weapon::custodes_auriferous_orb, 0)
    if option == CustodesEnhancement::shroud_of_the_hidden_blade:
        model.abilities.append(AbilityKind::stealth)
        model.abilities.append(AbilityKind::lone_operative)

# Joining a unit does not go around the ban on Epic Heroes.
fun custodes_enhancement_attachment_valid(Unit leader, Unit bodyguard) -> Bool:
    return enhancement_attachment_valid(leader, bodyguard, has_any_custodes_enhancement(leader) or has_any_custodes_enhancement(bodyguard))

act select_custodes_options(ctx Board board, frm Bool owner) -> SelectCustodesOptions:
    if board.armies[int(owner)].faction != ArmyFaction::adeptus_custodes:
        return
    board.current_decision_maker = owner
    while any_custodes_enhancement_available(board, owner):
        actions:
            act finish_custodes_enhancements()
                break
            act choose_custodes_enhancement(frm CustodesEnhancement enhancement) {custodes_enhancement_available(board, enhancement, owner)}
                actions:
                    act cancel_custodes_enhancement()
                    act choose_enhanced_unit(frm UnitID enhanced_unit) {custodes_enhancement_unit_valid(board, enhanced_unit, enhancement, owner)}
                        frm enhanced_model : ModelID
                        while !custodes_enhancement_valid(board, enhanced_unit, enhanced_model, enhancement, owner):
                            enhanced_model = enhanced_model.get() + 1
                        apply_custodes_enhancement(board, enhanced_unit, enhanced_model, enhancement)
