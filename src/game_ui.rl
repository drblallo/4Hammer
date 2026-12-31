# The interface of the game, which rlc-pygame shows in a window and the web
# target of CMakeLists.txt in a browser. See docs/pygame_ui.md of rlc.
#
#     rlc-pygame src/game_ui.rl -i src --player 1=random
#
# On the table, a click on a base gives the order that is legal for its unit
# or its model, such as moving it or shooting at it. Those that can be clicked
# are circled, and game_orders.rl tells which they are and what the buttons
# say. The unit under the mouse is described beside the table.

import game_orders
import ui.scene
import ui.show

# pixels for each inch of the table
const SQUARE = 16

cls Pixel:
    Int x
    Int y

# The table lies on its side, with the first player on the left: its length,
# which is y in the rules, goes along the screen.
fun table_pixel(Int x, Int y) -> Pixel:
    let at : Pixel
    at.x = (BOARD_HEIGHT - y) * SQUARE
    at.y = x * SQUARE
    return at

fun square_pixel(BoardPosition position) -> Pixel:
    return table_pixel(position.x.value, position.y.value)

fun square_at(Game game, Int x, Int y) -> Pixel:
    return square_pixel(make_board_position(x, y))

# ---- where units and models are

fun model_at(Game game, Int unit, Int model) -> Pixel { is_placed(game, unit, model) }:
    return shown_at(game.board.units[unit], model)

# The rules stop a line of models at the edge of the table, where several can
# share a position. Those are drawn in a file towards the middle.
fun shown_at(Unit unit, Int model) -> Pixel:
    ref models = unit.models
    let at = square_pixel(models[model].position)
    let before = 0
    for i in range(model):
        if models[i].is_alive() and models[i].position.x.value == models[model].position.x.value and models[i].position.y.value == models[model].position.y.value:
            before = before + 1
    let step = 2 * base_radius(models[model]) + 4
    if at.x > BOARD_HEIGHT * SQUARE / 2:
        step = step * -1
    at.x = at.x + before * step
    return at

# ---- where names and mission markers fit
#
# They are placed one after the other, each at the first of some places around
# its own that covers no base, dot of an objective, or text placed before it.
# With no such place, it goes where it covers the least.

# about the pixels of a letter of a name
const LETTER = 6
# half of the height of a name, and of the side of a marker
const HALF_NAME = 8
const HALF_MARKER = 10
# how many times farther from the unit a name can go
const NAME_RINGS = 6

# How bad it is to cover something. The wounds in the middle of a base matter
# more than its border.
const COVERS_BASE = 1
const COVERS_DOT = 1
const COVERS_TEXT = 4
const COVERS_WOUNDS = 8

# something on the table that a text can cover, a circle when round
cls Obstacle:
    Pixel at
    Int half_width
    Int half_height
    Bool round
    Int weight

fun obstacle(Pixel at, Int half_width, Int half_height, Int weight) -> Obstacle:
    let out : Obstacle
    out.at = at
    out.half_width = half_width
    out.half_height = half_height
    out.weight = weight
    return out

fun round_obstacle(Pixel at, Int radius, Int weight) -> Obstacle:
    let out = obstacle(at, radius, radius, weight)
    out.round = true
    return out

# how bad it is to put a rectangle with its middle at a place, 0 when nothing
# is covered
fun cover_cost(Vector<Obstacle> obstacles, Pixel at, Int half_width, Int half_height) -> Int:
    let cost = 0
    for i in range(obstacles.size()):
        ref other = obstacles[i]
        let across = half_width + other.half_width - abs(other.at.x - at.x)
        let down = half_height + other.half_height - abs(other.at.y - at.y)
        if across <= 0 or down <= 0:
            continue
        if other.round:
            # from the middle of the circle to the nearest point of the rectangle
            let x = max(0, abs(other.at.x - at.x) - half_width)
            let y = max(0, abs(other.at.y - at.y) - half_height)
            if x * x + y * y >= other.half_width * other.half_width:
                continue
        cost = cost + other.weight * min(across, 2 * half_width) * min(down, 2 * half_height)
    return cost

fun is_inside(Pixel at, Int half_width, Int half_height) -> Bool:
    if at.x < half_width or at.x > BOARD_HEIGHT * SQUARE - half_width:
        return false
    return at.y >= half_height and at.y <= BOARD_WIDTH * SQUARE - half_height

# the bases with their wounds, and the dots of the objectives
fun table_obstacles(Game game) -> Vector<Obstacle>:
    let out : Vector<Obstacle>
    for unit in range(game.board.units.size()):
        for model in range(game.board.units[unit].models.size()):
            if is_placed(game, unit, model):
                let at = shown_at(game.board.units[unit], model)
                out.append(round_obstacle(at, rim_radius(game.board.units[unit].models[model]), COVERS_BASE))
                out.append(obstacle(at, 9, 7, COVERS_WOUNDS))
    if game.board.placed_objectives.value > 0:
        for i in range(game.board.objective_count()):
            if game.board.objectives[i].terrain_objective:
                out.append(round_obstacle(objective_at(game, i), 9, COVERS_DOT))
    return out

# the name of a unit on the table
cls ShownName:
    Pixel at
    String text
    Bool second
    # whether it covers nothing
    Bool free
    # when it is not beside its unit, a line goes from it to the nearest model
    Bool away
    Pixel line_start
    Pixel line_end

# The places of a name, the best first: above the unit, below it, and beside
# it, then the corners between them, and all of these farther away.
fun name_places(Pixel first, Pixel last, Int half) -> Vector<Pixel>:
    let out : Vector<Pixel>
    let middle = max(half, min((first.x + last.x) / 2, BOARD_HEIGHT * SQUARE - half))
    for ring in range(NAME_RINGS):
        let gap = 5 + ring * (2 * HALF_NAME)
        for place in range(8):
            let at : Pixel
            at.x = middle
            at.y = (first.y + last.y) / 2
            if place == 0 or place == 4 or place == 5:
                at.y = first.y - gap - HALF_NAME
            if place == 1 or place == 6 or place == 7:
                at.y = last.y + gap + HALF_NAME
            if place == 2 or place == 4 or place == 6:
                at.x = last.x + gap + half
            if place == 3 or place == 5 or place == 7:
                at.x = first.x - gap - half
            if is_inside(at, half, HALF_NAME):
                out.append(at)
    return out

# the name of a unit, that is then an obstacle for the later ones
fun place_name(Vector<Obstacle> obstacles, Unit unit) -> ShownName:
    # the corners of a rectangle around the models
    let first : Pixel
    first.x = BOARD_HEIGHT * SQUARE
    first.y = BOARD_WIDTH * SQUARE
    let last : Pixel
    for i in range(unit.models.size()):
        if unit.models[i].is_alive() and !unit.models[i].off_battlefield:
            let at = shown_at(unit, i)
            let radius = rim_radius(unit.models[i])
            first.x = min(first.x, at.x - radius)
            first.y = min(first.y, at.y - radius)
            last.x = max(last.x, at.x + radius)
            last.y = max(last.y, at.y + radius)
    let out : ShownName
    out.text = unit_text(unit)
    out.second = unit.owned_by_player1
    let half = out.text.size() * LETTER / 2
    let places = name_places(first, last, half)
    let best = -1
    for i in range(places.size()):
        if best == 0:
            continue
        let cost = cover_cost(obstacles, places[i], half, HALF_NAME)
        if best == -1 or cost < best:
            best = cost
            out.at = places[i]
    out.free = best == 0
    obstacles.append(obstacle(out.at, half, HALF_NAME, COVERS_TEXT))
    # farther than the first places around the unit
    let left = max(first.x - out.at.x - half, out.at.x - half - last.x)
    let above = max(first.y - out.at.y - HALF_NAME, out.at.y - HALF_NAME - last.y)
    out.away = max(left, above) > 5
    let nearest = -1
    for i in range(unit.models.size()):
        if unit.models[i].is_alive() and !unit.models[i].off_battlefield:
            let at = shown_at(unit, i)
            let edge : Pixel
            edge.x = max(out.at.x - half, min(at.x, out.at.x + half))
            edge.y = max(out.at.y - HALF_NAME, min(at.y, out.at.y + HALF_NAME))
            let distance = (at.x - edge.x) * (at.x - edge.x) + (at.y - edge.y) * (at.y - edge.y)
            if nearest == -1 or distance < nearest:
                nearest = distance
                out.line_start = edge
                out.line_end = at
    return out

