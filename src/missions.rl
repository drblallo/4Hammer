# The secondary missions of the Warhammer Event Companion: how their cards are
# drawn, scored and discarded, and the actions that two of them allow.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/
import movement_rules
import core_stratagem_rules
import mission_state
import transport_rules

const FIFTH_ROUND = 4

# ---- where units are

# The units that the cards about positions count: "excluding AIRCRAFT and
# battle-shocked units".
fun counts_for_missions(Board board, Int unit) -> Bool:
    return is_on_battlefield(board, unit) and !board[unit].has_keyword(Keyword::aircraft) and !board[unit].battle_socked

fun is_on_battlefield(Board board, Int unit) -> Bool:
    return !board[unit].off_battlefield and has_live_model(board[unit])

fun is_wholly_in_no_mans_land(Board board, Unit unit) -> Bool:
    for i in range(unit.models.size()):
        if unit[i].is_alive() and (board.distance_to_zone(unit[i], false) <= 0.0 or board.distance_to_zone(unit[i], true) <= 0.0):
            return false
    return true

fun is_within_zone(Board board, Unit unit, Bool player) -> Bool:
    for i in range(unit.models.size()):
        if unit[i].is_alive() and board.distance_to_zone(unit[i], player) <= 0.0:
            return true
    return false

fun is_within_territory(Board board, Unit unit, Bool player) -> Bool:
    for i in range(unit.models.size()):
        if unit[i].is_alive() and board.is_in_territory(unit[i], player):
            return true
    return false

# The distance of the closest base from the centre of the battlefield.
fun distance_to_centre(Unit unit) -> Float:
    let out = inches(100.0)
    for i in range(unit.models.size()):
        if unit[i].is_alive():
            let dx = unit[i].middle_x() - inches(float(BOARD_WIDTH) / 2.0)
            let dy = unit[i].middle_y() - inches(float(BOARD_HEIGHT) / 2.0)
            out = smaller(out, sqrt(dx * dx + dy * dy) - unit[i].base_radius_micrometres())
    return out

# The number from 0 to 3 of the table quarter that has the whole unit, or -1.
fun table_quarter(Unit unit) -> Int:
    let out = -1
    for i in range(unit.models.size()):
        if unit[i].is_alive():
            let radius = unit[i].base_radius_micrometres()
            let dx = unit[i].middle_x() - inches(float(BOARD_WIDTH) / 2.0)
            let dy = unit[i].middle_y() - inches(float(BOARD_HEIGHT) / 2.0)
            if dx * dx < radius * radius or dy * dy < radius * radius:
                return -1
            let quarter = int(dx > 0.0) + 2 * int(dy > 0.0)
            if out != -1 and out != quarter:
                return -1
            out = quarter
    return out

# Whether a unit is within 6" of an edge: left, right, top and bottom.
fun is_near_edge(Unit unit, Int edge) -> Bool:
    for i in range(unit.models.size()):
        if unit[i].is_alive():
            let away = unit[i].middle_x()
            if edge == 1:
                away = inches(float(BOARD_WIDTH)) - away
            else if edge == 2:
                away = unit[i].middle_y()
            else if edge == 3:
                away = inches(float(BOARD_HEIGHT)) - unit[i].middle_y()
            if away - unit[i].base_radius_micrometres() <= inches(6.0):
                return true
    return false

# ---- objectives

fun is_home_of(Board board, Int objective, Bool player) -> Bool:
    ref home = board.objectives[objective].home
    if player:
        return home.value == ObjectiveHome::army_1.value
    return home.value == ObjectiveHome::army_0.value

fun is_home(Board board, Int objective) -> Bool:
    return is_home_of(board, objective, false) or is_home_of(board, objective, true)

# The marker of the objective is in neither deployment zone.
fun is_in_no_mans_land(Board board, Int objective) -> Bool:
    let at = board.objective_position(objective)
    let x = inches(float(at.x.value))
    let y = inches(float(at.y.value))
    return depth_in_zone(board.deployment_map, false, x, y) < 0.0 and depth_in_zone(board.deployment_map, true, x, y) < 0.0

