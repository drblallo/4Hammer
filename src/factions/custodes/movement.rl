import board
import source_effects
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.katahs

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
    if !(board.timing.phase == BattlePhase::movement) or board[source].owned_by_player1 != board.current_player or !can_use_katah(board, board[source]):
        return
    act use_calistus(Bool calistus)
    if calistus:
        use_custodes_katah(board, board[source], CustodesKatah::calistus)