# The names of the first count units on the table, around the mission markers.
# Each is placed around the earlier ones, so those after it are not needed.
fun first_names(Game game, Int count) -> Vector<ShownName>:
    let obstacles = table_obstacles(game)
    place_markers(obstacles, game)
    let out : Vector<ShownName>
    for unit in range(game.board.units.size()):
        if out.size() < count and is_on_table(game, unit):
            out.append(place_name(obstacles, game.board.units[unit]))
    return out

# one for each unit on the table
fun names(Game game) -> Vector<ShownName>:
    return first_names(game, game.board.units.size())

fun name_at(Game game, Int shown) -> Pixel:
    return first_names(game, shown + 1)[shown].at

fun is_of_second_name(ShownName name) -> Bool:
    return name.second

fun line_corner(Game game, Int shown) -> Pixel:
    return corner(game, 0)

# a triangle as thin as a line, or nothing
fun name_line(ShownName name) -> Vector<Pixel>:
    let out : Vector<Pixel>
    if name.away:
        out.append(name.line_start)
        out.append(name.line_end)
        out.append(name.line_end)
    return out

# the units are drawn from the corner of the table, where their models are
fun corner(Game game, Int unit) -> Pixel:
    let at : Pixel
    return at

# ---- the texts beside the table

fun player_name(Bool player) -> String:
    return "Player "s + to_string(int(player) + 1)

fun turn_text(Game game) -> String:
    if game.is_done():
        return "The battle is over"s
    if !has_armies(game):
        return "Choose the armies"s
    if !has_started(game):
        return "Before the battle"s
    return "Round "s + to_string(game.board.current_round.value + 1) + " of 5"s

# whose turn it is, which is not always who decides now
fun turn_owner_text(Game game) -> String { !game.is_done() and has_started(game) }:
    return player_name(game.board.current_player) + "'s turn"s

fun has_units(Game game, Bool player) -> Bool:
    for i in range(game.board.units.size()):
        if game.board.units[i].owned_by_player1 == player:
            return true
    for i in range(game.board.reserve_units.size()):
        if game.board.reserve_units[i].owned_by_player1 == player:
            return true
    return false

fun has_armies(Game game) -> Bool:
    return !game.board.units.empty() or !game.board.reserve_units.empty()

fun has_started(Game game) -> Bool:
    return game.board.turn_serial.value != 0

# the part of the panel about one player
cls Side:
    String name
    String faction
    Int points
    String commands
    String primary
    # the points of the missions, and the secondary ones that can be scored
    String scored
    Vector<String> missions
    Bool second
    # whether the next decision is of this player
    Bool decides

fun side(Game game, Bool player) -> Side:
    let out : Side
    out.name = player_name(player)
    out.second = player
    out.points = game.board.score[int(player)].value
    let commands = game.board.command_points[int(player)].value
    out.commands = to_string(commands) + " command points"s
    if commands == 1:
        out.commands = "1 command point"s
    ref hand = game.board.missions.hands[int(player)]
    let card : SecondaryMission
    for i in range(MAX_SECONDARIES):
        card.value = i
        if hand.active[i]:
            out.missions.append(secondary_text(card))
    if game.board.missions.enabled:
        out.primary = primary_text(primary_of(game, player))
        out.scored = to_string(game.board.missions.primary[int(player)].points.value) + " primary, "s + to_string(hand.points.value) + " secondary"s
    out.decides = !game.is_done() and game.board.current_decision_maker == player
    if has_started(game) or has_units(game, player):
        out.faction = faction_text(game.board.players_faction[int(player)])
    else:
        out.faction = "No army yet"s
    return out

fun first_side(Game game) -> Side:
    return side(game, false)

fun second_side(Game game) -> Side:
    return side(game, true)

fun is_second(Side side) -> Bool:
    return side.second

fun first_decides(Side side) -> Bool:
    return side.decides and !side.second

fun second_decides(Side side) -> Bool:
    return side.decides and side.second

fun faction_text(Faction faction) -> String:
    # also orks with units of their own
    if faction == Faction::morgrim_butchas:
        return "Orks"s
    return titled(to_string(faction))

# ---- what the player has to do

cls Advice:
    String title
    String text

fun say(Advice out, String title, String text):
    out.title = title
    out.text = text

fun rolls_pair(Game game) -> Bool:
    return can game.board.current_pair_roll.keep_it(game.board, true)

