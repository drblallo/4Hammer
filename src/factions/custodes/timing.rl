import board
import source_effects
import ability_procedures
import healing_rules
import factions.types
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.katahs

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
        if rule == CustodesTimingRule::purity_of_execution and purity_target_valid(board, source, enemy):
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
    return false

# Swift Ruin: a Rapid Ingress of the reserve unit that costs nothing and is
# not counted among the uses of the stratagem.
# .../adeptus-custodes/Venatari-With-Verutum-Lances
fun swift_ruin_valid(Board board, Bool player, UnitID reserve) -> Bool:
    if board.current_round < 1 or player == board.current_player or reserve.get() >= board.reserve_units.size():
        return false
    ref unit = board.reserve_units[reserve.get()]
    return unit.owned_by_player1 == player and has_live_model(unit) and !unit.battle_socked and unit.has_ability(AbilityKind::swift_ruin) and source_usage_available(board, custodes_usage(unit, CUSTODES_SWIFT_RUIN_RULE, SourceUseScope::army, source_use_limits(1, 0, 0, 0)))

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
    if rule == CustodesTimingRule::swift_ruin:
        if !(window == TimingWindow::movement_end):
            return false
        for index in range(board.reserve_units.size()):
            id = index
            if swift_ruin_valid(board, player, id):
                return true
        return false
    for index in range(board.units.size()):
        id = index
        if rule == CustodesTimingRule::ancient_revival:
            if phase_ends(window) and ancient_unit_valid(board, player, id):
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
        if mandatory_only and rule != CustodesTimingRule::sword_of_the_throne and rule != CustodesTimingRule::ancient_revival:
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
    if custodes_rule == CustodesTimingRule::sword_of_the_throne:
        act choose_custodes_mark(UnitID marked) {custodes_enemy_valid(board, player, marked)}
        mark_enemy(board, player, marked)
        return
    if custodes_rule == CustodesTimingRule::swift_ruin:
        act choose_swift_unit(frm UnitID swift_unit) {swift_ruin_valid(board, player, swift_unit)}
        commit_source_usage(board, custodes_usage(board.reserve_units[swift_unit.get()], CUSTODES_SWIFT_RUIN_RULE, SourceUseScope::army, source_use_limits(1, 0, 0, 0)))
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
    else if custodes_rule == CustodesTimingRule::take_wing:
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
    let instance : SourceInstance
    instance.rule = CUSTODES_SHACKLE_SAVE_RULE
    instance.label.value = SourceLabel::custodes_ability
    instance.source_unit = unit.identity
    for member in range(unit.models.size()):
        if unit[member].is_alive() and unit[member].has_ability(AbilityKind::moment_shackle):
            instance.source_model = unit[member].identity
    instance.owner = unit.owned_by_player1
    instance.recipient = SourceTarget::source_model
    instance.duration = SourceDuration::phase
    instance.offboard_allowed = true
    instance.allow_retained_source = true
    let grant : RuleEffectGrant
    grant.kind = RuleEffectKind::invulnerable_save
    grant.amount = 3
    instance.grant = grant
    let handle = register_source_instance(board, instance)
    commit_source_effect_to_unit(board, board.source_instances[handle.value], handle.value, unit.identity)
