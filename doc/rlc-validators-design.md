# Validators: a design for continuous arguments in RLC

This is a proposal for the RLC compiler. Nothing of it is built, in RLC or in
4Hammer. What was tried with RLC 0.6.4 is listed at the end.

## The problem

RLC lists the values of every argument with `enumerate` and asks `can` for each.
This has two limits:

- A continuous argument, such as a position made of floats, cannot be listed.
- Even on the whole-inch squares of 4Hammer, listing is slow: it is 91% of the
  instructions of a game of the rules alone, and most of it is about squares
  (see the end of [ROADMAP.md](../ROADMAP.md)).

## The idea

A condition in the braces of an action can be a **validator** and not only a
`Bool`. A validator is a value that says whether the arguments of the action are
legal. Since it has a type, other functions can be written for that type, and
tools can use them.

    act move_to(UnitID unit, BoardPosition position) {can_move(unit), reach_of(board, unit)}

`reach_of` returns a validator and does not mention the position, so it can be
built before a position is chosen.

Its only required function is `is_valid`. It takes the validator, the arguments
of the action in order, and the state:

    fun is_valid(Reach reach, UnitID unit, BoardPosition position, Board board) -> Bool

It takes the arguments and not the class of the action, because that class exists
only for a frame with `@classes`, while conditions exist in every frame.

Everything else works as before. Legality is still decided by the braces alone,
actions are complete values, and `can`, `apply`, saved games and replays do not
change.

## What the compiler does

1. **Conditions.** A condition that is not a `Bool` becomes a call to `is_valid`.
   If there is no matching `is_valid`, it is a compile error.
2. **A private function for each action**, in every frame, that builds its
   validators:

       fun _validators_move_to(Movement frame, Board board, UnitID unit, BoardPosition position)

   A parent calls the one of its child, as it does for `can`. So validators are
   always built in the frame that asks, with the arguments the parent has fixed.
   The call must refer to the function directly, because a private name is not
   found from another file. If the compiled code grows, mark these functions as
   never inlined.
3. **With `@classes`**, the list of the validator types, and a function that
   unpacks the action and calls the private one:

       using AnyGameValidator = Reach | DeployZone
       fun validators_of(GameMoveTo action, Game game) -> Vector<AnyGameValidator>

   There is also a `validators_of` for `AnyGameAction`, as there is an `apply`.
   A type used by several actions is listed once. `Bool` is not listed.

### Order of the conditions

`validators_of` is called before the position is chosen, so the position in the
action is only a placeholder. Building a validator may also need an earlier
condition to hold, such as a check that the unit exists. So `validators_of`
checks the conditions **before** a validator, and leaves the validator out when
one of them is false.

A plain `Bool` condition that looks at the continuous argument therefore goes
after the validator, or into its `is_valid`. The compiler could warn when it
comes before.

### Life of a validator

A validator is right only until the next action is applied. It is built again for
each question and is never saved. It may keep facts it worked out once, such as
the enemies that are near. `is_valid` must not change the state.

## What tools do

The compiler knows nothing of the functions below. A tool declares a trait and
uses it on the validators that have it:

    trait<Action, State, V> FromBytes:
        fun from_bytes(V validator, Action action, Vector<Byte> bytes, State state) -> Action

    fun from_bytes(Reach reach, GameMoveTo action, Vector<Byte> bytes, Game game) -> GameMoveTo

A tool that calls the function without testing the trait requires it of every
validator, and does not compile if one lacks it. These functions receive the
whole game as the state. What belongs to the asking frame, such as the unit, is
already in the validator. If a parent fixes an argument, the action of the tool
does not have it, so a validator that needs it there must store it.

### From bytes to an action

The fuzzer, the random player and a trained player all do this:

1. Pick an action, with its discrete arguments filled in.
2. Read the bytes as a plain value between the minimum and maximum of the type.
   If `can apply` accepts it, use it. This way every legal value can be reached.
3. Otherwise call `from_bytes`, and ask `can apply` again.
4. Otherwise try samples, at a density given by the type.
5. Otherwise the answer is "not found", and the player picks another action.

`from_bytes` returns its best attempt, and `can apply` always has the last word.
So a mistake in `from_bytes` can make the search worse, but never makes an illegal
action legal. The fuzzer should count refused attempts, or such a mistake would
only show as a slower search.

"Not found" does not prove that no value is legal. So:

- The fuzzer reports a stuck game only after samples of every action fail, and
  says that none was found.
- Rules must not depend on it. A rule such as "a unit that cannot be placed is
  destroyed" does its own search, written in the game, for example on the
  1-inch grid. The fuzzer must try the same points.

The interface does not need `from_bytes`: a click is already a position, and it
asks `can apply`. It could use another function to draw the area.

### How often each action is picked

