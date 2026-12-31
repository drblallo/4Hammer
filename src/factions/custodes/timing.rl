import board
import source_effects
import ability_procedures
import healing_rules
import factions.types
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.katahs
import factions.custodes.enhancements
import factions.custodes.detachments
import factions.custodes.stratagems

# Abilities of the Custodes used at the start or the end of a phase.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

fun phase_starts(TimingWindow window) -> Bool:
    return window == TimingWindow::command_start or window == TimingWindow::movement_start or window == TimingWindow::shooting_start or window == TimingWindow::charge_start or window == TimingWindow::fight_start

fun phase_ends(TimingWindow window) -> Bool:
    return window == TimingWindow::command_end or window == TimingWindow::movement_end or window == TimingWindow::shooting_end or window == TimingWindow::charge_end or window == TimingWindow::fight_end

# ---- Sword of the Throne
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Blade-Champion

fun champion_has_mark(Board board, Bool player, EntityIdentity champion) -> Bool:
    let bank : SourceBank
    for bank_index in range(3):
        bank.value = bank_index
        for index in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, index)
            if unit.owned_by_player1 == player:
                continue
            for member in range(unit.models.size()):
                for effect in range(unit[member].rule_effects.size()):
                    if unit[member].is_alive() and unit[member].rule_effects[effect].kind.value == RuleEffectKind::throne_mark.value and unit[member].rule_effects[effect].associated_unit == champion:
                        return true
    return false

# A living Blade Champion of the player whose mark is not chosen, or whose
# mark was destroyed. Zero when there is none.
fun unmarked_champion(Board board, Bool player) -> EntityIdentity:
    let bank : SourceBank
    let found : EntityIdentity
    for bank_index in range(3):
        bank.value = bank_index
        for index in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, index)
            if unit.owned_by_player1 != player:
                continue
            for member in range(unit.models.size()):
                if found.value == 0 and unit[member].is_alive() and unit[member].has_ability(AbilityKind::sword_of_the_throne) and !champion_has_mark(board, player, unit[member].identity):
                    found = unit[member].identity
    return found

fun custodes_enemy_valid(Board board, Bool player, UnitID enemy) -> Bool:
    return custodes_on_table(board, enemy) and board[enemy].owned_by_player1 != player

fun custodes_enemy_present(Board board, Bool player) -> Bool:
    let enemy : UnitID
    for index in range(board.units.size()):
        enemy = index
        if custodes_enemy_valid(board, player, enemy):
            return true
    return false

fun mark_enemy(Board board, Bool player, UnitID enemy):
    let champion = unmarked_champion(board, player)
    let location = locate_source(board, invalid_custodes_model(), champion)
    let mark : RuleEffectGrant
    mark.kind = RuleEffectKind::throne_mark
    mark.amount = 1
    mark.associated_unit = champion
    let payload : SourceGrant
    payload = mark
    grant_custodes_payload(board, living_component(source_bank_unit(board, location.bank, location.unit.value)), player, board[enemy].identity, CUSTODES_MARK_RULE, payload, SourceDuration::battle)

# ---- the targets of the others

# Neutronium Cascade Mine: an enemy within 3".
# .../adeptus-custodes/Venatari-With-Kinetic-Destroyers
fun mine_target_valid(Board board, UnitID source, UnitID enemy) -> Bool:
    return custodes_enemy_valid(board, board[source].owned_by_player1, enemy) and live_unit_distance(board[source], board[enemy]) <= 3.0

# Purity of Execution: a visible enemy within 18".
# .../adeptus-custodes/Prosecutor-Squad
fun purity_target_valid(Board board, UnitID source, UnitID enemy) -> Bool:
    return custodes_enemy_valid(board, board[source].owned_by_player1, enemy) and live_unit_distance(board[source], board[enemy]) <= 18.0 and unit_visible_to_unit(board, board[source], board[enemy])

fun rule_has_target(Board board, CustodesTimingRule rule, UnitID source) -> Bool:
    let enemy : UnitID
    for index in range(board.units.size()):
        enemy = index
        if rule == CustodesTimingRule::cascade_mine and mine_target_valid(board, source, enemy):
            return true
        if rule == CustodesTimingRule::gravimetric_grenade and gravimetric_target_valid(board, source, enemy):
            return true
        if rule == CustodesTimingRule::purity_of_execution and purity_target_valid(board, source, enemy):
            return true
    return false

# ---- detachments, enhancements and stratagems used between steps

fun enhancement_rule(CustodesEnhancement option) -> Int:
    return CUSTODES_ENHANCEMENT_RULE + option.value