# What the player chooses now, from the names of the actions that are legal.
# The last line is for those without a text of their own.
fun advice(Game game) -> Advice { !game.is_done() and get_current_player(game) >= 0 }:
    let out : Advice
    let state = game.board.current_state.value
    if can game.pick_strike_force_octavious():
        say(out, "Pick an army"s, "Each player leads one of these armies, ready or gathered unit by unit."s)
    else if can game.finish_detachment_selection() or can game.finish_custodes_detachments() or chooses_detachment(game):
        say(out, "Choose detachments"s, "Each gives rules to the army."s)
    else if can game.finish_orks_roster() or chooses_datasheet(game):
        say(out, "Gather the army"s, "Add up to 16 units, and then finish."s)
    else if can game.cancel_orks_muster_unit():
        say(out, "Equip the unit"s, "Choose its size and weapons, and then add it."s)
    else if can game.finish_custodes_roster() or musters_custodes(game):
        say(out, "Gather the army"s, "Add up to 16 units with their weapons, and then finish. The Warlord has to be a character of the Custodes."s)
    else if can game.take_custodes_wargear(true):
        say(out, "Equip the unit"s, "Does it take this wargear?"s)
    else if sizes_custodes(game):
        say(out, "Equip the unit"s, "Choose how many models it has."s)
    else if arms_custodes(game):
        say(out, "Equip the unit"s, "Choose the weapon of each model, one after the other."s)
    else if can game.finish_custodes_cards():
        say(out, "Stratagems"s, "Use one on the unit, or go on."s)
    else if can game.use_eagles_eye(true):
        say(out, "You are attacked"s, "Use the enhancement of the character?"s)
    else if can game.finish_castellans_mark():
        say(out, "Deploy again"s, "Click up to three units to place them elsewhere."s)
    else if can game.castellans_strategic_reserves():
        say(out, "Deploy again"s, "Click a marked place, or leave the unit in reserve."s)
    else if can game.decline_victory_before_death():
        say(out, "The unit is destroyed"s, "Secure an objective it held?"s)
    else if can game.finish_custodes_reactions():
        say(out, "React to the shots"s, "Click a unit that was hurt to move it."s)
    else if can game.decline_shunter_ingress() or can game.decline_swift_ingress():
        say(out, "Ingress"s, "Click a marked place for the unit."s)
    else if can game.finish_orks_options() or can game.finish_custodes_enhancements():
        say(out, "Enhancements"s, "Give them to characters, or go on without."s)
    else if can game.cancel_custodes_enhancement() or can game.cancel_orks_option() or can game.cancel_orks_option_bearer():
        say(out, "Enhancements"s, "Choose who has it."s)
    else if can game.keep_it(true):
        let roll = "Dice roll"s
        if rolls_pair(game):
            roll = "Two dice roll"s
        else if state != CurrentStateDescription::none.value:
            roll = readable(to_string(game.board.current_state))
        say(out, roll, "Keep the result, or roll again?"s)
    else if can game.keep_batch():
        say(out, readable(to_string(game.board.current_state)), "Keep the dice, or roll one of them again?"s)
    else if can game.done_attaching():
        say(out, "Attach leaders"s, "Characters can join a unit, and fight with it."s)
    else if can game.finish_transport_formations():
        say(out, "Transports"s, "Click a unit in reserve that starts the battle in a transport."s)
    else if can game.cancel_formation_embark() or can game.cancel_formation_carrier():
        say(out, "Transports"s, "Click the transport in reserve that carries the unit."s)
    else if can game.choose_layout(LayoutLetter::a):
        say(out, "Choose the layout"s, "Each has other terrain, objectives and deployment zones."s)
    else if chooses_disposition(game):
        say(out, "Force disposition"s, "What does the army fight for? Those of both armies decide the primary missions and the layouts."s)
    else if chooses_area(game):
        say(out, primary_text(primary_of(game, game.board.current_decision_maker)), area_advice(game))
    else if chooses_site(game):
        say(out, primary_text(primary_of(game, game.board.current_decision_maker)), "Click the objective."s)
    else if surveils(game):
        say(out, "Surveil the foe"s, "Click the enemy unit that this one observes."s)
    else if condemns(game):
        say(out, "Punishment"s, "Click up to three enemy units to condemn: destroying them scores until your next turn."s)
    else if can game.finish_consecrating():
        say(out, "Consecrate"s, "Click a unit that consecrates the objective near it."s)
    else if can game.choose_secondary_approach(true):
        say(out, "Secondary missions"s, "Two fixed cards for the whole battle, or two new cards in each of your turns?"s)
    else if fixes_secondary(game):
        say(out, "Secondary missions"s, "Choose the two that you score in the whole battle."s)
    else if can game.replace_secondary(true):
        say(out, "You drew "s + secondary_text(game.board.missions.offered), "Draw another card in its place?"s)
    else if can game.leave_unguarded():
        say(out, "Burden of trust"s, "Click the unit that guards the "s + objective_text(game, game.board.missions.guarded.value) + "."s)
    else if chooses_beacon(game):
        say(out, "Beacon"s, "Click your unit that scores by staying out of your deployment zone."s)
    else if chooses_tempting_target(game):
        say(out, "A tempting target"s, "Which objective does your opponent score for controlling it?"s)
    else if can game.finish_scoring():
        say(out, "Secondary missions"s, "Score a card and discard it, or keep it to score it later."s)
    else if can game.keep_secondaries():
        if game.board.timing.phase == BattlePhase::command:
            say(out, "Secondary missions"s, "Pay a command point to replace a card? This can be done once in the battle."s)
        else:
            say(out, "Secondary missions"s, "Discard cards? The first one gives a command point."s)
    else if can game.finish_reserve_selection():
        say(out, "Strategic reserves"s, "Click the units that arrive later in the battle."s)
    else if can game.done_deploying() or deploys(game):
        say(out, "Deploy"s, "Click a unit in reserve, then a marked place on the table."s)
    else if can game.finish_scouts():
        say(out, "Scouts"s, "Click a unit that moves before the battle."s)
    else if can game.finish_kaptin_redeploy():
        say(out, "Deploy again"s, "Click a unit to place it elsewhere."s)
    else if can game.end_move():
        say(out, "Movement phase"s, "Click a circled unit to move it, or one in reserve to bring it in."s)
    else if can game.end_shooting_phase():
        say(out, "Shooting phase"s, "Click a circled unit to shoot with it."s)
    else if can game.end_charge():
        say(out, "Charge phase"s, "Click a circled unit to charge with it."s)
    else if can game.normal_move():
        say(out, "Move the unit"s, "An advance adds a die to the distance, but the unit can then only shoot assault weapons."s)
    else if can game.advance(true):
        say(out, "Move the unit"s, "Advance? The unit can then only shoot assault weapons."s)
    else if can game.finish_model() or can game.finish_charge_model() or can game.finish_melee_model():
        say(out, "Move the model"s, "Click the marked places it goes through, and then finish it."s)
    else if can game.finish_charge_move() or can game.restart_charge_move():
        say(out, "Charge move"s, "Click a marked place for the whole unit, or a model to move it alone. A right click on a model moves the unit to its place."s)
    else if can game.cancel_charge():
        say(out, "Charge"s, "Click the enemies to charge, and then go on."s)
    else if can game.finish_melee_move() or can game.restart_melee_move():
        say(out, "Close in"s, "Click a model to move it towards the enemy."s)
    else if can game.finish_melee_step():
        say(out, "Close in"s, "Click a circled unit to move it towards the enemy."s)
    else if can game.finish_melee_targets() or can game.cancel_melee_move():
        say(out, "Close in"s, "Click the enemies to get close to."s)
    else if can game.use_legal_disembark_setup() or can game.restart_disembark_setup():
        say(out, "Disembark"s, "Click a marked place, or let the unit find one."s)
    else if can game.pass_fight() or fights(game):
        say(out, "Fight phase"s, "Click a circled unit to fight with it."s)
    else if can game.no_defensive_stratagem():
        say(out, "You are attacked"s, "Use a stratagem to defend the unit?"s)
    else if can game.no_offensive_stratagem():
        say(out, "Attack"s, "Use a stratagem or an ability for this attack?"s)
    else if can game.insane_bravery(true):
        say(out, "Battle-shock test"s, "Use Insane Bravery to pass it without rolling?"s)
    else if can game.use_shadow_in_the_warp(true):
        say(out, "Shadow in the Warp"s, "Unleash it now, once in the battle?"s)
    else if can game.select_ability(true):
        say(out, "Choose an ability"s, "Which one do the weapons of the unit gain?"s)
    else if can game.apply_attack_modifier(true):
        say(out, "Modify the attack"s, readable(modifier_choice_label(game.board)) + ": apply it?"s)
    else if can game.skip_target() or declares(game):
        say(out, "Choose the targets"s, "Click the enemies that this weapon attacks."s)
    else if can game.finish_timing_rules():
        say(out, readable(to_string(game.board.timing.window)), "Use an ability or a stratagem before going on?"s)
    else if state == CurrentStateDescription::overwatch.value:
        say(out, "Overwatch"s, "Shoot at the enemy that is moving?"s)
    else if state == CurrentStateDescription::select_oath_of_moment_target.value:
        say(out, "Oath of Moment"s, "Click the enemy unit that your army swears to destroy."s)
    else if state == CurrentStateDescription::use_duty_and_honour.value:
        say(out, "Hold the ground"s, "Keep an objective you control also when nobody is near it?"s)
    else if state == CurrentStateDescription::allocate_wound.value:
        say(out, "Allocate the wound"s, "Click the circled model that suffers it."s)
    else if state == CurrentStateDescription::allocation_order.value:
        say(out, "Order of the wounds"s, "Which models are hit first?"s)
    else if state == CurrentStateDescription::select_weapon.value and can game.skip():
        say(out, "Choose a weapon"s, "For model "s + to_string(game.board.attack.model.value + 1) + " of the unit that attacks."s)
    else if moves(game):
        say(out, "Move the unit"s, "Click a marked place for the whole unit, or a model to move it alone. A right click on a model moves the unit to its place."s)
    else:
        let named = decision_name(game)
        if named.size() == 0:
            say(out, "Place the unit"s, "Click a marked place on the table."s)
        else:
            say(out, named, "Click what is circled, or an order below."s)
    return out

fun chooses_disposition(Game game) -> Bool:
    let disposition : ForceDisposition
    for value in enumerate(disposition):
        if can game.choose_disposition(value):
            return true
    return false

fun chooses_area(Game game) -> Bool:
    let area : TerrainAreaIndex
    for value in enumerate(area):
        if can game.choose_area(value):
            return true
    return false

fun area_advice(Game game) -> String:
    if !has_started(game):
        return "Click the terrain where you leave an operation marker."s
    let mission = primary_of(game, game.board.current_player)
    if mission == PrimaryMission::death_trap:
        return "Click the terrain that the unit booby traps."s
    if mission == PrimaryMission::vanguard_operation:
        return "Click the terrain where the unit works."s
    return "Click the terrain to remove its operation marker."s

fun chooses_site(Game game) -> Bool:
    let site : ObjectiveIndex
    for value in enumerate(site):
        if can game.choose_site(value):
            return true
    return false

fun surveils(Game game) -> Bool:
    let unit : UnitID
    for value in enumerate(unit):
        if can game.surveil_unit(value):
            return true
    return false

fun condemns(Game game) -> Bool:
    if can game.finish_condemning():
        return true
    let unit : UnitID
    for value in enumerate(unit):
        if can game.condemn_unit(value):
            return true
    return false

fun fixes_secondary(Game game) -> Bool:
    let card : SecondaryMission
    for value in enumerate(card):
        if can game.choose_fixed_secondary(value):
            return true
    return false

fun chooses_beacon(Game game) -> Bool:
    let unit : UnitID
    for value in enumerate(unit):
        if can game.choose_beacon(value) or can game.choose_embarked_beacon(value):
            return true
    return false

fun chooses_tempting_target(Game game) -> Bool:
    let objective : ObjectiveIndex
    for value in enumerate(objective):
        if can game.choose_tempting_target(value):
            return true
    return false

fun chooses_detachment(Game game) -> Bool:
    let detachment : OrksDetachment
    for value in enumerate(detachment):
        if can game.choose_orks_detachment(value):
            return true
    let shield_host : CustodesDetachment
    for value in enumerate(shield_host):
        if can game.choose_custodes_detachment(value):
            return true
    return false

