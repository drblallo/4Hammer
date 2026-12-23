# The 45 terrain layouts of the Warhammer Event Companion, three for each pair
# of force dispositions: the deployment map, the terrain areas and the
# objectives of each. The corners were measured on the published pictures and
# are on whole inches, like the models. Every layout looks the same from both
# sides, so most of its parts are given once. The attacker is at the top.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/#Terrain-Layouts
import board

enum AreaKind:
    dense
    light
    dense_and_light

enum ObjectiveKind:
    home
    expansion
    central

fun place_area(Board board, TerrainArea area, AreaKind kind, Int joined):
    area.dense = kind.value != AreaKind::light.value
    area.light = kind.value != AreaKind::dense.value
    area.joined = joined
    assert(valid_terrain_area(area), "invalid area in a layout")
    board.terrain_areas.append(area)

# the area, and the one that the opponent sees in its place
fun place_two_areas(Board board, TerrainArea area, AreaKind kind, Int joined, Int opposite_joined):
    place_area(board, area, kind, joined)
    let opposite = area
    for corner in range(4):
        opposite.set_corner(corner, BOARD_WIDTH - area.corners[corner].x.value, BOARD_HEIGHT - area.corners[corner].y.value)
    place_area(board, opposite, kind, opposite_joined)

# The home objective of the attacker, who is the second player, comes first.
fun place_two_objectives(Board board, Int x, Int y, ObjectiveKind kind):
    let first = ObjectiveHome::none
    let second = ObjectiveHome::none
    if kind.value == ObjectiveKind::home.value:
        first = ObjectiveHome::army_1
        second = ObjectiveHome::army_0
    let expansion = kind.value == ObjectiveKind::expansion.value
    board.place_objective(make_board_position(x, y), first, expansion)
    board.place_objective(make_board_position(BOARD_WIDTH - x, BOARD_HEIGHT - y), second, expansion)

# Core 13.01 and 14.01: the terrain and the objectives of the chosen layout.
fun set_up_layout(Board board, Battlefield battlefield, LayoutLetter letter):
    assert(board.placed_objectives.value == 0, "the table has a layout already")
    board.battlefield = battlefield
    board.layout_letter = letter
    let number = battlefield.value * 3 + letter.value + 1
    if number == 1:
        set_up_layout_1(board)
    if number == 2:
        set_up_layout_2(board)
    if number == 3:
        set_up_layout_3(board)
    if number == 4:
        set_up_layout_4(board)
    if number == 5:
        set_up_layout_5(board)
    if number == 6:
        set_up_layout_6(board)
    if number == 7:
        set_up_layout_7(board)
    if number == 8:
        set_up_layout_8(board)
    if number == 9:
        set_up_layout_9(board)
    if number == 10:
        set_up_layout_10(board)
    if number == 11:
        set_up_layout_11(board)
    if number == 12:
        set_up_layout_12(board)
    if number == 13:
        set_up_layout_13(board)
    if number == 14:
        set_up_layout_14(board)
    if number == 15:
        set_up_layout_15(board)
    if number == 16:
        set_up_layout_16(board)
    if number == 17:
        set_up_layout_17(board)
    if number == 18:
        set_up_layout_18(board)
    if number == 19:
        set_up_layout_19(board)
    if number == 20:
        set_up_layout_20(board)
    if number == 21:
        set_up_layout_21(board)
    if number == 22:
        set_up_layout_22(board)
    if number == 23:
        set_up_layout_23(board)
    if number == 24:
        set_up_layout_24(board)
    if number == 25:
        set_up_layout_25(board)
    if number == 26:
        set_up_layout_26(board)
    if number == 27:
        set_up_layout_27(board)
    if number == 28:
        set_up_layout_28(board)
    if number == 29:
        set_up_layout_29(board)
    if number == 30:
        set_up_layout_30(board)
    if number == 31:
        set_up_layout_31(board)
    if number == 32:
        set_up_layout_32(board)
    if number == 33:
        set_up_layout_33(board)
    if number == 34:
        set_up_layout_34(board)
    if number == 35:
        set_up_layout_35(board)
    if number == 36:
        set_up_layout_36(board)
    if number == 37:
        set_up_layout_37(board)
    if number == 38:
        set_up_layout_38(board)
    if number == 39:
        set_up_layout_39(board)
    if number == 40:
        set_up_layout_40(board)
    if number == 41:
        set_up_layout_41(board)
    if number == 42:
        set_up_layout_42(board)
    if number == 43:
        set_up_layout_43(board)
    if number == 44:
        set_up_layout_44(board)
    if number == 45:
        set_up_layout_45(board)
    let linked = board.link_objective_terrain_areas()
    assert(linked, "an objective of the layout is in two areas")

# Disruption against Disruption, layout A
fun set_up_layout_1(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(15, 3, 18, 9, 9, 16, 5, 10), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 7, 40, 13, 31, 19, 27, 13), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(15, 28, 23, 22, 29, 32, 21, 38), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(4, 20, 14, 20, 14, 23, 4, 23), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(16, 17, 16, 23, 14, 23, 14, 17), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(20, 10, 26, 9, 27, 13, 21, 14), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(13, 28, 13, 34, 9, 35, 9, 29), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(6, 36, 12, 36, 12, 38, 6, 38), AreaKind::dense, 3, 4)
    place_two_objectives(board, 13, 9, ObjectiveKind::home)
    place_two_objectives(board, 34, 12, ObjectiveKind::expansion)
    place_two_objectives(board, 21, 27, ObjectiveKind::central)