fun is_controlled_by(Board board, Int objective, Bool player) -> Bool:
    return board.get_objective_controller(objective) == int(player)

fun is_unit_in_range(Board board, Unit unit, Int objective) -> Bool:
    for i in range(unit.models.size()):
        if unit[i].is_alive() and board.model_in_objective_range(unit[i], board.objective_range_definition(objective)):
            return true
    return false

# An objective that is no home and no expansion.
fun is_central(Board board, Int objective) -> Bool:
    return !is_home(board, objective) and !board.objectives[objective].expansion

# The parts of a joined area count as the whole of it.
fun is_unit_in_area(Board board, Unit unit, Int area) -> Bool:
    for i in range(unit.models.size()):
        if unit[i].is_alive() and board.model_in_terrain_area(unit[i], area):
            return true
    return false

fun is_tempting_target(Board board, Int objective) -> Bool:
    return objective < board.objective_count() and !is_home(board, objective) and is_in_no_mans_land(board, objective)

fun has_tempting_target(Board board) -> Bool:
    for i in range(board.objective_count()):
        if is_tempting_target(board, i):
            return true
    return false

# ---- what was destroyed

# Overwhelming Force counts the units that started the turn within range of an
# objective.
fun start_mission_turn(Board board):
    ref missions = board.missions
    if !missions.enabled:
        return
    missions.plundered = false
    for i in range(MAX_OBJECTIVES):
        missions.cleansing[i] = 0
        missions.cleansed[i] = false
        missions.operating[i] = 0
    missions.vanguard = 0
    missions.operations = 0
    missions.deep_operations = 0
    for area in range(MAX_TERRAIN_AREAS):
        missions.trapped_now[area] = false
    for player in range(2):
        missions.primary[player].lost_last_turn = missions.hands[player].losses.units
        let none : TurnLosses
        missions.hands[player].losses = none
        for i in range(MAX_OBJECTIVES):
            missions.primary[player].held_at_start[i] = i < board.objective_count() and is_controlled_by(board, i, bool(player))
    let bank : SourceBank
    for index in range(3):
        bank.value = index
        for slot in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, slot)
            unit.history.started_turn_on_objective = false
            unit.history.started_turn_on_central_objective = false
            unit.history.left_battlefield = false
            unit.history.surveilled = false
            for area in range(MAX_TERRAIN_AREAS):
                unit.history.started_turn_in_areas[area] = false
            if index == SourceBank::battlefield.value and is_on_battlefield(board, slot):
                for objective in range(board.objective_count()):
                    if is_unit_in_range(board, unit, objective):
                        unit.history.started_turn_on_objective = true
                        if is_central(board, objective):
                            unit.history.started_turn_on_central_objective = true
                for area in range(board.terrain_areas.size()):
                    unit.history.started_turn_in_areas[area] = is_unit_in_area(board, unit, area)

# Core 05.04.04: the unit is destroyed with the last of its models. This is
# called after the model died, however it did.
fun record_mission_loss(Board board, Unit unit, Model model):
    if !board.missions.enabled:
        return
    ref hand = board.missions.hands[int(unit.owned_by_player1)]
    ref losses = hand.losses
    if model.is_character():
        hand.lost_a_character = true
        losses.characters = losses.characters + 1
        if model.max_wounds() >= 4:
            losses.tough_characters = losses.tough_characters + 1
    if model.max_wounds() >= 10:
        losses.big_models = losses.big_models + 1
    if !has_live_model(unit):
        losses.units = losses.units + 1
        if unit.history.started_turn_on_objective:
            losses.units_from_objectives = losses.units_from_objectives + 1
        if unit.starting_strenght.value >= 13:
            losses.large_units = losses.large_units + 1
        if unit.history.started_turn_on_central_objective:
            losses.units_from_central_objectives = losses.units_from_central_objectives + 1
        if unit.history.condemned:
            losses.condemned_units = losses.condemned_units + 1
        if unit.history.surveilled:
            losses.surveilled_units = losses.surveilled_units + 1
        let in_area = false
        for area in range(MAX_TERRAIN_AREAS):
            if unit.history.started_turn_in_areas[area]:
                in_area = true
                losses.areas[area] = true
        if in_area:
            losses.units_from_areas = losses.units_from_areas + 1