fun musters_custodes(Game game) -> Bool:
    let sheet : CustodesDatasheet
    for value in enumerate(sheet):
        if can game.choose_custodes_unit(value):
            return true
    return false

fun sizes_custodes(Game game) -> Bool:
    let size : BInt<1, 11>
    for value in enumerate(size):
        if can game.choose_custodes_size(value):
            return true
    return false

fun arms_custodes(Game game) -> Bool:
    let option : BInt<0, 4>
    return can game.choose_custodes_weapon(option)

fun chooses_datasheet(Game game) -> Bool:
    let sheet : OrksDatasheet
    for value in enumerate(sheet):
        if can game.choose_orks_muster_unit(value):
            return true
    return false

fun moves(Game game) -> Bool:
    let model : ModelID
    for value in enumerate(model):
        if can game.select_moving_model(value):
            return true
    return false

fun fights(Game game) -> Bool:
    let unit : UnitID
    for value in enumerate(unit):
        if can game.select_fighting_unit(value):
            return true
    return false

fun declares(Game game) -> Bool:
    let source = game.board.attack.source
    let unit : UnitID
    for value in enumerate(unit):
        if can game.declare_target(source, value):
            return true
    return false

fun deploys(Game game) -> Bool:
    let position : BoardPosition
    for value in enumerate(position):
        if can game.deploy_at(value):
            return true
    return can game.destroy_unplaceable_unit()

# the dice that can be kept or rolled again
fun first_die(Game game) -> Int { can game.keep_it(true) }:
    if rolls_pair(game):
        return game.board.current_pair_roll.result.value
    return game.board.current_roll.result.value

fun second_die(Game game) -> Int { can game.keep_it(true) and rolls_pair(game) }:
    return game.board.current_pair_roll.result2.value

# ---- the attack that is being resolved

fun exists(Game game, UnitID unit) -> Bool:
    return is_on_table(game, unit.get())

# While weapons are chosen the last attack is still the one before, and there
# is no target yet.
fun chooses_weapons(Game game) -> Bool:
    return !game.is_done() and game.board.current_state.value == CurrentStateDescription::select_weapon.value

fun attacking_unit(Game game) -> UnitID:
    if chooses_weapons(game):
        return game.board.attack.source
    return game.board.attack_info.source_unit_id

fun attacker_text(Game game) -> String { is_attacking(game) and exists(game, attacking_unit(game)) }:
    return unit_text(game.board[attacking_unit(game)])

fun target_text(Game game) -> String { is_attacking(game) and !chooses_weapons(game) and exists(game, game.board.attack_info.target_unit_id) }:
    return unit_text(game.board[game.board.attack_info.target_unit_id])

# the weapon that rolls
fun attack_weapon(Game game) -> WeaponLine { is_attacking(game) and game.board.current_state.value != CurrentStateDescription::none.value and !chooses_weapons(game) }:
    return weapon_line(game.board.attack_info.source)

# What is drawn under the base of each model on the table.
cls Halo:
    Int radius
    # under a unit that acts now, or that is attacked
    Bool acts
    Bool is_target
    # around what a click gives an order to, or makes the target of one
    Bool can_act
    Bool can_be_target

# one for each model on the table, in the order of units and models
fun halos(Game game) -> Vector<Halo>:
    let out : Vector<Halo>
    let all = orders(game)
    let attacks = is_attacking(game)
    let moving = is_moving(game)
    for unit in range(game.board.units.size()):
        for model in range(game.board.units[unit].models.size()):
            if !is_placed(game, unit, model):
                continue
            let halo : Halo
            halo.radius = base_radius(game.board.units[unit].models[model]) + 5
            if attacks:
                halo.acts = unit == attacking_unit(game).get()
                halo.is_target = !halo.acts and !chooses_weapons(game) and unit == game.board.attack_info.target_unit_id.get()
            else if moving:
                halo.acts = unit == game.board.moving_unit.get()
            if find_order(all, unit, model, false) != -1:
                halo.can_act = game.board.units[unit].owned_by_player1 == game.board.current_decision_maker
                halo.can_be_target = !halo.can_act
            out.append(halo)
    return out

fun halo_at(Game game, Int halo) -> Pixel:
    let left = halo
    for unit in range(game.board.units.size()):
        for model in range(game.board.units[unit].models.size()):
            if is_placed(game, unit, model):
                if left == 0:
                    return shown_at(game.board.units[unit], model)
                left = left - 1
    return corner(game, 0)

fun is_moving(Game game) -> Bool:
    if can game.normal_move() or can game.advance(true) or can game.remain_stationary():
        return true
    if can game.finish_model() or can game.finish_charge_model() or can game.finish_melee_model() or can game.finish_move():
        return true
    if can game.cancel_charge() or can game.restart_charge_move() or can game.finish_charge_targets():
        return true
    if can game.finish_melee_move() or can game.restart_melee_move() or can game.finish_melee_targets() or can game.restart_disembark_setup():
        return true
    return moves(game)

fun halo_radius(Halo halo) -> Int:
    return halo.radius

fun acts(Halo halo) -> Bool:
    return halo.acts

fun is_target(Halo halo) -> Bool:
    return halo.is_target

fun can_act(Halo halo) -> Bool:
    return halo.can_act

fun can_be_target(Halo halo) -> Bool:
    return halo.can_be_target

# ---- units and weapons by name

fun is_second_player(Unit unit) -> Bool:
    return unit.owned_by_player1

# the name and how many models, when there is more than one
fun reserve_text(Unit unit) -> String:
    if unit.models.size() == 1:
        return unit_text(unit)
    return unit_text(unit) + " x"s + to_string(unit.models.size())

fun is_first_player(Unit unit) -> Bool:
    return !unit.owned_by_player1

fun models_text(Unit unit) -> String:
    if unit.models.size() == 1:
        return "1 model"s
    return to_string(unit.models.size()) + " models"s

# whether to list them: an attack needs the room, and not them
fun has_reserves(Game game, Bool player) -> Bool:
    if is_attacking(game):
        return false
    for i in range(game.board.reserve_units.size()):
        if game.board.reserve_units[i].owned_by_player1 == player:
            return true
    return false

fun first_has_reserves(Game game) -> Bool:
    return has_reserves(game, false)

fun second_has_reserves(Game game) -> Bool:
    return has_reserves(game, true)

# ---- the unit under the mouse

# added to the position of a unit in reserve, in the selection "looked"
const RESERVE = 100

cls UnitCard:
    String name
    String owner
    String models
    String done
    String movement
    String toughness
    String save
    String wounds
    String leadership
    String control
    Vector<WeaponLine> weapons
    Bool second

fun is_there(Game game, Int looked) -> Bool:
    if looked >= RESERVE:
        return looked - RESERVE < game.board.reserve_units.size()
    return is_on_table(game, looked)

fun unit_card(Game game, Int looked) -> UnitCard { is_there(game, looked) }:
    if looked >= RESERVE:
        return card_of(game.board.reserve_units[looked - RESERVE])
    return card_of(game.board.units[looked])

fun add_note(String notes, String note):
    if notes.size() != 0:
        notes.append(", "s)
    notes.append(note)

fun card_of(Unit unit) -> UnitCard:
    let out : UnitCard
    out.name = unit_text(unit)
    out.second = unit.owned_by_player1
    out.owner = player_name(unit.owned_by_player1)
    out.models = models_text(unit)
    let done = ""s
    if unit.battle_socked:
        add_note(done, "battle-shocked"s)
    if unit.has_run:
        add_note(done, "advanced"s)
    else if unit.has_moved:
        add_note(done, "moved"s)
    if unit.has_shoot:
        add_note(done, "shot"s)
    if unit.has_charged:
        add_note(done, "charged"s)
    if unit.has_fought:
        add_note(done, "fought"s)
    if unit.history.condemned:
        add_note(done, "condemned"s)
    if unit.history.surveilled:
        add_note(done, "surveilled"s)
    if done.size() != 0:
        out.models = out.models + ", "s + done
    if unit.models.size() == 0:
        return out
    let profile = unit.models[0].profile
    out.movement = to_string(profile.movement()) + "\""s
    out.toughness = to_string(profile.thoughness())
    out.save = to_string(profile.save()) + "+"s
    out.wounds = to_string(profile.wounds())
    out.leadership = to_string(profile.leadership()) + "+"s
    out.control = to_string(profile.control())
    # each weapon once
    let seen : Vector<Int>
    for i in range(unit.models.size()):
        for j in range(unit.models[i].weapons.size()):
            let weapon = unit.models[i].weapons[j].profile
            let known = false
            for k in range(seen.size()):
                known = known or seen[k] == weapon.value
            if !known:
                seen.append(weapon.value)
                out.weapons.append(weapon_line(weapon))
    return out

