import rules
import battle_layouts
import game_utils

# a whole game, including army selection
@classes
act play() -> Game:
    frm board : Board
    # Preserve the old playable mission only as an explicit fixture (p.52);
    # real mission scoring/layout must be supplied in task 17.
    board.mission_scoring = MissionScoringMode::legacy_four_markers
    board.shared_actions.pick_army = pick_army(board, false)
    subaction*(board) board.shared_actions.pick_army
    board.shared_actions.pick_army = pick_army(board, true)
    subaction*(board) board.shared_actions.pick_army
    # The force dispositions of the armies decide the layouts to choose from,
    # but the armies do not record theirs yet, so any of the fifteen pairs can
    # be played.
    # https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/#Determine-a-Layout
    board.current_decision_maker = board.starting_player
    act choose_battlefield(frm Battlefield battlefield)
    act choose_layout(frm LayoutLetter letter)
    set_up_layout(board, battlefield, letter)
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