An action must be picked before its position is searched, and dropped only when
the search fails. If continuous actions were dropped after one bad try, they
would be picked too rarely. In the other direction, one entry for "move" beside
one for "finish" makes both equally likely, while today "move" has one entry for
each legal square. This is a choice of the player, for example with a weight, and
not a part of the rules.

## What `enumerate` does

For a continuous type it returns one placeholder value. The type itself says
that it is continuous, so nothing is stored in the action. Its minimum and
maximum are functions of the type.

**Validators alone make nothing faster.** The gain comes when positions are no
longer listed.

## Order of work

1. Add validators to the compiler. Games keep working as they are.
2. Teach the fuzzer, the random player and the interface to use them.
3. Stop listing continuous types, first in 4Hammer.

After steps 1 and 2 the full list still exists, so the results can be compared
with it. Players trained on a fixed list of actions need a new output: an action
and some bytes.

## Still open

- **Which state `is_valid` gets.** Proposed: its last parameters are filled from
  the asking frame by type, such as the only `Board` it has. None or more than one
  is a compile error. How this works with a template `is_valid` is not settled.
- **Two waiting children with an action of the same name.** Proposed: return the
  validators of both. `can apply` still decides, so no illegal action can result.
- **Several validators on one action.** All must accept. Proposed: a tool uses the
  first that has the function it needs.
- **A game without validators.** The list of types would be empty. Whether RLC
  allows that is not checked.
- **Floats.** Whether a replay gives the same result on every machine is not
  checked, above all for sine and cosine. Bases in exact contact need a tolerance.
- **The size of the work in the compiler** was not estimated.

## What was tried with RLC 0.6.4

The program below compiles and prints `yes` three times. It has by hand what the
compiler would generate. The child `movement` has no `@classes`, its parent has.

```
import action
import string
import bounded_arg

cls Board:
    Int[9] cells

cls Reach:
    Int unit
    Int limit

fun reach_of(Board board, BInt<0, 3> unit) -> Reach:
    let reach : Reach
    reach.unit = unit.value
    reach.limit = 3 + unit.value
    return reach

fun is_valid(Reach reach, BInt<0, 3> unit, BInt<0, 9> position, Board board) -> Bool:
    return position.value < reach.limit and board.cells[position.value] == 0

act movement(ctx Board board) -> Movement:
    # to be written {unit.value != 2, reach_of(board, unit)}
    act move_to(BInt<0, 3> unit, BInt<0, 9> position) {unit.value != 2, is_valid(reach_of(board, unit), unit, position, board)}
    board.cells[position.value] = 1

@classes
act play() -> Game:
    frm board : Board
    subaction*(board) moving = movement(board)

# the compiler would generate from here
using AnyGameValidator = Reach | Bool

fun _validators_move_to(Movement frame, Board board, BInt<0, 3> unit, BInt<0, 9> position) -> Vector<AnyGameValidator>:
    let out : Vector<AnyGameValidator>
    if unit.value != 2:
        let one : AnyGameValidator
        one = reach_of(board, unit)
        out.append(one)
    return out

fun _validators_move_to(Game frame, BInt<0, 3> unit, BInt<0, 9> position) -> Vector<AnyGameValidator>:
    return _validators_move_to(frame.moving, frame.board, unit, position)

fun validators_of(GameMoveTo action, Game game) -> Vector<AnyGameValidator>:
    return _validators_move_to(game, action.unit, action.position)

# to here. The rest belongs to a tool
trait<Action, State, V> FromBytes:
    fun from_bytes(V validator, Action action, Vector<Byte> bytes, State state) -> Action

fun from_bytes(Reach reach, GameMoveTo action, Vector<Byte> bytes, Game game) -> GameMoveTo:
    let made = action
    made.position = int(bytes[0]) % reach.limit
    return made

fun<V, Action, State> complete(V validator, Action action, Vector<Byte> bytes, State state) -> Action:
    for kind of validator:
        using Kind = type(kind)
        if validator is Kind:
            if validator is FromBytes<Action, State>:
                return from_bytes(validator, action, bytes, state)
    return action

fun show(Bool value):
    if value:
        print("yes"s)
    else:
        print("no"s)

fun main() -> Int:
    let game = play()
    let action : GameMoveTo
    action.unit = 1
    action.position = 8
    show(!can apply(action, game))
    let bytes : Vector<Byte>
    bytes.append(byte(7))
    let made = complete(validators_of(action, game)[0], action, bytes, game)
    show(made.unit.value == 1 and made.position.value == 3)
    show(can apply(made, game))
    return 0
```

`Bool` is in the list only because the example has a single validator.

It also showed what a tool has to know:

- A trait sees free functions, and not methods. So `from_bytes` is a free function.
- `for kind of validator` visits every type of the list, and not only the one it
  holds. Ask `validator is Kind` first.
- A class cannot have a `ref` field, so a validator cannot keep the board. This is
  why the state is an argument.
- A condition that is neither a `Bool` nor anything RLC can use compiles today
  without an error.
