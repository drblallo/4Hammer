import board
import source_effects
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.katahs
import factions.custodes.enhancements
import factions.custodes.stratagems

# What the Custodes change in moving, charging and disembarking.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

# Swift Onslaught and Seeker's Instincts re-roll advances and charges.
# .../adeptus-custodes/Blade-Champion, .../adeptus-custodes/Knight-Centura
fun custodes_rerolls_moves(Unit unit) -> Bool:
    return unit.has_ability(AbilityKind::swift_onslaught) or unit.has_ability(AbilityKind::seekers_instincts)

# Calistus: the unit moves through every type of model.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Martial-Ka-tah
fun custodes_finish_movement_policy(Unit unit, MovementKind kind, MovementGeometryPolicy policy):
    if unit_shows_effect(unit, RuleEffectKind::katah_calistus) and (kind == MovementKind::normal or kind == MovementKind::advance or kind == MovementKind::ordered_retreat or kind == MovementKind::desperate_escape):
        policy.traverse_enemies = true
        policy.exclude_titanic = false
        policy.exclude_monster_vehicle = false

# Corner the Quarry forces desperate escapes, with -1 to the hazard rolls of
# battle-shocked units. .../adeptus-custodes/Knight-Centura
fun custodes_forces_escape(Board board, Unit unit) -> Bool:
    if monster_or_vehicle(unit):
        return false
    for index in range(board.units.size()):
        ref enemy = board[index]
        if enemy.owned_by_player1 != unit.owned_by_player1 and !enemy.off_battlefield and enemy.has_ability(AbilityKind::corner_the_quarry) and enemy.is_engaged_with(unit):
            return true
    return false

fun append_custodes_escape_roll_effects(Board board, Unit unit, EscapeRollEffects effects):
    if unit.battle_socked and custodes_forces_escape(board, unit):
        effects.ordinary_modifiers.append(rule_modifier(ModifierOperation::subtract, 1))
        effects.additional_modifiers.append(rule_modifier(ModifierOperation::subtract, 1))

# Assault Ramp: the passengers can charge after a normal move.
# .../adeptus-custodes/Venerable-Land-Raider
fun custodes_assault_disembark(Unit carrier) -> Bool:
    return carrier.has_ability(AbilityKind::assault_ramp) and carrier.history.move_kind == MovementKind::normal

# Assault Vehicle: the passengers can leave after an advance, within 3", and
# not charge. .../adeptus-custodes/#Special-Move-Types
fun custodes_shock_disembark(Unit carrier) -> Bool:
    return carrier.has_ability(AbilityKind::assault_vehicle) and carrier.history.move_kind == MovementKind::advance

# Calistus is used when the unit is selected to move in its Movement phase.
act custodes_movement_selection(ctx Board board, frm UnitID source) -> CustodesMovementSelection:
    if !(board.timing.phase == BattlePhase::movement) or board[source].owned_by_player1 != board.current_player:
        return
    if can_use_katah(board, board[source]):
        act use_calistus(Bool calistus)
        if calistus:
            use_custodes_katah(board, board[source], CustodesKatah::calistus)
    board.shared_actions.custodes_card_menu = custodes_card_menu(board, source, CustodesMoment::move_selected, source)
    subaction*(board) board.shared_actions.custodes_card_menu

# Combat Deployment: whoever leaves the transport re-rolls charges, and
# cannot be snap-shot, for the rest of the turn.
fun grant_combat_deployment(Board board, UnitID passenger, CarrierLocation carrier):
    ref cargo = board.embarked_units[passenger.get()]
    if !cargo.has_keyword(Keyword::adeptus_custodes) or carrier.unit.get() >= board.units.size():
        return
    ref transport = board[carrier.unit]
    if transport.owned_by_player1 == cargo.owned_by_player1 and unit_has_custodes_enhancement(transport, CustodesEnhancement::combat_deployment):
        grant_custodes_effect(board, transport, cargo, CUSTODES_ENHANCEMENT_RULE + CustodesEnhancement::combat_deployment.value, RuleEffectKind::combat_deployment, 1, SourceDuration::turn)

# Castellan's Mark: after deployment, up to three units of its player go
# somewhere else, or into strategic reserves.
fun castellans_mark_owner(Board board, Bool owner) -> Bool:
    let bank : SourceBank
    for bank_index in range(3):
        bank.value = bank_index
        for index in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, index)
            if unit.owned_by_player1 == owner and custodes_bearer(unit, CustodesEnhancement::castellans_mark) >= 0:
                return true
    return false

fun castellans_target_valid(Board board, UnitID target, Bool owner, Bool[MAX_UNIT_COUNT] moved) -> Bool:
    return custodes_on_table(board, target) and board[target].owned_by_player1 == owner and board[target].has_keyword(Keyword::adeptus_custodes) and !moved[target.get()] and board.reserve_units.has_capacity()

fun castellans_target_present(Board board, Bool owner, Bool[MAX_UNIT_COUNT] moved) -> Bool:
    let target : UnitID
    for index in range(board.units.size()):
        target = index
        if castellans_target_valid(board, target, owner, moved):
            return true
    return false

act castellans_mark_redeploy(ctx Board board) -> CastellansMarkRedeploy:
    frm mark_owner = board.starting_player
    frm mark_side : BInt<0, 3>
    while mark_side.value < 2:
        if castellans_mark_owner(board, mark_owner):
            board.current_decision_maker = mark_owner
            frm mark_moved : Bool[MAX_UNIT_COUNT]
            frm mark_count : BInt<0, 4>
            while mark_count.value < 3 and castellans_target_present(board, mark_owner, mark_moved):
                actions:
                    act finish_castellans_mark()
                        break
                    act choose_castellans_unit(frm UnitID redeployed) {castellans_target_valid(board, redeployed, mark_owner, mark_moved)}
                        mark_moved[redeployed.get()] = true
                        mark_count = mark_count + 1
                        frm mark_original : Unit
                        mark_original = board[redeployed]
                        assert(reposition_unit(board, redeployed), "the unit cannot leave the battlefield")
                        frm mark_reserve : UnitID
                        mark_reserve = board.reserve_units.size() - 1
                        actions:
                            act castellans_strategic_reserves()
                                board.reserve_units[mark_reserve.get()].history.repositioned = false
                            act place_castellans_unit(BoardPosition position) {setup_at_valid(board, board.reserve_units[mark_reserve.get()], position, MovementKind::normal, board.reserve_units[mark_reserve.get()].all_have_ability(AbilityKind::infiltrators))}
                                enter_from_reserves(board, mark_reserve, position, MovementKind::normal)
                                board[redeployed].history = mark_original.history
        mark_owner = !mark_owner
        mark_side = mark_side + 1
    board.current_decision_maker = board.starting_player