# Disruption against Disruption, layout B
fun set_up_layout_2(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(17, 5, 17, 12, 6, 12, 6, 5), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(39, 14, 39, 21, 28, 21, 28, 14), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(28, 25, 27, 35, 16, 35, 17, 25), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(8, 15, 17, 19, 16, 22, 7, 17), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(22, 15, 19, 20, 17, 19, 20, 14), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(24, 8, 30, 8, 30, 12, 24, 12), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(13, 24, 13, 30, 9, 31, 9, 25), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(5, 31, 11, 31, 11, 33, 5, 33), AreaKind::dense, 1, 2)
    place_two_objectives(board, 12, 8, ObjectiveKind::home)
    place_two_objectives(board, 35, 18, ObjectiveKind::expansion)
    place_two_objectives(board, 24, 28, ObjectiveKind::central)

# Disruption against Disruption, layout C
fun set_up_layout_3(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 16, 5, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(34, 5, 34, 12, 23, 12, 23, 5), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(16, 25, 26, 24, 28, 35, 18, 36), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(15, 18, 10, 27, 8, 26, 12, 17), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(22, 12, 22, 18, 18, 18, 18, 12), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(40, 8, 40, 14, 36, 14, 36, 8), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(38, 20, 34, 24, 33, 23, 36, 18), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(34, 24, 39, 28, 38, 30, 33, 26), AreaKind::dense, 0, 0)
    place_two_objectives(board, 8, 8, ObjectiveKind::home)
    place_two_objectives(board, 28, 8, ObjectiveKind::expansion)
    place_two_objectives(board, 21, 28, ObjectiveKind::central)

# Disruption against Priority Assets, layout A
fun set_up_layout_4(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(32, 43, 39, 43, 39, 55, 32, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(37, 5, 39, 12, 28, 15, 26, 8), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(11, 30, 4, 26, 15, 19, 17, 20), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(29, 45, 24, 54, 22, 53, 27, 44), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(30, 27, 25, 31, 23, 28, 27, 24), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(30, 22, 25, 26, 23, 23, 27, 19), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(35, 21, 35, 27, 33, 27, 33, 21), AreaKind::dense, 3, 4)
    place_two_areas(board, terrain_area(34, 19, 40, 19, 40, 21, 34, 21), AreaKind::light, 3, 4)
    place_two_objectives(board, 8, 11, ObjectiveKind::home)
    place_two_objectives(board, 32, 10, ObjectiveKind::expansion)
    place_two_objectives(board, 27, 25, ObjectiveKind::central)

# Disruption against Priority Assets, layout B
fun set_up_layout_5(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(23, 41, 30, 41, 30, 53, 23, 53), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(11, 46, 4, 46, 4, 35, 11, 35), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 31, 17, 23, 4, 25, 4, 27), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(26, 8, 36, 8, 36, 11, 26, 11), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(20, 33, 25, 36, 23, 39, 18, 36), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(25, 18, 30, 22, 28, 25, 23, 21), AreaKind::light, 2, 1)
    place_two_areas(board, terrain_area(11, 7, 11, 13, 9, 13, 9, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(35, 45, 41, 45, 41, 47, 35, 47), AreaKind::light, 0, 0)
    place_two_objectives(board, 17, 13, ObjectiveKind::home)
    place_two_objectives(board, 37, 20, ObjectiveKind::expansion)
    place_two_objectives(board, 25, 22, ObjectiveKind::central)

# Disruption against Priority Assets, layout C
fun set_up_layout_6(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(32, 43, 39, 43, 39, 55, 32, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(27, 4, 34, 4, 34, 16, 27, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 24, 8, 20, 6, 33, 8, 34), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(7, 40, 7, 50, 4, 50, 4, 40), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(27, 24, 30, 29, 26, 31, 23, 26), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(33, 23, 27, 25, 26, 21, 32, 19), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(22, 15, 17, 18, 16, 16, 21, 13), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(23, 47, 26, 52, 24, 53, 21, 48), AreaKind::dense, 4, 3)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 30, 10, ObjectiveKind::expansion)
    place_two_objectives(board, 27, 25, ObjectiveKind::central)

# Disruption against Reconnaissance, layout A
fun set_up_layout_7(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(14, 5, 21, 5, 21, 17, 14, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(33, 27, 27, 31, 20, 23, 25, 18), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(7, 37, 2, 44, 15, 46, 16, 44), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(8, 50, 18, 50, 18, 53, 8, 53), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(9, 18, 3, 18, 3, 14, 9, 14), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(34, 31, 32, 37, 28, 35, 31, 30), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(5, 26, 10, 29, 9, 31, 4, 28), AreaKind::light, 2, 1)
    place_two_areas(board, terrain_area(35, 46, 35, 52, 33, 52, 33, 46), AreaKind::dense, 0, 0)
    place_two_objectives(board, 17, 11, ObjectiveKind::home)
    place_two_objectives(board, 35, 16, ObjectiveKind::expansion)
    place_two_objectives(board, 26, 25, ObjectiveKind::central)

# Disruption against Reconnaissance, layout B
fun set_up_layout_8(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(32, 41, 39, 41, 39, 53, 32, 53), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(31, 17, 35, 23, 25, 29, 21, 23), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(32, 14, 26, 9, 38, 4, 39, 6), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 6, 23, 16, 20, 16, 20, 6), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(33, 31, 33, 37, 29, 37, 29, 31), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(41, 17, 44, 17, 44, 21, 41, 21), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(24, 42, 30, 42, 30, 44, 24, 44), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(33, 29, 39, 29, 39, 31, 33, 31), AreaKind::dense, 0, 0)
    place_two_objectives(board, 9, 13, ObjectiveKind::home)
    place_two_objectives(board, 32, 7, ObjectiveKind::expansion)
    place_two_objectives(board, 27, 23, ObjectiveKind::central)

# Disruption against Reconnaissance, layout C
fun set_up_layout_9(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 17, 5, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(30, 23, 27, 29, 17, 24, 20, 18), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(19, 47, 12, 43, 11, 56, 13, 57), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(21, 6, 19, 15, 16, 15, 19, 5), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(12, 29, 8, 33, 5, 30, 9, 26), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(35, 13, 41, 16, 39, 20, 33, 17), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(40, 9, 36, 13, 34, 12, 38, 8), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(7, 20, 11, 25, 9, 26, 5, 22), AreaKind::light, 0, 0)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 32, 10, ObjectiveKind::expansion)
    place_two_objectives(board, 23, 23, ObjectiveKind::central)