# What the destruction of a unit means for the missions about the unit that
# destroyed it: Purge and Secure, Punishment and Consecrate.
fun record_mission_kill(Board board, Unit victim, UnitID source):
    if !board.missions.enabled or has_live_model(victim) or source.get() >= board.units.size():
        return
    ref unit = board[source]
    if unit.owned_by_player1 == victim.owned_by_player1:
        return
    unit.history.last_kill_turn = board.turn_serial.value + 1
    unit.history.consecrates = true
    for i in range(board.objective_count()):
        if is_unit_in_range(board, unit, i):
            ref losses = board.missions.hands[int(victim.owned_by_player1)].losses
            losses.units_to_objective_holders = losses.units_to_objective_holders + 1
            return

fun has_living_character(Board board, Bool player) -> Bool:
    let bank : SourceBank
    for index in range(3):
        bank.value = index
        for slot in range(source_bank_size(board, bank)):
            ref unit = source_bank_unit(board, bank, slot)
            if unit.owned_by_player1 == player:
                for i in range(unit.models.size()):
                    if unit[i].is_alive() and unit[i].is_character():
                        return true
    return false

fun has_large_unit(Board board, Bool player) -> Bool:
    for i in range(board.units.size()):
        if is_on_battlefield(board, i) and board[i].owned_by_player1 == player and board[i].starting_strenght.value >= 13:
            return true
    return false

fun has_big_model(Board board, Bool player) -> Bool:
    for i in range(board.units.size()):
        if is_on_battlefield(board, i) and board[i].owned_by_player1 == player:
            for j in range(board[i].models.size()):
                if board[i][j].is_alive() and board[i][j].max_wounds() >= 10:
                    return true
    return false

# ---- the points of the cards

fun when(Bool condition, Int points) -> Int:
    if condition:
        return points
    return 0

fun display_of_might_points(Board board, Bool player) -> Int:
    let mine = 0
    let theirs = 0
    for i in range(board.units.size()):
        if counts_for_missions(board, i) and is_wholly_in_no_mans_land(board, board[i]):
            if board[i].owned_by_player1 == player:
                mine = mine + 1
            else:
                theirs = theirs + 1
    if mine <= theirs:
        return 0
    if board.current_player == player:
        return 2
    return 5

fun outflank_points(Board board, Bool player) -> Int:
    let out = 0
    for i in range(board.units.size()):
        if counts_for_missions(board, i) and board[i].owned_by_player1 == player and !is_within_territory(board, board[i], player):
            for edge in range(4):
                if is_near_edge(board[i], edge):
                    out = max(out, 3)
                    # the opposite edge
                    let other = edge + 1 - 2 * (edge % 2)
                    for j in range(board.units.size()):
                        if j != i and counts_for_missions(board, j) and board[j].owned_by_player1 == player and is_near_edge(board[j], other):
                            return 5
    return out

fun beacon_points(Board board, Bool player) -> Int:
    let unit = board.find_unit(board.missions.hands[int(player)].beacon)
    if unit < 0 or !is_on_battlefield(board, unit) or is_within_zone(board, board[unit], player):
        return 0
    return 3 + when(!is_within_territory(board, board[unit], player), 2)

fun defend_stronghold_points(Board board, Bool player) -> Int:
    if board.current_round.value == 0:
        return 0
    let holds = false
    for i in range(board.objective_count()):
        holds = holds or (is_home_of(board, i, player) and is_controlled_by(board, i, player))
    if !holds:
        return 0
    for i in range(board.units.size()):
        if is_on_battlefield(board, i) and board[i].owned_by_player1 != player and is_within_zone(board, board[i], player):
            return 3
    return 5