# An enhancement that its army uses once per battle, or once per round.
fun army_enhancement_usage(Unit unit, CustodesEnhancement option, Bool per_battle) -> SourceInstance:
    return custodes_usage(unit, enhancement_rule(option), SourceUseScope::army, source_use_limits(1, 0, 1, int(per_battle)))

fun enhancement_ready(Board board, Unit unit, CustodesEnhancement option, Bool per_battle) -> Bool:
    return custodes_bearer(unit, option) >= 0 and source_usage_available(board, army_enhancement_usage(unit, option, per_battle))

fun gravimetric_target_valid(Board board, UnitID source, UnitID enemy) -> Bool:
    return custodes_enemy_valid(board, board[source].owned_by_player1, enemy) and live_unit_distance(board[source], board[enemy]) <= 12.0 and unit_visible_to_unit(board, board[source], board[enemy])

# Selfless Service is a charge at what is within 6" (core 11.02).
fun selfless_target_present(Board board, UnitID source) -> Bool:
    let enemy : UnitID
    for index in range(board.units.size()):
        enemy = index
        if charge_target_valid(board, source, enemy, 12, ChargeKind::into_the_fray):
            return true
    return false

fun bastion_objective_valid(Board board, UnitID id, Int objective) -> Bool:
    return board.unit_controls_objective(board[id], objective) and board.objectives[objective].secured_by.value != board.objectives[objective].controller.value

fun bastion_objective_present(Board board, UnitID id) -> Bool:
    for objective in range(board.objective_count()):
        if bastion_objective_valid(board, id, objective):
            return true
    return false

# Friendly units near the bearer of an enhancement: those that Inspirational
# Exemplar steadies, or that Sally Forth lets charge after an advance.
fun near_bearer_valid(Board board, UnitID source, UnitID friend, CustodesTimingRule rule) -> Bool:
    if !custodes_on_table(board, friend) or board[friend].owned_by_player1 != board[source].owned_by_player1 or !board[friend].has_keyword(Keyword::adeptus_custodes):
        return false
    let option = CustodesEnhancement::inspirational_exemplar
    let reach = 9.0
    if rule == CustodesTimingRule::sally_forth:
        option = CustodesEnhancement::sally_forth
        reach = 6.0
        if !board[friend].has_keyword(Keyword::infantry) or !board[friend].history.advanced_this_turn or board[friend].history.advance_allows_charge:
            return false
    else if !board[friend].battle_socked:
        return false
    let bearer = custodes_bearer(board[source], option)
    if bearer < 0:
        return false
    for member in range(board[friend].models.size()):
        if board[friend][member].is_alive() and board[source][bearer].distance(board[friend][member]) <= reach:
            return true
    return false

fun near_bearer_present(Board board, UnitID source, CustodesTimingRule rule) -> Bool:
    let friend : UnitID
    for index in range(board.units.size()):
        friend = index
        if near_bearer_valid(board, source, friend, rule):
            return true
    return false

fun charge_eligible_vehicle(Unit unit) -> Bool:
    return !unit.has_keyword(Keyword::vehicle) or unit.has_keyword(Keyword::character) or unit.has_keyword(Keyword::walker)

# Celeritous Sentries: a Heroic Intervention for 1 CP less, that other uses
# of the stratagem neither prevent nor are prevented by.
fun celeritous_mode_valid(Board board, UnitID source, ChargeKind kind) -> Bool:
    let player = board[source].owned_by_player1
    if kind == ChargeKind::ordinary or kind == ChargeKind::fleeing_only or board[source].battle_socked or !charge_source_valid(board, source, player) or !charge_eligible_vehicle(board[source]):
        return false
    if kind == ChargeKind::into_the_fray and board.command_points[int(player)].value < 1:
        return false
    let enemy : UnitID
    for index in range(board.units.size()):
        enemy = index
        if charge_target_valid(board, source, enemy, 12, kind):
            return true
    return false