# Priority Assets against Priority Assets, layout A
fun set_up_layout_10(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(17, 8, 17, 15, 5, 15, 5, 8), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(11, 46, 4, 46, 4, 34, 11, 34), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(34, 12, 34, 4, 22, 10, 22, 12), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(29, 20, 20, 25, 19, 23, 28, 18), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(13, 21, 14, 27, 10, 27, 9, 21), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(26, 27, 26, 33, 22, 33, 22, 27), AreaKind::dense, 5, 5)
    place_two_areas(board, terrain_area(18, 16, 21, 22, 19, 23, 16, 17), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(5, 27, 11, 27, 11, 29, 5, 29), AreaKind::dense, 3, 4)
    place_two_objectives(board, 11, 11, ObjectiveKind::home)
    place_two_objectives(board, 37, 20, ObjectiveKind::central)
    board.place_objective(make_board_position(21, 30), ObjectiveHome::none, false)

# Priority Assets against Priority Assets, layout B
fun set_up_layout_11(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(17, 6, 17, 13, 5, 13, 5, 6), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 8, 40, 14, 30, 20, 27, 14), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 25, 9, 19, 22, 16, 23, 18), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(30, 7, 23, 13, 21, 11, 29, 5), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(22, 27, 22, 33, 18, 33, 18, 27), AreaKind::dense, 1, 1)
    place_two_areas(board, terrain_area(13, 26, 13, 32, 9, 33, 9, 27), AreaKind::light, 2, 3)
    place_two_areas(board, terrain_area(5, 33, 11, 33, 11, 35, 5, 35), AreaKind::dense, 2, 3)
    place_two_areas(board, terrain_area(8, 22, 3, 25, 2, 24, 7, 20), AreaKind::light, 0, 0)
    place_two_objectives(board, 10, 10, ObjectiveKind::home)
    place_two_objectives(board, 33, 14, ObjectiveKind::expansion)
    board.place_objective(make_board_position(21, 30), ObjectiveHome::none, false)

# Priority Assets against Priority Assets, layout C
fun set_up_layout_12(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 4, 12, 4, 12, 16, 5, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(11, 44, 18, 44, 18, 56, 11, 56), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 24, 8, 19, 6, 32, 8, 33), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(8, 43, 8, 53, 5, 53, 5, 43), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(34, 19, 34, 25, 30, 25, 30, 19), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(19, 30, 25, 30, 25, 34, 19, 34), AreaKind::dense, 1, 1)
    place_two_areas(board, terrain_area(22, 16, 17, 20, 16, 18, 20, 15), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(18, 9, 22, 13, 20, 15, 16, 10), AreaKind::light, 0, 0)
    place_two_objectives(board, 9, 10, ObjectiveKind::home)
    place_two_objectives(board, 29, 10, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 29), ObjectiveHome::none, false)

# Purge the Foe against Disruption, layout A
fun set_up_layout_13(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 17, 5, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(39, 18, 33, 20, 29, 9, 36, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(27, 36, 24, 29, 16, 39, 17, 41), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 44, 23, 54, 20, 54, 20, 44), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(9, 20, 9, 26, 5, 26, 5, 20), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 27, 15, 33, 11, 33, 10, 27), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(5, 33, 11, 33, 11, 35, 5, 35), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(23, 42, 29, 42, 29, 44, 23, 44), AreaKind::light, 0, 0)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 34, 14, ObjectiveKind::expansion)
    place_two_objectives(board, 24, 25, ObjectiveKind::central)

# Purge the Foe against Disruption, layout B
fun set_up_layout_14(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(23, 43, 30, 43, 30, 54, 23, 54), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(16, 39, 16, 46, 4, 46, 4, 39), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(20, 40, 15, 33, 28, 31, 29, 33), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(25, 8, 35, 8, 35, 10, 25, 10), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(13, 24, 13, 30, 9, 30, 9, 24), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(3, 14, 9, 14, 9, 18, 3, 18), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(5, 30, 11, 30, 11, 32, 5, 32), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(11, 10, 11, 16, 9, 16, 9, 10), AreaKind::dense, 0, 0)
    place_two_objectives(board, 17, 11, ObjectiveKind::home)
    place_two_objectives(board, 35, 17, ObjectiveKind::expansion)
    place_two_objectives(board, 22, 26, ObjectiveKind::central)

