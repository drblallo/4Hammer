# The 25 primary missions of the Warhammer Event Companion: what each scores
# and when, and the actions and operation markers that some of them use.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/#Primary-Mission-deck
import missions
import terrain_rules
import army_configuration

const PRIMARY_LIMIT = 45
const PRIMARY_ROUND_LIMIT = 15
const LOCATE_MARKERS = 5

# ---- force dispositions

# The detachments of an army allow dispositions; those without one, like the
# armies that are ready to play, can take any.
# https://wahapedia.ru/wh40k11ed/factions/orks/ and .../adeptus-custodes/,
# the symbols beside the names of the detachments.
fun allows_disposition(OrksDetachment detachment, ForceDisposition disposition) -> Bool:
    if detachment == OrksDetachment::war_horde:
        return disposition == ForceDisposition::take_and_hold or disposition == ForceDisposition::purge_the_foe
    if detachment == OrksDetachment::madcap_meks or detachment == OrksDetachment::wurrband:
        return disposition == ForceDisposition::disruption
    if detachment == OrksDetachment::runt_swarm or detachment == OrksDetachment::wreckas:
        return disposition == ForceDisposition::priority_assets
    if detachment == OrksDetachment::flyboyz or detachment == OrksDetachment::kult_of_speed:
        return disposition == ForceDisposition::reconnaissance
    if detachment == OrksDetachment::blitz_brigade or detachment == OrksDetachment::green_tide or detachment == OrksDetachment::taktikal_brigade:
        return disposition == ForceDisposition::take_and_hold
    return disposition == ForceDisposition::purge_the_foe

fun allows_disposition(CustodesDetachment detachment, ForceDisposition disposition) -> Bool:
    if detachment == CustodesDetachment::guardians_of_the_throne:
        return disposition == ForceDisposition::priority_assets or disposition == ForceDisposition::purge_the_foe
    if detachment == CustodesDetachment::lions_of_the_emperor or detachment == CustodesDetachment::null_maiden_vigil:
        return disposition == ForceDisposition::disruption
    if detachment == CustodesDetachment::emissaries_imperatus or detachment == CustodesDetachment::emperors_chosen:
        return disposition == ForceDisposition::priority_assets
    if detachment == CustodesDetachment::grav_assault_force or detachment == CustodesDetachment::solar_watch:
        return disposition == ForceDisposition::reconnaissance
    if detachment == CustodesDetachment::aquilan_shield or detachment == CustodesDetachment::honoured_companions or detachment == CustodesDetachment::might_of_the_moritoi:
        return disposition == ForceDisposition::take_and_hold
    return disposition == ForceDisposition::purge_the_foe

fun can_choose_disposition(Board board, Bool player, ForceDisposition disposition) -> Bool:
    ref army = board.armies[int(player)]
    if army.detachments.size() == 0 and army.custodes_detachments.size() == 0:
        return true
    for i in range(army.detachments.size()):
        if allows_disposition(army.detachments[i], disposition):
            return true
    for i in range(army.custodes_detachments.size()):
        if allows_disposition(army.custodes_detachments[i], disposition):
            return true
    return false

# The mission of each player, once both chose.
fun assign_primary_missions(Board board):
    ref hands = board.missions.primary
    hands[0].mission = primary_mission_of(hands[0].disposition, hands[1].disposition)
    hands[1].mission = primary_mission_of(hands[1].disposition, hands[0].disposition)

fun has_primary(Board board, Bool player, PrimaryMission mission) -> Bool:
    return board.missions.enabled and board.missions.primary[int(player)].mission == mission

# ---- objectives and terrain areas

fun controlled_objectives(Board board, Bool player) -> Int:
    let out = 0
    for i in range(board.objective_count()):
        out = out + int(is_controlled_by(board, i, player))
    return out

# "Excluding your home objective"
fun controlled_away(Board board, Bool player) -> Int:
    let out = 0
    for i in range(board.objective_count()):
        out = out + int(is_controlled_by(board, i, player) and !is_home_of(board, i, player))
    return out

fun controls_more(Board board, Bool player) -> Bool:
    return controlled_objectives(board, player) > controlled_objectives(board, !player)

fun controls_home_of(Board board, Bool player, Bool owner) -> Bool:
    for i in range(board.objective_count()):
        if is_home_of(board, i, owner) and is_controlled_by(board, i, player):
            return true
    return false