fun is_of_second(UnitCard card) -> Bool:
    return card.second

# ---- the table

# the radius of the base of a model, which is large enough to click
fun base_radius(Model model) -> Int:
    let radius = int(model.base_size_in_inches() * float(SQUARE) / 2.0 + 0.5)
    if radius < 6:
        return 6
    return radius

# the dark line around a base
fun rim_radius(Model model) -> Int:
    return base_radius(model) + 2

cls HeldObjective:
    # -1 for nobody
    Int controller
    # the range is a terrain area, and not 3 inches around the marker
    Bool in_terrain

# not under the orders that cover the empty table
fun objectives(Game game) -> Vector<HeldObjective> { !(can many_choices(game)) }:
    let out : Vector<HeldObjective>
    # nothing is on the table before the layout is chosen
    if game.board.placed_objectives.value == 0:
        return out
    for i in range(game.board.objective_count()):
        let objective : HeldObjective
        objective.controller = game.board.get_objective_controller(i)
        objective.in_terrain = game.board.objectives[i].terrain_objective
        out.append(objective)
    return out

fun objective_at(Game game, Int objective) -> Pixel:
    return square_pixel(game.board.objective_position(objective))

fun is_in_terrain(HeldObjective objective) -> Bool:
    return objective.in_terrain

fun is_of_first_player(HeldObjective objective) -> Bool:
    return objective.controller == 0

fun is_of_second_player(HeldObjective objective) -> Bool:
    return objective.controller == 1

# lines every four inches, to judge distances
fun columns(Game game) -> Vector<Int>:
    let out : Vector<Int>
    for i in range(BOARD_HEIGHT / 4 - 1):
        out.append(i)
    return out

fun rows(Game game) -> Vector<Int>:
    let out : Vector<Int>
    for i in range(BOARD_WIDTH / 4 - 1):
        out.append(i)
    return out

fun column_at(Game game, Int column) -> Pixel:
    let at : Pixel
    at.x = (column + 1) * 4 * SQUARE
    at.y = BOARD_WIDTH * SQUARE / 2
    return at

fun row_at(Game game, Int row) -> Pixel:
    let at : Pixel
    at.x = BOARD_HEIGHT * SQUARE / 2
    at.y = (row + 1) * 4 * SQUARE
    return at

cls ShownArea:
    TerrainArea area
    # an objective is in it, and who holds that one, or -1
    Bool has_objective
    Int controller

fun terrain(Game game) -> Vector<ShownArea>:
    ref board = game.board
    let out : Vector<ShownArea>
    for i in range(board.terrain_areas.size()):
        let shown : ShownArea
        shown.area = board.terrain_areas[i]
        shown.controller = -1
        for objective in range(board.objective_count()):
            if board.objectives[objective].terrain_objective and is_same_area(board.terrain_areas, i, board.objectives[objective].area_id.value):
                shown.has_objective = true
                shown.controller = board.get_objective_controller(objective)
        out.append(shown)
    return out

fun area_at(Game game, Int area) -> Pixel:
    let at : Pixel
    return at

fun is_dense(ShownArea shown) -> Bool:
    return shown.area.dense

fun has_objective(ShownArea shown) -> Bool:
    return shown.has_objective

fun is_of_first_player_area(ShownArea shown) -> Bool:
    return shown.controller == 0

fun is_of_second_player_area(ShownArea shown) -> Bool:
    return shown.controller == 1

fun area_shape(ShownArea shown) -> Vector<Pixel>:
    let out : Vector<Pixel>
    for i in range(4):
        out.append(table_pixel(shown.area.corners[i].x.value, shown.area.corners[i].y.value))
    return out

# The middle of the first part of a terrain area. That of all its parts can be
# beside the terrain.
fun area_spot(Game game, Int area) -> Pixel:
    let at : Pixel
    for i in range(4):
        let corner = table_pixel(game.board.terrain_areas[area].corners[i].x.value, game.board.terrain_areas[area].corners[i].y.value)
        at.x = at.x + corner.x / 4
        at.y = at.y + corner.y / 4
    return at

# An operation marker of the primary mission of a player. Two of them can be
# at the same place, one for each player.
cls Marker:
    Pixel at
    Bool second
    # how many are there, when there is more than one
    String count

fun marker(Pixel at, Bool second, Int count) -> Marker:
    let out : Marker
    out.at = at
    out.at.x = at.x - 11 + 22 * int(second)
    out.second = second
    if count > 1:
        out.count = to_string(count)
    return out

fun markers(Game game) -> Vector<Marker>:
    ref board = game.board
    let out : Vector<Marker>
    for player in range(2):
        ref hand = board.missions.primary[player]
        for i in range(board.objective_count()):
            if hand.objective_markers[i].value > 0:
                let below = objective_at(game, i)
                below.y = below.y + 22
                out.append(marker(below, bool(player), hand.objective_markers[i].value))
        for i in range(board.terrain_areas.size()):
            if hand.area_markers[i]:
                out.append(marker(area_spot(game, i), bool(player), 1))
    return out

# The markers beside the bases that stand on their places. Each is then an
# obstacle for what is placed later.
fun place_markers(Vector<Obstacle> obstacles, Game game) -> Vector<Marker>:
    let out = markers(game)
    for i in range(out.size()):
        let home = out[i].at
        let best = -1
        for ring in range(6):
            for place in range(8):
                # around the home of the marker, below it first
                let at = home
                if place == 0 or place == 4 or place == 5:
                    at.y = home.y + ring * 10
                if place == 1 or place == 6 or place == 7:
                    at.y = home.y - ring * 10
                if place == 2 or place == 4 or place == 6:
                    at.x = home.x + ring * 10
                if place == 3 or place == 5 or place == 7:
                    at.x = home.x - ring * 10
                if best == 0 or !is_inside(at, HALF_MARKER, HALF_MARKER):
                    continue
                let cost = cover_cost(obstacles, at, HALF_MARKER, HALF_MARKER)
                if best == -1 or cost < best:
                    best = cost
                    out[i].at = at
        obstacles.append(obstacle(out[i].at, HALF_MARKER, HALF_MARKER, COVERS_TEXT))
    return out

fun shown_markers(Game game) -> Vector<Marker>:
    let obstacles = table_obstacles(game)
    return place_markers(obstacles, game)

fun marker_at(Game game, Int shown) -> Pixel:
    return shown_markers(game)[shown].at

fun is_of_second_marker(Marker marker) -> Bool:
    return marker.second

# The border of the zone where a player deploys. That of the attacker is as in
# deployment_maps.rl, and that of the defender opposite to it.
fun zone_shape(DeploymentMap map_kind, Bool attacker) -> Vector<Pixel>:
    let out : Vector<Pixel>
    out.append(table_pixel(0, 0))
    if map_kind == DeploymentMap::crucible_of_battle:
        out.append(table_pixel(BOARD_WIDTH, 0))
        out.append(table_pixel(0, 30))
    else if map_kind == DeploymentMap::dawn_of_war:
        out.append(table_pixel(12, 0))
        out.append(table_pixel(12, BOARD_HEIGHT))
        out.append(table_pixel(0, BOARD_HEIGHT))
    else if map_kind == DeploymentMap::hammer_and_anvil:
        out.append(table_pixel(BOARD_WIDTH, 0))
        out.append(table_pixel(BOARD_WIDTH, 18))
        out.append(table_pixel(0, 18))
    else if map_kind == DeploymentMap::search_and_destroy:
        out.append(table_pixel(22, 0))
        # around the 9 inches of the centre
        for step in range(19):
            let along = float(step) / 2.0
            let corner : Pixel
            let away = sqrt(81.0 - along * along)
            corner.x = int((30.0 + away) * float(SQUARE))
            corner.y = int((22.0 - along) * float(SQUARE))
            out.append(corner)
        out.append(table_pixel(0, 30))
    else if map_kind == DeploymentMap::sweeping_engagement:
        out.append(table_pixel(14, 0))
        out.append(table_pixel(14, 30))
        out.append(table_pixel(8, 30))
        out.append(table_pixel(8, BOARD_HEIGHT))
        out.append(table_pixel(0, BOARD_HEIGHT))
    else if map_kind == DeploymentMap::tipping_point:
        out.append(table_pixel(BOARD_WIDTH, 0))
        out.append(table_pixel(BOARD_WIDTH, 12))
        out.append(table_pixel(22, 12))
        out.append(table_pixel(22, 20))
        out.append(table_pixel(0, 20))
    if !attacker:
        for i in range(out.size()):
            out[i].x = BOARD_HEIGHT * SQUARE - out[i].x
            out[i].y = BOARD_WIDTH * SQUARE - out[i].y
    return out