# Purge the Foe against Disruption, layout C
fun set_up_layout_15(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(32, 44, 39, 44, 39, 55, 32, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(32, 10, 28, 16, 18, 10, 22, 4), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(16, 39, 24, 39, 18, 27, 16, 27), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(20, 15, 14, 23, 12, 22, 18, 14), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(38, 27, 35, 32, 31, 30, 35, 25), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(35, 14, 40, 17, 38, 20, 33, 18), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(5, 23, 10, 26, 9, 28, 4, 24), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(37, 9, 34, 14, 32, 13, 36, 8), AreaKind::dense, 0, 0)
    place_two_objectives(board, 8, 10, ObjectiveKind::home)
    place_two_objectives(board, 25, 10, ObjectiveKind::expansion)
    place_two_objectives(board, 26, 27, ObjectiveKind::central)

# Purge the Foe against Priority Assets, layout A
fun set_up_layout_16(Board board):
    board.deployment_map = DeploymentMap::hammer_and_anvil
    place_two_areas(board, terrain_area(28, 8, 28, 15, 16, 15, 16, 8), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(15, 34, 15, 41, 3, 41, 3, 34), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(31, 34, 24, 38, 23, 25, 25, 24), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(30, 11, 40, 11, 40, 14, 30, 14), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(35, 47, 41, 47, 41, 51, 35, 51), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(35, 35, 35, 41, 31, 41, 31, 35), AreaKind::dense, 3, 4)
    place_two_areas(board, terrain_area(4, 25, 10, 25, 10, 27, 4, 27), AreaKind::light, 4, 3)
    place_two_areas(board, terrain_area(35, 51, 29, 51, 29, 49, 35, 49), AreaKind::dense, 1, 2)
    place_two_objectives(board, 22, 11, ObjectiveKind::home)
    place_two_objectives(board, 35, 23, ObjectiveKind::expansion)
    place_two_objectives(board, 19, 29, ObjectiveKind::central)

# Purge the Foe against Priority Assets, layout B
fun set_up_layout_17(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(5, 4, 12, 4, 12, 15, 5, 15), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(16, 40, 15, 47, 4, 45, 5, 38), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(13, 31, 18, 25, 23, 37, 22, 38), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(24, 7, 24, 17, 21, 17, 21, 7), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(10, 50, 16, 50, 16, 54, 10, 54), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(34, 28, 40, 28, 40, 32, 34, 32), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(15, 17, 21, 17, 21, 19, 15, 19), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(12, 22, 12, 28, 10, 28, 10, 22), AreaKind::dense, 0, 0)
    place_two_objectives(board, 9, 8, ObjectiveKind::home)
    place_two_objectives(board, 34, 17, ObjectiveKind::expansion)
    place_two_objectives(board, 25, 26, ObjectiveKind::central)

# Purge the Foe against Priority Assets, layout C
fun set_up_layout_18(Board board):
    board.deployment_map = DeploymentMap::dawn_of_war
    place_two_areas(board, terrain_area(4, 11, 11, 11, 11, 23, 4, 23), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(24, 4, 31, 4, 31, 16, 24, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(17, 21, 16, 29, 28, 25, 28, 23), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(38, 6, 38, 16, 35, 16, 35, 6), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(21, 14, 15, 16, 14, 12, 19, 10), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(39, 23, 34, 27, 32, 24, 36, 20), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(17, 4, 20, 10, 18, 10, 16, 5), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(35, 27, 38, 32, 37, 33, 33, 28), AreaKind::dense, 0, 0)
    place_two_objectives(board, 7, 17, ObjectiveKind::home)
    place_two_objectives(board, 27, 10, ObjectiveKind::expansion)
    place_two_objectives(board, 22, 26, ObjectiveKind::central)

# Purge the Foe against Purge the Foe, layout A
fun set_up_layout_19(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(32, 44, 39, 44, 39, 55, 32, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 17, 30, 17, 30, 29, 23, 29), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(27, 10, 23, 4, 16, 15, 18, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(35, 33, 30, 42, 28, 41, 33, 32), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(41, 18, 35, 19, 34, 15, 40, 14), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(7, 51, 13, 51, 13, 55, 7, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 20, 36, 26, 34, 26, 34, 20), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(4, 24, 9, 27, 8, 29, 3, 26), AreaKind::light, 0, 0)
    place_two_objectives(board, 8, 10, ObjectiveKind::home)
    place_two_objectives(board, 32, 7, ObjectiveKind::expansion)
    place_two_objectives(board, 27, 22, ObjectiveKind::central)

# Purge the Foe against Purge the Foe, layout B
fun set_up_layout_20(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(38, 26, 38, 33, 26, 33, 26, 26), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 39, 14, 46, 2, 46, 2, 39), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(16, 16, 18, 8, 5, 11, 5, 13), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(21, 7, 31, 7, 31, 10, 21, 10), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(4, 19, 10, 19, 10, 23, 4, 23), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(28, 20, 24, 25, 21, 22, 25, 18), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(15, 20, 20, 23, 19, 24, 14, 22), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(31, 8, 37, 8, 37, 10, 31, 10), AreaKind::light, 1, 2)
    place_two_objectives(board, 10, 12, ObjectiveKind::home)
    place_two_objectives(board, 37, 17, ObjectiveKind::expansion)
    place_two_objectives(board, 33, 29, ObjectiveKind::central)

# Purge the Foe against Purge the Foe, layout C
fun set_up_layout_21(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 17, 5, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(30, 21, 30, 28, 18, 28, 18, 21), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(13, 43, 6, 39, 6, 52, 7, 53), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(12, 27, 6, 35, 4, 33, 10, 25), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(28, 46, 23, 48, 21, 45, 27, 42), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(16, 50, 16, 56, 12, 56, 12, 50), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(21, 6, 24, 11, 22, 12, 19, 7), AreaKind::dense, 4, 3)
    place_two_areas(board, terrain_area(33, 34, 38, 38, 37, 39, 32, 36), AreaKind::light, 2, 1)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 30, 7, ObjectiveKind::expansion)
    place_two_objectives(board, 24, 24, ObjectiveKind::central)

# Purge the Foe against Reconnaissance, layout A
fun set_up_layout_22(Board board):
    board.deployment_map = DeploymentMap::hammer_and_anvil
    place_two_areas(board, terrain_area(31, 45, 31, 52, 19, 52, 19, 45), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(33, 18, 40, 18, 40, 30, 33, 30), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(27, 39, 26, 31, 15, 38, 15, 40), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 23, 5, 25, 4, 23, 14, 20), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(27, 12, 33, 12, 33, 16, 27, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(3, 13, 9, 13, 9, 17, 3, 17), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(5, 48, 11, 48, 11, 50, 5, 50), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(37, 47, 37, 53, 35, 53, 35, 47), AreaKind::dense, 2, 1)
    place_two_objectives(board, 19, 12, ObjectiveKind::home)
    place_two_objectives(board, 36, 25, ObjectiveKind::expansion)
    place_two_objectives(board, 24, 23, ObjectiveKind::central)

# Purge the Foe against Reconnaissance, layout B
fun set_up_layout_23(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(19, 5, 19, 12, 7, 12, 7, 5), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 9, 40, 15, 30, 21, 26, 15), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 20, 16, 24, 27, 31, 29, 30), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(17, 18, 9, 24, 7, 22, 15, 16), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(23, 8, 29, 8, 29, 12, 23, 12), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(5, 33, 11, 33, 11, 37, 5, 37), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(6, 16, 9, 21, 7, 22, 4, 17), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(33, 27, 34, 33, 32, 33, 31, 27), AreaKind::dense, 4, 3)
    place_two_objectives(board, 13, 9, ObjectiveKind::home)
    place_two_objectives(board, 33, 15, ObjectiveKind::expansion)
    place_two_objectives(board, 22, 27, ObjectiveKind::central)

