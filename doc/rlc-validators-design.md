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

Its only required function is `is_valid`. It takes the validator, and then what
`can` takes: the frame of the action, the `ctx` arguments of that frame, and the
arguments of the action, in order:

    fun is_valid(Reach reach, Movement frame, Board board, UnitID unit, BoardPosition position) -> Bool

The frame is always the innermost one, which declares the action. A validator for
several frames takes the frame as a template:

    fun<F> is_valid(Setup setup, F frame, Board board, BoardPosition position) -> Bool

This serves every frame whose `ctx` arguments are the same. A frame with others
needs its own `is_valid`, which can call the shared one.

It takes the arguments and not the class of the action, because that class exists
only for a frame with `@classes`, while conditions exist in every frame.

Everything else works as before. Legality is still decided by the braces alone,
actions are complete values, and `can`, `apply`, saved games and replays do not
change.

## What the compiler does

1. **Conditions.** A condition that is not a `Bool` becomes a call to `is_valid`.
   If there is no matching `is_valid`, it is a compile error.
2. **A class for each action**, in every frame, with a field for each validator
   in its braces. For an action with `{can_move(unit), reach_of(board, unit), zone_of(player)}`:

       cls MovementMoveToValidators:
           Bool | Reach first
           Bool | Zone second

   A field is `false` when its validator was not built. The class of an action
   without validators is empty: `can` already answers for it. The number of
   validators is known when compiling, so no vector is needed.
3. **A private function for each action**, in every frame, that fills the class:

       fun _validators_move_to(Movement frame, Board board, UnitID unit, BoardPosition position) -> MovementMoveToValidators

   A parent calls the one of its child, as it does for `can`, and returns the class
   of the child as it is. So validators are always built in the frame that asks,
   with the arguments the parent has fixed. The call must refer to the function
   directly, because a private name is not found from another file. If the
   compiled code grows, mark these functions as never inlined.
4. **With `@classes`**, a union with one member for each group of actions that can
   wait together, as `ResumptionGameAction` has for the actions:

       GameValidatorGroup0 = MovementMoveToValidators | MovementFinishValidators
       GameValidatorGroup1 = DeploymentDeployAtValidators
       using ResumptionGameValidators = GameValidatorGroup0 | GameValidatorGroup1

   `resumption_group` already turns the resume index of the game into the number of
   the group, and serves here too. Points with the same actions share a group. A tool
   then handles only the validators that are possible where the game waits.
5. **With `@classes`**, a function that unpacks an action and calls the private one.
   It takes the action because a validator may depend on its discrete arguments,
   such as the unit:

       fun validators_of(GameMoveTo action, Game game) -> MovementMoveToValidators
       fun validators_of(AnyGameAction action, Game game) -> ResumptionGameValidators

### Two waiting actions with one name

Two actions with one name must never be able to wait at the same time. This is a
compile error, found from the resumption points. Nothing is checked at run time.

- **In one `actions:` block** the choices always wait together, so a name cannot be
  repeated.
- **In `subaction(board) first, second`** the compiler takes the points where each
  child can be at that statement. If a point of one and a point of the other ask for
  the same name, it does not compile.
  - With `subaction*` the children advance on their own, so any point of one can
    meet any point of the other.
  - With `subaction`, when both children were just made, only the points where they
    first wait can meet. A name asked later in a child is no conflict. If the
    children may have advanced before, all their points count.

After this check, at most one child can ask for a name at that statement, so the
compiler also knows which child gets the action.

RLC 0.6.4 accepts such programs. It gives the action to the first child of the list,
and aborts with "called without respecting precondition" if only the second allows
it. In an `actions:` block it does not complain: the condition of the second action
is met, and the body of the first runs. Its tests with several children,
`either_subaction.rl` and `resumption_action_waits.rl`, give every action another
name. 4Hammer has no such names, neither in its side-by-side menus nor in its
`actions:` blocks.

### Order of the conditions

`validators_of` is called before the position is chosen, so the position in the
action is only a placeholder. Building a validator may also need an earlier
condition to hold, such as a check that the unit exists. So `validators_of`
checks the plain conditions **before the first** validator, and leaves every field
`false` when one of them is false.

A plain `Bool` condition that looks at the continuous argument therefore goes
after the validator, or into its `is_valid`. The compiler could warn when it
comes before.

### Fields of a validator

`is_valid` can read everything from the frame and the state, so it needs no
fields. They are for two other uses, and are optional:

- **Tools.** A tool has the game and not the frame that asks. In 4Hammer,
  `move_to` uses the variables `original`, `kind` and `skies` of its frame. What a
  tool needs of these goes in the validator.
- **Constants.** 9 of the 17 actions that take a position use `setup_at_valid`,
  with another unit and another constant such as `MovementKind::scout`. With
  fields, one type serves all nine. Eight of their frames have only the board as
  `ctx`; `resolve_core_movement` has one more, and needs its own `is_valid`.

### Life of a validator

A validator is right only until the next action is applied. It is built again for
each question and is never saved. It may keep facts it worked out once, such as
the enemies that are near. `is_valid` must not change the state.

## What tools do