fun has_layout(Game game) -> Bool:
    return !(game.board.deployment_map == DeploymentMap::open_table)

fun first_zone(Game game) -> Vector<Pixel> { has_layout(game) }:
    return zone_shape(game.board.deployment_map, false)

fun second_zone(Game game) -> Vector<Pixel> { has_layout(game) }:
    return zone_shape(game.board.deployment_map, true)

# ---- colors and texts

# The first player is blue and the second one red, everywhere.

using Small = Label<Text{}>

# The size of BOARD_HEIGHT by BOARD_WIDTH squares, which tests/test_ui.py
# checks. rlc does not compile constants inside of a Rectangle.
using Ground = Filled<Rectangle{width: 960, height: 704, color: Rgb{r: 41, g: 58, b: 50}}>
using ColumnLine = Filled<Rectangle{width: 1, height: 704, color: Rgb{r: 50, g: 70, b: 60}}>
using RowLine = Filled<Rectangle{width: 960, height: 1, color: Rgb{r: 50, g: 70, b: 60}}>

# where each player deploys
using Zones = Layers<
    Polygon<first_zone, Stroke{color: Rgb{r: 41, g: 60, b: 68}}>, Polygon<first_zone, Stroke{width: 1, color: Rgb{r: 62, g: 98, b: 140}}>,
    Polygon<second_zone, Stroke{color: Rgb{r: 58, g: 56, b: 52}}>, Polygon<second_zone, Stroke{width: 1, color: Rgb{r: 138, g: 76, b: 78}}>
>

using Terrain = Layers<
    When<is_dense,
        Layers<Polygon<area_shape, Stroke{color: Rgb{r: 92, g: 96, b: 98}}>, Polygon<area_shape, Stroke{width: 1, color: Rgb{r: 142, g: 148, b: 150}}>>,
        Layers<Polygon<area_shape, Stroke{color: Rgb{r: 80, g: 92, b: 62}}>, Polygon<area_shape, Stroke{width: 1, color: Rgb{r: 124, g: 142, b: 92}}>>
    >,
    When<has_objective, When<is_of_first_player_area,
        Polygon<area_shape, Stroke{width: 3, color: Rgb{r: 66, g: 135, b: 235}}>,
        When<is_of_second_player_area,
            Polygon<area_shape, Stroke{width: 3, color: Rgb{r: 214, g: 78, b: 84}}>,
            Polygon<area_shape, Stroke{width: 3, color: Rgb{r: 206, g: 190, b: 110}}>
        >
    >>
>

# an objective in a terrain area, where the whole area is its range
using TerrainMark = When<is_of_first_player,
    Layers<Ring<Circle{radius: 9, color: Rgb{r: 66, g: 135, b: 235}}>, Ring<Circle{radius: 9, width: 2, color: Rgb{r: 20, g: 26, b: 34}}>>,
    When<is_of_second_player,
        Layers<Ring<Circle{radius: 9, color: Rgb{r: 214, g: 78, b: 84}}>, Ring<Circle{radius: 9, width: 2, color: Rgb{r: 20, g: 26, b: 34}}>>,
        Layers<Ring<Circle{radius: 9, color: Rgb{r: 206, g: 190, b: 110}}>, Ring<Circle{radius: 9, width: 2, color: Rgb{r: 20, g: 26, b: 34}}>>
    >
>

# three inches around an objective, in the color of who controls it
using ObjectiveMark = When<is_of_first_player,
    Layers<Ring<Circle{radius: 48, color: Rgb{r: 43, g: 66, b: 84}}>, Ring<Circle{radius: 48, width: 2, color: Rgb{r: 66, g: 135, b: 235}}>>,
    When<is_of_second_player,
        Layers<Ring<Circle{radius: 48, color: Rgb{r: 77, g: 57, b: 57}}>, Ring<Circle{radius: 48, width: 2, color: Rgb{r: 214, g: 78, b: 84}}>>,
        Layers<Ring<Circle{radius: 48, color: Rgb{r: 56, g: 72, b: 58}}>, Ring<Circle{radius: 48, width: 2, color: Rgb{r: 168, g: 160, b: 112}}>>
    >
>

# the base of a model, with the wounds it has left
using WoundsLeft = WithSizes<Sizes{font: 16, weight: bold, color: white}, Computed<Model::wounds_left, Label<Text{}>>>
using FirstBase = Disc<rim_radius, Circle{color: Rgb{r: 14, g: 24, b: 44}}, Disc<base_radius, Circle{color: Rgb{r: 52, g: 112, b: 205}}, WoundsLeft>>
using SecondBase = Disc<rim_radius, Circle{color: Rgb{r: 44, g: 14, b: 18}}, Disc<base_radius, Circle{color: Rgb{r: 190, g: 62, b: 70}}, WoundsLeft>>

using HaloMark = Layers<
    When<acts, Disc<halo_radius, Circle{color: Rgb{r: 134, g: 226, b: 140}}, Unseen>>,
    When<is_target, Disc<halo_radius, Circle{color: Rgb{r: 255, g: 190, b: 70}}, Unseen>>,
    When<can_act, Disc<halo_radius, Circle{width: 2, color: Rgb{r: 134, g: 226, b: 140}}, Unseen>>,
    When<can_be_target, Disc<halo_radius, Circle{width: 2, color: Rgb{r: 255, g: 190, b: 70}}, Unseen>>
>

using UnitName = When<is_of_second_name,
    WithSizes<Sizes{font: 15, weight: bold, color: Rgb{r: 255, g: 176, b: 172}}, Field<ShownName.text, Small>>,
    WithSizes<Sizes{font: 15, weight: bold, color: Rgb{r: 168, g: 204, b: 255}}, Field<ShownName.text, Small>>
>

# from a name that is not beside its unit, under the bases
using NameLine = When<is_of_second_name,
    Polygon<name_line, Stroke{width: 2, color: Rgb{r: 200, g: 138, b: 136}}>,
    Polygon<name_line, Stroke{width: 2, color: Rgb{r: 132, g: 160, b: 200}}>
>

using MarkerCount = WithSizes<Sizes{font: 14, weight: bold, color: white}, Field<Marker.count>>
using MarkerFace = When<is_of_second_marker,
    Boxed<Area{width: 18, height: 18, radius: 4, color: Rgb{r: 150, g: 44, b: 52}, border: Rgb{r: 255, g: 176, b: 172}, centered: true}, MarkerCount>,
    Boxed<Area{width: 18, height: 18, radius: 4, color: Rgb{r: 34, g: 78, b: 150}, border: Rgb{r: 168, g: 204, b: 255}, centered: true}, MarkerCount>
>

# over the models, which can cover the middle of an area
using PlaceMark = Layers<Ring<Circle{radius: 16, width: 6, color: Rgb{r: 20, g: 26, b: 34}}>, Ring<Circle{radius: 15, width: 4, color: Rgb{r: 134, g: 226, b: 140}}>>

# Where a whole unit can go, drawn over the models, since it can move to a
# square that it covers now. In the middle of its own models a click selects the
# model, and the right button moves the unit there.
fun unit_square_at(Game game, Int x, Int y) -> Pixel {!is_middle_of_mover(game, x, y)}:
    return square_at(game, x, y)

fun is_middle_of_mover(Game game, Int x, Int y) -> Bool:
    let unit = game.board.moving_unit.get()
    if unit >= game.board.units.size():
        return false
    for model in range(game.board.units[unit].models.size()):
        ref position = game.board.units[unit].models[model].position
        if is_placed(game, unit, model) and position.x.value == x and position.y.value == y:
            return true
    return false

fun move_unit_onto(Game game, Int unit, Int model) -> GameMoveTo {is_placed(game, unit, model)}:
    let out : GameMoveTo
    out.position = game.board.units[unit].models[model].position
    return out

