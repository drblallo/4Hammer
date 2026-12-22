# The interface of the game, which rlc-pygame shows in a window and the web
# target of CMakeLists.txt in a browser. See docs/pygame_ui.md of rlc.
#
#     rlc-pygame src/game_ui.rl -i src --player 1=random
#
# On the table, a click on a base gives the order that is legal for its unit,
# such as moving it or shooting at it with the selected one, and selects the
# unit otherwise. The unit under the mouse is described beside the table.

import full_game
import ui.scene

# pixels for each inch of the table
const SQUARE = 20

cls Pixel:
    Int x
    Int y

fun square_pixel(BoardPosition position) -> Pixel:
    let at : Pixel
    at.x = position.x.value * SQUARE + (SQUARE / 2)
    at.y = position.y.value * SQUARE + (SQUARE / 2)
    return at

fun square_at(Game game, Int x, Int y) -> Pixel:
    return square_pixel(make_board_position(x, y))

# ---- where units and models are

fun has_model(Game game, Int unit, Int model) -> Bool:
    if unit < 0 or unit >= game.board.units.size():
        return false
    return model < game.board.units[unit].models.size()

fun model_at(Game game, Int unit, Int model) -> Pixel { has_model(game, unit, model) }:
    return shown_at(game.board.units[unit], model)

# The rules stop a line of models at the edge of the table, where several can
# share a position. Those are drawn in a file towards the middle.
fun shown_at(Unit unit, Int model) -> Pixel:
    ref models = unit.models
    let at = square_pixel(models[model].position)
    let before = 0
    for i in range(model):
        if models[i].position.x.value == models[model].position.x.value and models[i].position.y.value == models[model].position.y.value:
            before = before + 1
    let step = 2 * base_radius(models[model]) + 4
    if at.y > BOARD_HEIGHT * SQUARE / 2:
        step = step * -1
    at.y = at.y + before * step
    return at

# the first model of a unit, which stands for all of it
fun unit_at(Game game, Int unit) -> Pixel { has_model(game, unit, 0) }:
    return model_at(game, unit, 0)

# about the pixels of a letter of a name
const LETTER = 8
const NAME_HEIGHT = 15

fun half_width(Unit unit) -> Int:
    return unit_text(unit).size() * LETTER / 2

# Above the middle of the models of a unit, and inside the table: a unit at
# its upper edge has the name below.
fun name_over(Unit unit) -> Pixel:
    let left = BOARD_WIDTH * SQUARE
    let right = 0
    let top = BOARD_HEIGHT * SQUARE
    let bottom = 0
    for i in range(unit.models.size()):
        let at = shown_at(unit, i)
        left = min(left, at.x)
        right = max(right, at.x)
        top = min(top, at.y - base_radius(unit.models[i]))
        bottom = max(bottom, at.y + base_radius(unit.models[i]))
    let half = half_width(unit)
    let out : Pixel
    out.x = max(half, min((left + right) / 2, BOARD_WIDTH * SQUARE - half))
    out.y = top - 13
    if out.y < NAME_HEIGHT / 2:
        out.y = bottom + 13
    return out

# the name of a unit moves up while it covers that of an earlier one
fun name_at(Game game, Int unit) -> Pixel { has_model(game, unit, 0) }:
    let names : Vector<Pixel>
    for i in range(unit + 1):
        ref shown = game.board.units[i]
        let at = name_over(shown)
        let j = 0
        while j < i:
            let apart = half_width(shown) + half_width(game.board.units[j])
            let covers = !game.board.units[j].empty() and abs(names[j].x - at.x) < apart and abs(names[j].y - at.y) < NAME_HEIGHT
            if covers and at.y >= NAME_HEIGHT:
                at.y = names[j].y - NAME_HEIGHT
                j = 0
            else:
                j = j + 1
        names.append(at)
    return names[unit]

fun target_at(Game game, Int source, Int target) -> Pixel { has_model(game, target, 0) }:
    return unit_at(game, target)

fun attacker_at(Game game, Int model) -> Pixel { has_model(game, game.board.attack.source.get(), model) }:
    return model_at(game, game.board.attack.source.get(), model)

fun wounded_at(Game game, Int model) -> Pixel { has_model(game, game.board.attack_info.target_unit_id.get(), model) }:
    return model_at(game, game.board.attack_info.target_unit_id.get(), model)