# Purge the Foe against Reconnaissance, layout C
fun set_up_layout_24(Board board):
    board.deployment_map = DeploymentMap::dawn_of_war
    place_two_areas(board, terrain_area(4, 15, 11, 15, 11, 27, 4, 27), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 5, 30, 5, 30, 16, 23, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(19, 29, 14, 23, 27, 20, 28, 22), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 24, 33, 33, 30, 32, 34, 23), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(35, 12, 40, 15, 38, 19, 33, 15), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(11, 10, 17, 10, 17, 14, 11, 14), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(27, 50, 28, 56, 26, 56, 25, 50), AreaKind::dense, 4, 3)
    place_two_areas(board, terrain_area(39, 7, 36, 12, 34, 11, 37, 6), AreaKind::light, 1, 2)
    place_two_objectives(board, 8, 21, ObjectiveKind::home)
    place_two_objectives(board, 27, 11, ObjectiveKind::expansion)
    place_two_objectives(board, 21, 22, ObjectiveKind::central)

# Reconnaissance against Priority Assets, layout A
fun set_up_layout_25(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(7, 4, 14, 4, 14, 15, 7, 15), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 6, 40, 12, 31, 18, 27, 12), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(17, 24, 27, 24, 27, 36, 17, 36), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(2, 21, 12, 21, 12, 24, 2, 24), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(14, 18, 14, 24, 12, 24, 12, 18), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(27, 12, 22, 16, 19, 13, 24, 9), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 28, 14, 34, 10, 34, 10, 28), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(6, 36, 12, 36, 12, 38, 6, 38), AreaKind::dense, 3, 4)
    place_two_objectives(board, 10, 10, ObjectiveKind::home)
    place_two_objectives(board, 34, 12, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Reconnaissance against Priority Assets, layout B
fun set_up_layout_26(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(17, 7, 17, 14, 6, 14, 6, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(38, 13, 38, 20, 27, 20, 27, 13), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(28, 25, 27, 35, 16, 35, 17, 25), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(14, 20, 5, 23, 4, 20, 14, 18), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(25, 7, 31, 7, 31, 11, 25, 11), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(13, 24, 13, 30, 9, 31, 9, 25), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(18, 14, 24, 14, 24, 16, 18, 16), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(5, 31, 11, 31, 11, 33, 5, 33), AreaKind::dense, 1, 2)
    place_two_objectives(board, 11, 10, ObjectiveKind::home)
    place_two_objectives(board, 32, 15, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Reconnaissance against Priority Assets, layout C
fun set_up_layout_27(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 6, 12, 6, 12, 17, 5, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(28, 3, 35, 3, 35, 15, 28, 15), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(18, 24, 28, 25, 26, 36, 16, 35), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(13, 27, 6, 34, 4, 32, 11, 25), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(7, 21, 11, 25, 10, 26, 6, 22), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(23, 15, 19, 19, 16, 16, 21, 12), AreaKind::dense, 3, 4)
    place_two_areas(board, terrain_area(39, 16, 39, 22, 35, 22, 35, 16), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(19, 7, 24, 11, 22, 13, 18, 8), AreaKind::dense, 3, 4)
    place_two_objectives(board, 8, 11, ObjectiveKind::home)
    place_two_objectives(board, 31, 10, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Reconnaissance against Reconnaissance, layout A
fun set_up_layout_28(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(18, 5, 18, 12, 7, 12, 7, 5), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(16, 39, 16, 46, 4, 46, 4, 39), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(18, 22, 16, 30, 29, 27, 29, 25), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(8, 16, 17, 20, 16, 22, 7, 18), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(14, 48, 20, 48, 20, 52, 14, 52), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(13, 24, 14, 30, 10, 31, 9, 25), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(22, 15, 19, 21, 17, 20, 20, 14), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(39, 29, 33, 29, 33, 27, 39, 27), AreaKind::dense, 2, 1)
    place_two_objectives(board, 13, 8, ObjectiveKind::home)
    place_two_objectives(board, 34, 18, ObjectiveKind::expansion)
    place_two_objectives(board, 23, 27, ObjectiveKind::central)

# Reconnaissance against Reconnaissance, layout B
fun set_up_layout_29(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(15, 3, 18, 9, 9, 16, 5, 10), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 7, 40, 13, 31, 19, 27, 13), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 20, 16, 24, 27, 31, 29, 29), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(4, 20, 14, 20, 14, 22, 4, 22), AreaKind::dense_and_light, 1, 2)
    place_two_areas(board, terrain_area(27, 13, 21, 14, 20, 10, 26, 9), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(35, 25, 36, 31, 32, 32, 31, 26), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(16, 17, 16, 23, 14, 23, 14, 17), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(33, 22, 39, 22, 39, 24, 33, 24), AreaKind::dense, 3, 4)
    place_two_objectives(board, 13, 9, ObjectiveKind::home)
    place_two_objectives(board, 34, 12, ObjectiveKind::expansion)
    place_two_objectives(board, 23, 26, ObjectiveKind::central)

# Reconnaissance against Reconnaissance, layout C
fun set_up_layout_30(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 17, 5, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(34, 5, 34, 12, 22, 12, 22, 5), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 37, 22, 38, 18, 26, 16, 26), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(15, 18, 10, 27, 8, 26, 12, 17), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(40, 8, 40, 14, 36, 14, 36, 8), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(26, 42, 26, 48, 22, 48, 22, 42), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(38, 17, 35, 22, 33, 21, 36, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(35, 23, 39, 26, 38, 28, 33, 24), AreaKind::light, 0, 0)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 28, 9, ObjectiveKind::expansion)
    place_two_objectives(board, 25, 28, ObjectiveKind::central)

# Take and Hold against Disruption, layout A
fun set_up_layout_31(Board board):
    board.deployment_map = DeploymentMap::hammer_and_anvil
    place_two_areas(board, terrain_area(28, 9, 28, 16, 16, 16, 16, 9), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 33, 14, 40, 2, 40, 2, 33), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(27, 39, 30, 32, 17, 33, 16, 35), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(30, 11, 40, 11, 40, 14, 30, 14), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(40, 49, 34, 49, 34, 45, 40, 45), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(33, 32, 39, 32, 39, 36, 33, 36), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(33, 34, 33, 40, 31, 40, 31, 34), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(34, 49, 34, 55, 32, 55, 32, 49), AreaKind::dense, 0, 0)
    place_two_objectives(board, 22, 12, ObjectiveKind::home)
    place_two_objectives(board, 36, 24, ObjectiveKind::expansion)
    place_two_objectives(board, 21, 27, ObjectiveKind::central)