# Battle-shocked units and AIRCRAFT count only for the primary mission.
fun quarters_with_presence(Board board, Bool player, Bool every_unit) -> Int:
    let present : Bool[4]
    let count = 0
    for i in range(board.units.size()):
        if (counts_for_missions(board, i) or (every_unit and is_on_battlefield(board, i))) and board[i].owned_by_player1 == player and distance_to_centre(board[i]) > inches(6.0):
            let quarter = table_quarter(board[i])
            if quarter >= 0:
                present[quarter] = true
    for i in range(4):
        count = count + int(present[i])
    return count

fun engage_points(Board board, Bool player, Bool tactical) -> Int:
    let count = quarters_with_presence(board, player, false)
    if count < 3:
        return 0
    return 2 * (count - 2) + int(tactical)

fun secure_no_mans_land_points(Board board, Bool player) -> Int:
    let count = 0
    for i in range(board.objective_count()):
        if !is_home_of(board, i, player) and is_in_no_mans_land(board, i) and is_controlled_by(board, i, player):
            count = count + 1
    return when(count >= 2, 5)

fun forward_position_points(Board board, Bool player) -> Int:
    let expansions = 0
    let held = 0
    for i in range(board.objective_count()):
        if is_home_of(board, i, !player) and is_controlled_by(board, i, player):
            return 5
        if board.objectives[i].expansion:
            expansions = expansions + 1
            held = held + int(is_controlled_by(board, i, player))
    return when(expansions > 0 and held == expansions, 5)

fun centre_ground_points(Board board, Bool player) -> Int:
    let mine = false
    let enemy = inches(100.0)
    for i in range(board.units.size()):
        if is_on_battlefield(board, i):
            let distance = distance_to_centre(board[i])
            if board[i].owned_by_player1 != player:
                enemy = smaller(enemy, distance)
            else if counts_for_missions(board, i) and distance <= inches(3.0):
                mine = true
    if !mine or enemy <= inches(3.0):
        return 0
    return 3 + when(enemy > inches(6.0), 2)

fun assassination_points(Board board, Bool player, Bool tactical) -> Int:
    ref enemy = board.missions.hands[int(!player)]
    if tactical:
        return when(enemy.losses.characters.value > 0 or (enemy.lost_a_character and !has_living_character(board, !player)), 5)
    return 3 * enemy.losses.characters.value + enemy.losses.tough_characters.value

fun behind_enemy_lines_points(Board board, Bool player) -> Int:
    let count = 0
    for i in range(board.units.size()):
        if counts_for_missions(board, i) and board[i].owned_by_player1 == player and unit_in_home_zone(board, board[i], !player):
            count = count + 1
    return min(5, 3 * count)

fun burden_of_trust_points(Board board, Bool player) -> Int:
    let count = 0
    for i in range(board.objective_count()):
        let unit = board.find_unit(board.missions.hands[int(player)].guards[i])
        if unit >= 0 and is_on_battlefield(board, unit) and is_controlled_by(board, i, player) and is_unit_in_range(board, board[unit], i):
            count = count + 1
    return min(5, 2 * count)

fun cleanse_points(Board board) -> Int:
    let count = 0
    for i in range(board.objective_count()):
        count = count + int(board.missions.cleansed[i])
    if count >= 2:
        return 5
    return 2 * count

# Whether the turn that ends is one that a card scores. Some score at the end
# of the turn of the opponent, or at the end of the battle.
fun scores_this_turn(Board board, SecondaryMission card, Bool player) -> Bool:
    let own = board.current_player == player
    if card == SecondaryMission::beacon or card == SecondaryMission::defend_stronghold or card == SecondaryMission::burden_of_trust:
        return !own or (board.current_round.value == FIFTH_ROUND and player != board.starting_player)
    if card == SecondaryMission::no_prisoners or card == SecondaryMission::overwhelming_force or card == SecondaryMission::display_of_might:
        return true
    if card == SecondaryMission::a_grievous_blow or card == SecondaryMission::assassination or card == SecondaryMission::bring_it_down:
        return true
    return own