# the units are drawn from the corner of the table, where their models are
fun corner(Game game, Int unit) -> Pixel:
    let at : Pixel
    return at

# ---- the texts beside the table

# "Captain storm bolter" for captain_storm_bolter
fun readable(String name) -> String:
    let out = ""s
    let i = 0
    while i < name.size():
        let c = name.get(i)
        if c == '_':
            c = ' '
        else if i == 0 and c >= 'a' and c <= 'z':
            c = c - byte(32)
        out.append(c)
        i = i + 1
    return out

fun player_name(Bool player) -> String:
    return "Player "s + to_string(int(player) + 1)

fun turn_text(Game game) -> String:
    if game.is_done():
        return "The battle is over"s
    if !has_armies(game):
        return "Choose the armies"s
    if game.board.units.empty() or can game.done_deploying():
        return "Before the battle"s
    return "Round "s + to_string(game.board.current_round.value + 1) + " of 5"s

# whose turn it is, which is not always who decides now
fun turn_owner_text(Game game) -> String { !game.is_done() and has_armies(game) and !game.board.units.empty() and !(can game.done_deploying()) }:
    return player_name(game.board.current_player) + "'s turn"s

fun has_armies(Game game) -> Bool:
    return !game.board.units.empty() or !game.board.reserve_units.empty()

# the part of the panel about one player
cls Side:
    String name
    String faction
    Int points
    String commands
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
    out.decides = !game.is_done() and game.board.current_decision_maker == player
    if has_armies(game):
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

fun advice(Game game) -> Advice { !game.is_done() }:
    let out : Advice
    let state = game.board.current_state.value
    if !has_armies(game):
        say(out, "Pick an army"s, "Each player leads one of the six armies."s)
    else if can game.keep_it(true):
        let roll = "Dice roll"s
        if rolls_pair(game):
            roll = "Two dice roll"s
        else if state != CurrentStateDescription::none.value:
            roll = readable(to_string(game.board.current_state))
        say(out, roll, "Keep the result, or roll again?"s)
    else if can game.done_attaching():
        say(out, "Attach leaders"s, "Click a leader in reserve, then the unit it joins."s)
    else if can game.done_deploying():
        say(out, "Deploy"s, "Click a unit in reserve, then a marked place on the table."s)
    else if can game.end_move():
        say(out, "Movement phase"s, "Click one of the circled units to move it."s)
    else if can game.end_shooting_phase():
        say(out, "Shooting phase"s, "Click one of your units, then the enemy to shoot at."s)
    else if can game.end_charge():
        say(out, "Charge phase"s, "Click one of your units, then the enemy to charge."s)
    else if can game.end_fight_step():
        say(out, "Fight phase"s, "Click one of your units, then an enemy next to it."s)
    else if can game.no_defensive_stratagem():
        say(out, "You are attacked"s, "Use a stratagem to defend the unit?"s)
    else if can game.no_offensive_stratagem():
        say(out, "Attack"s, "Use a stratagem or an ability for this attack?"s)
    else if can game.advance(true):
        say(out, "Move the unit"s, "An advance adds a die to the distance, but the unit can then only shoot assault weapons."s)
    else if can game.insane_bravery(true):
        say(out, "Battle-shock test"s, "Use Insane Bravery to pass it without rolling?"s)
    else if can game.use_shadow_in_the_warp(true):
        say(out, "Shadow in the Warp"s, "Unleash it now, once in the battle?"s)
    else if can game.use_gilded_spear(true):
        say(out, "The Gilded Spear"s, "Use the stratagem to move two inches more?"s)
    else if can game.use_predators_not_prey(true):
        say(out, "Predators, not prey"s, "Use the stratagem to escape without tests?"s)
    else if can game.select_ability(true):
        say(out, "Choose an ability"s, "Which one do the weapons of the unit gain?"s)
    else if can game.nothing_to_deploy():
        say(out, "Reinforcements"s, "Click a unit in reserve, then a marked place on the table."s)
    else if state == CurrentStateDescription::overwatch.value:
        say(out, "Overwatch"s, "Click a circled unit to shoot at the enemy that is moving."s)
    else if state == CurrentStateDescription::select_oath_of_moment_target.value:
        say(out, "Oath of Moment"s, "Click the enemy unit that your army swears to destroy."s)
    else if state == CurrentStateDescription::use_duty_and_honour.value:
        say(out, "Hold the ground"s, "Keep an objective you control also when nobody is near it?"s)
    else if state == CurrentStateDescription::allocate_wound.value:
        say(out, "Allocate the wound"s, "Click the circled model that suffers it."s)
    else if state == CurrentStateDescription::select_weapon.value and can game.skip():
        say(out, "Choose a weapon"s, "For model "s + to_string(game.board.attack.model.value + 1) + " of the unit that attacks."s)
    else if game.board.moving_unit.value != 0:
        say(out, "Move the unit"s, "Click a marked place on the table."s)
    else if chooses_model(game):
        say(out, "Choose a model"s, "Click the circled model that suffers the wounds."s)
    else if can game.skip():
        say(out, "Use an ability?"s, "Click a circled unit, or an order below."s)
    else:
        say(out, "Place the unit"s, "Click a marked place on the table."s)
    return out