# Take and Hold against Disruption, layout B
fun set_up_layout_32(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(5, 4, 12, 4, 12, 16, 5, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(36, 7, 40, 13, 30, 19, 26, 13), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(15, 23, 17, 31, 27, 23, 27, 21), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 20, 5, 26, 4, 24, 12, 18), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(23, 13, 18, 16, 16, 13, 21, 9), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(35, 26, 35, 32, 31, 32, 31, 26), AreaKind::dense, 3, 4)
    place_two_areas(board, terrain_area(33, 24, 39, 24, 39, 26, 33, 26), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(22, 49, 17, 52, 16, 51, 21, 48), AreaKind::dense, 2, 1)
    place_two_objectives(board, 9, 10, ObjectiveKind::home)
    place_two_objectives(board, 33, 13, ObjectiveKind::expansion)
    place_two_objectives(board, 22, 26, ObjectiveKind::central)

# Take and Hold against Disruption, layout C
fun set_up_layout_33(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 17, 5, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(10, 43, 17, 43, 17, 55, 10, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(32, 24, 25, 21, 26, 34, 28, 35), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(39, 25, 34, 34, 32, 33, 37, 24), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(38, 13, 41, 18, 38, 20, 34, 15), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(22, 16, 17, 19, 15, 16, 20, 13), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(19, 8, 23, 13, 21, 14, 18, 9), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(6, 21, 11, 24, 10, 26, 5, 23), AreaKind::dense, 0, 0)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 30, 11, ObjectiveKind::expansion)
    place_two_objectives(board, 26, 28, ObjectiveKind::central)