fun controls_central(Board board, Bool player) -> Bool:
    for i in range(board.objective_count()):
        if is_central(board, i) and is_controlled_by(board, i, player):
            return true
    return false

fun controls_expansion(Board board, Bool player) -> Bool:
    for i in range(board.objective_count()):
        if board.objectives[i].expansion and is_controlled_by(board, i, player):
            return true
    return false

fun gained_an_objective(Board board, Bool player) -> Bool:
    for i in range(board.objective_count()):
        if is_controlled_by(board, i, player) and !is_home_of(board, i, player) and !board.missions.primary[int(player)].held_at_start[i]:
            return true
    return false

# Core 14.01: an objective is the terrain area of its marker, and only one
# without an area is a point. Core 01.04.01: any part of it counts.
fun is_objective_in_territory(Board board, Int objective, Bool player) -> Bool:
    if board.objectives[objective].terrain_objective:
        return is_area_in_territory(board, board.objectives[objective].area_id.value, player)
    let at = board.objective_position(objective)
    return depth_in_territory(board.deployment_map, player, inches(float(at.x.value)), inches(float(at.y.value))) > 0.0

# The parts of a joined area are one area, which its first part stands for.
fun is_first_part(Board board, Int area) -> Bool:
    if area >= board.terrain_areas.size():
        return false
    for part in range(area):
        if is_same_area(board.terrain_areas, part, area):
            return false
    return true

# A zone can have a corner, so that points along the edges are looked at too.
fun is_area_in_zone(Board board, Int area, Bool player) -> Bool:
    for part in range(board.terrain_areas.size()):
        if is_same_area(board.terrain_areas, part, area):
            ref shape = board.terrain_areas[part]
            for edge in range(4):
                for step in range(8):
                    let along = float(step) / 8.0
                    let x = shape.corner_x(edge) + (shape.corner_x(edge + 1) - shape.corner_x(edge)) * along
                    let y = shape.corner_y(edge) + (shape.corner_y(edge + 1) - shape.corner_y(edge)) * along
                    if depth_in_zone(board.deployment_map, player, x, y) > 0.0:
                        return true
    return false

fun is_area_objective(Board board, Int area, Int objective) -> Bool:
    return board.objectives[objective].terrain_objective and is_same_area(board.terrain_areas, area, board.objectives[objective].area_id.value)

fun is_objective_area(Board board, Int area) -> Bool:
    for i in range(board.objective_count()):
        if is_area_objective(board, area, i):
            return true
    return false

fun is_player_in_area(Board board, Int area, Bool player) -> Bool:
    for i in range(board.units.size()):
        if is_on_battlefield(board, i) and board[i].owned_by_player1 == player and is_unit_in_area(board, board[i], area):
            return true
    return false

# ---- operation markers

fun area_marker_count(Board board, Bool owner) -> Int:
    let out = 0
    for i in range(MAX_TERRAIN_AREAS):
        out = out + int(board.missions.primary[int(owner)].area_markers[i])
    return out

fun objective_marker_count(Board board, Bool owner) -> Int:
    let out = 0
    for i in range(MAX_OBJECTIVES):
        out = out + board.missions.primary[int(owner)].objective_markers[i].value
    return out

fun marked_objectives(Board board, Bool owner) -> Int:
    let out = 0
    for i in range(MAX_OBJECTIVES):
        out = out + int(board.missions.primary[int(owner)].objective_markers[i].value > 0)
    return out

# Whose markers a sensor sweep removes: those of Locate and Deny, also when
# its opponent searches for the relic.
fun sensor_markers_owner(Board board) -> Bool:
    return board.missions.primary[1].mission == PrimaryMission::locate_and_deny

# "Only one operation marker is on the battlefield, if one or more of your
# units are within the same terrain area as that marker, and no enemy units".
fun holds_last_marker(Board board, Bool player) -> Bool:
    let owner = sensor_markers_owner(board)
    if area_marker_count(board, owner) != 1:
        return false
    for area in range(MAX_TERRAIN_AREAS):
        if board.missions.primary[int(owner)].area_markers[area]:
            return is_player_in_area(board, area, player) and !is_player_in_area(board, area, !player)
    return false

# Surveil the Foe: each time a unit of its player ends a move within range of
# an objective, the markers of the opponent there are removed.
fun mission_move_ended(Board board, UnitID unit):
    let player = board[unit].owned_by_player1
    if !has_primary(board, player, PrimaryMission::surveil_the_foe) or !is_on_battlefield(board, unit.get()):
        return
    for i in range(board.objective_count()):
        if board.missions.primary[int(!player)].objective_markers[i].value > 0 and is_unit_in_range(board, board[unit], i):
            board.missions.primary[int(!player)].objective_markers[i] = 0