fun chooses_model(Game game) -> Bool:
    for i in range(MAX_UNIT_MODELS):
        let id : ModelID
        id = i
        if can game.select_model(id):
            return true
    return false

# the dice that can be kept or rolled again
fun first_die(Game game) -> Int { can game.keep_it(true) }:
    if rolls_pair(game):
        return game.board.current_pair_roll.result.value
    return game.board.current_roll.result.value

fun second_die(Game game) -> Int { can game.keep_it(true) and rolls_pair(game) }:
    return game.board.current_pair_roll.result2.value

# ---- the attack that is being resolved

fun is_attacking(Game game) -> Bool:
    if game.is_done():
        return false
    let state = game.board.current_state.value
    if state >= CurrentStateDescription::hit_roll.value and state <= CurrentStateDescription::select_weapon.value:
        return true
    return can game.no_defensive_stratagem() or can game.no_offensive_stratagem()

fun exists(Game game, UnitID unit) -> Bool:
    return has_model(game, unit.get(), 0)

fun attacker_text(Game game) -> String { is_attacking(game) and exists(game, game.board.attack_info.source_unit_id) }:
    return unit_text(game.board[game.board.attack_info.source_unit_id])

fun target_text(Game game) -> String { is_attacking(game) and exists(game, game.board.attack_info.target_unit_id) }:
    return unit_text(game.board[game.board.attack_info.target_unit_id])

# the weapon that rolls
fun attack_weapon(Game game) -> WeaponLine { is_attacking(game) and game.board.current_state.value != CurrentStateDescription::none.value and game.board.current_state.value != CurrentStateDescription::select_weapon.value }:
    return weapon_line(game.board.attack_info.source)

# A circle under a model of a unit that acts now.
cls Halo:
    Pixel at
    Int radius
    Bool is_target

fun append_halos(Game game, Int unit, Bool is_target, Vector<Halo> out):
    if !has_model(game, unit, 0):
        return
    ref models = game.board.units[unit].models
    for i in range(models.size()):
        let halo : Halo
        halo.at = shown_at(game.board.units[unit], i)
        halo.radius = base_radius(models[i]) + 5
        halo.is_target = is_target
        out.append(halo)

fun halos(Game game) -> Vector<Halo>:
    let out : Vector<Halo>
    if is_attacking(game):
        append_halos(game, game.board.attack_info.source_unit_id.get(), false, out)
        append_halos(game, game.board.attack_info.target_unit_id.get(), true, out)
    else:
        append_halos(game, game.board.moving_unit.value - 1, false, out)
    return out

fun halo_at(Game game, Int halo) -> Pixel:
    return halos(game)[halo].at

fun halo_radius(Halo halo) -> Int:
    return halo.radius

fun is_target(Halo halo) -> Bool:
    return halo.is_target

# ---- units and weapons by name

fun is_second_player(Unit unit) -> Bool:
    return unit.owned_by_player1

# "Captain Octavius" for captain_octavius
fun unit_text(Unit unit) -> String:
    return titled(unit.name.value)

fun titled(String name) -> String:
    let out = readable(name)
    for i in range(out.size() - 1):
        let c = out.get(i + 1)
        if out.get(i) == ' ' and c >= 'a' and c <= 'z':
            out.get(i + 1) = c - byte(32)
    return out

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

fun stat_text(Stat stat) -> String:
    if stat is Dice:
        return "D"s + to_string(stat.value)
    if stat is LinearlyDistributedInt<0, 20>:
        return to_string(stat.value)
    return ""s

# a weapon as a line of a table
cls WeaponLine:
    String name
    String reach
    String attacks
    String skill
    String strength
    String piercing
    String damage

