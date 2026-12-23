"""Plays whole games by clicking the interface of src/game_ui.rl, without a
display, and checks that every legal decision has a click.

    python tests/test_ui.py [--games N] [--seed N] [--rlc PATH] [--stdlib DIR]
                            [--program WRAPPER --ui MODULE]

Each click lands on the middle of a widget, as that of a mouse, and must
change the game. The first times that each kind of decision comes up, each
legal action must lead to the same game as some click.
"""
import argparse
import os
import random
import re
import sys
from collections import Counter

os.environ["SDL_VIDEODRIVER"] = "dummy"

import pygame
from rlc import Program, compile, generate_module, load_generated_module, stdlib_file
from rlc.pygame_ui.base import (
    Context, Filled, Players, animate, as_number, as_text, dispatch, draw, hit, items, prepare, theme_of, window_size,
)

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
# how many times each kind of decision is checked for unreachable actions
CHECKS = 3
# the armies made of single units, and the ready ones of the other games
CUSTOM = ["Orks, with your own units", "Adeptus Custodes, with your own units"]
READY = ["Adeptus Custodes", "Morgrim's Butchas"]
# the buttons that end a phase or refuse an occasion, which are clicked less
# often so that more of the game is played
ENDS = "(Done|End|Finish|Skip|No|Nothing|Pass|Cancel|Restart|Go on|Keep)\\b"
# Decisions without a click. Units turn by eighths, and target selection has a
# second entry kept for the scripts written before weapons were split.
HIDDEN = "select_target "


def turns_by_eighths(action):
    degrees = re.search(r"(?:facing|rotation|orientation)\w*: \{?(?:value: )?(-?\d+)", action)
    return degrees is None or int(degrees.group(1)) % 45 == 0


class Table:
    def __init__(self, program, root, seed):
        self.state = program.start()
        self.root = root
        self.ctx = Context(theme_of(root))
        self.chance = Players(self.state, delay=0, seed=seed)
        # what the animations start, checked while the game is as it was before
        # the action
        animate(self.ctx, self.state)
        self.start = self.state.before_step
        self.state.before_step = self.before_step
        self.shots, self.stray = 0, []
        self.frame()

    def before_step(self, action):
        before = [len(animation.playing) for animation in self.ctx.animations]
        self.start(action)
        for animation, count in zip(self.ctx.animations, before):
            for _, shot, _, _ in animation.playing[count:]:
                self.shots += 1
                attack = self.state.state.board.attack_info
                for at, unit in ((shot.start, attack.source_unit_id), (shot.end, attack.target_unit_id)):
                    if (as_number(at.x), as_number(at.y)) not in self.models_of(as_number(unit.id)):
                        self.stray.append(f"a shot at {as_number(at.x)}, {as_number(at.y)} is not at a model of its unit")

    def models_of(self, unit):
        """The pixels of the models of a unit that are on the table."""
        module, game = self.state.module, self.state.state
        models = range(game.board.units.get(unit).contents.models.size())
        pixels = [module.model_at(game, unit, model) for model in models if module.can_model_at(game, unit, model)]
        return {(as_number(at.x), as_number(at.y)) for at in pixels}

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

    def after(self, change):
        """The game after change, which is undone."""
        before, version = self.state.state, self.state.version
        self.state.state = before.clone()
        change()
        after = self.state.as_byte_vector()
        self.state.state, self.state.version = before, version
        return after

    def unreachable(self):
        """The legal actions that no click makes."""
        effects = [effect for _, _, effect in self.effects()]
        named = {self.name(effect) for effect in effects if not callable(effect)}
        missing = [action for action in self.state.legal_actions if self.name(action) not in named]
        reached = {self.after(effect) for effect in effects if callable(effect)} if missing else set()
        missing = [self.name(action) for action in missing
                   if self.after(lambda: self.state.step(action)) not in reached]
        return [name for name in missing if not name.startswith(HIDDEN) and turns_by_eighths(name)]

    def label(self, node, effect):
        """What is clicked: the kind of a square, or the text of a button."""
        if not callable(effect):
            return type(effect).__name__
        if self.is_button(node):
            return self.orders()[node.indices[0]]
        return type(node).__name__

    def is_button(self, node):
        """Whether it is of an order that has no place on the table."""
        return len(node.indices) == 1 and "Reserve" not in type(node).__name__

    def orders(self):
        # kept, since the elements are inside of it
        buttons = self.state.module.choices(self.state.state)
        return [as_text(order.text) for order in items(buttons.list)]

    def pick(self):
        """The army to choose now, once for each player."""
        if self.picks and self.picks[0] in self.orders():
            return self.picks.pop(0)
        return None

    def click(self, rng, wanted=None):
        """Clicks a widget that is not covered by another one, and returns
        what it was. The one labeled wanted is preferred."""
        choices = [(node, button, effect, self.label(node, effect)) for node, button, effect in self.effects()
                   if hit(self.ctx, node.rect.center, button, self.state)[0] is node]
        assert choices, "nothing can be clicked: " + ", ".join(map(self.name, self.state.legal_actions[:5]))
        # a label first, so that those with many squares do not hide the others
        labels = sorted({choice[3] for choice in choices})
        label = rng.choices(labels, [0.1 if re.match(ENDS, name) else 1 for name in labels])[0]
        label = wanted if wanted in labels else label
        node, button, effect, _ = rng.choice([choice for choice in choices if choice[3] == label])
        before = self.state.as_byte_vector()
        event = pygame.event.Event(pygame.MOUSEBUTTONDOWN, pos=node.rect.center, button=button)
        dispatch(self.ctx, self.state, event)
        # there can be nothing to undo, or to change
        assert label.startswith("Restart") or label.endswith("(chosen)") or self.state.as_byte_vector() != before, f"a click on {label} did nothing"
        return label