# "Unless each of those units is within range of one or more objectives that
# have one or more operation markers". A unit that was destroyed is not.
fun has_unmarked_surveilled_unit(Board board, Bool player) -> Bool:
    if board.missions.hands[int(!player)].losses.surveilled_units.value > 0:
        return true
    for i in range(board.units.size()):
        if board[i].owned_by_player1 != player and has_live_model(board[i]) and board[i].history.surveilled:
            let marked = false
            for objective in range(board.objective_count()):
                if board.missions.primary[0].objective_markers[objective].value + board.missions.primary[1].objective_markers[objective].value > 0 and is_on_battlefield(board, i) and is_unit_in_range(board, board[i], objective):
                    marked = true
            if !marked:
                return true
    return false

# Punishment: destroyed, embarked or removed by a rule.
fun condemned_unit_left(Board board, Bool player) -> Bool:
    if board.missions.hands[int(!player)].losses.condemned_units.value > 0:
        return true
    let bank : SourceBank
    for index in range(3):
        bank.value = index
        for slot in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, slot)
            if unit.owned_by_player1 != player and unit.history.condemned and unit.history.left_battlefield and has_live_model(unit):
                return true
    return false

# Death Trap: the area counts also if it was trapped after the unit died.
fun lost_in_trapped_area(Board board, Bool player) -> Bool:
    for area in range(board.terrain_areas.size()):
        if board.missions.primary[int(player)].area_markers[area] and board.missions.hands[int(!player)].losses.areas[area]:
            return true
    return false

fun trap_points(Board board) -> Int:
    let out = 0
    for area in range(board.terrain_areas.size()):
        if board.missions.trapped_now[area]:
            out = out + 2 + when(is_objective_area(board, area), 3)
    return out

fun decoy_points(Board board, Bool player) -> Int:
    let out = 0
    for i in range(board.objective_count()):
        if board.missions.primary[int(player)].objective_markers[i].value > 0:
            out = out + 2 + when(is_objective_in_territory(board, i, !player), 2)
    return out

fun vital_link_points(Board board, Bool player) -> Int:
    if !controls_central(board, player):
        return 0
    let out = 2
    for i in range(board.objective_count()):
        if is_central(board, i) and is_controlled_by(board, i, player):
            out = out + board.missions.primary[int(player)].objective_markers[i].value
    return out

# ---- the points of the cards

# "End of your Command phase (or the end of your turn in the fifth battle
# round)", from the second battle round on.
fun held_points(Board board, PrimaryMission mission, Bool player) -> Int:
    let away = controlled_away(board, player)
    if mission == PrimaryMission::battlefield_dominance:
        return 3 * controlled_objectives(board, player) + when(controls_home_of(board, player, player), 2 * away)
    if mission == PrimaryMission::immovable_object:
        return 5 * away
    if mission == PrimaryMission::determined_acquisition:
        let out = 3 * away
        for i in range(board.objective_count()):
            if is_controlled_by(board, i, player) and !is_home_of(board, i, player) and is_objective_in_territory(board, i, !player):
                out = out + 3
        return out
    if mission == PrimaryMission::purge_and_secure or mission == PrimaryMission::unstoppable_force or mission == PrimaryMission::search_and_scour:
        return 4 * away
    if mission == PrimaryMission::inescapable_dominion:
        return when(controlled_objectives(board, player) >= 2, 5) + when(controls_more(board, player), 4)
    if mission == PrimaryMission::outmanoeuvre:
        # its fourth and fifth rounds score at the end of the turn
        return when(board.current_round.value <= 2, 5 * away)
    if mission == PrimaryMission::delaying_action:
        # "excluding home objectives", both of them
        return when(away - int(controls_home_of(board, player, !player)) > 0, 4)
    if mission == PrimaryMission::reconnaissance_sweep:
        return when(away > 0, 3)
    let out = when(away > 0, 4)
    if mission == PrimaryMission::punishment:
        out = out + when(controls_more(board, player), 5)
    if mission == PrimaryMission::consecrate or mission == PrimaryMission::surveil_the_foe:
        out = out + when(controls_more(board, player), 4)
    if mission == PrimaryMission::destroyers_wrath:
        out = out + when(controls_more(board, player), 6)
    if mission == PrimaryMission::secure_asset:
        out = out + when(controlled_objectives(board, player) >= 3, 4)
    if mission == PrimaryMission::vital_link:
        out = out + when(controls_central(board, player), 4)
    return out