fun weapon_line(Weapon weapon) -> WeaponLine:
    let out : WeaponLine
    out.name = readable(to_string(weapon))
    out.reach = to_string(weapon.range()) + "\""s
    if weapon.range() == 0:
        out.reach = "melee"s
    out.attacks = stat_text(weapon.attacks())
    out.skill = to_string(weapon.skill()) + "+"s
    if weapon.skill() == 0:
        out.skill = "auto"s
    out.strength = to_string(weapon.strenght())
    out.piercing = to_string(weapon.penetration())
    out.damage = stat_text(weapon.damage())
    return out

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
    return has_model(game, looked, 0)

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
            let weapon = unit.models[i].weapons[j]
            let known = false
            for k in range(seen.size()):
                known = known or seen[k] == weapon.value
            if !known:
                seen.append(weapon.value)
                out.weapons.append(weapon_line(weapon))
    return out

fun is_of_second(UnitCard card) -> Bool:
    return card.second


fun weapon_id(Int weapon) -> BInt<0, MAX_WEAPONS>:
    let id : BInt<0, MAX_WEAPONS>
    id.value = weapon
    return id

# The model that attacks is in the unit of attack_info, which differs from
# that of the attack while models fight on death.
fun can_use_weapon(Game game, Int weapon) -> Bool:
    return can game.select_weapon(weapon_id(weapon))

fun chooses_weapon(Game game) -> Bool:
    return can_use_weapon(game, 0) or can_use_weapon(game, 1) or can_use_weapon(game, 2) or can_use_weapon(game, 3)

fun weapon_of(Game game, Int weapon) -> WeaponLine:
    ref attacker = game.board.units[game.board.attack_info.source_unit_id.get()].models[game.board.attack.model.value]
    return weapon_line(attacker.weapons[weapon])

fun first_weapon(Game game) -> WeaponLine { can_use_weapon(game, 0) }:
    return weapon_of(game, 0)

fun second_weapon(Game game) -> WeaponLine { can_use_weapon(game, 1) }:
    return weapon_of(game, 1)

fun third_weapon(Game game) -> WeaponLine { can_use_weapon(game, 2) }:
    return weapon_of(game, 2)

fun fourth_weapon(Game game) -> WeaponLine { can_use_weapon(game, 3) }:
    return weapon_of(game, 3)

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

cls Objective:
    BoardPosition position
    # -1 for nobody
    Int controller

fun objectives(Game game) -> Vector<Objective>:
    let out : Vector<Objective>
    for position in game.board.get_objectives_locations():
        let objective : Objective
        objective.position = position
        objective.controller = game.board.get_objective_controller(position.x.value, position.y.value)
        out.append(objective)
    return out

fun objective_at(Game game, Int objective) -> Pixel:
    return square_pixel(objectives(game)[objective].position)

fun is_of_first_player(Objective objective) -> Bool:
    return objective.controller == 0

fun is_of_second_player(Objective objective) -> Bool:
    return objective.controller == 1

# lines every four inches, to judge distances
fun columns(Game game) -> Vector<Int>:
    let out : Vector<Int>
    for i in range(BOARD_WIDTH / 4 - 1):
        out.append(i)
    return out

fun rows(Game game) -> Vector<Int>:
    let out : Vector<Int>
    for i in range(BOARD_HEIGHT / 4):
        out.append(i)
    return out

fun column_at(Game game, Int column) -> Pixel:
    let at : Pixel
    at.x = (column + 1) * 4 * SQUARE
    at.y = BOARD_HEIGHT * SQUARE / 2
    return at

fun row_at(Game game, Int row) -> Pixel:
    let at : Pixel
    at.x = BOARD_WIDTH * SQUARE / 2
    at.y = (row + 1) * 4 * SQUARE
    return at

# ---- colors and texts

# The first player is blue and the second one red, everywhere.

using Small = Label<Text{}>

# The size of BOARD_WIDTH by BOARD_HEIGHT squares, which tests/test_ui.py
# checks. rlc does not compile constants inside of a Rectangle.
using Ground = Filled<Rectangle{width: 880, height: 600, color: Rgb{r: 41, g: 58, b: 50}}>
using ColumnLine = Filled<Rectangle{width: 1, height: 600, color: Rgb{r: 50, g: 70, b: 60}}>
using RowLine = Filled<Rectangle{width: 880, height: 1, color: Rgb{r: 50, g: 70, b: 60}}>