# Take and Hold against Priority Assets, layout A
fun set_up_layout_34(Board board):
    board.deployment_map = DeploymentMap::crucible_of_battle
    place_two_areas(board, terrain_area(39, 48, 39, 55, 28, 55, 28, 48), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(37, 9, 41, 15, 31, 21, 27, 15), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(26, 27, 26, 19, 15, 25, 15, 27), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(29, 9, 20, 15, 19, 13, 27, 7), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(11, 21, 6, 25, 4, 22, 8, 18), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(36, 26, 36, 32, 32, 32, 32, 26), AreaKind::dense, 3, 4)
    place_two_areas(board, terrain_area(34, 23, 40, 24, 40, 26, 34, 25), AreaKind::light, 3, 4)
    place_two_areas(board, terrain_area(16, 18, 11, 21, 10, 20, 15, 16), AreaKind::dense, 1, 2)
    place_two_objectives(board, 11, 8, ObjectiveKind::home)
    place_two_objectives(board, 35, 14, ObjectiveKind::expansion)
    place_two_objectives(board, 20, 24, ObjectiveKind::central)

# Take and Hold against Priority Assets, layout B
fun set_up_layout_35(Board board):
    board.deployment_map = DeploymentMap::hammer_and_anvil
    place_two_areas(board, terrain_area(17, 7, 17, 14, 6, 14, 6, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(34, 18, 41, 18, 41, 30, 34, 30), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(28, 40, 32, 34, 19, 33, 18, 34), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(22, 12, 32, 12, 32, 15, 22, 15), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(32, 9, 38, 9, 38, 13, 32, 13), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(25, 19, 31, 19, 31, 23, 25, 23), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(10, 17, 10, 23, 8, 23, 8, 17), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(4, 23, 10, 23, 10, 25, 4, 25), AreaKind::light, 1, 2)
    place_two_objectives(board, 12, 11, ObjectiveKind::home)
    place_two_objectives(board, 38, 26, ObjectiveKind::expansion)
    place_two_objectives(board, 20, 25, ObjectiveKind::central)

# Take and Hold against Priority Assets, layout C
fun set_up_layout_36(Board board):
    board.deployment_map = DeploymentMap::dawn_of_war
    place_two_areas(board, terrain_area(33, 32, 40, 32, 40, 44, 33, 44), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 43, 21, 43, 21, 55, 14, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(26, 21, 29, 28, 16, 27, 15, 25), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 29, 9, 38, 7, 37, 11, 28), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(40, 7, 37, 12, 33, 11, 36, 5), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(18, 14, 13, 17, 11, 13, 17, 11), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(16, 5, 19, 10, 17, 11, 14, 6), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(37, 12, 38, 18, 36, 19, 35, 13), AreaKind::dense, 0, 0)
    place_two_objectives(board, 7, 22, ObjectiveKind::home)
    place_two_objectives(board, 27, 11, ObjectiveKind::expansion)
    place_two_objectives(board, 22, 27, ObjectiveKind::central)

