import board
import source_effects
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.detachments

# Martial Ka'tah and the rules about the army as a whole.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Martial-Ka-tah

# Units with Martial Ka'tah are readied at the start of their Command phase,
# wherever they are: it is an effect of their army, which needs no distance.
fun ready_custodes_units(Board board):
    let bank : SourceBank
    for bank_index in range(3):
        bank.value = bank_index
        for index in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, index)
            if unit.owned_by_player1 == board.current_player and unit.has_ability(AbilityKind::martial_katah):
                unit.katah_readied = true

# Master of Ka'tahs readies the unit again once in each battle round. It is
# used exactly when a ka'tah needs it, so nobody has to be asked before.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Shield-Captain
fun master_of_katahs_available(Board board, Unit unit) -> Bool:
    return unit.has_ability(AbilityKind::master_of_katahs) and source_usage_available(board, custodes_usage(unit, CUSTODES_MASTER_RULE, SourceUseScope::unit, source_use_limits(0, 0, 1, 0)))

fun can_use_katah(Board board, Unit unit) -> Bool:
    return unit.has_ability(AbilityKind::martial_katah) and (unit.katah_readied or master_of_katahs_available(board, unit))

# The kinds of effect of the ka'tahs are in the order of CustodesKatah.
fun katah_effect(CustodesKatah katah) -> RuleEffectKind:
    let kind : RuleEffectKind
    kind.value = RuleEffectKind::katah_conservai.value + katah.value
    return kind

# Using a ka'tah spends the readiness. Conservai lasts the turn, the others
# the phase they are used in.
fun use_custodes_katah(Board board, Unit unit, CustodesKatah katah):
    assert(can_use_katah(board, unit), "the unit has no ka'tah to use")
    if unit.katah_readied:
        unit.katah_readied = false
    else:
        commit_source_usage(board, custodes_usage(unit, CUSTODES_MASTER_RULE, SourceUseScope::unit, source_use_limits(0, 0, 1, 0)))
    let duration = SourceDuration::phase
    if katah == CustodesKatah::conservai:
        duration = SourceDuration::turn
    grant_custodes_effect(board, unit, unit, CUSTODES_CONSERVAI_RULE + katah.value, katah_effect(katah), 1, duration)
    # The Solar Watch adds 2" to Calistus.
    if katah == CustodesKatah::calistus and custodes_unit_in(board, unit, CustodesDetachment::solar_watch):
        grant_custodes_payload(board, living_component(unit), unit.owned_by_player1, unit.identity, CUSTODES_TREAD_RULE, source_characteristic_grant(characteristic_modifier(ModifiedCharacteristic::movement, ModifierOperation::add, 2)), duration)

# Conservai: an engaged or battle-shocked unit can start actions, and starting
# one does not stop it from shooting.
fun custodes_conservai(Unit unit) -> Bool:
    return unit_shows_effect(unit, RuleEffectKind::katah_conservai)

# Aquila Commander: 1 CP at the start of the round when the Warlord has it.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Aquila-Commander
fun custodes_round_command_points(Board board):
    for player in range(2):
        if board.armies[player].faction != ArmyFaction::adeptus_custodes or board.armies[player].warlord.value == 0:
            continue
        let location = locate_source(board, invalid_custodes_model(), board.armies[player].warlord)
        if !location.found:
            continue
        ref unit = source_bank_unit(board, location.bank, location.unit.value)
        let model = unit.find_model(board.armies[player].warlord)
        if model >= 0 and unit[model].is_alive() and unit[model].has_ability(AbilityKind::aquila_commander) and board.command_points[player].value + 1 < MAX_CP:
            board.command_points[player] = board.command_points[player] + 1

# Vexilla and Seeker's Instincts change characteristics of the whole unit
# while their bearer lives.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Custodian-Guard-Sodality
fun register_custodes_passives(Board board):
    let bank : SourceBank
    for bank_index in range(3):
        bank.value = bank_index
        for index in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, index)
            for member in range(unit.models.size()):
                if unit[member].is_alive() and unit[member].has_ability(AbilityKind::vexilla):
                    register_custodes_passive(board, unit, member, CUSTODES_VEXILLA_RULE, characteristic_modifier(ModifiedCharacteristic::objective_control, ModifierOperation::add, 1))
            register_custodes_detachment_passives(board, unit)
            let seeker = -1
            for member in range(unit.models.size()):
                if seeker < 0 and unit[member].is_alive() and unit[member].has_ability(AbilityKind::seekers_instincts):
                    seeker = member
            if seeker >= 0:
                register_custodes_passive(board, unit, seeker, CUSTODES_SEEKERS_RULE, characteristic_modifier(ModifiedCharacteristic::movement, ModifierOperation::add, 2))

# One source for each unit; the first living bearer supplies it.
fun register_custodes_passive(Board board, Unit unit, Int member, Int rule, CharacteristicModifier modifier):
    let instance : SourceInstance
    instance.rule = rule
    instance.label.value = SourceLabel::custodes_ability
    instance.source_unit = unit[member].original_unit
    if instance.source_unit.value == 0:
        instance.source_unit = unit.identity
    instance.owner = unit.owned_by_player1
    instance.own_unit_passive = true
    instance.offboard_allowed = true
    instance.requires_live_source = true
    instance.duration = SourceDuration::battle
    instance.grant = source_characteristic_grant(modifier)
    if rule == CUSTODES_VEXILLA_RULE:
        instance.source_model = unit[member].identity
    if !source_instance_registered(board, instance):
        register_source_instance(board, instance)
