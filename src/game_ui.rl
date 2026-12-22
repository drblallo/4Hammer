# The interface of the game, which rlc-pygame shows in a window and the web
# target of CMakeLists.txt in a browser. See docs/pygame_ui.md of rlc.
#
#     rlc-pygame src/game_ui.rl -i src --player 1=random
#
# On the table, a click on a base gives the order that is legal for its unit,
# such as moving it or shooting at it with the selected one, and selects the
# unit otherwise.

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
    return square_pixel(game.board.units[unit].models[model].position)

# the first model of a unit, which stands for all of it
fun unit_at(Game game, Int unit) -> Pixel { has_model(game, unit, 0) }:
    return model_at(game, unit, 0)

fun name_at(Game game, Int unit) -> Pixel { has_model(game, unit, 0) }:
    let at = unit_at(game, unit)
    at.y = at.y - 24
    return at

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
    return "Round "s + to_string(game.board.current_round.value + 1) + ", turn of "s + player_name(game.board.current_player)

fun side_text(Game game, Bool player) -> String:
    let i = int(player)
    return player_name(player) + ": "s + to_string(game.board.score[i].value) + " points, "s + to_string(game.board.command_points[i].value) + " command points"s

fun first_side_text(Game game) -> String:
    return side_text(game, false)

fun second_side_text(Game game) -> String:
    return side_text(game, true)

# the value of the dice that can be kept or rolled again
fun rolled(Game game) -> String:
    if can game.board.current_pair_roll.keep_it(game.board, true):
        return to_string(game.board.current_pair_roll.result.value) + " and "s + to_string(game.board.current_pair_roll.result2.value)
    return to_string(game.board.current_roll.result.value)

# what the player has to do
fun advice(Game game) -> String:
    if can game.keep_it(true):
        let roll = "Roll"s
        if !(can game.board.current_pair_roll.keep_it(game.board, true)) and game.board.current_state.value != CurrentStateDescription::none.value:
            roll = readable(to_string(game.board.current_state))
        return roll + ": "s + rolled(game) + ". Keep it, or roll again?"s
    if can game.done_attaching():
        return "Attach leaders: right click a leader, then click its unit"s
    if can game.done_deploying():
        return "Deploy: click a unit in reserve, then a square"s
    if can game.end_move():
        return "Movement: click a unit, then a square"s
    if can game.end_shooting_phase():
        return "Shooting: click a unit, then its target"s
    if can game.end_charge():
        return "Charge: click a unit, then its target"s
    if can game.end_fight_step():
        return "Fight: click a unit, then its target"s
    if can game.nothing_to_deploy():
        return "Reserves: click a unit in reserve, then a square"s
    if can game.no_defensive_stratagem():
        return "Defend with a stratagem?"s
    if can game.no_offensive_stratagem():
        return "Attack with a stratagem?"s
    if game.board.current_state.value == CurrentStateDescription::select_weapon.value and can game.skip():
        return "Choose the weapon of model "s + to_string(game.board.attack.model.value + 1)
    return "Choose an order, or a place marked on the table"s

fun advice_text(Game game) -> String { !game.is_done() }:
    return player_name(game.board.current_decision_maker) + ". "s + advice(game)

# ---- units and weapons by name

fun is_second_player(Unit unit) -> Bool:
    return unit.owned_by_player1

fun unit_text(Unit unit) -> String:
    return readable(unit.name.value)

fun reserve_text(Unit unit) -> String:
    let models = to_string(unit.models.size()) + " models"s
    if unit.models.size() == 1:
        models = "1 model"s
    return player_name(unit.owned_by_player1) + ": "s + unit_text(unit) + ", "s + models

fun weapon_id(Int weapon) -> BInt<0, MAX_WEAPONS>:
    let id : BInt<0, MAX_WEAPONS>
    id.value = weapon
    return id

# The model that attacks is in the unit of attack_info, which differs from
# that of the attack while models fight on death.
fun can_use_weapon(Game game, Int weapon) -> Bool:
    return can game.select_weapon(weapon_id(weapon))

fun weapon_text(Game game, Int weapon) -> String:
    ref attacker = game.board.units[game.board.attack_info.source_unit_id.get()].models[game.board.attack.model.value]
    return readable(to_string(attacker.weapons[weapon]))

fun first_weapon(Game game) -> String { can_use_weapon(game, 0) }:
    return weapon_text(game, 0)

fun second_weapon(Game game) -> String { can_use_weapon(game, 1) }:
    return weapon_text(game, 1)

fun third_weapon(Game game) -> String { can_use_weapon(game, 2) }:
    return weapon_text(game, 2)