# "End of your turn". Only Punishment also scores at the end of the turn of
# the opponent.
fun turn_points(Board board, PrimaryMission mission, Bool player) -> Int:
    ref missions = board.missions
    if mission == PrimaryMission::punishment:
        return when(condemned_unit_left(board, player), 5)
    if board.current_player != player:
        return 0
    ref lost = missions.hands[int(!player)].losses
    let round = board.current_round.value
    let kills = lost.units.value
    let killed_more = round > 0 and kills > missions.primary[int(player)].lost_last_turn.value
    let gained = gained_an_objective(board, player)
    let central = controls_central(board, player)
    let markers = marked_objectives(board, player)
    let operations = missions.operations.value
    if mission == PrimaryMission::battlefield_dominance:
        return when(round <= 1 and controls_more(board, player), 2)
    if mission == PrimaryMission::immovable_object:
        return when(central, 3)
    if mission == PrimaryMission::determined_acquisition:
        return when(gained, 2)
    if mission == PrimaryMission::purge_and_secure:
        return when(lost.units_to_objective_holders.value > 0 or lost.units_from_objectives.value > 0, 3) + when(round > 0 and gained, 3)
    if mission == PrimaryMission::inescapable_dominion:
        return when(controlled_objectives(board, player) >= 3, 4)
    if mission == PrimaryMission::unstoppable_force:
        return when(kills > 0, 3) + when(round > 0 and gained, 3)
    if mission == PrimaryMission::meatgrinder:
        return when(kills > 0, 3) + when(killed_more, 5) + when(round > 0 and controls_home_of(board, player, !player), 5)
    if mission == PrimaryMission::consecrate:
        return when(markers > 0, 3) + when(markers >= 3, 3)
    if mission == PrimaryMission::destroyers_wrath:
        return when(kills > 0, 3) + when(killed_more, 4)
    if mission == PrimaryMission::death_trap:
        return trap_points(board) + when(lost_in_trapped_area(board, player), 3)
    if mission == PrimaryMission::delaying_action:
        return 2 * kills + when(round > 0 and central and controls_expansion(board, player), 3)
    if mission == PrimaryMission::outmanoeuvre:
        let out = when(controls_home_of(board, player, !player), 10)
        if round == 0:
            out = out + 4 * controlled_away(board, player)
        if round >= 3:
            out = out + 6 * controlled_away(board, player)
        return out
    if mission == PrimaryMission::smoke_and_mirrors:
        return decoy_points(board, player)
    if mission == PrimaryMission::locate_and_deny:
        return when(lost.units_from_objectives.value > 0, 4) + when(holds_last_marker(board, player), 4)
    if mission == PrimaryMission::reconnaissance_sweep:
        return 3 * max(0, quarters_with_presence(board, player, true) - 2) + kills
    if mission == PrimaryMission::triangulation:
        if round == 0:
            return 0
        return 3 * min(markers, 3) + when(markers >= 3, 1)
    if mission == PrimaryMission::surveil_the_foe:
        let none_left = objective_marker_count(board, !player) + area_marker_count(board, !player) == 0
        return when(has_unmarked_surveilled_unit(board, player), 4) + when(round > 0 and none_left, 5)
    if mission == PrimaryMission::gather_intel:
        return when(round == 0 and central, 6) + 7 * operations
    if mission == PrimaryMission::search_and_scour:
        return when(central, 3) + when(lost.units_from_areas.value > 0, 2)
    if mission == PrimaryMission::secure_asset:
        return when(operations > 0, 4) + when(lost.units_from_central_objectives.value > 0, 2)
    if mission == PrimaryMission::vital_link:
        return vital_link_points(board, player)
    if mission == PrimaryMission::extract_relic:
        return when(operations > 0, 4) + when(lost.units_from_objectives.value > 0, 3) + when(holds_last_marker(board, player), 4)
    if mission == PrimaryMission::vanguard_operation:
        return when(operations > 0, 4) + when(kills > 0, 2)
    return 3 * operations + 2 * missions.deep_operations.value

fun has_enemy_wholly_in_territory(Board board, Bool player) -> Bool:
    for i in range(board.units.size()):
        if is_on_battlefield(board, i) and board[i].owned_by_player1 != player and !is_within_territory(board, board[i], !player):
            return true
    return false

