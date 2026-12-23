import weapon_abilities
import modifiers

# Cover/Hidden area eligibility belongs to each model, not inherited keywords
# from its unit (pp.50/67/87). Other models may still gain intervening cover.
fun terrain_cover_model_kind(Model model) -> Bool:
    return model.has_keyword(Keyword::infantry) or model.has_keyword(Keyword::beasts) or model.has_keyword(Keyword::swarm)

# Hidden requires a dense area and no ranged attacks in this or the previous
# turn (p.50). Negative history means never fired, not an actual previous turn.
fun model_is_hidden(Board board, Unit unit, Model model) -> Bool:
    if !faction_hidden_allowed(board, unit):
        return false
    if !terrain_cover_model_kind(model):
        return false
    if unit.history.last_ranged_attack_turn > 0 and unit.history.last_ranged_attack_turn >= board.turn_serial.value:
        return false
    for i in range(board.terrain_areas.size()):
        # 13.09 as updated: light and dense areas both hide a model.
        # https://wahapedia.ru/wh40k11ed/the-rules/core-rules/#Hidden-13.09
        if (board.terrain_areas[i].dense or board.terrain_areas[i].light) and board.model_in_terrain_area(model, i):
            return true
    return false

# Whether the line between two places surely misses an area: all corners are on
# the same side of it, or beyond one of its ends. It is only here for speed, to
# spare most areas the exact test.
fun sight_misses_area(BoardPosition from_place, BoardPosition to_place, TerrainArea area) -> Bool:
    let ax = from_place.x.value
    let ay = from_place.y.value
    let bx = to_place.x.value
    let by = to_place.y.value
    let left = 0
    let right = 0
    let low_x = 0
    let high_x = 0
    let low_y = 0
    let high_y = 0
    for corner in range(4):
        let x = area.corners[corner].x.value
        let y = area.corners[corner].y.value
        let side = (bx - ax) * (y - ay) - (by - ay) * (x - ax)
        left = left + int(side > 0)
        right = right + int(side < 0)
        low_x = low_x + int(x < ax and x < bx)
        high_x = high_x + int(x > ax and x > bx)
        low_y = low_y + int(y < ay and y < by)
        high_y = high_y + int(y > ay and y > by)
    return left == 4 or right == 4 or low_x == 4 or high_x == 4 or low_y == 4 or high_y == 4

# 13.10: a light or dense area between two models hides them from each other,
# except one that either of them is within. The rule asks for every line between
# the models; the user asked for the one between their centres alone.
# https://wahapedia.ru/wh40k11ed/the-rules/core-rules/#Obscuring-13.10
fun terrain_blocks_sight(Board board, Model observer, Model target) -> Bool:
    for i in range(board.terrain_areas.size()):
        if sight_misses_area(observer.position, target.position, board.terrain_areas[i]):
            continue
        if (board.terrain_areas[i].dense or board.terrain_areas[i].light) and sight_crosses_terrain_area(observer, target, board.terrain_areas[i]) and !board.model_in_terrain_area(observer, i) and !board.model_in_terrain_area(target, i):
            return true
    return false

# Bodies and terrain features do not block sight, only areas (13.10).
# Hidden still restricts enemy detection to 15in by default (p.50); supplied
# rules may call the override with their actual range, without invented data.
fun model_visible_to_model(Board board, Model observer, Unit target_unit, Model target, Int detection_range) -> Bool:
    # Appendix01.02.04 forbids foreign visibility to/from either offboard bank.
    if observer.identity.value > 0 and target.identity == observer.identity:
        return true
    if model_is_offboard(board, observer) or model_is_offboard(board, target):
        return false
    # User-supplied appendix 02.02.01 clamps modified detection to 9–30in.
    let lone_range = 12
    if target_unit.lone_operative_range.value > 0:
        lone_range = characteristic_limit(ModifiedCharacteristic::detection_range, target_unit.lone_operative_range.value)
    # the line of sight comes last, since it costs the most
    return (!faction_lone_operative(board, target_unit) or observer.distance(target) <= float(lone_range)) and detection_range >= 0 and (!model_is_hidden(board, target_unit, target) or observer.distance(target) <= float(characteristic_limit(ModifiedCharacteristic::detection_range, detection_range + faction_detection_modifier(board, target_unit)))) and !terrain_blocks_sight(board, observer, target)