# What the conditions on a card are worth now, before the limits.
fun card_points(Board board, SecondaryMission card, Bool player) -> Int:
    if !scores_this_turn(board, card, player):
        return 0
    ref hand = board.missions.hands[int(player)]
    ref losses = board.missions.hands[int(!player)].losses
    if card == SecondaryMission::no_prisoners:
        return min(5, 2 * losses.units.value)
    if card == SecondaryMission::overwhelming_force:
        return min(5, 3 * losses.units_from_objectives.value)
    if card == SecondaryMission::plunder:
        return when(board.missions.plundered, 5)
    if card == SecondaryMission::display_of_might:
        return display_of_might_points(board, player)
    if card == SecondaryMission::outflank:
        return outflank_points(board, player)
    if card == SecondaryMission::beacon:
        return beacon_points(board, player)
    if card == SecondaryMission::cleanse:
        return cleanse_points(board)
    if card == SecondaryMission::a_grievous_blow:
        return min(5, (4 + int(hand.tactical)) * losses.large_units.value)
    if card == SecondaryMission::defend_stronghold:
        return defend_stronghold_points(board, player)
    if card == SecondaryMission::engage_on_all_fronts:
        return engage_points(board, player, hand.tactical)
    if card == SecondaryMission::secure_no_mans_land:
        return secure_no_mans_land_points(board, player)
    if card == SecondaryMission::forward_position:
        return forward_position_points(board, player)
    if card == SecondaryMission::centre_ground:
        return centre_ground_points(board, player)
    if card == SecondaryMission::assassination:
        return assassination_points(board, player, hand.tactical)
    if card == SecondaryMission::a_tempting_target:
        return when(hand.tempting.value > 0 and is_controlled_by(board, hand.tempting.value - 1, player), 5)
    if card == SecondaryMission::behind_enemy_lines:
        return behind_enemy_lines_points(board, player)
    if card == SecondaryMission::bring_it_down:
        return min(5, (4 + int(hand.tactical)) * losses.big_models.value)
    return burden_of_trust_points(board, player)

# The points that a player gains with a card: at most 45 in the battle and 15
# in a battle round from secondary missions, and 20 from a fixed card.
fun secondary_points(Board board, SecondaryMission card, Bool player) -> Int:
    ref hand = board.missions.hands[int(player)]
    if !hand.active[card.value]:
        return 0
    let out = min(card_points(board, card, player), min(45 - hand.points.value, 15 - hand.round_points.value))
    if !hand.tactical:
        out = min(out, 20 - hand.fixed_points[card.value].value)
    return out

fun gain_secondary_points(Board board, SecondaryMission card, Bool player):
    let points = secondary_points(board, card, player)
    ref hand = board.missions.hands[int(player)]
    hand.points = hand.points.value + points
    hand.round_points = hand.round_points.value + points
    if hand.tactical:
        hand.active[card.value] = false
    else:
        hand.fixed_points[card.value] = hand.fixed_points[card.value].value + points
    board.score[int(player)] = board.score[int(player)] + points

fun can_score_any(Board board, Bool player) -> Bool:
    let card : SecondaryMission
    for i in range(MAX_SECONDARIES):
        card.value = i
        if secondary_points(board, card, player) > 0:
            return true
    return false

fun active_cards(MissionHand hand) -> Int:
    let out = 0
    for i in range(MAX_SECONDARIES):
        out = out + int(hand.active[i])
    return out

fun has_deck(MissionHand hand) -> Bool:
    for i in range(MAX_SECONDARIES):
        if !hand.drawn[i]:
            return true
    return false

# ---- the choices before the battle

# Each player fixes two cards for the battle, or draws them during it.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/#Select-Secondary-Missions
act select_secondaries(ctx Board board, frm Bool player) -> SelectSecondaries:
    board.current_decision_maker = player
    act choose_secondary_approach(Bool tactical)
    board.missions.hands[int(player)].tactical = tactical
    while !board.missions.hands[int(player)].tactical and active_cards(board.missions.hands[int(player)]) < 2:
        act choose_fixed_secondary(SecondaryMission card) {card.can_be_fixed(), !board.missions.hands[int(player)].active[card.value]}
        board.missions.hands[int(player)].active[card.value] = true