fun end_of_battle_points(Board board, PrimaryMission mission, Bool player) -> Int:
    let enemy_home = controls_home_of(board, player, !player)
    if mission == PrimaryMission::inescapable_dominion:
        return when(enemy_home, 5)
    if mission == PrimaryMission::unstoppable_force:
        return when(controls_central(board, player), 5)
    if mission == PrimaryMission::punishment:
        return when(enemy_home, 8)
    if mission == PrimaryMission::vital_link or mission == PrimaryMission::vanguard_operation:
        return when(enemy_home, 10)
    if mission == PrimaryMission::smoke_and_mirrors:
        return when(marked_objectives(board, player) >= 4, 10)
    if mission == PrimaryMission::locate_and_deny or mission == PrimaryMission::extract_relic:
        return when(holds_last_marker(board, player), 5)
    if mission == PrimaryMission::triangulation:
        return when(controlled_objectives(board, player) >= 4, 10)
    if mission == PrimaryMission::search_and_scour:
        return when(!has_enemy_wholly_in_territory(board, player), 5)
    let marks_enemy_home = false
    for i in range(board.objective_count()):
        if is_home_of(board, i, !player) and board.missions.primary[int(player)].objective_markers[i].value > 0:
            marks_enemy_home = true
    if mission == PrimaryMission::consecrate:
        return when(marks_enemy_home, 5)
    if mission == PrimaryMission::gather_intel:
        return when(objective_marker_count(board, player) >= 3, 5) + when(marks_enemy_home, 5)
    return 0

# At most 45 in the battle and 15 in a battle round. What the end of the
# battle gives is not in a round.
fun gain_primary_points(Board board, Bool player, Int points, Bool in_round):
    ref hand = board.missions.primary[int(player)]
    let gained = min(points, PRIMARY_LIMIT - hand.points.value)
    if in_round:
        gained = min(gained, PRIMARY_ROUND_LIMIT - hand.round_points.value)
        hand.round_points = hand.round_points.value + gained
    hand.points = hand.points.value + gained
    board.score[int(player)] = board.score[int(player)] + gained

fun score_primary_command_phase(Board board):
    let round = board.current_round.value
    if board.missions.enabled and round > 0 and round < FIFTH_ROUND:
        gain_primary_points(board, board.current_player, held_points(board, board.missions.primary[int(board.current_player)].mission, board.current_player), true)

fun score_primary_turn(Board board, Bool player):
    let mission = board.missions.primary[int(player)].mission
    let points = turn_points(board, mission, player)
    if board.current_round.value == FIFTH_ROUND and board.current_player == player:
        points = points + held_points(board, mission, player)
    gain_primary_points(board, player, points, true)

fun score_primary_battle(Board board):
    if board.missions.enabled:
        for player in range(2):
            gain_primary_points(board, bool(player), end_of_battle_points(board, board.missions.primary[player].mission, bool(player)), false)

# ---- the actions of the missions

# The missions with an action at an objective.
fun acts_at_objectives(PrimaryMission mission) -> Bool:
    if mission == PrimaryMission::smoke_and_mirrors or mission == PrimaryMission::triangulation or mission == PrimaryMission::gather_intel:
        return true
    return acts_at_the_centre(mission) or mission == PrimaryMission::secure_asset or mission == PrimaryMission::sabotage

fun acts_in_areas(PrimaryMission mission) -> Bool:
    return mission == PrimaryMission::death_trap or mission == PrimaryMission::vanguard_operation

fun acts_at_the_centre(PrimaryMission mission) -> Bool:
    return mission == PrimaryMission::locate_and_deny or mission == PrimaryMission::vital_link or mission == PrimaryMission::extract_relic

# "Use limit: once per turn"
fun is_done_once(PrimaryMission mission) -> Bool:
    return acts_at_the_centre(mission) or mission == PrimaryMission::triangulation or mission == PrimaryMission::secure_asset or mission == PrimaryMission::vanguard_operation

fun can_operate_at(Board board, UnitID unit, Int objective) -> Bool:
    let player = board.current_player
    ref missions = board.missions
    let mission = missions.primary[int(player)].mission
    if objective >= board.objective_count() or missions.operating[objective].value != 0 or !is_unit_in_range(board, board[unit], objective):
        return false
    if acts_at_the_centre(mission):
        return is_central(board, objective)
    if is_home_of(board, objective, player):
        return false
    if mission == PrimaryMission::smoke_and_mirrors or mission == PrimaryMission::gather_intel:
        return missions.primary[int(player)].objective_markers[objective].value == 0
    return true