def constant(file, name):
    with open(os.path.join(SRC, file)) as text:
        return int(re.search(rf"^const {name} = (\d+)", text.read(), re.M).group(1))


def check_table(module):
    """The size of the table is written in pixels, away from that of the board,
    which lies on its side."""
    square = constant("game_ui.rl", "SQUARE")
    size = tuple(constant("vector2d.rl", name) * square for name in ("BOARD_HEIGHT", "BOARD_WIDTH"))
    grounds = [entry.size for entry in vars(module).values()
               if isinstance(entry, type) and entry is not Filled and issubclass(entry, Filled)]
    # the others are the lines on it
    assert max(grounds) == size, f"the table is {max(grounds)}, but the board {size}"


def check_terrain(table):
    """The terrain areas are drawn where the rules have them."""
    drawn = set()
    draw_polygon = pygame.draw.polygon
    pygame.draw.polygon = lambda surface, color, corners, *rest: drawn.add(tuple(corners))
    try:
        table.frame()
    finally:
        pygame.draw.polygon = draw_polygon
    square, length = constant("game_ui.rl", "SQUARE"), constant("vector2d.rl", "BOARD_HEIGHT")
    areas = [[((length - area.corners[i].y.value) * square, area.corners[i].x.value * square) for i in range(4)]
             for area in items(table.state.state.board.terrain_areas)]
    # the corner of the table is the same for all of them
    places = [{(x - area[0][0], y - area[0][1]) for (x, y), *_ in drawn
               if tuple((x - area[0][0] + left, y - area[0][1] + top) for left, top in area) in drawn}
              for area in areas]
    assert set.intersection(*places), "the terrain is not drawn where it is"


def widgets(node, value):
    """All that is drawn now, with the value that each shows."""
    yield node, value
    for child, part in getattr(node, "shown", ()):
        yield from widgets(child, part)


def crowded_names(table):
    """The names of units that cover a base or another name, though the rules
    of the interface found them a free place, and how many had none."""
    # the outermost widget of each name; the lines to the units have no size
    drawn = {}
    for node, value in widgets(table.root, table.state.state):
        if hasattr(value, "line_start") and node.rect.width:
            drawn.setdefault(id(value), (value, node.rect))
    names = list(drawn.values())
    bases = [node.rect for node in table.ctx.targets if len(node.indices) == 2 and node.rect.width == node.rect.height]
    assert bases or not names, "no base was found"
    problems = []
    for name, rect in names:
        # the space over and under the letters is not seen
        seen = rect.inflate(-2, 13 - rect.height)
        for base in bases:
            x = max(seen.left, min(base.centerx, seen.right)) - base.centerx
            y = max(seen.top, min(base.centery, seen.bottom)) - base.centery
            if name.free and x * x + y * y < (base.width // 2 - 1) ** 2:
                problems.append(f"the name {as_text(name.text)} covers a base")
        for other, place in names:
            if other is not name and name.free and other.free and seen.colliderect(place.inflate(-2, 13 - place.height)):
                problems.append(f"the name {as_text(name.text)} covers {as_text(other.text)}")
    return problems, len(names), sum(not name.free for name, _ in names)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--games", type=int, default=2)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--rlc", default="rlc")
    parser.add_argument("--stdlib", default=None, help="the stdlib of rlc, when not the installed one")
    parser.add_argument("--program", help="the python wrapper of the game compiled earlier, beside its library")
    parser.add_argument("--ui", help="the interface generated earlier")
    options = parser.parse_args()

    source = os.path.join(SRC, "game_ui.rl")
    if options.ui:
        module = load_generated_module("four_hammer_ui", options.ui)
    else:
        entry = stdlib_file("ui/pygame_entry.rl", options.rlc, options.stdlib)
        module = generate_module("four_hammer_ui", [source, entry], "emit_ui",
                                 rlc_compiler=options.rlc, rlc_includes=[SRC], stdlib=options.stdlib)
    check_table(module)
    pygame.font.init()
    made, checked, failures = Counter(), Counter(), []
    named = unplaced = shots = 0
    if options.program:
        game = Program(options.program)
    else:
        game = compile([source], rlc_compiler=options.rlc, rlc_includes=[SRC], stdlib=options.stdlib)
    with game as program:
        for seed in range(options.seed, options.seed + options.games):
            table = Table(program, module.build(), seed)
            rng = random.Random(seed)
            # every other game with armies made of single units
            armies = CUSTOM if seed % 2 == 0 else READY
            table.picks = armies[::-1] if seed % 4 < 2 else list(armies)
            seen_terrain = False
            while not table.state.is_done():
                if not seen_terrain and table.state.state.board.terrain_areas.size():
                    check_terrain(table)
                    seen_terrain = True
                problems, count, crowded = crowded_names(table)
                failures += problems
                named, unplaced = named + count, unplaced + crowded
                kinds = frozenset(str(a).split()[0] for a in table.state.legal_actions)
                if checked[kinds] < CHECKS:
                    checked[kinds] += 1
                    for action in table.unreachable():
                        failures.append(f"no click for {action}")
                made[table.click(rng, table.pick())] += 1
                table.frame()
            shots += table.shots
            failures += table.stray
            score = [table.state.state.board.score[i].value for i in range(2)]
            print(f"game {seed}: finished, score {score[0]} - {score[1]}", flush=True)
    print(f"{sum(made.values())} clicks on {len(made)} labels, {sum(checked.values())} decisions checked")
    print("  " + ", ".join(sorted(made)))
    print(f"{named} names of units drawn, {unplaced} without a free place")
    print(f"{shots} shots drawn")
    assert named, "no name of a unit was found"
    assert shots, "nothing was shot"
    for failure in sorted(set(failures)):
        print("FAIL:", failure)
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