fun fourth_weapon(Game game) -> String { can_use_weapon(game, 3) }:
    return weapon_text(game, 3)

# ---- the table

# the radius of the base of a model, which is large enough to click
fun base_radius(Model model) -> Int:
    let radius = int(model.base_size_in_inches() * float(SQUARE) / 2.0 + 0.5)
    if radius < 6:
        return 6
    return radius

fun objectives(Game game) -> Vector<BoardPosition>:
    let out : Vector<BoardPosition>
    for position in game.board.get_objectives_locations():
        out.append(position)
    return out

fun objective_at(Game game, Int objective) -> Pixel:
    return square_pixel(objectives(game)[objective])

# The size of BOARD_WIDTH by BOARD_HEIGHT squares, which tests/test_ui.py
# checks. rlc does not compile constants inside of a Rectangle.
using Ground = Filled<Rectangle{width: 880, height: 600, color: Rgb{r: 58, g: 92, b: 58}}>
# three inches around an objective
using Objective = Ring<Circle{radius: 60, width: 2, color: Rgb{r: 214, g: 206, b: 140}}>

# the base of a model, with the wounds it has left
using WoundsLeft = Label<Text{method: "wounds_left"}>
using FirstBase = Disc<base_radius, Circle{color: Rgb{r: 137, g: 84, b: 176}}, WoundsLeft>
using SecondBase = Disc<base_radius, Circle{color: Rgb{r: 40, g: 132, b: 160}}, WoundsLeft>

# a text on the table, which is dark
using Name = Style<Sizes{color: Rgb{r: 240, g: 240, b: 230}}, Label<Text{}>>

# a text to click, drawn as a button
using TextButton = Framed<Label<Text{}>>

using Dot = Ring<Circle{radius: 4, color: white}>
using Own = Ring<Circle{radius: 18, width: 3, color: green}>
using Enemy = Ring<Circle{radius: 18, width: 3, color: red}>
using Chosen = Ring<Circle{radius: 12, width: 3, color: orange}>

fun on_square(type A) -> type:
    return ActionSpotsAt<A, square_at, Dot>

# nearly every base can be clicked, so they are not marked
using Table = Layers<
    Ground,
    Computed<objectives, PlacedAt<objective_at, Objective>>,
    on_square(GameMoveTo),
    on_square(GameDeployAt),
    on_square(GamePlaceAt),
    Field<"board", Field<"units", PlacedAt<corner, StackAtPoint, Unmarked<Models>>>>,
    Field<"board", Field<"units", PlacedAt<name_at, Computed<unit_text, Name>>>>,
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

using Weapons = Column<
    Computed<first_weapon, WithEvents<TextButton, OnClick<GameSelectWeapon, Constant<0>>>>,
    Computed<second_weapon, WithEvents<TextButton, OnClick<GameSelectWeapon, Constant<1>>>>,
    Computed<third_weapon, WithEvents<TextButton, OnClick<GameSelectWeapon, Constant<2>>>>,
    Computed<fourth_weapon, WithEvents<TextButton, OnClick<GameSelectWeapon, Constant<3>>>>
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

using Panel = Column<
    Computed<turn_text, Label<Text{}>>,
    Computed<first_side_text, Label<Text{}>>,
    Computed<second_side_text, Label<Text{}>>,
    Computed<advice_text, Label<Text{}>>,
    Weapons,
    Wrap<PANEL, Orders>,
    Titled<"Reserves", Field<"board", Field<"reserve_units", List<Computed<reserve_text, TextButton>>>>>
>

const PANEL = 460

# ---- where the arguments of the orders come from

map input:
    GameSelectTarget.source -> Selected<"unit">
    GameUseBestialBellow.unit -> Selected<"unit">

map to_scene:
    Game -> Style<Sizes{font: 18}, Row<Table, Panel>>

map simulation_events:
    for<U, M> Game.board.units[U].models[M] -> FirstLegal<
        OnClick<GameMoveUnit, U>,
        OnClick<GameOverwatch, U>,
        OnClick<GameUseHeroicIntervention, U>,
        OnClick<GameSelectOathOfMomentTarget, U>,
        OnClick<GameSelectNeuralDisruptionTarget, U>,
        OnClick<GameSelectTarget, Selected<"unit">, U>,
        OnClick<GameUseBestialBellow, Selected<"unit">, U>,
        OnClick<Select<"unit">, U>
    >
    for<I> Game.board.reserve_units[I] -> Events<
        FirstLegal<
            OnClick<GameAttackCharacter, I, Selected<"leader">>,
            OnClick<GameSelectUnit, I>,
            OnClick<GameSelectReserveUnit, I>
        >,
        OnRightClick<Select<"leader">, I>
    >