fun can_operate_in(Board board, UnitID unit, Int area) -> Bool:
    let player = board.current_player
    if !is_first_part(board, area) or !is_unit_in_area(board, board[unit], area):
        return false
    if has_primary(board, player, PrimaryMission::vanguard_operation):
        return is_area_in_territory(board, area, !player)
    if board.missions.primary[int(player)].area_markers[area]:
        return false
    # an objective but for the home one, or an area out of the zone
    for i in range(board.objective_count()):
        if is_area_objective(board, area, i):
            return !is_home_of(board, i, player)
    return !is_area_in_zone(board, area, player)

fun can_be_surveilled(Board board, UnitID observer, UnitID target) -> Bool:
    if target.get() >= board.units.size() or !is_on_battlefield(board, target.get()):
        return false
    ref enemy = board[target]
    if enemy.owned_by_player1 == board.current_player or enemy.history.surveilled:
        return false
    return live_unit_distance(board[observer], enemy) <= 18.0 and unit_visible_to_unit(board, board[observer], enemy)

fun objective_choices(Board board, UnitID unit) -> Int:
    let out = 0
    for i in range(board.objective_count()):
        out = out + int(can_operate_at(board, unit, i))
    return out

fun area_choices(Board board, UnitID unit) -> Int:
    let out = 0
    for i in range(board.terrain_areas.size()):
        out = out + int(can_operate_in(board, unit, i))
    return out

fun has_target_to_surveil(Board board, UnitID observer) -> Bool:
    let target : UnitID
    for i in range(board.units.size()):
        target = i
        if can_be_surveilled(board, observer, target):
            return true
    return false

fun was_done_this_turn(Board board) -> Bool:
    for i in range(MAX_OBJECTIVES):
        if board.missions.operating[i].value != 0:
            return true
    return board.missions.vanguard.value != 0

# Whether a unit can start the action of the primary mission of its player,
# in the Shooting phase.
fun can_operate(Board board, UnitID unit) -> Bool:
    let player = board.current_player
    if !board.missions.enabled:
        return false
    let mission = board.missions.primary[int(player)].mission
    if !acts_at_objectives(mission) and !acts_in_areas(mission) and !(mission == PrimaryMission::surveil_the_foe):
        return false
    if !action_start_valid(board, unit, player) or (is_done_once(mission) and was_done_this_turn(board)):
        return false
    if board.current_round.value == 0 and (mission == PrimaryMission::triangulation or mission == PrimaryMission::gather_intel):
        return false
    if (mission == PrimaryMission::locate_and_deny or mission == PrimaryMission::extract_relic) and area_marker_count(board, sensor_markers_owner(board)) <= 1:
        return false
    if mission == PrimaryMission::surveil_the_foe:
        return has_target_to_surveil(board, unit)
    if acts_in_areas(mission):
        return area_choices(board, unit) > 0
    return objective_choices(board, unit) > 0

fun first_objective_choice(Board board, UnitID unit) -> ObjectiveIndex:
    let out : ObjectiveIndex
    for i in range(board.objective_count()):
        if can_operate_at(board, unit, i):
            out = i
            return out
    return out

fun first_area_choice(Board board, UnitID unit) -> TerrainAreaIndex:
    let out : TerrainAreaIndex
    for i in range(board.terrain_areas.size()):
        if can_operate_in(board, unit, i):
            out = i
            return out
    return out

# Starts the action. Booby Trap and Surveil the Foe complete immediately, and
# the others at the end of the turn. The player is asked for the place only
# when the unit is at several.
act start_operation(ctx Board board, frm UnitID operator) -> StartOperation:
    let started = begin_unit_action(board, operator, board.current_player)
    assert(started, "the unit cannot start the action of the mission")
    if has_primary(board, board.current_player, PrimaryMission::surveil_the_foe):
        act surveil_unit(UnitID surveilled) {can_be_surveilled(board, operator, surveilled)}
        board[surveilled].history.surveilled = true
        complete_unit_action(board, operator)
    else if acts_in_areas(board.missions.primary[int(board.current_player)].mission):
        frm operation_area = first_area_choice(board, operator)
        if area_choices(board, operator) > 1:
            act choose_area(TerrainAreaIndex area) {can_operate_in(board, operator, area.value)}
            operation_area = area
        if has_primary(board, board.current_player, PrimaryMission::vanguard_operation):
            board.missions.vanguard = board[operator].identity
            board.missions.vanguard_area = operation_area
        else:
            board.missions.primary[int(board.current_player)].area_markers[operation_area.value] = true
            board.missions.trapped_now[operation_area.value] = true
            complete_unit_action(board, operator)
    else:
        frm operation_site = first_objective_choice(board, operator)
        if objective_choices(board, operator) > 1:
            act choose_site(ObjectiveIndex site) {can_operate_at(board, operator, site.value)}
            operation_site = site
        board.missions.operating[operation_site.value] = board[operator].identity