fun detachment_rule_unit_valid(Board board, TimingWindow window, CustodesTimingRule rule, UnitID id) -> Bool:
    ref unit = board[id]
    let own_turn = unit.owned_by_player1 == board.current_player
    # Gilded Wings: any number of units, each once.
    if rule == CustodesTimingRule::gilded_wings:
        return window == TimingWindow::fight_end and !own_turn and unit.has_keyword(Keyword::terminator) and custodes_unit_in(board, unit, CustodesDetachment::lions_of_the_emperor) and !board.is_in_melee(unit) and board.reserve_units.has_capacity()
    if rule == CustodesTimingRule::pareldors_caducatrix:
        let bearer = custodes_bearer(unit, CustodesEnhancement::pareldors_caducatrix)
        return phase_starts(window) and bearer >= 0 and unit[bearer].suffered_wounds > 0 and enhancement_ready(board, unit, CustodesEnhancement::pareldors_caducatrix, true)
    if rule == CustodesTimingRule::inspirational_exemplar:
        return phase_starts(window) and enhancement_ready(board, unit, CustodesEnhancement::inspirational_exemplar, false) and near_bearer_present(board, id, rule)
    if rule == CustodesTimingRule::sally_forth:
        return window == TimingWindow::charge_start and own_turn and enhancement_ready(board, unit, CustodesEnhancement::sally_forth, false) and near_bearer_present(board, id, rule)
    if rule == CustodesTimingRule::huntress_eye:
        return window == TimingWindow::movement_start and own_turn and enhancement_ready(board, unit, CustodesEnhancement::huntress_eye, false) and huntress_target_present(board, id)
    if rule == CustodesTimingRule::celeritous_sentries:
        return window == TimingWindow::charge_end and !own_turn and unit_has_custodes_enhancement(unit, CustodesEnhancement::celeritous_sentries) and custodes_unused_this_phase(board, unit, enhancement_rule(CustodesEnhancement::celeritous_sentries)) and (celeritous_mode_valid(board, id, ChargeKind::leap_to_defend) or celeritous_mode_valid(board, id, ChargeKind::into_the_fray))
    # The cards.
    if rule == CustodesTimingRule::shield_of_honour:
        return window == TimingWindow::fight_start and custodes_card_payable(board, id, Stratagem::custodes_shield_of_honour)
    if rule == CustodesTimingRule::superhuman_focus:
        return phase_ends(window) and unit.has_ability(AbilityKind::martial_katah) and !unit.katah_readied and source_usage_available(board, focus_usage(unit)) and custodes_card_payable(board, id, Stratagem::custodes_superhuman_focus)
    if rule == CustodesTimingRule::impenetrable_bastion:
        return window == TimingWindow::movement_end and own_turn and custodes_card_payable(board, id, Stratagem::custodes_impenetrable_bastion) and bastion_objective_present(board, id)
    if rule == CustodesTimingRule::gravimetric_grenade:
        return window == TimingWindow::charge_start and !own_turn and !board.is_in_melee(unit) and custodes_card_payable(board, id, Stratagem::custodes_gravimetric_grenade) and rule_has_target(board, rule, id)
    if rule == CustodesTimingRule::selfless_service:
        return window == TimingWindow::charge_end and !own_turn and charge_eligible_vehicle(unit) and charge_source_valid(board, id, unit.owned_by_player1) and custodes_card_payable(board, id, Stratagem::custodes_selfless_service) and selfless_target_present(board, id)
    if rule == CustodesTimingRule::unleash_the_lions:
        return window == TimingWindow::command_abilities and own_turn and unleash_lions_valid(board, id)
    if rule == CustodesTimingRule::honoured_interred:
        return (window == TimingWindow::fight_start or (window == TimingWindow::shooting_start and own_turn)) and custodes_card_payable(board, id, Stratagem::custodes_honoured_interred)
    if rule == CustodesTimingRule::gilded_champion:
        return phase_ends(window) and gilded_champion_valid(board, id)
    return false

# Superhuman Focus readies a unit once per round.
fun focus_usage(Unit unit) -> SourceInstance:
    return custodes_usage(unit, 300 + Stratagem::custodes_superhuman_focus.value, SourceUseScope::unit, source_use_limits(0, 0, 1, 0))

fun huntress_target_valid(Board board, UnitID source, UnitID enemy) -> Bool:
    let bearer = custodes_bearer(board[source], CustodesEnhancement::huntress_eye)
    if bearer < 0 or !custodes_enemy_valid(board, board[source].owned_by_player1, enemy):
        return false
    for member in range(board[enemy].models.size()):
        if board[enemy][member].is_alive() and board[source][bearer].distance(board[enemy][member]) <= 12.0 and model_visible_to_model(board, board[source][bearer], board[enemy], board[enemy][member]):
            return true
    return false

fun huntress_target_present(Board board, UnitID source) -> Bool:
    let enemy : UnitID
    for index in range(board.units.size()):
        enemy = index
        if huntress_target_valid(board, source, enemy):
            return true
    return false

# Dreadful Foe is a rule of the army: any of its units on the battlefield
# stands for it.
fun foe_speaker(Board board, Bool player) -> Int:
    for index in range(board.units.size()):
        if board[index].owned_by_player1 == player and !board[index].off_battlefield and has_live_model(board[index]) and custodes_unit_in(board, board[index], CustodesDetachment::auric_champions):
            return index
    return -1