# three inches around an objective, in the color of who controls it
using ObjectiveMark = When<is_of_first_player,
    Layers<Ring<Circle{radius: 60, color: Rgb{r: 43, g: 66, b: 84}}>, Ring<Circle{radius: 60, width: 2, color: Rgb{r: 66, g: 135, b: 235}}>>,
    When<is_of_second_player,
        Layers<Ring<Circle{radius: 60, color: Rgb{r: 77, g: 57, b: 57}}>, Ring<Circle{radius: 60, width: 2, color: Rgb{r: 214, g: 78, b: 84}}>>,
        Layers<Ring<Circle{radius: 60, color: Rgb{r: 56, g: 72, b: 58}}>, Ring<Circle{radius: 60, width: 2, color: Rgb{r: 168, g: 160, b: 112}}>>
    >
>

# the base of a model, with the wounds it has left
using WoundsLeft = Style<Sizes{font: 16, weight: bold, color: white}, Label<Text{method: "wounds_left"}>>
using FirstBase = Disc<rim_radius, Circle{color: Rgb{r: 14, g: 24, b: 44}}, Disc<base_radius, Circle{color: Rgb{r: 52, g: 112, b: 205}}, WoundsLeft>>
using SecondBase = Disc<rim_radius, Circle{color: Rgb{r: 44, g: 14, b: 18}}, Disc<base_radius, Circle{color: Rgb{r: 190, g: 62, b: 70}}, WoundsLeft>>

using HaloMark = When<is_target,
    Disc<halo_radius, Circle{color: Rgb{r: 255, g: 190, b: 70}}, Unseen>,
    Disc<halo_radius, Circle{color: Rgb{r: 134, g: 226, b: 140}}, Unseen>
>

using UnitName = When<is_second_player,
    Style<Sizes{font: 15, weight: bold, color: Rgb{r: 255, g: 176, b: 172}}, Computed<unit_text, Small>>,
    Style<Sizes{font: 15, weight: bold, color: Rgb{r: 168, g: 204, b: 255}}, Computed<unit_text, Small>>
>

using Dot = Ring<Circle{radius: 3, color: Rgb{r: 126, g: 178, b: 134}}>
using Own = Ring<Circle{radius: 21, width: 3, color: Rgb{r: 134, g: 226, b: 140}}>
using Enemy = Ring<Circle{radius: 21, width: 3, color: Rgb{r: 255, g: 190, b: 70}}>
using Chosen = Ring<Circle{radius: 21, width: 3, color: Rgb{r: 255, g: 190, b: 70}}>

fun on_square(type A) -> type:
    return ActionSpotsAt<A, square_at, Dot>

# nearly every base can be clicked, so they are not marked
using Table = Layers<
    Ground,
    Computed<columns, PlacedAt<column_at, ColumnLine>>,
    Computed<rows, PlacedAt<row_at, RowLine>>,
    Computed<objectives, PlacedAt<objective_at, ObjectiveMark>>,
    on_square(GameMoveTo),
    on_square(GameDeployAt),
    on_square(GamePlaceAt),
    Computed<halos, PlacedAt<halo_at, StackAtPoint, HaloMark>>,
    Field<"board", Field<"units", PlacedAt<corner, StackAtPoint, Unmarked<Models>>>>,
    Field<"board", Field<"units", PlacedAt<name_at, UnitName>>>,
    ActionSpotsAt<GameMoveUnit, unit_at, Own>,
    ActionSpotsAt<GameOverwatch, unit_at, Own>,
    ActionSpotsAt<GameUseHeroicIntervention, unit_at, Own>,
    ActionSpotsAt<GameSelectTarget, target_at, Enemy>,
    ActionSpotsAt<GameUseBestialBellow, target_at, Enemy>,
    ActionSpotsAt<GameSelectOathOfMomentTarget, unit_at, Enemy>,
    ActionSpotsAt<GameSelectNeuralDisruptionTarget, unit_at, Enemy>,
    ActionSpotsAt<GameSelectModel, attacker_at, Chosen>,
    ActionSpotsAt<GameAllocateWound, wounded_at, Chosen>
>

using Models = When<is_second_player,
    Field<"models", PlacedAt<model_at, EveryIndex, SecondBase>>,
    Field<"models", PlacedAt<model_at, EveryIndex, FirstBase>>