fun charge_unit_onto(Game game, Int unit, Int model) -> GameChargeMoveTo {is_placed(game, unit, model)}:
    let out : GameChargeMoveTo
    out.position = game.board.units[unit].models[model].position
    return out

using Dot = Ring<Circle{radius: 3, color: Rgb{r: 126, g: 178, b: 134}}>
fun on_square(type A) -> type:
    return ActionSpotsAt<A, square_at, Dot>

using Table = Layers<
    Ground,
    Zones,
    Computed<terrain, Stacked<PlacedAt<area_at, Terrain>>>,
    Computed<columns, PlacedAt<column_at, ColumnLine>>,
    Computed<rows, PlacedAt<row_at, RowLine>>,
    Computed<objectives, PlacedAt<objective_at, When<is_in_terrain, TerrainMark, ObjectiveMark>>>,
    on_square(GameDeployAt),
    on_square(GamePlaceKaptinRedeploy),
    on_square(GameScoutSetupAt),
    on_square(GameIngressAt),
    on_square(GameShadowsIngressAt),
    on_square(GameSwiftIngressAt),
    on_square(GameShunterIngressAt),
    on_square(GamePlaceCastellansUnit),
    on_square(GamePlaceAt),
    on_square(GamePlaceReturnedModel),
    on_square(GameWaypoint),
    on_square(GameChargeWaypoint),
    on_square(GameMeleeWaypoint),
    on_square(GameDisembarkAt),
    on_square(GamePlaceDisembarkingModel),
    Computed<names, Stacked<PlacedAt<line_corner, NameLine>>>,
    Computed<halos, Stacked<PlacedAt<halo_at, HaloMark>>>,
    Field<Game.board, Field<Board.units, Stacked<PlacedAt<corner, Unmarked<Models>>>>>,
    ActionSpotsAt<GameMoveTo, unit_square_at, Dot>,
    ActionSpotsAt<GameChargeMoveTo, unit_square_at, Dot>,
    Computed<names, PlacedAt<name_at, UnitName>>,
    Computed<shown_markers, PlacedAt<marker_at, MarkerFace>>,
    Animation<GameRoll, shot_fired>,
    ActionSpotsAt<GameChooseArea, area_spot, PlaceMark>,
    ActionSpotsAt<GameChooseSite, objective_at, PlaceMark>,
    Computed<many_choices, Boxed<Area{padding: 24}, Wrap<910, Field<OrderButtons.list, List<ChoiceButton>>>>>
>

using Models = When<is_second_player,
    Field<Unit.models, EveryIndex<PlacedAt<model_at, SecondBase>>>,
    Field<Unit.models, EveryIndex<PlacedAt<model_at, FirstBase>>>
>

# Building an army has more orders than the panel has room for, and nothing is
# on the table yet.
const FEW = 14

fun many_choices(Game game) -> OrderButtons { game.board.units.empty() and button_orders(game).size() > FEW }:
    return choices(game)

fun few_choices(Game game) -> OrderButtons { !game.board.units.empty() or button_orders(game).size() <= FEW }:
    return choices(game)

# ---- the panel

using SideCard = Column<
    When<is_second,
        WithSizes<Sizes{weight: bold, color: Rgb{r: 255, g: 138, b: 138}}, Field<Side.name>>,
        WithSizes<Sizes{weight: bold, color: Rgb{r: 122, g: 176, b: 255}}, Field<Side.name>>
    >,
    WithSizes<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Field<Side.faction>>,
    Row<
        WithSizes<Sizes{font: 34, weight: bold}, Field<Side.points>>,
        WithSizes<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Column<Caption<"victory points">, Field<Side.commands>>>
    >,
    WithSizes<Sizes{font: 14, gap: 3, color: Rgb{r: 146, g: 156, b: 176}}, Column<
        WithSizes<Sizes{font: 16, weight: bold, color: Rgb{r: 226, g: 210, b: 160}}, Field<Side.primary>>,
        Field<Side.scored>,
        WithSizes<Sizes{font: 15, gap: 3, color: Rgb{r: 226, g: 210, b: 160}}, Field<Side.missions, List<Label<Text{}>>>>
    >>
>

# what the next decision is, with the dice and the attack it is about
using Decision = Column<
    Computed<advice, AdviceText>,
    Row<Computed<first_die, Die>, Computed<second_die, Die>>,
    WithSizes<Sizes{font: 16}, AttackText>
>

using AdviceCard = Boxed<Area{width: 384, padding: 14, radius: 10, color: Rgb{r: 34, g: 41, b: 55}}, Decision>

using Legend = Boxed<Area{padding: 8}, WithSizes<Sizes{font: 15, gap: 8, color: Rgb{r: 146, g: 156, b: 176}}, Row<
    Boxed<Area{padding: 5}, Dot>, Boxed<Area{width: 110}, Caption<"legal place">>,
    Boxed<Area{padding: 1}, Ring<Circle{radius: 8, width: 2, color: Rgb{r: 134, g: 226, b: 140}}>>, Boxed<Area{width: 150}, Caption<"can act, or acts">>,
    Boxed<Area{padding: 1}, Ring<Circle{radius: 8, width: 2, color: Rgb{r: 255, g: 190, b: 70}}>>, Boxed<Area{width: 150}, Caption<"can be a target">>,
    Caption<"Grey: dense terrain. Green: light. Colored border: objective. Square: marker. Lines: 4 inches.">
>>>

using Heading = Row<
    WithSizes<Sizes{font: 24, weight: bold}, Computed<turn_text, Small>>,
    WithSizes<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Boxed<Area{padding: 5}, Computed<turn_owner_text, Small>>>
>

using Die = Boxed<Area{width: 44, height: 44, radius: 9, color: Rgb{r: 240, g: 240, b: 234}, centered: true},
    WithSizes<Sizes{font: 30, weight: bold, color: Rgb{r: 24, g: 28, b: 38}}, Small>
>

using AdviceText = Column<
    WithSizes<Sizes{font: 22, weight: bold}, Field<Advice.title>>,
    Field<Advice.text, Paragraph<348>>
>

using AttackText = Column<
    Computed<attacker_text, Label<Text{prefix: "Attacker: "}>>,
    Computed<target_text, Label<Text{prefix: "Target: "}>>,
    Computed<attack_weapon, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, WeaponHeader>, WeaponRow>>
>

# the orders that are not on the table
using ChoiceButton = Framed<WithSizes<Sizes{font: 16}, Field<OrderButton.text>>>
using Orders = Computed<few_choices, Wrap<384, Field<OrderButtons.list, List<ChoiceButton>>>>

using WeaponRow = WithSizes<Sizes{gap: 4}, Row<
    Boxed<Area{width: 166}, Field<WeaponLine.name>>,
    Boxed<Area{width: 42}, Field<WeaponLine.reach>>,
    Boxed<Area{width: 24}, Field<WeaponLine.attacks>>,
    Boxed<Area{width: 30}, Field<WeaponLine.skill>>,
    Boxed<Area{width: 20}, Field<WeaponLine.strength>>,
    Boxed<Area{width: 24}, Field<WeaponLine.piercing>>,
    Boxed<Area{width: 18}, Field<WeaponLine.damage>>
>>

using WeaponHeader = WithSizes<Sizes{gap: 4}, Row<
    Boxed<Area{width: 166}, Caption<"Weapon">>,
    Boxed<Area{width: 42}, Caption<"range">>,
    Boxed<Area{width: 24}, Caption<"A">>,
    Boxed<Area{width: 30}, Caption<"hit">>,
    Boxed<Area{width: 20}, Caption<"S">>,
    Boxed<Area{width: 24}, Caption<"AP">>,
    Boxed<Area{width: 18}, Caption<"D">>
>>

using Stats = Row<
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"M">>, WithSizes<Sizes{weight: bold}, Field<UnitCard.movement>>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"T">>, WithSizes<Sizes{weight: bold}, Field<UnitCard.toughness>>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"Sv">>, WithSizes<Sizes{weight: bold}, Field<UnitCard.save>>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"W">>, WithSizes<Sizes{weight: bold}, Field<UnitCard.wounds>>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"Ld">>, WithSizes<Sizes{weight: bold}, Field<UnitCard.leadership>>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<WithSizes<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"OC">>, WithSizes<Sizes{weight: bold}, Field<UnitCard.control>>>>
>