# ---- drawing cards

# Burden of Trust: a unit for each objective, when the card is drawn and at
# the start of the turns of its player.
fun can_guard(Board board, UnitID unit, Bool player) -> Bool:
    return unit.get() < board.units.size() and is_on_battlefield(board, unit.get()) and board[unit].owned_by_player1 == player

fun has_unit_on_battlefield(Board board, Bool player) -> Bool:
    let unit : UnitID
    for i in range(board.units.size()):
        unit = i
        if can_guard(board, unit, player):
            return true
    return false

act choose_guards(ctx Board board, frm Bool player) -> ChooseGuards:
    frm guarded : BInt<0, 7>
    for i in range(MAX_OBJECTIVES):
        board.missions.hands[int(player)].guards[i] = 0
    board.current_decision_maker = player
    while guarded.value < board.objective_count() and has_unit_on_battlefield(board, player):
        board.missions.guarded = guarded.value
        actions:
            act guard_objective(UnitID guard) {can_guard(board, guard, player)}
                board.missions.hands[int(player)].guards[guarded.value] = board[guard].identity
            act leave_unguarded()
        guarded = guarded + 1

# The unit that lights the beacon can be in a transport on the battlefield.
fun can_be_embarked_beacon(Board board, UnitID unit, Bool player) -> Bool:
    if unit.get() >= board.embarked_units.size():
        return false
    ref passenger = board.embarked_units[unit.get()]
    return passenger.owned_by_player1 == player and has_live_model(passenger) and is_carrier_on_battlefield(board, passenger)

fun is_carrier_on_battlefield(Board board, Unit passenger) -> Bool:
    let carrier = find_passenger_carrier(board, passenger.embarked_transport)
    return carrier.found and !carrier.reserve and is_on_battlefield(board, carrier.unit.get())

fun has_beacon_choice(Board board, Bool player) -> Bool:
    let unit : UnitID
    for i in range(board.embarked_units.size()):
        unit = i
        if can_be_embarked_beacon(board, unit, player):
            return true
    return has_unit_on_battlefield(board, player)

# What "When Drawn" says about drawing another card instead.
fun has_to_redraw(Board board, SecondaryMission card) -> Bool:
    return card == SecondaryMission::defend_stronghold and board.current_round.value == 0

fun can_redraw(Board board, SecondaryMission card, Bool player) -> Bool:
    ref hand = board.missions.hands[int(player)]
    if card == SecondaryMission::plunder:
        return hand.active[SecondaryMission::cleanse.value]
    if card == SecondaryMission::cleanse:
        return hand.active[SecondaryMission::plunder.value]
    if card == SecondaryMission::a_grievous_blow:
        return !has_large_unit(board, !player)
    if card == SecondaryMission::bring_it_down:
        return !has_big_model(board, !player)
    return (card == SecondaryMission::forward_position or card == SecondaryMission::behind_enemy_lines) and board.current_round.value == 0

# These are discarded, and the others go back to the deck.
fun is_discarded_by_redraw(SecondaryMission card) -> Bool:
    return card == SecondaryMission::a_grievous_blow or card == SecondaryMission::bring_it_down

