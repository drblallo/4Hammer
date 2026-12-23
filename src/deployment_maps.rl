# The deployment maps of the Warhammer Event Companion. The attacker, who is
# the second player, has the top of the table, and its zone is the one that
# is described here. That of the defender is the same turned by 180 degrees.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/#Deployment-Maps
import geometry
import mission_state

enum DeploymentMap:
    # a strip of 5 inches for each player, for a table without a layout
    open_table
    crucible_of_battle
    dawn_of_war
    hammer_and_anvil
    search_and_destroy
    sweeping_engagement
    tipping_point

    fun equal(DeploymentMap other) -> Bool:
        return self.value == other.value

# the force dispositions of the two players, which decide the layouts
enum Battlefield:
    disruption_vs_disruption
    disruption_vs_priority_assets
    disruption_vs_reconnaissance
    priority_assets_vs_priority_assets
    purge_the_foe_vs_disruption
    purge_the_foe_vs_priority_assets
    purge_the_foe_vs_purge_the_foe
    purge_the_foe_vs_reconnaissance
    reconnaissance_vs_priority_assets
    reconnaissance_vs_reconnaissance
    take_and_hold_vs_disruption
    take_and_hold_vs_priority_assets
    take_and_hold_vs_purge_the_foe
    take_and_hold_vs_reconnaissance
    take_and_hold_vs_take_and_hold

# The battlefield of two dispositions, in either order.
fun battlefield_of(ForceDisposition first, ForceDisposition second) -> Battlefield:
    let out : Battlefield
    let low = ForceDisposition::take_and_hold
    let high = low
    low.value = min(first.value, second.value)
    high.value = max(first.value, second.value)
    if low == ForceDisposition::take_and_hold:
        if high == ForceDisposition::take_and_hold:
            out = Battlefield::take_and_hold_vs_take_and_hold
        if high == ForceDisposition::purge_the_foe:
            out = Battlefield::take_and_hold_vs_purge_the_foe
        if high == ForceDisposition::disruption:
            out = Battlefield::take_and_hold_vs_disruption
        if high == ForceDisposition::reconnaissance:
            out = Battlefield::take_and_hold_vs_reconnaissance
        if high == ForceDisposition::priority_assets:
            out = Battlefield::take_and_hold_vs_priority_assets
    if low == ForceDisposition::purge_the_foe:
        if high == ForceDisposition::purge_the_foe:
            out = Battlefield::purge_the_foe_vs_purge_the_foe
        if high == ForceDisposition::disruption:
            out = Battlefield::purge_the_foe_vs_disruption
        if high == ForceDisposition::reconnaissance:
            out = Battlefield::purge_the_foe_vs_reconnaissance
        if high == ForceDisposition::priority_assets:
            out = Battlefield::purge_the_foe_vs_priority_assets
    if low == ForceDisposition::disruption:
        if high == ForceDisposition::disruption:
            out = Battlefield::disruption_vs_disruption
        if high == ForceDisposition::reconnaissance:
            out = Battlefield::disruption_vs_reconnaissance
        if high == ForceDisposition::priority_assets:
            out = Battlefield::disruption_vs_priority_assets
    if low == ForceDisposition::reconnaissance:
        if high == ForceDisposition::reconnaissance:
            out = Battlefield::reconnaissance_vs_reconnaissance
        if high == ForceDisposition::priority_assets:
            out = Battlefield::reconnaissance_vs_priority_assets
    if low == ForceDisposition::priority_assets:
        out = Battlefield::priority_assets_vs_priority_assets
    return out

enum LayoutLetter:
    a
    b
    c

# Distances of the maps are in inches, and positions in micrometres.
fun inches(Float count) -> Float:
    return count * float(MICROMETRES_PER_INCH)

fun distance_to_segment(Float x, Float y, Float ax, Float ay, Float bx, Float by) -> Float:
    return sqrt(point_segment_distance_squared(x, y, inches(ax), inches(ay), inches(bx), inches(by)))

fun smaller(Float first, Float second) -> Float:
    if first < second:
        return first
    return second

