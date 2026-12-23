import muster_rules
import board
import factions.custodes.types
import factions.custodes.datasheets
import factions.custodes.enhancements

# Building an army of the Adeptus Custodes, unit by unit.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/
# Points are not counted, as for every other army of this game.

# How many units the player has gathered. Battle size:
# https://wahapedia.ru/wh40k11ed/the-rules/core-rules/
fun custodes_army_size(Board board, Bool owner) -> Int:
    let count = 0
    for slot in range(board.reserve_units.size()):
        count = count + int(board.reserve_units[slot].owned_by_player1 == owner)
    return count

# Three units of each datasheet, six when it is Battleline, and one of each
# named character: an Epic Hero is a single person.
# https://wahapedia.ru/wh40k11ed/the-rules/core-rules/
fun custodes_sheet_addable(Board board, Bool owner, CustodesDatasheet sheet) -> Bool:
    if sheet == CustodesDatasheet::unknown or !board.reserve_units.has_capacity() or custodes_army_size(board, owner) >= 16 or board.next_identity.value + 12 > MAX_ENTITY_IDENTITIES:
        return false
    let copies = 0
    for slot in range(board.reserve_units.size()):
        if board.reserve_units[slot].owned_by_player1 == owner and unit_matches_datasheet(board.reserve_units[slot], sheet):
            copies = copies + 1
    if copies == 0:
        return true
    let unit = make_custodes_unit(sheet)
    unit.owned_by_player1 = owner
    let limit = muster_copy_limit(unit, custodes_force_battleline(board, unit))
    if unit.has_keyword(Keyword::epic_hero):
        limit = 1
    return copies < limit

fun custodes_size_valid(CustodesDatasheet sheet, Int models) -> Bool:
    return models >= custodes_min_models(sheet) and models <= custodes_max_models(sheet)

# The choices of a unit follow each other; a unit that turned out wrong is
# taken out of the army and built again. The board remembers the datasheet and
# the wargear being offered, so that the interface can name the options.
act build_custodes_roster(ctx Board board, frm Bool owner) -> BuildCustodesRoster:
    board.current_decision_maker = owner
    while true:
        frm draft : CustodesDraft
        actions:
            act finish_custodes_roster() {has_warlord_choice(board, owner, Keyword::adeptus_custodes), muster_copies_valid(board)}
                break
            act remove_custodes_unit(UnitID unit) {unit.get() < board.reserve_units.size(), board.reserve_units[unit.get()].owned_by_player1 == owner}
                board.reserve_units.erase(unit.get())
            act choose_custodes_unit(CustodesDatasheet custodes_sheet) {custodes_sheet_addable(board, owner, custodes_sheet)}
                draft = custodes_draft(custodes_sheet)
                board.custodes_muster_sheet = custodes_sheet
                if custodes_min_models(draft.sheet) < custodes_max_models(draft.sheet):
                    act choose_custodes_size(BInt<1, 11> models) {custodes_size_valid(draft.sheet, models.value)}
                    draft.count = models.value
                frm armed : BInt<0, 4>
                armed = 0
                while custodes_main_options(draft.sheet) > 1 and armed.value < draft.count.value:
                    act choose_custodes_weapon(BInt<0, 4> weapon_option) {weapon_option.value < custodes_main_options(draft.sheet)}
                    draft.mains[armed.value] = weapon_option.value
                    armed = armed + 1
                frm offered : BInt<0, 4>
                offered = 0
                while offered.value < custodes_extra_options(draft.sheet):
                    board.custodes_muster_extra = offered.value
                    act take_custodes_wargear(Bool taken)
                    draft.extras[offered.value] = taken
                    offered = offered + 1
                board.reserve_units.append(make_custodes_unit(draft))
                board.reserve_units.back().owned_by_player1 = owner
                if custodes_warlord_exception(board, board.reserve_units.back()):
                    allow_sister_warlord(board.reserve_units.back())
                board.identify_units()

# An army to start with: a Shield-Captain, two units of guards, wardens,
# jetbikes and a dreadnought.
fun make_custodes_starter_roster(UnitVector out, Bool owner) -> Faction:
    let sheets = [CustodesDatasheet::shield_captain, CustodesDatasheet::custodian_guard_sodality, CustodesDatasheet::custodian_guard_sodality, CustodesDatasheet::custodian_wardens, CustodesDatasheet::vertus_praetors, CustodesDatasheet::venerable_contemptor_dreadnought]
    for index in range(6):
        out.append(make_custodes_unit(sheets[index]))
        out.back().owned_by_player1 = owner
    return Faction::adeptus_custodes