# The action at an objective completes if its unit controls that one.
fun complete_operation(Board board, Int objective):
    let player = board.current_player
    ref missions = board.missions
    let unit = board.find_unit(missions.operating[objective])
    if missions.operating[objective].value == 0 or unit < 0:
        return
    let id : UnitID
    id = unit
    if !complete_unit_action(board, id) or !board.unit_controls_objective(board[unit], objective):
        return
    missions.operations = missions.operations.value + 1
    let mission = missions.primary[int(player)].mission
    if mission == PrimaryMission::sabotage:
        for i in range(board.objective_count()):
            if is_objective_in_territory(board, i, !player) and is_unit_in_range(board, board[unit], i):
                missions.deep_operations = missions.deep_operations.value + 1
                return
    if mission == PrimaryMission::vital_link:
        missions.primary[int(player)].objective_markers[objective] = missions.primary[int(player)].objective_markers[objective].value + 1
    if mission == PrimaryMission::smoke_and_mirrors or mission == PrimaryMission::triangulation or mission == PrimaryMission::gather_intel:
        missions.primary[int(player)].objective_markers[objective] = 1

fun complete_operations(Board board):
    for i in range(board.objective_count()):
        complete_operation(board, i)
    if board.missions.vanguard.value != 0:
        let unit = board.find_unit(board.missions.vanguard)
        if unit >= 0:
            let id : UnitID
            id = unit
            if complete_unit_action(board, id) and !is_player_in_area(board, board.missions.vanguard_area.value, !board.current_player):
                board.missions.operations = 1

# ---- choices of single missions

# "Select five terrain areas not within your deployment zone", or all of them
# when there are not as many.
fun can_be_located(Board board, Bool player, Int area) -> Bool:
    return is_first_part(board, area) and !is_area_in_zone(board, area, player) and !board.missions.primary[int(player)].area_markers[area]

fun locatable_areas(Board board, Bool player) -> Int:
    let out = 0
    for i in range(board.terrain_areas.size()):
        out = out + int(can_be_located(board, player, i))
    return out

# The start of the battle, for Locate and Deny.
act primary_battle_start(ctx Board board) -> PrimaryBattleStart:
    if !board.missions.enabled:
        return
    frm previous_owner = board.current_decision_maker
    frm placing : BInt<0, 3>
    while placing.value < 2:
        if has_primary(board, bool(placing.value), PrimaryMission::locate_and_deny):
            board.current_decision_maker = bool(placing.value)
            while area_marker_count(board, bool(placing.value)) < LOCATE_MARKERS and locatable_areas(board, bool(placing.value)) > LOCATE_MARKERS - area_marker_count(board, bool(placing.value)):
                act choose_area(TerrainAreaIndex area) {can_be_located(board, bool(placing.value), area.value)}
                board.missions.primary[placing.value].area_markers[area.value] = true
            for i in range(board.terrain_areas.size()):
                if area_marker_count(board, bool(placing.value)) < LOCATE_MARKERS and can_be_located(board, bool(placing.value), i):
                    board.missions.primary[placing.value].area_markers[i] = true
        placing = placing + 1
    board.current_decision_maker = previous_owner

# Punishment: enemy units within range of objectives, or that destroyed a unit
# in the turn before this one; any one when there is no such unit.
fun deserves_punishment(Board board, UnitID unit) -> Bool:
    if unit.get() >= board.units.size() or !is_on_battlefield(board, unit.get()) or board[unit].owned_by_player1 == board.current_player or board[unit].history.condemned:
        return false
    # stamps are one more than their turn
    if board[unit].history.last_kill_turn.value != 0 and board[unit].history.last_kill_turn == board.turn_serial.value:
        return true
    for i in range(board.objective_count()):
        if is_unit_in_range(board, board[unit], i):
            return true
    return false