fun foe_usage(Unit unit) -> SourceInstance:
    return custodes_usage(unit, CUSTODES_FOE_RULE, SourceUseScope::army, source_use_limits(1, 0, 0, 0))

fun dreadful_foe_available(Board board, TimingWindow window, Bool player) -> Bool:
    let speaker = foe_speaker(board, player)
    return window == TimingWindow::command_abilities and player == board.current_player and speaker >= 0 and source_usage_available(board, foe_usage(board[speaker])) and custodes_enemy_present(board, player)

# Superior Creation: the bearer that fell in this phase rolls to come back.
fun superior_casualty_valid(Board board, Unit unit, ModelID archive) -> Bool:
    if archive.get() >= unit.destroyed_models.value.size():
        return false
    ref model = unit.destroyed_models.value[archive.get()]
    return model.custodes_enhancement == CustodesEnhancement::superior_creation and model.destroyed_phase == board.phase_serial.value + 1 and source_usage_available(board, army_enhancement_usage(unit, CustodesEnhancement::superior_creation, true))

fun superior_unit_valid(Board board, Bool player, UnitID id) -> Bool:
    if id.get() >= board.units.size() or board[id].owned_by_player1 != player or board[id].off_battlefield:
        return false
    let archive : ModelID
    for index in range(board[id].destroyed_models.value.size()):
        archive = index
        if superior_casualty_valid(board, board[id], archive):
            return true
    return false

# The slowest model sets how far Sweeping Advance takes the unit.
fun slowest_movement(Unit unit) -> Int:
    let slowest = MAX_CHARACTERISTIC - 1
    for member in range(unit.models.size()):
        if unit[member].is_alive():
            slowest = min(slowest, unit[member].effective_movement(unit[member].profile.movement()))
    return slowest

# Moment Shackle is used once per battle by the army.
# .../adeptus-custodes/Trajann-Valoris
fun moment_shackle_usage(Unit unit) -> SourceInstance:
    return custodes_usage(unit, CUSTODES_SHACKLE_RULE, SourceUseScope::army, source_use_limits(0, 0, 0, 1))

# Whether a unit of the battlefield can use a rule now.
fun custodes_rule_unit_valid(Board board, TimingWindow window, Bool player, CustodesTimingRule rule, UnitID id) -> Bool:
    if !custodes_on_table(board, id) or board[id].owned_by_player1 != player:
        return false
    ref unit = board[id]
    let own_turn = player == board.current_player
    if rule == CustodesTimingRule::conservai:
        return window == TimingWindow::command_abilities and own_turn and can_use_katah(board, unit) and !custodes_conservai(unit)
    if rule == CustodesTimingRule::dacatarai:
        return window == TimingWindow::fight_start and can_use_katah(board, unit) and !unit_shows_effect(unit, RuleEffectKind::katah_dacatarai)
    if rule == CustodesTimingRule::kaptaris:
        return window == TimingWindow::fight_start and can_use_katah(board, unit) and !unit_shows_effect(unit, RuleEffectKind::katah_kaptaris)
    if rule == CustodesTimingRule::cascade_mine:
        return phase_starts(window) and unit.has_ability(AbilityKind::cascade_mine) and custodes_unused_this_battle(board, unit, CUSTODES_MINE_RULE) and rule_has_target(board, rule, id)
    if rule == CustodesTimingRule::shackle_attacks or rule == CustodesTimingRule::shackle_save:
        return phase_starts(window) and unit.has_ability(AbilityKind::moment_shackle) and source_usage_available(board, moment_shackle_usage(unit))
    # Allowed at any time of the phase before the unit moves; the engine asks
    # when the phase starts. .../Shield-Captain-In-Allarus-Terminator-Armour
    if rule == CustodesTimingRule::teleport_shunter:
        return window == TimingWindow::movement_start and own_turn and unit.has_ability(AbilityKind::teleport_shunter) and custodes_unused_this_battle(board, unit, CUSTODES_SHUNTER_RULE) and !board.is_in_melee(unit) and board.reserve_units.has_capacity()
    if rule == CustodesTimingRule::purity_of_execution:
        return window == TimingWindow::shooting_start and own_turn and unit.has_ability(AbilityKind::purity_of_execution) and custodes_unused_this_phase(board, unit, CUSTODES_DETECTED_RULE) and rule_has_target(board, rule, id)
    # .../Shield-Captain-On-Dawneagle-Jetbike. A battle-shocked unit would have
    # to make a desperate escape, which this ability does not offer.
    if rule == CustodesTimingRule::sweeping_advance:
        return window == TimingWindow::fight_end and unit.has_ability(AbilityKind::sweeping_advance) and custodes_unused_this_battle(board, unit, CUSTODES_SWEEPING_RULE) and unit.history.fight_eligible_phase == board.phase_serial.value + 1 and (!board.is_in_melee(unit) or !unit.battle_socked)
    # .../Venatari-With-Verutum-Lances
    if rule == CustodesTimingRule::take_wing:
        return window == TimingWindow::fight_end and !own_turn and unit.has_ability(AbilityKind::take_wing) and !board.is_in_melee(unit) and board.reserve_units.has_capacity()
    return detachment_rule_unit_valid(board, window, rule, id)