# Printed default detection is inclusive 15in; this is not model-silhouette LOS.
fun model_visible_to_model(Board board, Model observer, Unit target_unit, Model target) -> Bool:
    return model_visible_to_model(board, observer, target_unit, target, 15)

# A unit is visible to a model if any member is visible (p.25). The body's
# geometric occlusion is replaced by the user-approved area-only abstraction.
fun model_can_see_unit(Board board, Model observer, Unit target) -> Bool:
    for i in range(target.models.size()):
        if observer.is_alive() and target[i].is_alive() and model_visible_to_model(board, observer, target, target[i]):
            return true
    return false

# Unit-level selector eligibility must not invent visibility for an empty unit
# (pp.16/25). Weapon declarations still check each firing model (task 9/12).
fun unit_visible_to_unit(Board board, Unit source, Unit target) -> Bool:
    if source.identity.value > 0 and source.identity == target.identity:
        return !source.empty()
    for i in range(source.models.size()):
        if model_can_see_unit(board, source[i], target):
            return true
    return false

# User-approved approximation: sight is the segment between the centres,
# and touching an area is crossing it. It gives cover, and hides the target when
# `terrain_blocks_sight` holds. Solid features and silhouettes are not modelled.
fun sight_crosses_terrain_area(Model observer, Model target, TerrainArea area) -> Bool:
    let ax = float(observer.position.x.value * MICROMETRES_PER_INCH)
    let ay = float(observer.position.y.value * MICROMETRES_PER_INCH)
    let bx = float(target.position.x.value * MICROMETRES_PER_INCH)
    let by = float(target.position.y.value * MICROMETRES_PER_INCH)
    if point_area_distance_squared(ax, ay, area) == 0.0 or point_area_distance_squared(bx, by, area) == 0.0:
        return true
    for edge in range(4):
        if segments_intersect(ax, ay, bx, by, area.corner_x(edge), area.corner_y(edge), area.corner_x(edge + 1), area.corner_y(edge + 1)):
            return true
    return false

# Any crossed area gives cover, also those the models are within and those
# that do not block sight. Hiding is checked independently (p.50).
fun model_partially_obscured(Board board, Model observer, Model target) -> Bool:
    for i in range(board.terrain_areas.size()):
        if sight_crosses_terrain_area(observer, target, board.terrain_areas[i]):
            return true
    return faction_intervening_cover(board, observer, target)

# Every target model needs at least one cover condition (p.50), possibly a
# different condition per model. Other keywords cannot borrow Infantry cover.
fun unit_has_benefit_of_cover(Board board, Model observer, Unit target) -> Bool:
    if target.empty():
        return false
    if faction_observer_grants_cover(board, observer):
        return true
    for i in range(target.models.size()):
        let covered = model_partially_obscured(board, observer, target[i])
        if terrain_cover_model_kind(target[i]):
            for j in range(board.terrain_areas.size()):
                covered = covered or board.model_in_terrain_area(target[i], j)
        if !covered:
            return false
    return true

# Ignores Cover is a presence-only ability (p.82), with no numeric parameter.
# Legacy parameter lookups cannot detect parameterless weapon rules. Check
# intrinsic, unit-granted and attack-granted rules without inventing a value.
# The updated 24.18 gives it no effect against a unit with Stealth.
# https://wahapedia.ru/wh40k11ed/the-rules/core-rules/#Core-Abilities
fun attack_ignores_cover(Board board, AttackSequenceInfo info) -> Bool:
    return info.has_weapon_rule(board, WeaponRuleKind::ignore_cover) and !unit_has_stealth(board, info.target_unit_id)

# 24.33 (p.85): Stealth needs every living model of the target to have it.
fun unit_has_stealth(Board board, UnitID target) -> Bool:
    return target.get() < board.units.size() and board[target].all_have_ability(AbilityKind::stealth)