# Draws the given number of cards, and does what each says when it is drawn. A
# card that is replaced goes back to the deck after the new one is drawn.
act draw_secondaries(ctx Board board, frm Bool player, frm BInt<0, 3> left) -> DrawSecondaries:
    frm previous_owner = board.current_decision_maker
    # the card that goes back to the deck, plus one
    frm returned : LinearlyDistributedInt<0, 19>
    while left.value > 0 and has_deck(board.missions.hands[int(player)]):
        board.missions.drawing = true
        act draw_secondary(frm SecondaryMission drawn_card) {!board.missions.hands[int(player)].drawn[drawn_card.value]}
        board.missions.drawing = false
        board.missions.hands[int(player)].drawn[drawn_card.value] = true
        if returned.value > 0:
            board.missions.hands[int(player)].drawn[returned.value - 1] = false
            returned = 0
        board.current_decision_maker = player
        frm redraws : Bool
        redraws = has_to_redraw(board, drawn_card)
        board.missions.hands[int(player)].active[drawn_card.value] = true
        if !redraws and has_deck(board.missions.hands[int(player)]) and can_redraw(board, drawn_card, player):
            board.missions.offered = drawn_card
            act replace_secondary(Bool replace)
            redraws = replace
        if redraws:
            board.missions.hands[int(player)].active[drawn_card.value] = false
            if !is_discarded_by_redraw(drawn_card):
                returned = drawn_card.value + 1
            continue
        left = left - 1
        if drawn_card == SecondaryMission::beacon:
            board.missions.hands[int(player)].beacon = 0
            if has_beacon_choice(board, player):
                actions:
                    act choose_beacon(UnitID beacon) {can_guard(board, beacon, player)}
                        board.missions.hands[int(player)].beacon = board[beacon].identity
                    act choose_embarked_beacon(UnitID embarked_beacon) {can_be_embarked_beacon(board, embarked_beacon, player)}
                        board.missions.hands[int(player)].beacon = board.embarked_units[embarked_beacon.get()].identity
        if drawn_card == SecondaryMission::a_tempting_target:
            board.missions.hands[int(player)].tempting = 0
            if has_tempting_target(board):
                board.current_decision_maker = !player
                act choose_tempting_target(ObjectiveIndex tempting) {is_tempting_target(board, tempting.value)}
                board.missions.hands[int(player)].tempting = tempting.value + 1
        if drawn_card == SecondaryMission::burden_of_trust:
            board.shared_actions.choose_guards = choose_guards(board, player)
            subaction*(board) board.shared_actions.choose_guards
    if returned.value > 0:
        board.missions.hands[int(player)].drawn[returned.value - 1] = false
    board.current_decision_maker = previous_owner

# ---- during the turn

# The start of a turn, for the cards that last from one to the next.
act mission_turn_start(ctx Board board) -> MissionTurnStart:
    start_mission_turn(board)
    if board.missions.enabled and board.missions.hands[int(board.current_player)].active[SecondaryMission::burden_of_trust.value]:
        board.shared_actions.choose_guards = choose_guards(board, board.current_player)
        subaction*(board) board.shared_actions.choose_guards
    board.current_decision_maker = board.current_player

# At the start of its Command phase a player with tactical missions draws two.
act mission_command_start(ctx Board board) -> MissionCommandStart:
    if !board.missions.enabled or !board.missions.hands[int(board.current_player)].tactical:
        return
    frm count : BInt<0, 3>
    count = 2
    board.shared_actions.draw_secondaries = draw_secondaries(board, board.current_player, count)
    subaction*(board) board.shared_actions.draw_secondaries

fun can_swap(Board board, Bool player) -> Bool:
    ref hand = board.missions.hands[int(player)]
    return board.missions.enabled and hand.tactical and !hand.has_swapped and board.command_points[int(player)].value > 0 and active_cards(hand) > 0 and has_deck(hand)

# Once in the battle, at the end of its Command phase, a player can pay 1CP to
# discard an active card and draw another one.
act mission_command_end(ctx Board board) -> MissionCommandEnd:
    if !can_swap(board, board.current_player):
        return
    board.current_decision_maker = board.current_player
    actions:
        act keep_secondaries()
        act swap_secondary(SecondaryMission card) {board.missions.hands[int(board.current_player)].active[card.value]}
            board.command_points[int(board.current_player)] = board.command_points[int(board.current_player)] - 1
            board.missions.hands[int(board.current_player)].has_swapped = true
            board.missions.hands[int(board.current_player)].active[card.value] = false
            frm count : BInt<0, 3>
            count = 1
            board.shared_actions.draw_secondaries = draw_secondaries(board, board.current_player, count)
            subaction*(board) board.shared_actions.draw_secondaries

# ---- the actions of Plunder and Cleanse

