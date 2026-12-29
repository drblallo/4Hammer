import rules
import battle_layouts
import game_utils

# a whole game, including army selection
@classes
act play() -> Game:
    frm board : Board
    board.shared_actions.pick_army = pick_army(board, false)
    subaction*(board) board.shared_actions.pick_army
    board.shared_actions.pick_army = pick_army(board, true)
    subaction*(board) board.shared_actions.pick_army
    # Each army takes a force disposition that its detachments allow. The two
    # decide the primary missions, and the layouts to choose from.
    # https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/#Warhammer-Event-Mission-Sequence
    frm choosing : BInt<0, 3>
    while choosing.value < 2:
        board.current_decision_maker = bool(choosing.value)
        act choose_disposition(ForceDisposition disposition) {can_choose_disposition(board, bool(choosing.value), disposition)}
        board.missions.primary[choosing.value].disposition = disposition
        choosing = choosing + 1
    assign_primary_missions(board)
    board.current_decision_maker = board.starting_player
    act choose_layout(frm LayoutLetter letter)
    set_up_layout(board, battlefield_of(board.missions.primary[0].disposition, board.missions.primary[1].disposition), letter)
    board.missions.enabled = true
    frm mission_player = board.starting_player
    frm mission_choice = select_secondaries(board, mission_player)
    subaction*(board) mission_choice
    mission_choice = select_secondaries(board, !mission_player)
    subaction*(board) mission_choice
    subaction*(board) battle = battle(board)


fun score(Game g, Int player_id) -> Float:
    return float(g.board.score[player_id].value - g.board.score[1-player_id].value)

fun get_current_player(Game g) -> Int:
    return default_get_current_player(g)

fun log_alive_models_player1(Game g) -> Int:
    return g.board.count_models(0)

fun log_alive_models_player2(Game g) -> Int:
    return g.board.count_models(1)

fun get_num_players() -> Int:
    return 2

fun max_game_lenght() -> Int:
    return 5000

fun pretty_print(Game game):
    print_indented(game)

# Host presentation only: source labels are finite state; allocate their text
# when a host displays the current choice, never during effect registration.
fun<T> pretty_string(Board b, T obj) -> String:
    if obj is GamePickMorgrimButcha:
        return "Orks (current units)"s
    if obj is GameChooseSourceEvent:
        if obj.event.value < b.active_source_events.size():
            return source_label_text(b.source_instances[b.active_source_events[obj.event.value].source.value].label.value)
    if obj is GameChooseMovementSource:
        if obj.event.value < b.active_source_events.size():
            return source_label_text(b.source_instances[b.active_source_events[obj.event.value].source.value].label.value)
    if obj is GameChooseWindowSource:
        if obj.event.value < b.active_source_events.size():
            return source_label_text(b.source_instances[b.active_source_events[obj.event.value].source.value].label.value)
    if obj is GameSelectWeapon:
        if !(b.get_current_attacking_model().weapons.size() > obj.weapon_id.value):
            return to_string(obj)
        return to_string(b.get_current_attacking_model().weapons[obj.weapon_id.value].profile)
    if obj is GameChooseAttackWeapon:
        if obj.weapon.value < b.attack.declarations.size():
            return to_string(b.attack.declarations[obj.weapon.value].weapon)
    return to_string(obj)

# Never called: it instantiates the templates that the wrappers export.
fun gen_methods():
    let x : Vector<Bool>
    let action : AnyGameAction
    let board : Board
    for alternative of action:
        pretty_string(board, alternative)
    pretty_string(board, action)
    let profile = make_tantus()
    to_string(Weapon::captain_storm_bolter)
    to_string(Profile::captain_octavius)
    profile.models.size()
    to_string(profile)
    to_string(profile.models[0])
    print(profile)
    to_string(action)
    print(action)
    to_string(enumerate(action))
    to_string(true)
    to_string(CurrentStateDescription::none)
    print(enumerate(action))