# Cover worsens ranged BS by one (p.50), not saves or hit-roll modifiers.
# Torrent/no-hit-roll and melee skill remain unchanged; Ignores Cover cancels
# cover (p.82). Other supplied cover grants may set target_has_cover directly.
fun effective_attack_skill(Board board, AttackSequenceInfo info) -> Int:
    let extra = 0
    if info.source.range() > 0 and info.plunging_fire:
        extra = extra - 1
    if info.source.range() > 0 and info.target_has_cover and !attack_ignores_cover(board, info):
        extra = extra + 1
    let kind = ModifiedCharacteristic::weapon_skill
    if info.source.range() > 0:
        kind = ModifiedCharacteristic::ballistic_skill
    return modified_characteristic(info.source.skill(), kind, info.skill_modifiers, info.source.skill() == 0, extra)

# A natural 1 fails and a natural 6 hits regardless of changed BS/modifiers
# (p.18). This matters when cover worsens a 6+ BS beyond six; broader hit and
# critical/declaration logic remains task 9.
fun attack_hit_roll_succeeds(Dice roll, Int modifier, Int skill) -> Bool:
    if roll == 1:
        return false
    if roll == 6:
        return true
    return roll.value + modifier >= skill

# Plunging Fire needs a visible target with at least one ground-level model,
# and either existing supported elevation >=3in or a TOWERING bearer within
# 12in (22.05 p.73). No new terrain features/body geometry are introduced.
# Aircraft units on either side exclude the effect entirely (23.03 p.74).
fun plunging_fire_applies(Board board, UnitID source, Int model, UnitID target, Bool ranged) -> Bool:
    if !ranged or source.get() >= board.units.size() or target.get() >= board.units.size() or model < 0 or model >= board[source].models.size() or board[source].has_keyword(Keyword::aircraft) or board[target].has_keyword(Keyword::aircraft):
        return false
    if !model_can_see_unit(board, board[source][model], board[target]):
        return false
    let grounded = false
    for ground_index in range(board[target].models.size()):
        grounded = grounded or (board[target][ground_index].is_alive() and board[target][ground_index].geometry.elevation.value == 0)
    return grounded and (board[source][model].geometry.elevation.value >= 3 or (board[source][model].has_keyword(Keyword::towering) and board[target].distance(board[source][model]) <= 12.0))

# Offboard membership is identity-based even when a fixture has not marked
# its copied models. No battlefield visibility can leak from stale positions
# in reserves/passengers (appendix01.02.04; core pp.64/68).
fun model_is_offboard(Board board, Model model) -> Bool:
    if model.off_battlefield:
        return true
    let offboard = false
    if model.identity.value > 0:
        for reserve_unit in range(board.reserve_units.size()):
            offboard = offboard or board.reserve_units[reserve_unit].find_model(model.identity) >= 0
        for embarked_unit in range(board.embarked_units.size()):
            offboard = offboard or board.embarked_units[embarked_unit].find_model(model.identity) >= 0
    return offboard

# Range to an objective is a base-range test regardless of current control/OC;
# Wreckas does not require the marker to be owned (Wreckin' and Lootin').
fun unit_in_any_objective_range(Board board, Unit unit) -> Bool:
    for objective in range(board.objective_count()):
        let definition = board.objective_range_definition(objective)
        for member in range(unit.models.size()):
            if unit[member].is_alive() and board.model_in_objective_range(unit[member], definition):
                return true
    return false

# Hidden is a whole-unit condition for Kommandos/Snikrot. A single exposed
# living model fails it; retained corpses are not extra required members.
# Sources: Orks/Kommandos Nowhere to Hide; Boss-Snikrot Kunnin' Infiltrator.
fun unit_is_hidden(Board board, Unit unit) -> Bool:
    if unit.off_battlefield or !has_live_model(unit):
        return false
    for member_index in range(unit.models.size()):
        if unit[member_index].is_alive() and !model_is_hidden(board, unit, unit[member_index]):
            return false
    return true