The compiler knows nothing of the functions below. A tool declares a trait and
uses it on the validators that have it. It goes through them with
`for one of set`, so it needs neither their names nor their number:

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
3. Otherwise call `from_bytes` of each validator that has it, and ask `can apply`
   about each result. All validators must accept, so if they rarely agree it is
   better to write them as one.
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

- **The size of the work in the compiler** was not estimated.

## What was tried with RLC 0.6.4

The program below compiles and prints `yes` seven times. It has by hand what the
compiler would generate, for an action with two validators, but with one flat union
and no groups. The child `movement`
has no `@classes`, its parent has. Here `is_valid` does not take the frame, since a
condition cannot name its own frame today. A shared `is_valid` with the frame as a
template was tried apart, with two kinds of frame, and works.

```
import action
import string
import bounded_arg

cls Board:
    Int[9] cells
cls Reach:
    Int limit
cls Zone:
    Int first
fun reach_of(Int limit) -> Reach:
    let r : Reach
    r.limit = limit
    return r
fun zone_of(Int first) -> Zone:
    let z : Zone
    z.first = first
    return z
fun is_valid(Reach r, BInt<0, 3> unit, BInt<0, 9> position, Board board) -> Bool:
    return position.value < r.limit
fun is_valid(Zone z, BInt<0, 3> unit, BInt<0, 9> position, Board board) -> Bool:
    return position.value >= z.first

act movement(ctx Board board) -> Movement:
    # to be written {unit.value != 2, reach_of(5), zone_of(3)}
    act move_to(BInt<0, 3> unit, BInt<0, 9> position) {unit.value != 2, is_valid(reach_of(5), unit, position, board), is_valid(zone_of(3), unit, position, board)}
    act finish()

@classes
act play() -> Game:
    frm board : Board
    subaction*(board) moving = movement(board)

# generated for every action, also without @classes
cls MovementMoveToValidators:
    Bool | Reach first
    Bool | Zone second
cls MovementFinishValidators:
    pass

fun _validators_move_to(Movement frame, Board board, BInt<0, 3> unit, BInt<0, 9> position) -> MovementMoveToValidators:
    let out : MovementMoveToValidators
    out.first = false
    out.second = false
    if unit.value != 2:
        out.first = reach_of(5)
        out.second = zone_of(3)
    return out

# generated with @classes
using AnyGameValidators = MovementMoveToValidators | MovementFinishValidators
fun validators_of(GameMoveTo action, Game game) -> MovementMoveToValidators:
    return _validators_move_to(game.moving, game.board, action.unit, action.position)
fun validators_of(GameFinish action, Game game) -> MovementFinishValidators:
    let out : MovementFinishValidators
    return out
fun validators_of(AnyGameAction action, Game game) -> AnyGameValidators:
    let out : AnyGameValidators
    if action is GameMoveTo:
        out = validators_of(action, game)
    if action is GameFinish:
        out = validators_of(action, game)
    return out

# a tool: visits every validator there is, whatever the action
trait<Action, State, V> FromBytes:
    fun from_bytes(V validator, Action action, Int bytes, State state) -> Action
fun from_bytes(Reach r, GameMoveTo action, Int bytes, Game game) -> GameMoveTo:
    let made = action
    made.position = bytes % r.limit
    return made
fun from_bytes(Zone z, GameMoveTo action, Int bytes, Game game) -> GameMoveTo:
    let made = action
    made.position = z.first + bytes % (9 - z.first)
    return made

fun<V> try_one(V validator, GameMoveTo action, Int bytes, Game game, GameMoveTo found, Int seen):
    for kind of validator:
        using Kind = type(kind)
        if validator is Kind:
            if validator is FromBytes<GameMoveTo, Game>:
                seen = seen + 1
                let made = from_bytes(validator, action, bytes, game)
                if can apply(made, game):
                    found = made
fun<S> try_all(S set, GameMoveTo action, Int bytes, Game game, GameMoveTo found, Int seen):
    for one of set:
        try_one(one, action, bytes, game, found, seen)

fun show(Bool b):
    if b:
        print("yes"s)
    else:
        print("no"s)
fun main() -> Int:
    let game = play()
    let action : GameMoveTo
    action.unit = 1
    action.position = 8
    let seen = 0
    let found = action
    try_all(validators_of(action, game), action, 4, game, found, seen)
    show(seen == 2)
    show(can apply(found, game))
    show(found.unit.value == 1)
    action.unit = 2
    seen = 0
    try_all(validators_of(action, game), action, 4, game, found, seen)
    show(seen == 0)
    let any : AnyGameAction
    any = action
    let v = validators_of(any, game)
    show(v is MovementMoveToValidators)
    let last : GameFinish
    any = last
    let w = validators_of(any, game)
    show(w is MovementFinishValidators)
    seen = 0
    try_all(validators_of(last, game), action, 4, game, found, seen)
    show(seen == 0)
    return 0
```

It also showed what a tool has to know:

- A trait sees free functions, and not methods. So `from_bytes` is a free function.
- `for kind of validator` visits every type of the list, and not only the one it
  holds. Ask `validator is Kind` first.
- A class cannot have a `ref` field, so a validator cannot keep the board. This is
  why the state is an argument.
- A condition that is neither a `Bool` nor anything RLC can use compiles today
  without an error.