>

# ---- the panel

using SideCard = Column<
    When<is_second,
        Style<Sizes{weight: bold, color: Rgb{r: 255, g: 138, b: 138}}, Field<"name">>,
        Style<Sizes{weight: bold, color: Rgb{r: 122, g: 176, b: 255}}, Field<"name">>
    >,
    Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Field<"faction">>,
    Row<
        Style<Sizes{font: 34, weight: bold}, Field<"points">>,
        Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Column<Caption<"victory points">, Field<"commands">>>
    >
>

# what the next decision is, with the dice and the attack it is about
using Decision = Column<
    Computed<advice, AdviceText>,
    Row<Computed<first_die, Die>, Computed<second_die, Die>>,
    Style<Sizes{font: 16}, AttackText>
>

using AdviceCard = Boxed<Area{width: 384, padding: 14, radius: 10, color: Rgb{r: 34, g: 41, b: 55}}, Decision>

using Legend = Boxed<Area{padding: 8}, Style<Sizes{font: 15, gap: 8, color: Rgb{r: 146, g: 156, b: 176}}, Row<
    Boxed<Area{padding: 5}, Dot>, Boxed<Area{width: 150}, Caption<"legal place">>,
    Boxed<Area{padding: 1}, Ring<Circle{radius: 8, width: 2, color: Rgb{r: 134, g: 226, b: 140}}>>, Boxed<Area{width: 150}, Caption<"unit that acts">>,
    Boxed<Area{padding: 1}, Ring<Circle{radius: 8, width: 2, color: Rgb{r: 255, g: 190, b: 70}}>>, Boxed<Area{width: 110}, Caption<"target">>,
    Caption<"On a base: wounds left. Table lines: every 4 inches.">
>>>

using Heading = Row<
    Style<Sizes{font: 24, weight: bold}, Computed<turn_text, Small>>,
    Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Boxed<Area{padding: 5}, Computed<turn_owner_text, Small>>>
>

using Die = Boxed<Area{width: 44, height: 44, radius: 9, color: Rgb{r: 240, g: 240, b: 234}, centered: true},
    Style<Sizes{font: 30, weight: bold, color: Rgb{r: 24, g: 28, b: 38}}, Small>
>

using AdviceText = Column<
    Style<Sizes{font: 22, weight: bold}, Field<"title">>,
    Field<"text", Paragraph<348>>
>

using AttackText = Column<
    Computed<attacker_text, Label<Text{prefix: "Attacker: "}>>,
    Computed<target_text, Label<Text{prefix: "Target: "}>>,
    Computed<attack_weapon, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, WeaponHeader>, WeaponRow>>
>
using Orders = LegalButtons<
    GamePickStrikeForceOctavious, GamePickInsidiousInfiltrators, GamePickZarkanDeamonkin,
    GamePickMorgrimButcha, GamePickTristeanGildedBlade, GamePickVengefulBrethren,
    GameDoneAttaching, GameDoneDeploying, GameNothingToDeploy,
    GameEndMove, GameEndShootingPhase, GameEndCharge, GameEndFightStep, GameSkip,
    GameKeepIt, GameAdvance, GameInsaneBravery,
    GameNoDefensiveStratagem, GameToughAsSquigHide, GameUseGeneWroughtResiliance,
    GameUseDaemonicFervour, GameUseUnyielding,
    GameNoOffensiveStratagem, GameUseVeteranInstincts, GameUseDarkPact, GameSelectAbility,
    GameUseSwiftKill, GameUseVindictiveStrategy, GameUseSacrificialDagger,
    GameUseDacataraiStance, GameUseRendaxStance, GameUseViolentUnbidding,
    GameUseOverawingMagnificence, GameUseDutyAndHonour, GameUsePheromoneTrail,
    GameUseShadowInTheWarp, GameUseGildedSpear, GameUsePredatorsNotPrey
>

using WeaponRow = Style<Sizes{gap: 4}, Row<
    Boxed<Area{width: 166}, Field<"name">>,
    Boxed<Area{width: 42}, Field<"reach">>,
    Boxed<Area{width: 24}, Field<"attacks">>,
    Boxed<Area{width: 30}, Field<"skill">>,
    Boxed<Area{width: 20}, Field<"strength">>,
    Boxed<Area{width: 24}, Field<"piercing">>,
    Boxed<Area{width: 18}, Field<"damage">>
>>

