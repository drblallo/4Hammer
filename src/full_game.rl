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

