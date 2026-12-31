# 4Hammer

> A reinforcement learning environment implementing **Warhammer 40,000: Combat Patrol** game mode, designed for evaluating deep learning algorithms, language models, and more.

![The interface](./imgs/ui.png)

[Documentation](https://rl-language.github.io/4hammer.html) [paper](https://arxiv.org/abs/2505.13638)

For the current rules engine, start with the [guide to the engine](doc/engine-guide.md)
and its [game-state/property reference](doc/game-state-reference.md). They explain
implemented scope, units/models, ownership, and combat progress.
The [technical architecture guide](doc/rulebook-architecture.md) covers implementation
and extension points. [ROADMAP.md](ROADMAP.md) tracks the edition migration and
validated scope; historical project descriptions below are not a current-edition
datasheet/mission coverage claim.

Faction adapters live under `src/factions/`; see the
[Orks module map](src/factions/orks/README.md) and
[Orks documentation index](doc/factions/orks/README.md), and those of the
[Custodes](src/factions/custodes/README.md) with
[what is missing](doc/factions/custodes/README.md).

### Rationale

**Warhammer 40,000 (10th edition)** is a non-deterministic, zero-sum board game requiring several hours to play. Successfully playing it necessitates:
- Extensive upfront learning to master the numerous rules and interactions through trial and error.
- The capability to interpret complex natural language rules to determine their effects on game states.

Creating an agent that excels at this game is challenging, as evidenced by its placement in the 95th percentile for complexity on [BoardGameGeek](https://boardgamegeek.com/boardgame/386136/warhammer-40000-tenth-edition).

### Features

**4Hammer** can be utilized in two primary modes:

#### Headless Mode
- **Six Combat Patrol Factions**: Currently includes 6 of the existing 35 Combat Patrol factions.
- **Python, C, and C++ Interoperability**: All features in headless mode are accessible from these languages.
- **Action Enumeration and Validation**: Ability to list all possible game actions and validate actions for given game states.
- **State Serialization**: Supports both textual and binary serialization for displaying or storing game states.
- **Action Trace Serialization**: Actions and action sequences can be serialized in both textual and binary formats.
- **Machine Learning Serializer**: A default serialization method optimized for machine learning applications is provided.

#### Graphical Mode
- **Window and web page**: The same interface, written in Rulebook in [game_ui.rl](./src/game_ui.rl), runs in a window with pygame and in a browser through WebAssembly.
- **Programs as players**: Each seat can be given to a person, a random player, a trained network, or a Python or Rulebook function.
- **Follows the rules**: Buttons and targets are generated from the actions of the rules, and only the legal ones can be clicked.

---

### Running Headless Mode

```bash
# Clone the repository
git clone https://github.com/rl-language/4Hammer
cd 4Hammer

# Setup Python environment
python3 -m pip install virtualenv
python3 -m virtualenv .venv
source .venv/bin/activate
pip install rl_language

# Test the compiler (compilation takes a few seconds)
rlc-random src/full_game.rl
```

Examples can be found in the `examples` directory:
- [gym\_jit\_example.py](./examples/gym_jit_example.py): Demonstrates typical ML usage with just-in-time rule compilation and interaction via a gym-like interface. The scripts expects to be run from the root of the repository, not not from the example directory.

```python
env = SingleRLCEnvironment(program)
while not env.is_done_underling():
    action_index = env.random_valid_action_index()
    print(program.to_string(env.actions()[action_index]))
    env.step(action_index)
```

- [use\_rules\_from\_python.py](./examples/use_rules_from_python.py): Illustrates ahead-of-time compilation and direct function invocation from Python. Yout need to compile the libraries by hand with

```bash
rlc src/full_game.rl  -o examples/lib.so -O2 --shared # compile rules library
rlc src/full_game.rl -o examples/wrapper.py --python # emit the wrapper
python examples/use_rules_from_python.py  # executes the example
```

The example shows that you can inspect the content of the rules directly from python.
```python
state = rules.play()
print(state.board.reserve_units.size())
rules.can_pick_insidious_infiltrators(state)
rules.pick_insidious_infiltrators(state)
print(state.board.reserve_units.size())
```

Detailed documentation of supported mechanics is available [here](./doc).

#### Learning

The provided rule set, written in pure Rulebook Language, leverages the existing implementation provided by RLC. While not efficient enough for entire game learning, it effectively handles smaller scenarios like single shooting sequences.

An example of maximizing shooting damage is available [here](./examples/single_shooting_maximize.rl):

```bash
rlc-learn examples/single_shooting_maximize.rl -o /tmp/net -i src/ --steps-per-env 1000 --lr 0.00001
```

![Example Learning](./imgs/example_leaerning.png)

Attempting to learn from a full game (tested on NVIDIA RTX 4070, Intel Core i7-9700K CPU @ 3.60GHz) yielded modest results from playing a single turn:

```bash
cd src && rlc-learn ../examples/single_turn.rl --steps-per-env 3500 --lr 0.00001 -i src/ --league-play
```

Results:

![Player 1 Returns](./imgs/player1-single-turn-rewards.png)
![Player 2 Returns](./imgs/player2-single-turn-rewards.png)

---
Since it is a adversarial setup, players can always reduce the opponent score by being more conservative, so the end game returns displayed in the image do not always trend higher as you would expect from a single player game.

### Graphical Mode

The interface needs [RLC](https://github.com/rl-language/rlc/) 0.6.4 or later, and pygame:

```bash
pip install pygame
rlc-pygame src/game_ui.rl -i src
```

Dice are rolled by themselves. A click on a base, or on a unit in reserve, gives the order that is legal for it: green rings are around those that can act, and yellow ones around the possible targets. Green dots are the places a unit can go to, and a right click on one of its own models moves the unit to the place of that model. Everything else that can be decided is a button beside the table. An objective has the color of the player who controls it. The unit under the mouse is described beside the table, with its profile and weapons.

The options of `rlc-pygame` give seats to programs, among other things:

```bash
rlc-pygame src/game_ui.rl -i src --player 1=random              # play against a random player
rlc-pygame src/game_ui.rl -i src --player 0=random --player 1=random
rlc-pygame src/game_ui.rl -i src --player 1=network.pt          # a network of rlc-learn
rlc-pygame src/game_ui.rl -i src --actions                      # list the legal actions too
```

[llm\_player.py](./examples/llm_player.py) gives a seat to Gemini, and prints why it makes each move:

```bash
pip install google-genai
export GEMINI_API_KEY=...
rlc-pygame src/game_ui.rl -i src --player 0=examples/llm_player.py:choose
```

To draw a game without a display, as for a report, set `SDL_VIDEODRIVER=dummy` and use `--frames` and `--screenshot`.

A recorded sequence of actions, such as a game of [trace.txt](./trace.txt), is replayed with `rlc-action src/full_game.rl FILE`.

#### Building

CMake 3.21 or later and Ninja build the rest. CMake finds RLC in `.venv`, or where `-Drlc_DIR=PREFIX/share/rlc/cmake` says.

```bash
cmake -S . -B build -G Ninja
ninja -C build                    # the wrappers, the interface and the documentation
ninja -C build run                # open the window, compiling only after a change
ninja -C build python_wrapper     # Python wrappers without JIT compilation
ninja -C build rlc_rules_fuzzer   # a fuzzer of the rules
ctest --test-dir build            # play whole games by clicking the interface
```

With `wasm-ld`, the WebAssembly linker of LLVM, the game is also built as a web page. It is in the package `lld` of most systems. Any static web server can serve the page:

```bash
ninja -C build web
python -m http.server -d build/web 8000
```

Open http://localhost:8000/?1=random to play against a random player. `node tests/test_web.cjs build/web` plays the page in headless Chromium, and needs playwright.

---

### Running rule tests

They build without the interface, one test at a time through CTest:

```bash
cmake -S . -B build-tests -DBUILD_GAME=OFF
ctest --test-dir build-tests --output-on-failure -j 4
```

See [tests/README.md](tests/README.md) for selecting tests and how expected failures are reported.

### Contacts

Join us on [Discord](https://discord.gg/saSEj9PAt3) or mail us at massimo.fioravanti@polimi.it