# A part of the area is on the side of the player. A border of the territories
# is a straight line, so that the corners tell.
fun is_area_in_territory(Board board, Int area, Bool player) -> Bool:
    for part in range(board.terrain_areas.size()):
        if is_same_area(board.terrain_areas, part, area):
            for i in range(4):
                if depth_in_territory(board.deployment_map, player, board.terrain_areas[part].corner_x(i), board.terrain_areas[part].corner_y(i)) > 0.0:
                    return true
    return false

fun can_plunder(Board board, UnitID unit) -> Bool:
    let player = board.current_player
    if !board.missions.enabled or !board.missions.hands[int(player)].active[SecondaryMission::plunder.value] or board.missions.plundered or !action_start_valid(board, unit, player):
        return false
    for area in range(board.terrain_areas.size()):
        if !is_area_in_territory(board, area, player):
            for i in range(board[unit].models.size()):
                if board[unit][i].is_alive() and board.model_in_terrain_area(board[unit][i], area):
                    return true
    return false

fun plunder_area(Board board, UnitID unit):
    let started = begin_unit_action(board, unit, board.current_player)
    assert(started, "the unit cannot plunder")
    board.missions.plundered = complete_unit_action(board, unit)

# The objective that a unit would cleanse: one in its range that no unit is
# cleansing yet, and not the home of its player. -1 when there is none.
fun objective_to_cleanse(Board board, UnitID unit) -> Int:
    for i in range(board.objective_count()):
        if board.missions.cleansing[i].value == 0 and !is_home_of(board, i, board.current_player) and is_unit_in_range(board, board[unit], i):
            return i
    return -1

fun can_cleanse(Board board, UnitID unit) -> Bool:
    let player = board.current_player
    return board.missions.enabled and board.missions.hands[int(player)].active[SecondaryMission::cleanse.value] and action_start_valid(board, unit, player) and objective_to_cleanse(board, unit) >= 0

fun start_cleansing(Board board, UnitID unit):
    let objective = objective_to_cleanse(board, unit)
    let started = begin_unit_action(board, unit, board.current_player)
    assert(started, "the unit cannot cleanse")
    board.missions.cleansing[objective] = board[unit].identity

# Cleanse completes at the end of the turn, if the unit controls the objective.
fun finish_cleansing(Board board):
    for i in range(board.objective_count()):
        if board.missions.cleansing[i].value != 0:
            let unit = board.find_unit(board.missions.cleansing[i])
            if unit >= 0:
                let id : UnitID
                id = unit
                let completed = complete_unit_action(board, id)
                board.missions.cleansed[i] = completed and board.unit_controls_objective(board[unit], i)

# ---- the end of the turn

# Each player, the active one first, can score the cards whose conditions are
# met. A tactical card is then discarded, so it can be kept for more points.
# Then the active player can discard cards, and gains 1CP for doing so.
act mission_turn_end(ctx Board board) -> MissionTurnEnd:
    if !board.missions.enabled:
        return
    finish_cleansing(board)
    frm player = board.current_player
    frm count : BInt<0, 3>
    while count.value < 2:
        board.current_decision_maker = player
        while can_score_any(board, player):
            if !board.missions.hands[int(player)].tactical:
                # nothing is given up for a fixed card
                let fixed : SecondaryMission
                for i in range(MAX_SECONDARIES):
                    fixed.value = i
                    if secondary_points(board, fixed, player) > 0:
                        gain_secondary_points(board, fixed, player)
                break
            actions:
                act score_secondary(SecondaryMission card) {secondary_points(board, card, player) > 0}
                    gain_secondary_points(board, card, player)
                act finish_scoring()
                    break
        player = !player
        count = count + 1
    player = board.current_player
    board.current_decision_maker = player
    while board.missions.hands[int(player)].tactical and active_cards(board.missions.hands[int(player)]) > 0:
        actions:
            act discard_secondary(SecondaryMission card) {board.missions.hands[int(player)].active[card.value]}
                board.missions.hands[int(player)].active[card.value] = false
                # only the first discard of the turn gives it
                if count.value == 2:
                    board.add_extra_cp(int(player))
                    count = 0
            act keep_secondaries()
                break