using WeaponHeader = Style<Sizes{gap: 4}, Row<
    Boxed<Area{width: 166}, Caption<"Weapon">>,
    Boxed<Area{width: 42}, Caption<"range">>,
    Boxed<Area{width: 24}, Caption<"A">>,
    Boxed<Area{width: 30}, Caption<"hit">>,
    Boxed<Area{width: 20}, Caption<"S">>,
    Boxed<Area{width: 24}, Caption<"AP">>,
    Boxed<Area{width: 18}, Caption<"D">>
>>

using Stats = Row<
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"M">>, Style<Sizes{weight: bold}, Field<"movement">>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"T">>, Style<Sizes{weight: bold}, Field<"toughness">>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"Sv">>, Style<Sizes{weight: bold}, Field<"save">>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"W">>, Style<Sizes{weight: bold}, Field<"wounds">>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"Ld">>, Style<Sizes{weight: bold}, Field<"leadership">>>>,
    Boxed<Area{width: 50, padding: 5, radius: 6, color: Rgb{r: 38, g: 45, b: 58}, centered: true}, Column<Style<Sizes{font: 14, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"OC">>, Style<Sizes{weight: bold}, Field<"control">>>>
>

using CardText = Column<
    When<is_of_second,
        Style<Sizes{font: 20, weight: bold, color: Rgb{r: 255, g: 138, b: 138}}, Field<"name">>,
        Style<Sizes{font: 20, weight: bold, color: Rgb{r: 122, g: 176, b: 255}}, Field<"name">>
    >,
    Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Field<"models">>,
    Stats,
    Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Style<Sizes{font: 14}, WeaponHeader>>,
    Style<Sizes{font: 16}, Field<"weapons", List<WeaponRow>>>
>

# The marks would be on all of them, since the leader can always be selected.
using ReserveButton = Framed<Boxed<Area{width: 172}, Style<Sizes{font: 16}, Computed<reserve_text, Small>>>>
using ReserveTitle = Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Caption<"In reserve">>
using FirstReserves = Column<ReserveTitle, Field<"board", Field<"reserve_units", List<When<is_first_player, ReserveButton>>>>>
using SecondReserves = Column<ReserveTitle, Field<"board", Field<"reserve_units", List<When<is_second_player, ReserveButton>>>>>

# without a gap in the panel while no weapon can be chosen
using Weapons = When<chooses_weapon, Column<
    Style<Sizes{font: 16, color: Rgb{r: 146, g: 156, b: 176}}, Style<Sizes{font: 14}, WeaponHeader>>,
    Computed<first_weapon, WithEvents<Framed<Style<Sizes{font: 16}, WeaponRow>>, OnClick<GameSelectWeapon, Constant<0>>>>,
    Computed<second_weapon, WithEvents<Framed<Style<Sizes{font: 16}, WeaponRow>>, OnClick<GameSelectWeapon, Constant<1>>>>,
    Computed<third_weapon, WithEvents<Framed<Style<Sizes{font: 16}, WeaponRow>>, OnClick<GameSelectWeapon, Constant<2>>>>,
    Computed<fourth_weapon, WithEvents<Framed<Style<Sizes{font: 16}, WeaponRow>>, OnClick<GameSelectWeapon, Constant<3>>>>
>>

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
    Weapons,
    Wrap<384, Orders>,
    Unmarked<Style<Sizes{gap: 6}, Row<
        Boxed<Area{width: 190}, When<first_has_reserves, FirstReserves>>,
        Boxed<Area{width: 187}, When<second_has_reserves, SecondReserves>>
    >>>,
    ComputedFor<unit_card, Boxed<Area{width: 384, padding: 14, radius: 10, color: Rgb{r: 28, g: 33, b: 43}}, CardText>, Selected<"looked">>
>

# ---- where the arguments of the orders come from

map input:
    GameSelectTarget.source -> Selected<"unit">
    GameUseBestialBellow.unit -> Selected<"unit">

# what the buttons say

fun yes_no(Bool value, String yes, String no) -> String:
    if value:
        return yes
    return no

fun keep_text(GameKeepIt order) -> String:
    return yes_no(order.do_it, "Keep it"s, "Roll again"s)

fun advance_text(GameAdvance order) -> String:
    return yes_no(order.do_it, "Advance"s, "Normal move"s)

fun bravery_text(GameInsaneBravery order) -> String:
    return yes_no(order.do_it, "Pass the test (1 command)"s, "Roll for it"s)

fun ability_text(GameSelectAbility order) -> String:
    return yes_no(order.use_letal_hits, "Lethal hits"s, "Sustained hits"s)

fun shadow_text(GameUseShadowInTheWarp order) -> String:
    return yes_no(order.do_it, "Unleash the shadow"s, "Not now"s)

fun spear_text(GameUseGildedSpear order) -> String:
    return yes_no(order.do_it, "Use the Gilded Spear"s, "Not now"s)

fun predators_text(GameUsePredatorsNotPrey order) -> String:
    return yes_no(order.do_it, "Escape without tests"s, "Take the tests"s)

fun objective_name(Int objective) -> String:
    return ["left"s, "right"s, "upper"s, "lower"s][objective]

fun honour_text(GameUseDutyAndHonour order) -> String:
    return "Hold the "s + objective_name(order.objective.value) + " objective"s

fun trail_text(GameUsePheromoneTrail order) -> String:
    return "Mark the "s + objective_name(order.phero_objective.value) + " objective"s

map button_face:
    GamePickStrikeForceOctavious -> Caption<"Strike Force Octavius">
    GamePickInsidiousInfiltrators -> Caption<"Insidious Infiltrators">
    GamePickZarkanDeamonkin -> Caption<"Zarkan's Daemonkin">
    GamePickMorgrimButcha -> Caption<"Morgrim's Butchas">
    GamePickTristeanGildedBlade -> Caption<"Tristraen's Gilded Blade">
    GamePickVengefulBrethren -> Caption<"Vengeful Brethren">
    GameDoneAttaching -> Caption<"Done attaching">
    GameDoneDeploying -> Caption<"Done deploying">
    GameNothingToDeploy -> Caption<"Nothing more to deploy">
    GameEndMove -> Caption<"End the movement phase">
    GameEndShootingPhase -> Caption<"End the shooting phase">
    GameEndCharge -> Caption<"End the charge phase">
    GameEndFightStep -> Caption<"End the fight step">
    GameSkip -> Caption<"Skip">
    GameNoDefensiveStratagem -> Caption<"No stratagem">
    GameNoOffensiveStratagem -> Caption<"No stratagem">
    GameKeepIt -> Computed<keep_text, Label<Text{}>>
    GameAdvance -> Computed<advance_text, Label<Text{}>>
    GameInsaneBravery -> Computed<bravery_text, Label<Text{}>>
    GameSelectAbility -> Computed<ability_text, Label<Text{}>>
    GameUseShadowInTheWarp -> Computed<shadow_text, Label<Text{}>>
    GameUseGildedSpear -> Computed<spear_text, Label<Text{}>>
    GameUsePredatorsNotPrey -> Computed<predators_text, Label<Text{}>>
    GameUseDutyAndHonour -> Computed<honour_text, Label<Text{}>>
    GameUsePheromoneTrail -> Computed<trail_text, Label<Text{}>>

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

map to_scene:
    Game -> Style<Sizes{font: 18, gap: 10, face: "Inter, Segoe UI, Helvetica Neue, Noto Sans, DejaVu Sans, Arial"}, Row<
        Column<
            Boxed<Area{padding: 24, radius: 12, color: Rgb{r: 28, g: 36, b: 34}}, Table>,
            Legend
        >,
        Boxed<Area{width: 384, height: 700}, SidePanel>
    >>

map simulation_events:
    for<U, M> Game.board.units[U].models[M] -> Events<OnHover<Select<"looked">, U>, FirstLegal<
        OnClick<GameMoveUnit, U>,
        OnClick<GameOverwatch, U>,
        OnClick<GameUseHeroicIntervention, U>,
        OnClick<GameSelectOathOfMomentTarget, U>,
        OnClick<GameSelectNeuralDisruptionTarget, U>,
        OnClick<GameSelectTarget, Selected<"unit">, U>,
        OnClick<GameUseBestialBellow, Selected<"unit">, U>,
        OnClick<Select<"unit">, U>
    >>
    for<I> Game.board.reserve_units[I] -> Events<
        FirstLegal<
            OnClick<GameAttackCharacter, I, Selected<"leader">>,
            OnClick<GameSelectUnit, I>,
            OnClick<GameSelectReserveUnit, I>,
            OnClick<Select<"leader">, I>
        >,
        OnHover<Select<"looked">, Add<I, Constant<RESERVE>>>
    >