# How deep a point is in the zone of the attacker: how far it is from the
# closest border of the zone that is not an edge of the table, and negative
# out of the zone. So a base is wholly within the zone when this is at least
# its radius, and within it when this is more than the radius below 0.
fun depth_in_attacker_zone(DeploymentMap map_kind, Float x, Float y) -> Float:
    if map_kind == DeploymentMap::dawn_of_war:
        return inches(12.0) - x
    if map_kind == DeploymentMap::hammer_and_anvil:
        return inches(18.0) - y
    let inside = false
    let border = 0.0
    if map_kind == DeploymentMap::crucible_of_battle:
        inside = 30.0 * x + 44.0 * y <= inches(1320.0)
        border = distance_to_segment(x, y, 0.0, 30.0, 44.0, 0.0)
    else if map_kind == DeploymentMap::search_and_destroy:
        # a quarter of the table without what is within 9" of the centre
        let dx = inches(22.0) - x
        let dy = inches(30.0) - y
        let to_centre = sqrt(dx * dx + dy * dy)
        border = smaller(distance_to_segment(x, y, 22.0, 0.0, 22.0, 21.0), distance_to_segment(x, y, 0.0, 30.0, 13.0, 30.0))
        if dx >= 0.0 and dy >= 0.0:
            inside = to_centre >= inches(9.0)
            if inside:
                border = smaller(border, to_centre - inches(9.0))
            else:
                border = inches(9.0) - to_centre
    else if map_kind == DeploymentMap::sweeping_engagement:
        inside = x <= inches(8.0) or (x <= inches(14.0) and y <= inches(30.0))
        border = distance_to_segment(x, y, 14.0, 0.0, 14.0, 30.0)
        border = smaller(border, distance_to_segment(x, y, 14.0, 30.0, 8.0, 30.0))
        border = smaller(border, distance_to_segment(x, y, 8.0, 30.0, 8.0, 60.0))
    else if map_kind == DeploymentMap::tipping_point:
        inside = y <= inches(12.0) or (x <= inches(22.0) and y <= inches(20.0))
        border = distance_to_segment(x, y, 0.0, 20.0, 22.0, 20.0)
        border = smaller(border, distance_to_segment(x, y, 22.0, 20.0, 22.0, 12.0))
        border = smaller(border, distance_to_segment(x, y, 22.0, 12.0, 44.0, 12.0))
    else:
        return inches(5.0) - y
    if inside:
        return border
    return border * -1.0

# How deep a point is in the half of the table of the attacker, as above.
# The border of the territories goes through the centre of the table.
fun depth_in_attacker_territory(DeploymentMap map_kind, Float x, Float y) -> Float:
    # where the border starts, on the left or the top of the table
    let ax = 0.0
    let ay = 30.0
    if map_kind == DeploymentMap::crucible_of_battle:
        ay = 45.0
    else if map_kind == DeploymentMap::dawn_of_war:
        return inches(22.0) - x
    else if map_kind == DeploymentMap::search_and_destroy:
        ay = 60.0
    else if map_kind == DeploymentMap::sweeping_engagement:
        ax = 19.0
        ay = 60.0
    else if map_kind == DeploymentMap::tipping_point:
        ay = 34.0
    let bx = float(BOARD_WIDTH) - ax
    let by = float(BOARD_HEIGHT) - ay
    let dx = inches(bx - ax)
    let dy = inches(by - ay)
    return (dy * (x - inches(ax)) - dx * (y - inches(ay))) / sqrt(dx * dx + dy * dy)

# The same for either player.
fun depth_in_zone(DeploymentMap map_kind, Bool attacker, Float x, Float y) -> Float:
    if attacker:
        return depth_in_attacker_zone(map_kind, x, y)
    return depth_in_attacker_zone(map_kind, inches(float(BOARD_WIDTH)) - x, inches(float(BOARD_HEIGHT)) - y)

fun depth_in_territory(DeploymentMap map_kind, Bool attacker, Float x, Float y) -> Float:
    if attacker:
        return depth_in_attacker_territory(map_kind, x, y)
    return depth_in_attacker_territory(map_kind, inches(float(BOARD_WIDTH)) - x, inches(float(BOARD_HEIGHT)) - y)