# Take and Hold against Purge the Foe, layout A
fun set_up_layout_37(Board board):
    board.deployment_map = DeploymentMap::hammer_and_anvil
    place_two_areas(board, terrain_area(17, 7, 17, 14, 5, 14, 5, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(42, 19, 42, 26, 30, 26, 30, 19), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(15, 24, 16, 32, 27, 24, 26, 22), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(17, 16, 27, 16, 27, 19, 17, 19), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(30, 7, 34, 12, 31, 14, 27, 10), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(13, 19, 14, 25, 10, 25, 9, 19), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(40, 11, 35, 14, 34, 12, 39, 9), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(4, 25, 10, 25, 10, 27, 4, 27), AreaKind::light, 1, 2)
    place_two_objectives(board, 11, 11, ObjectiveKind::home)
    place_two_objectives(board, 36, 22, ObjectiveKind::expansion)
    place_two_objectives(board, 21, 27, ObjectiveKind::central)

# Take and Hold against Purge the Foe, layout B
fun set_up_layout_38(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(5, 5, 12, 5, 12, 16, 5, 16), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(40, 7, 40, 14, 29, 14, 29, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(19, 39, 26, 37, 17, 28, 15, 29), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(41, 20, 33, 26, 31, 25, 39, 18), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(16, 15, 22, 15, 22, 19, 16, 19), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(4, 26, 10, 26, 10, 30, 4, 30), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(24, 9, 24, 15, 22, 15, 22, 9), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(12, 20, 12, 26, 10, 26, 10, 20), AreaKind::dense, 0, 0)
    place_two_objectives(board, 8, 10, ObjectiveKind::home)
    place_two_objectives(board, 35, 10, ObjectiveKind::expansion)
    place_two_objectives(board, 25, 27, ObjectiveKind::central)

# Take and Hold against Purge the Foe, layout C
fun set_up_layout_39(Board board):
    board.deployment_map = DeploymentMap::sweeping_engagement
    place_two_areas(board, terrain_area(32, 43, 39, 43, 39, 55, 32, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(10, 43, 17, 43, 17, 55, 10, 55), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(14, 37, 22, 39, 18, 26, 16, 26), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(40, 26, 34, 33, 32, 32, 38, 24), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(7, 19, 12, 23, 10, 26, 5, 23), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(23, 16, 19, 20, 16, 17, 21, 13), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(20, 9, 24, 13, 22, 15, 18, 10), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(4, 41, 10, 41, 10, 43, 4, 43), AreaKind::dense, 0, 0)
    place_two_objectives(board, 9, 11, ObjectiveKind::home)
    place_two_objectives(board, 31, 11, ObjectiveKind::expansion)
    place_two_objectives(board, 25, 28, ObjectiveKind::central)

# Take and Hold against Reconnaissance, layout A
fun set_up_layout_40(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(18, 5, 18, 12, 7, 12, 7, 5), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(40, 13, 40, 20, 29, 20, 29, 13), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(17, 24, 27, 24, 27, 36, 17, 36), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(4, 19, 14, 19, 14, 22, 4, 22), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(22, 9, 28, 9, 28, 13, 22, 13), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(14, 15, 20, 15, 20, 19, 14, 19), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(12, 25, 12, 31, 10, 31, 10, 25), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(5, 32, 11, 32, 11, 34, 5, 34), AreaKind::light, 1, 2)
    place_two_objectives(board, 12, 9, ObjectiveKind::home)
    place_two_objectives(board, 35, 16, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Take and Hold against Reconnaissance, layout B
fun set_up_layout_41(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(32, 41, 39, 41, 39, 53, 32, 53), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(40, 15, 34, 18, 28, 8, 35, 5), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(25, 23, 29, 32, 19, 37, 15, 28), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(15, 22, 8, 29, 6, 27, 13, 20), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(22, 45, 22, 51, 18, 51, 18, 45), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(12, 32, 12, 38, 8, 38, 8, 32), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(4, 38, 10, 38, 10, 40, 4, 40), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(22, 43, 28, 43, 28, 45, 22, 45), AreaKind::dense, 0, 0)
    place_two_objectives(board, 9, 13, ObjectiveKind::home)
    place_two_objectives(board, 34, 12, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Take and Hold against Reconnaissance, layout C
fun set_up_layout_42(Board board):
    board.deployment_map = DeploymentMap::dawn_of_war
    place_two_areas(board, terrain_area(4, 7, 11, 7, 11, 18, 4, 18), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(24, 5, 31, 5, 31, 16, 24, 16), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(17, 24, 27, 24, 27, 36, 17, 36), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(31, 43, 26, 52, 24, 51, 28, 42), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(8, 24, 12, 28, 10, 31, 5, 27), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(34, 12, 39, 16, 37, 19, 32, 16), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(39, 8, 34, 12, 33, 11, 37, 6), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(11, 33, 7, 37, 6, 35, 10, 31), AreaKind::light, 0, 0)
    place_two_objectives(board, 8, 13, ObjectiveKind::home)
    place_two_objectives(board, 27, 11, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Take and Hold against Take and Hold, layout A
fun set_up_layout_43(Board board):
    board.deployment_map = DeploymentMap::tipping_point
    place_two_areas(board, terrain_area(14, 6, 21, 6, 21, 17, 14, 17), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(33, 13, 40, 13, 40, 25, 33, 25), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(28, 25, 28, 35, 16, 35, 16, 25), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(2, 14, 12, 14, 12, 16, 2, 16), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(27, 9, 33, 9, 33, 13, 27, 13), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(12, 22, 12, 28, 8, 28, 8, 22), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(4, 28, 10, 28, 10, 30, 4, 30), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(22, 17, 28, 17, 28, 19, 22, 19), AreaKind::dense, 0, 0)
    place_two_objectives(board, 16, 10, ObjectiveKind::home)
    place_two_objectives(board, 37, 18, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Take and Hold against Take and Hold, layout B
fun set_up_layout_44(Board board):
    board.deployment_map = DeploymentMap::search_and_destroy
    place_two_areas(board, terrain_area(11, 3, 16, 8, 8, 16, 3, 11), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(40, 16, 34, 19, 29, 8, 35, 5), AreaKind::dense, 0, 0)
    place_area(board, terrain_area(25, 23, 29, 32, 19, 37, 15, 28), AreaKind::dense, 0)
    place_two_areas(board, terrain_area(26, 11, 18, 17, 16, 15, 25, 9), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(33, 36, 33, 42, 29, 42, 29, 36), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(13, 31, 13, 37, 9, 37, 9, 31), AreaKind::dense, 1, 2)
    place_two_areas(board, terrain_area(5, 37, 11, 37, 11, 39, 5, 39), AreaKind::light, 1, 2)
    place_two_areas(board, terrain_area(33, 34, 39, 34, 39, 36, 33, 36), AreaKind::dense, 0, 0)
    place_two_objectives(board, 9, 10, ObjectiveKind::home)
    place_two_objectives(board, 35, 12, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)

# Take and Hold against Take and Hold, layout C
fun set_up_layout_45(Board board):
    board.deployment_map = DeploymentMap::dawn_of_war
    place_two_areas(board, terrain_area(4, 24, 11, 24, 11, 36, 4, 36), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(30, 9, 27, 15, 17, 11, 19, 4), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(23, 20, 17, 15, 14, 28, 15, 29), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(12, 12, 8, 21, 6, 20, 10, 11), AreaKind::dense_and_light, 0, 0)
    place_two_areas(board, terrain_area(34, 13, 38, 17, 35, 20, 31, 16), AreaKind::light, 0, 0)
    place_two_areas(board, terrain_area(22, 25, 27, 27, 26, 30, 20, 30), AreaKind::dense, 1, 1)
    place_two_areas(board, terrain_area(38, 9, 34, 13, 32, 12, 37, 7), AreaKind::dense, 0, 0)
    place_two_areas(board, terrain_area(6, 6, 11, 10, 10, 11, 5, 8), AreaKind::light, 0, 0)
    place_two_objectives(board, 8, 30, ObjectiveKind::home)
    place_two_objectives(board, 23, 9, ObjectiveKind::expansion)
    board.place_objective(make_board_position(22, 30), ObjectiveHome::none, false)