fun some_deserve_punishment(Board board) -> Bool:
    let unit : UnitID
    for i in range(board.units.size()):
        unit = i
        if deserves_punishment(board, unit):
            return true
    return false

fun condemned_count(Board board) -> Int:
    let out = 0
    for i in range(board.units.size()):
        out = out + int(is_on_battlefield(board, i) and board[i].owned_by_player1 != board.current_player and board[i].history.condemned)
    return out

fun can_condemn(Board board, UnitID unit) -> Bool:
    if condemned_count(board) == 0 and !some_deserve_punishment(board):
        return unit.get() < board.units.size() and is_on_battlefield(board, unit.get()) and board[unit].owned_by_player1 != board.current_player
    return deserves_punishment(board, unit)

fun can_condemn_any(Board board) -> Bool:
    return some_deserve_punishment(board) or (condemned_count(board) == 0 and has_unit_on_battlefield(board, !board.current_player))

fun pardon_units(Board board, Bool owner):
    let bank : SourceBank
    for index in range(3):
        bank.value = index
        for slot in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, slot)
            if unit.owned_by_player1 == owner:
                unit.history.condemned = false

# The start of a turn: from one to three units are condemned until the next.
act primary_turn_start(ctx Board board) -> PrimaryTurnStart:
    if !has_primary(board, board.current_player, PrimaryMission::punishment):
        return
    pardon_units(board, !board.current_player)
    while condemned_count(board) < 3 and can_condemn_any(board):
        actions:
            act condemn_unit(UnitID condemned) {can_condemn(board, condemned)}
                board[condemned].history.condemned = true
                if !some_deserve_punishment(board):
                    break
            act finish_condemning() {condemned_count(board) > 0}
                break

fun can_consecrate_at(Board board, UnitID unit, Int objective) -> Bool:
    let player = board.current_player
    return objective < board.objective_count() and !is_home_of(board, objective, player) and board.missions.primary[int(player)].objective_markers[objective].value == 0 and is_unit_in_range(board, board[unit], objective)

fun consecration_sites(Board board, UnitID unit) -> Int:
    let out = 0
    for i in range(board.objective_count()):
        out = out + int(can_consecrate_at(board, unit, i))
    return out

fun can_consecrate(Board board, UnitID unit) -> Bool:
    return unit.get() < board.units.size() and is_on_battlefield(board, unit.get()) and board[unit].owned_by_player1 == board.current_player and board[unit].history.consecrates and consecration_sites(board, unit) > 0

fun can_consecrate_any(Board board) -> Bool:
    let unit : UnitID
    for i in range(board.units.size()):
        unit = i
        if can_consecrate(board, unit):
            return true
    return false

fun first_consecration_site(Board board, UnitID unit) -> ObjectiveIndex:
    let out : ObjectiveIndex
    for i in range(board.objective_count()):
        if can_consecrate_at(board, unit, i):
            out = i
            return out
    return out

# The end of a turn, before the secondary missions: actions complete, a sensor
# sweep removes a marker, units consecrate objectives, and then the mission
# scores.
act primary_turn_end(ctx Board board) -> PrimaryTurnEnd:
    if !board.missions.enabled:
        return
    complete_operations(board)
    board.current_decision_maker = board.current_player
    if board.missions.operations.value > 0 and (has_primary(board, board.current_player, PrimaryMission::locate_and_deny) or has_primary(board, board.current_player, PrimaryMission::extract_relic)):
        act choose_area(TerrainAreaIndex area) {board.missions.primary[int(sensor_markers_owner(board))].area_markers[area.value]}
        board.missions.primary[int(sensor_markers_owner(board))].area_markers[area.value] = false
    if has_primary(board, board.current_player, PrimaryMission::consecrate):
        while can_consecrate_any(board):
            actions:
                act consecrate_with(frm UnitID consecrator) {can_consecrate(board, consecrator)}
                    frm consecrated_site = first_consecration_site(board, consecrator)
                    if consecration_sites(board, consecrator) > 1:
                        act choose_site(ObjectiveIndex site) {can_consecrate_at(board, consecrator, site.value)}
                        consecrated_site = site
                    board.missions.primary[int(board.current_player)].objective_markers[consecrated_site.value] = 1
                    board[consecrator].history.consecrates = false
                act finish_consecrating()
                    break
    score_primary_turn(board, board.current_player)
    score_primary_turn(board, !board.current_player)
