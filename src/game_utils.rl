fun default_get_current_player(Game g) -> Int:
    if g.is_done():
        return -4
    if g.board.missions.drawing:
        return -1
    let d : Dice
    d.value = 1
    if can g.roll(d):
        return -1
    if can g.roll_pair(d, d):
        return -1
    if can g.reroll_pair(d, d):
        return -1
    if can g.reroll(d):
        return -1
    if can g.quantity(d):
        return -1
    return int(g.board.current_decision_maker)

