"""Plays whole games by clicking the interface of src/game_ui.rl, without a
display, and checks that every legal decision has a click.

    python tests/test_ui.py [--games N] [--seed N] [--rlc PATH] [--stdlib DIR]

Each click lands on the middle of a widget, as that of a mouse, and must
make the action it promises. The first times that each kind of decision
comes up, all the legal actions must be reachable, with some selection.
"""
import argparse
import os
import random
import re
import sys
from collections import Counter

os.environ["SDL_VIDEODRIVER"] = "dummy"

import pygame
from rlc import compile, generate_module, stdlib_file
from rlc.pygame_ui.base import (
    Context, Filled, Players, as_text, dispatch, draw, hit, prepare, selection, theme_of, window_size,
)

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
# how many times each kind of decision is checked for unreachable actions
CHECKS = 3
# the orders that end a phase or refuse an occasion, which are clicked less
# often so that more of the game is played
ENDS = "Game(Done|End|Skip|No|Nothing)"


class Table:
    def __init__(self, program, root, seed):
        self.state = program.start()
        self.root = root
        self.ctx = Context(theme_of(root))
        self.chance = Players(self.state, delay=0, seed=seed)
        self.frame()

    def frame(self):
        while self.chance.update():
            self.chance()
        surface = pygame.Surface(window_size(self.root, self.state.state, self.ctx, self.state))
        draw(surface, self.root, self.state.state, self.ctx, self.state)

    def name(self, action):
        """The text of an action, as "move_unit {id: 1}", also for one of a
        click, whose name is only in its class, GameMoveUnit."""
        text = as_text(self.state.module.to_string(action)).strip()
        kind = type(action).__name__
        if kind.endswith("AnyGameAction"):
            return text
        return re.sub("(?<!^)(?=[A-Z])", "_", kind.removeprefix("Game")).lower() + " " + text

    def effects(self):
        """What each click on a widget does now, with the widget."""
        for node in self.ctx.targets:
            # 0 is the mouse without a button
            for button in filter(None, node.buttons):
                effect = prepare(self.state, node, button)
                if effect is not None:
                    yield node, button, effect

    def actions(self):
        return {self.name(effect) for _, _, effect in self.effects() if not callable(effect)}

    def unreachable(self):
        """The legal actions that no click makes, whatever is selected."""
        missing = {self.name(action) for action in self.state.legal_actions} - self.actions()
        chosen = selection(self.state)
        before = dict(chosen)
        selects = [effect for _, _, effect in self.effects() if callable(effect)]
        for select in selects if missing else []:
            chosen.clear()
            select()
            self.frame()
            missing -= self.actions()
            if not missing:
                break
        chosen.clear()
        chosen.update(before)
        self.frame()
        return sorted(missing)

    def click(self, rng):
        """Clicks a widget that is not covered by another one, and returns
        whether that made an action."""
        choices = [(node, button, effect) for node, button, effect in self.effects()
                   if hit(self.ctx, node.rect.center, button, self.state)[0] is node]
        assert choices, "nothing can be clicked"
        actions = [choice for choice in choices if not callable(choice[2])]
        selects = [choice for choice in choices if callable(choice[2])]
        if actions and (not selects or rng.random() < 0.7):
            # a kind of action first, so that those with many squares do not
            # hide the others
            kinds = sorted({type(effect).__name__ for _, _, effect in actions})
            kind = rng.choices(kinds, [0.1 if re.match(ENDS, name) else 1 for name in kinds])[0]
            node, button, effect = rng.choice([c for c in actions if type(c[2]).__name__ == kind])
        else:
            node, button, effect = rng.choice(selects)
        moves, chosen = self.state.version, dict(selection(self.state))
        event = pygame.event.Event(pygame.MOUSEBUTTONDOWN, pos=node.rect.center, button=button)
        dispatch(self.ctx, self.state, event)
        if callable(effect):
            assert dict(selection(self.state)) != chosen, f"a click on {type(node).__name__} selected nothing"
            return None
        assert self.state.version != moves, f"a click on {type(node).__name__} did nothing"
        return type(effect).__name__


def constant(file, name):
    with open(os.path.join(SRC, file)) as text:
        return int(re.search(rf"^const {name} = (\d+)", text.read(), re.M).group(1))


def check_table(module):
    """The size of the table is written in pixels, away from that of the board."""
    square = constant("game_ui.rl", "SQUARE")
    size = tuple(constant("vector2d.rl", name) * square for name in ("BOARD_WIDTH", "BOARD_HEIGHT"))
    grounds = [entry.size for entry in vars(module).values()
               if isinstance(entry, type) and entry is not Filled and issubclass(entry, Filled)]
    # the others are the lines on it
    assert max(grounds) == size, f"the table is {max(grounds)}, but the board {size}"


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--games", type=int, default=2)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--rlc", default="rlc")
    parser.add_argument("--stdlib", default=None, help="the stdlib of rlc, when not the installed one")
    options = parser.parse_args()

    source = os.path.join(SRC, "game_ui.rl")
    entry = stdlib_file("ui/pygame_entry.rl", options.rlc, options.stdlib)
    module = generate_module("four_hammer_ui", [source, entry], "emit_ui",
                             rlc_compiler=options.rlc, rlc_includes=[SRC], stdlib=options.stdlib)
    check_table(module)
    pygame.font.init()
    made, checked, failures = Counter(), Counter(), []
    with compile([source], rlc_compiler=options.rlc, rlc_includes=[SRC],
                 stdlib=options.stdlib, optimized=True) as program:
        for seed in range(options.seed, options.seed + options.games):
            table = Table(program, module.build(), seed)
            rng = random.Random(seed)
            while not table.state.is_done():
                kinds = frozenset(str(a).split()[0] for a in table.state.legal_actions)
                if checked[kinds] < CHECKS:
                    checked[kinds] += 1
                    for action in table.unreachable():
                        failures.append(f"no click for {action}")
                made[table.click(rng)] += 1
                table.frame()
            score = [table.state.state.board.score[i].value for i in range(2)]
            print(f"game {seed}: finished, score {score[0]} - {score[1]}", flush=True)
    del made[None]
    print(f"{sum(made.values())} actions of {len(made)} kinds, {sum(checked.values())} decisions checked")
    print("  " + ", ".join(sorted(made)))
    for failure in sorted(set(failures)):
        print("FAIL:", failure)
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