# Swift Ruin: a Rapid Ingress of the reserve unit that costs nothing and is
# not counted among the uses of the stratagem.
# .../adeptus-custodes/Venatari-With-Verutum-Lances
#
# Leonine Ferocity, of the Lions of the Emperor, is the same ingress.
fun swift_ingress_usage(Unit unit, CustodesTimingRule rule) -> SourceInstance:
    let code = CUSTODES_SWIFT_RUIN_RULE
    if rule == CustodesTimingRule::leonine_ferocity:
        code = enhancement_rule(CustodesEnhancement::leonine_ferocity)
    return custodes_usage(unit, code, SourceUseScope::army, source_use_limits(1, 0, 0, 0))

fun swift_ingress_valid(Board board, Bool player, CustodesTimingRule rule, UnitID reserve) -> Bool:
    if board.current_round < 1 or player == board.current_player or reserve.get() >= board.reserve_units.size():
        return false
    ref unit = board.reserve_units[reserve.get()]
    let grants = unit.has_ability(AbilityKind::swift_ruin)
    if rule == CustodesTimingRule::leonine_ferocity:
        grants = unit_has_custodes_enhancement(unit, CustodesEnhancement::leonine_ferocity)
    return grants and unit.owned_by_player1 == player and has_live_model(unit) and !unit.battle_socked and source_usage_available(board, swift_ingress_usage(unit, rule))

# Unyielding Ancient: the dreadnought destroyed in this phase stands up again
# on a 2+. .../adeptus-custodes/Venerable-Contemptor-Dreadnought
fun ancient_casualty_valid(Board board, Unit unit, ModelID archive) -> Bool:
    if archive.get() >= unit.destroyed_models.value.size():
        return false
    ref model = unit.destroyed_models.value[archive.get()]
    return model.has_ability(AbilityKind::ancient_revival) and model.destroyed_phase == board.phase_serial.value + 1 and custodes_unused_this_battle(board, unit, CUSTODES_REVIVAL_RULE)

fun ancient_unit_valid(Board board, Bool player, UnitID id) -> Bool:
    if id.get() >= board.units.size() or board[id].owned_by_player1 != player:
        return false
    let archive : ModelID
    for index in range(board[id].destroyed_models.value.size()):
        archive = index
        if ancient_casualty_valid(board, board[id], archive):
            return true
    return false

fun custodes_rule_available(Board board, TimingWindow window, Bool player, CustodesTimingRule rule) -> Bool:
    if board.armies[int(player)].faction != ArmyFaction::adeptus_custodes:
        return false
    if rule == CustodesTimingRule::sword_of_the_throne:
        return unmarked_champion(board, player).value > 0 and custodes_enemy_present(board, player)
    let id : UnitID
    if rule == CustodesTimingRule::dreadful_foe:
        return dreadful_foe_available(board, window, player)
    if rule == CustodesTimingRule::swift_ruin or rule == CustodesTimingRule::leonine_ferocity:
        if !(window == TimingWindow::movement_end):
            return false
        for index in range(board.reserve_units.size()):
            id = index
            if swift_ingress_valid(board, player, rule, id):
                return true
        return false
    for index in range(board.units.size()):
        id = index
        if rule == CustodesTimingRule::ancient_revival:
            if phase_ends(window) and ancient_unit_valid(board, player, id):
                return true
        else if rule == CustodesTimingRule::superior_creation:
            if phase_ends(window) and superior_unit_valid(board, player, id):
                return true
        else if custodes_rule_unit_valid(board, window, player, rule, id):
            return true
    return false

