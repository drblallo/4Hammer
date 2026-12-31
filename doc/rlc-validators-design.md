# Validators: a design for continuous arguments in RLC

This is a design for the RLC compiler. The validators in the compiler and their use
by the fuzz mode `legal` are written and tested, but not released: RLC 0.6.4 does not
have them. The other tools do not use validators yet, and neither does 4Hammer. What was tried with RLC
0.6.4 before writing it is listed at the end.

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
2. **A class for each action that has validators**, in every frame, with a field
   for each validator in its braces. For an action with `{can_move(unit), reach_of(board, unit), zone_of(player)}`:

       cls MovementMoveToValidators:
           Bool | Reach first
           Bool | Zone second

   A field is `false` when its validator was not built. The number of validators is
   known when compiling, so no vector is needed. After `tenth` the fields are
   `validator_11` and so on.

   An action without validators gets no class and no function of its own, since
   `can` already answers for it. A first version made an empty class for each: it
   doubled the checked program of 4Hammer, which has no validators.

   When a frame has many statements for the same action, they share the class. When
   many children give validators to one action of their parent, what the parent
   returns is an alternative of their classes, such as `AnyGameMoveToValidators`.
3. **A private function for each of those actions**, that fills the class:

       fun _validators_move_to(Movement frame, Board board, UnitID unit, BoardPosition position) -> MovementMoveToValidators

   A parent calls the one of its child, as it does for `can`, and returns the class
   of the child as it is. So validators are always built in the frame that asks,
   with the arguments the parent has fixed. The call must refer to the function
   directly, because a private name is not found from another file. If the
   compiled code grows, mark these functions as never inlined.
4. **With `@classes`**, a union with one member for each group of actions that can
   wait together, as `ResumptionGameAction` has for the actions:

       GameValidatorGroup0 = GameNoValidators | MovementMoveToValidators
       GameValidatorGroup1 = GameNoValidators | DeploymentDeployAtValidators
       using ResumptionGameValidators = GameValidatorGroup0 | GameValidatorGroup1

   `GameNoValidators` is an empty class, shared by the actions without validators.
   The names of the groups cannot be written in a program, as those of the groups of
   actions: a tool goes through them with `for kind of value`.

   `resumption_group` already turns the resume index of the game into the number of
   the group, and serves here too. Points with the same actions share a group. A tool
   then handles only the validators that are possible where the game waits.
5. **With `@classes`**, a function that unpacks an action and calls the private one.
   It takes the action because a validator may depend on its discrete arguments,
   such as the unit:

       fun validators_of(GameMoveTo action, Game game) -> MovementMoveToValidators
       fun validators_of(AnyGameAction action, Game game) -> ResumptionGameValidators

### Two waiting actions with one name

`subaction*` cannot list two children of the same type. It is a compile error:

```
frm first = child()
frm second = child()
subaction* first, second    # error: both are Child
```

Both would wait for the same actions, and nothing in `game.go()` says which child is
meant. RLC 0.6.4 accepts it. No test of RLC does this: `either_subaction.rl` and
`resumption_action_waits.rl` list children of different types. Neither does 4Hammer.

A name cannot be repeated in one `actions:` block either, for the same reason.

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

The compiler knows nothing of the functions below. The game writes one function for
each validator that can help, and nothing else, neither a trait nor a mark on the
type:

    fun from_random(Reach reach, BoardPosition out, Vector<Byte> random, Int index, Game game)

It fills one argument, the one of the type of `out`, from the bytes that start at
`index`. It must use only those bytes, so that an input can be played again. It
receives the whole game as the state: what belongs to the asking frame, such as the
unit, is already in the validator.

It gives its best attempt, and `can apply` has the last word. So a mistake in it can
make the search worse, but never makes an illegal action legal. If it is missing, the
values are listed as before.

`enumerate` does not change, since training and the interface use it too. The fuzzer
has its own functions, in `entry/fuzzer_choices.rl` of the standard library:

- `fuzzer_enumerate` lists an action without the arguments that a validator can fill.
- `fuzzer_complete` looks for those arguments.

### What the fuzzer does at each step

1. List the actions of the place where the game waits, once for each place. An action
   that misses an argument has one entry for each combination of the others.
2. Drop the entries that cannot be played. The bytes pick one of the rest.
3. If it misses an argument, read it as a plain value first, so that every legal value
   can be reached. Then ask `from_random`, up to seven times. If many validators can
   fill it, the bytes say which one.
4. If nothing is found, drop the entry and pick another.
5. If no entry is left, list all the actions as before. With `--fuzz-print=actions`
   it says that no `from_random` found the action.
6. If there are still none, the game is stuck, and this is reported as a mistake.

So a stuck game is still proven, but only with arguments that can be listed. With an
`Int` or a `Float`, step 5 cannot list them.

### Results on 4Hammer

Measured on a copy of the game where all but one of the actions that take a position
have a validator with `from_random`. The one left out is `place_returned_model`, for
which only the nearest places are legal.

| 24 random inputs of 4 KB | Time |
| --- | --- |
| RLC 0.6.4 | 18.1 to 18.3 s |
| new library, game without validators | 18.4 to 19.0 s |
| new library, game with `from_random` | 3.9 to 4.3 s |

- In 240 games all the actions had to be listed 12 times. Each time it was for
  `place_disembarking_model`.
- The game without validators plays the same actions as before.
- Building the fuzzer takes about as long as before.

### How often each action is picked

This changed, and is still open. An action that misses an argument is one entry,
while before it had one for each legal position. So "cancel" is now as likely as
"move". This is how often some actions were played in 100 games:

| Action | Listed | One entry | 16 entries |
| --- | --- | --- | --- |
| `move_to` | 3459 | 1544 | 3184 |
| `charge_move_to` | 25 | 3 | 16 |
| `select_melee_model` | 127 | 13 | 55 |
| `melee_waypoint` | 278 | 5 | 75 |
| `roll` | 6294 | 4084 | 5262 |
| time of the 24 inputs | 18.4 to 25.1 s | 4.0 to 4.3 s | 7.0 to 7.5 s |

The last column is an experiment that is not in RLC: an entry that misses an argument
is picked as often as 16 others.

With it, one game got stuck, which is a mistake of 4Hammer and not of the fuzzer. A
tank that advanced and is in melee can be selected to shoot for the sake of the
stratagem Advanced Stabilisers. It then has to use it, but still cannot shoot, because
of the melee, and nothing is legal.

## Order of work

1. Add validators to the compiler. Games keep working as they are. **Done**, not
   released.
2. Let the fuzz mode `legal` use `from_random`. **Done**, not released.
3. Convert 4Hammer, when a release of RLC has both.
4. Do the same for the random player, the fuzzer of the interface and training.

The full list still exists, so the results can be compared with it. Players trained on a fixed list of actions need a new output: an action
and some bytes.

## Still open

- A name repeated in one `actions:` block is not an error yet.
- How often an action that misses an argument is picked.

## What was tried with RLC 0.6.4

This was written before the compiler had validators. Its `from_bytes` became
`from_random`, which fills one argument and not the whole action.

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

- A trait sees free functions, and not methods. So `from_bytes`, now `from_random`, is a free function.
- `for kind of validator` visits every type of the list, and not only the one it
  holds. Ask `validator is Kind` first.
- A class cannot have a `ref` field, so a validator cannot keep the board. This is
  why the state is an argument.
- A condition that is neither a `Bool` nor anything RLC can use compiles in 0.6.4
  without an error.