using CardText = Column<
    When<is_of_second,
        WithSizes<Sizes{font: 20, weight: bold, color: Rgb{r: 255, g: 138, b: 138}}, Field<UnitCard.name>>,
        WithSizes<Sizes{font: 20, weight: bold, color: Rgb{r: 122, g: 176, b: 255}}, Field<UnitCard.name>>
    >,
    WithSizes<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Field<UnitCard.models>>,
    Stats,
    WithSizes<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, WithSizes<Sizes{font: 14}, WeaponHeader>>,
    WithSizes<Sizes{font: 16}, Field<UnitCard.weapons, List<WeaponRow>>>
>

# The marks would be on all of them, since the leader can always be selected.
using ReserveButton = Framed<Boxed<Area{width: 172}, WithSizes<Sizes{font: 16}, Computed<reserve_text, Small>>>>
using ReserveTitle = WithSizes<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"In reserve">>
using FirstReserves = Column<ReserveTitle, Field<Game.board, Field<Board.reserve_units, List<When<is_first_player, ReserveButton>>>>>
using SecondReserves = Column<ReserveTitle, Field<Game.board, Field<Board.reserve_units, List<When<is_second_player, ReserveButton>>>>>

using SideBox = When<first_decides,
    Boxed<Area{width: 187, padding: 12, radius: 10, color: Rgb{r: 28, g: 33, b: 43}, border: Rgb{r: 90, g: 150, b: 245}}, SideCard>,
    When<second_decides,
        Boxed<Area{width: 187, padding: 12, radius: 10, color: Rgb{r: 28, g: 33, b: 43}, border: Rgb{r: 230, g: 96, b: 100}}, SideCard>,
        Boxed<Area{width: 187, padding: 12, radius: 10, color: Rgb{r: 28, g: 33, b: 43}}, SideCard>
    >
>

using SidePanel = Column<
    Heading,
    Row<Computed<first_side, SideBox>, Computed<second_side, SideBox>>,
    AdviceCard,
    Orders,
    Unmarked<WithSizes<Sizes{gap: 6}, Row<
        Boxed<Area{width: 190}, When<first_has_reserves, FirstReserves>>,
        Boxed<Area{width: 187}, When<second_has_reserves, SecondReserves>>
    >>>
>

# beside the mouse, while it is over a model or a unit in reserve
using UnitTooltip = Tooltip<"looked", ComputedFor<unit_card,
    Boxed<Area{width: 384, padding: 14, radius: 10, color: Rgb{r: 28, g: 33, b: 43}, border: Rgb{r: 90, g: 102, b: 126}}, CardText>,
    Selected<"looked">>>

map scene_element:
    for<T, Int N> CheckedVector<T, N> -> T

# These make a CheckedVector `Listed`, as the lists of the library are. The window
# and the web page do not need it, but `--interpret=show` and `--fuzz-mode=ui` do:
# without it they show every field of every unit, and do not compile.
fun<T, Int N> element_count(CheckedVector<T, N> collection) -> Int:
    return collection.size()

fun<T, Int N, G, A, K, C, P> show_at(Screen<A> screen, G game, K widget, CheckedVector<T, N> collection, Int position, C path, P pending) -> Bool:
    return show_item(screen, game, widget, collection.get(position), position, path, pending)

fun<T, Int N, Q> number_of_element(CheckedVector<T, N> collection, Int position, Q selector) -> Int:
    return number_at(collection.get(position), selector)

fun<T, Int N> pixel_of_element(CheckedVector<T, N> collection, Int position, Int x, Int y):
    read_pixel(collection.get(position), x, y)

map to_theme:
    Game -> Theme<Colors{
        background: Rgb{r: 17, g: 20, b: 27},
        text: Rgb{r: 226, g: 230, b: 238},
        button: Rgb{r: 47, g: 56, b: 73},
        active: Rgb{r: 96, g: 126, b: 178},
        secondary: Rgb{r: 170, g: 130, b: 60},
        hover: Rgb{r: 240, g: 244, b: 255},
        selected: Rgb{r: 255, g: 255, b: 255}
    }>

# Everything here is drawn by a widget that is given to it, so these have no look of
# their own. RLC 0.6.1 needs to be told for `--interpret=show` and `--fuzz-mode=ui`:
# it compiles the look of a value also where a widget is given, and that of a Board
# is each field of the whole game.
map to_scene:
    Board -> Unseen
    Unit -> Unseen
    Model -> Unseen
    for<T, Int N> CheckedVector<T, N> -> Unseen

map to_scene:
    Game -> WithSizes<Sizes{font: 18, gap: 10, font_name: "Inter, Segoe UI, Helvetica Neue, Noto Sans, DejaVu Sans, Arial"}, Row<
        Column<
            Boxed<Area{padding: 24, radius: 12, color: Rgb{r: 28, g: 36, b: 34}}, Table>,
            Legend
        >,
        Boxed<Area{width: 384, height: 752}, SidePanel>,
        UnitTooltip
    >>

# ---- shots

# An attack of a ranged weapon, from the model that makes it to one of the
# models it can hit.
cls Shot:
    Pixel start
    Pixel end

# The rules roll one die for each attack to hit (core p.18). A weapon that hits
# without a roll rolls its first dice to wound, one for each hit (p.85).
fun rolls_shots(Game game) -> Bool:
    ref attack = game.board.attack_info
    if game.is_done() or attack.source.range() <= 0:
        return false
    if game.board.current_state.value == CurrentStateDescription::wound_roll.value:
        return attack.has_weapon_rule(game.board, WeaponRuleKind::torrent)
    return game.board.current_state.value == CurrentStateDescription::hit_roll.value

fun carries(Model model, Weapon weapon) -> Bool:
    for i in range(model.weapons.size()):
        if model.weapons[i].profile.value == weapon.value:
            return true
    return false

# The models of a unit on the table, only those with weapon when armed.
fun models_there(Game game, UnitID unit, Weapon weapon, Bool armed) -> Vector<Int>:
    let out : Vector<Int>
    if !is_on_table(game, unit.get()):
        return out
    ref models = game.board[unit].models
    for i in range(models.size()):
        if is_placed(game, unit.get(), i) and (!armed or carries(models[i], weapon)):
            out.append(i)
    return out

# The shot that a die decides. The rules roll the attacks of a unit together,
# without telling the models apart, so the ones that shoot and the ones that are
# shot at take turns.
fun shot_fired(Game game, GameRoll action) -> Shot {
    rolls_shots(game),
    models_there(game, game.board.attack_info.source_unit_id, Weapon::none, false).size() > 0,
    models_there(game, game.board.attack_info.target_unit_id, Weapon::none, false).size() > 0
}:
    ref attack = game.board.attack_info
    let shooters = models_there(game, attack.source_unit_id, attack.source, true)
    # the weapons of a unit in a transport are not on its model
    if shooters.empty():
        shooters = models_there(game, attack.source_unit_id, attack.source, false)
    let targets = models_there(game, attack.target_unit_id, attack.source, false)
    let die = game.board.shared_actions.collect_attack_dice.pool.total.value
    let shot : Shot
    shot.start = model_at(game, attack.source_unit_id.get(), shooters.get(die % shooters.size()))
    shot.end = model_at(game, attack.target_unit_id.get(), targets.get(die % targets.size()))
    return shot

map to_scene:
    Shot -> Layers<
        Lasts<350, Travels<Shot.start, Shot.end, Layers<Ring<Circle{radius: 5, color: Rgb{r: 20, g: 26, b: 34}}>, Ring<Circle{radius: 4, color: Rgb{r: 255, g: 226, b: 120}}>>>>,
        Lasts<150, Expands<Shot.start, Circle{radius: 10, width: 3, color: Rgb{r: 255, g: 226, b: 120}}>>,
        Delayed<350, Lasts<250, Expands<Shot.end, Circle{radius: 20, width: 4, color: Rgb{r: 255, g: 138, b: 60}}>>>
    >

map simulation_events:
    for<U, M> Game.board.units[U].models[M] -> Events<OnHover<Select<"looked">, U>, OnClick<ActionFrom<order_of_model>, U, M>, FirstLegal<OnRightClick<ActionFrom<move_unit_onto>, U, M>, OnRightClick<ActionFrom<charge_unit_onto>, U, M>>>
    for<I> Game.board.reserve_units[I] -> Events<OnHover<Select<"looked">, Add<I, Constant<RESERVE>>>, OnClick<ActionFrom<order_of_reserve>, I>>
    for<I> OrderButtons.list[I] -> OnClick<ActionFrom<chosen_order>, Get<I, OrderButton.number>>