# The mark has to be chosen and the dreadnought has to roll; the rest can be
# declined by leaving the window.
fun custodes_timing_remaining(Board board, TimingWindow window, Bool player, Bool mandatory_only) -> Bool:
    if board.armies[int(player)].faction != ArmyFaction::adeptus_custodes:
        return false
    let rule : CustodesTimingRule
    for index in range(max(rule) + 1):
        rule.value = index
        if mandatory_only and rule != CustodesTimingRule::sword_of_the_throne and rule != CustodesTimingRule::ancient_revival and rule != CustodesTimingRule::superior_creation:
            continue
        if custodes_rule_available(board, window, player, rule):
            return true
    return false

# One use of one of these rules. The caller offers it next to the rules of
# the core and reads `started` to know which one the player chose.
act custodes_timing_choice(ctx Board board, ctx CoreTimingProgress core_progress, ctx FactionTimingProgress progress, ctx PendingSourceEvents pending, frm TimingWindow window, frm Bool player) -> CustodesTimingChoice:
    frm started = false
    act use_custodes_rule(frm CustodesTimingRule custodes_rule) {custodes_rule_available(board, window, player, custodes_rule)}
    started = true

# What the rule picked above asks and does, after its menu is over.
act resolve_custodes_timing(ctx Board board, frm CustodesTimingRule custodes_rule, frm TimingWindow window, frm Bool player) -> ResolveCustodesTiming:
    if custodes_rule == CustodesTimingRule::sword_of_the_throne:
        act choose_custodes_mark(UnitID marked) {custodes_enemy_valid(board, player, marked)}
        mark_enemy(board, player, marked)
        return
    if custodes_rule == CustodesTimingRule::dreadful_foe:
        commit_source_usage(board, foe_usage(board[foe_speaker(board, player)]))
        act choose_dreadful_foe(UnitID foe) {custodes_enemy_valid(board, player, foe)}
        grant_custodes_effect(board, board[foe_speaker(board, player)], board[foe], CUSTODES_FOE_RULE, RuleEffectKind::dreadful_foe, 1, SourceDuration::next_own_command)
        return
    if custodes_rule == CustodesTimingRule::swift_ruin or custodes_rule == CustodesTimingRule::leonine_ferocity:
        act choose_swift_unit(frm UnitID swift_unit) {swift_ingress_valid(board, player, custodes_rule, swift_unit)}
        commit_source_usage(board, swift_ingress_usage(board.reserve_units[swift_unit.get()], custodes_rule))
        actions:
            act decline_swift_ingress()
            act swift_ingress_at(BoardPosition position) {battlefield_entry_available(board, board.reserve_units[swift_unit.get()]), setup_at_valid(board, board.reserve_units[swift_unit.get()], position, MovementKind::ingress, false)}
                enter_from_reserves(board, swift_unit, position, MovementKind::ingress)
        return
    if custodes_rule == CustodesTimingRule::ancient_revival:
        frm ancient : UnitID
        while !ancient_unit_valid(board, player, ancient):
            ancient = ancient.get() + 1
        frm fallen : ModelID
        while !ancient_casualty_valid(board, board[ancient], fallen):
            fallen = fallen.get() + 1
        spend_custodes_battle_use(board, board[ancient], CUSTODES_REVIVAL_RULE)
        act roll(Dice revival)
        if revival.value >= 2:
            board.shared_actions.return_model = return_model(board, board[ancient], SourceBank::battlefield, ancient, fallen, ReturnPlacementPolicy::nearest_unengaged, 3)
            subaction*(board, board[ancient]) board.shared_actions.return_model
        board.current_decision_maker = player
        return
    if custodes_rule == CustodesTimingRule::superior_creation:
        frm superior : UnitID
        while !superior_unit_valid(board, player, superior):
            superior = superior.get() + 1
        frm champion : ModelID
        while !superior_casualty_valid(board, board[superior], champion):
            champion = champion.get() + 1
        commit_source_usage(board, army_enhancement_usage(board[superior], CustodesEnhancement::superior_creation, true))
        act roll(Dice creation)
        if creation.value >= 2:
            board.shared_actions.return_model = return_model(board, board[superior], SourceBank::battlefield, superior, champion, ReturnPlacementPolicy::nearest_unengaged, 3)
            subaction*(board, board[superior]) board.shared_actions.return_model
        board.current_decision_maker = player
        return
    act choose_ability_unit(frm UnitID ability_unit) {custodes_rule_unit_valid(board, window, player, custodes_rule, ability_unit)}
    if custodes_rule == CustodesTimingRule::conservai:
        use_custodes_katah(board, board[ability_unit], CustodesKatah::conservai)
    else if custodes_rule == CustodesTimingRule::dacatarai:
        use_custodes_katah(board, board[ability_unit], CustodesKatah::dacatarai)
    else if custodes_rule == CustodesTimingRule::kaptaris:
        use_custodes_katah(board, board[ability_unit], CustodesKatah::kaptaris)
    else if custodes_rule == CustodesTimingRule::shackle_attacks:
        commit_source_usage(board, moment_shackle_usage(board[ability_unit]))
        grant_custodes_effect(board, board[ability_unit], board[ability_unit], CUSTODES_SHACKLE_RULE, RuleEffectKind::shackle_attacks, 1, SourceDuration::phase)
    else if custodes_rule == CustodesTimingRule::shackle_save:
        commit_source_usage(board, moment_shackle_usage(board[ability_unit]))
        grant_shackle_save(board, board[ability_unit])
    else if custodes_rule == CustodesTimingRule::purity_of_execution:
        spend_custodes_phase_use(board, board[ability_unit], CUSTODES_DETECTED_RULE)
        act choose_detected_unit(UnitID detected) {purity_target_valid(board, ability_unit, detected)}
        grant_custodes_effect(board, board[ability_unit], board[detected], CUSTODES_DETECTED_RULE, RuleEffectKind::guard_detected, 1, SourceDuration::phase)
    else if custodes_rule == CustodesTimingRule::pareldors_caducatrix:
        commit_source_usage(board, army_enhancement_usage(board[ability_unit], CustodesEnhancement::pareldors_caducatrix, true))
        act roll(Dice caducatrix)
        let healed = custodes_bearer(board[ability_unit], CustodesEnhancement::pareldors_caducatrix)
        board[ability_unit][healed].suffered_wounds = max(0, board[ability_unit][healed].suffered_wounds.value - (caducatrix.value + 1) / 2 - 3)
    else if custodes_rule == CustodesTimingRule::inspirational_exemplar:
        commit_source_usage(board, army_enhancement_usage(board[ability_unit], CustodesEnhancement::inspirational_exemplar, false))
        act choose_steadied_unit(UnitID steadied) {near_bearer_valid(board, ability_unit, steadied, CustodesTimingRule::inspirational_exemplar)}
        board[steadied].battle_socked = false
    else if custodes_rule == CustodesTimingRule::sally_forth:
        commit_source_usage(board, army_enhancement_usage(board[ability_unit], CustodesEnhancement::sally_forth, false))
        act choose_sallying_unit(UnitID sallying) {near_bearer_valid(board, ability_unit, sallying, CustodesTimingRule::sally_forth)}
        board[sallying].history.advance_allows_charge = true
        board[sallying].can_charge = true
    else if custodes_rule == CustodesTimingRule::huntress_eye:
        commit_source_usage(board, army_enhancement_usage(board[ability_unit], CustodesEnhancement::huntress_eye, false))
        act choose_hunted_unit(frm UnitID hunted) {huntress_target_valid(board, ability_unit, hunted)}
        frm hunted_penalty : LinearlyDistributedInt<0, 8>
        hunted_penalty = 1
        board.shared_actions.battle_shock_test = battle_shock_test(board, board[hunted], false, false, hunted_penalty)
        subaction*(board, board[hunted]) board.shared_actions.battle_shock_test
    else if custodes_rule == CustodesTimingRule::celeritous_sentries:
        spend_custodes_phase_use(board, board[ability_unit], enhancement_rule(CustodesEnhancement::celeritous_sentries))
        act choose_intervention_mode(frm ChargeKind celeritous_kind) {celeritous_mode_valid(board, ability_unit, celeritous_kind)}
        if celeritous_kind == ChargeKind::into_the_fray:
            board.command_points[int(player)] = board.command_points[int(player)] - 1
        board.shared_actions.charge = charge(board, ability_unit, celeritous_kind)
        subaction*(board) board.shared_actions.charge
    else if custodes_rule == CustodesTimingRule::selfless_service:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_selfless_service)
        board.shared_actions.charge = charge(board, ability_unit, ChargeKind::into_the_fray)
        subaction*(board) board.shared_actions.charge
    else if custodes_rule == CustodesTimingRule::shield_of_honour:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_shield_of_honour)
        grant_custodes_effect(board, board[ability_unit], board[ability_unit], 300 + Stratagem::custodes_shield_of_honour.value, RuleEffectKind::shield_of_honour, 1, SourceDuration::phase)
    else if custodes_rule == CustodesTimingRule::honoured_interred:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_honoured_interred)
        grant_custodes_effect(board, board[ability_unit], board[ability_unit], 300 + Stratagem::custodes_honoured_interred.value, RuleEffectKind::honoured_interred, 1, SourceDuration::phase)
    else if custodes_rule == CustodesTimingRule::superhuman_focus:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_superhuman_focus)
        commit_source_usage(board, focus_usage(board[ability_unit]))
        board[ability_unit].katah_readied = true
    else if custodes_rule == CustodesTimingRule::impenetrable_bastion:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_impenetrable_bastion)
        act secure_bastion(ObjectiveIndex objective) {bastion_objective_valid(board, ability_unit, objective.value)}
        board.grant_secured_objective(objective.value, player)
    else if custodes_rule == CustodesTimingRule::gravimetric_grenade:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_gravimetric_grenade)
        act choose_slowed_unit(UnitID slowed) {gravimetric_target_valid(board, ability_unit, slowed)}
        grant_custodes_effect(board, board[ability_unit], board[slowed], 300 + Stratagem::custodes_gravimetric_grenade.value, RuleEffectKind::gravimetric, 1, SourceDuration::phase)
    else if custodes_rule == CustodesTimingRule::unleash_the_lions:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_unleash_the_lions)
        unleash_lions(board, ability_unit)
        register_custodes_passives(board)
    else if custodes_rule == CustodesTimingRule::gilded_champion:
        pay_custodes_card(board, ability_unit, Stratagem::custodes_gilded_champion)
        give_back_champion_ability(board, ability_unit)
    else if custodes_rule == CustodesTimingRule::take_wing or custodes_rule == CustodesTimingRule::gilded_wings:
        assert(reposition_unit(board, ability_unit), "the unit cannot leave the battlefield")
    else if custodes_rule == CustodesTimingRule::cascade_mine:
        spend_custodes_battle_use(board, board[ability_unit], CUSTODES_MINE_RULE)
        act choose_mine_target(frm UnitID mined) {mine_target_valid(board, ability_unit, mined)}
        act roll(Dice mine_roll)
        if mine_roll.value >= 2:
            frm mine_wounds : CombatCounter
            board.shared_actions.evaluate_random_stat = evaluate_random_stat(dice_stat(3), 0)
            subaction* board.shared_actions.evaluate_random_stat
            mine_wounds = board.shared_actions.evaluate_random_stat.result.value
            if monster_or_vehicle(board[mined]):
                board.shared_actions.evaluate_random_stat = evaluate_random_stat(dice_stat(3), 0)
                subaction* board.shared_actions.evaluate_random_stat
                mine_wounds = mine_wounds.value + board.shared_actions.evaluate_random_stat.result.value
            board.shared_actions.resolve_mortal_wounds = resolve_mortal_wounds(board, mined, ability_unit, true, mine_wounds)
            subaction*(board) board.shared_actions.resolve_mortal_wounds
    else if custodes_rule == CustodesTimingRule::sweeping_advance:
        spend_custodes_battle_use(board, board[ability_unit], CUSTODES_SWEEPING_RULE)
        frm sweeping_kind = MovementKind::normal
        if board.is_in_melee(board[ability_unit]):
            sweeping_kind = MovementKind::ordered_retreat
        frm sweeping_limit : StatModifier
        sweeping_limit = slowest_movement(board[ability_unit])
        board.shared_actions.granted_move = granted_move(board, ability_unit, sweeping_limit, sweeping_kind, false, true)
        subaction*(board) board.shared_actions.granted_move
    else if custodes_rule == CustodesTimingRule::teleport_shunter:
        # The ingress follows at once, instead of later in the same phase.
        spend_custodes_battle_use(board, board[ability_unit], CUSTODES_SHUNTER_RULE)
        assert(reposition_unit(board, ability_unit), "the unit cannot leave the battlefield")
        frm shunter_reserve : UnitID
        shunter_reserve = board.reserve_units.size() - 1
        actions:
            act decline_shunter_ingress()
            act shunter_ingress_at(BoardPosition shunter_position) {battlefield_entry_available(board, board.reserve_units[shunter_reserve.get()]), setup_at_valid(board, board.reserve_units[shunter_reserve.get()], shunter_position, MovementKind::ingress, false)}
                enter_from_reserves(board, shunter_reserve, shunter_position, MovementKind::ingress)
    board.current_decision_maker = player

# The 3+ invulnerable save is for Trajann alone, not for the unit he leads.
fun grant_shackle_save(Board board, Unit unit):
    for member in range(unit.models.size()):
        if unit[member].is_alive() and unit[member].has_ability(AbilityKind::moment_shackle):
            grant_custodes_model_save(board, unit, member, CUSTODES_SHACKLE_SAVE_RULE)
            return
