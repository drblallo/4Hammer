# Tables and secondary missions of the Warhammer Event Companion

Source: https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/

A whole game (`play()` in [full_game.rl](../src/full_game.rl)) is on a table of
44 by 60 inches. After the armies the first player chooses the battlefield and
one of its three layouts, and then each player its secondary missions.

## The table

| File | What is in it |
| --- | --- |
| [deployment_maps.rl](../src/deployment_maps.rl) | The six deployment maps: how deep a point is in a deployment zone or a territory |
| [battle_layouts.rl](../src/battle_layouts.rl) | The 45 layouts, three for each of 15 pairs of force dispositions: terrain areas, objectives and deployment map |
| [geometry.rl](../src/geometry.rl) | `TerrainArea`, with four corners, so that it can stand at an angle |

- The second player is the attacker, with the zone at y 0, and the first player
  the defender. Everything in a layout is the same after half a turn.
- The layouts were measured on the pictures of the source, and their corners
  rounded to whole inches: they are up to half an inch from the picture, and
  the deployment zones and the centres are exact.
- An objective in a terrain area has that area as its range. Areas that touch
  in the picture and are one area have the same number in `joined`.
- Terrain is as in [the report about it](terrain-objectives.md): an area gives
  cover and hides, and neither stops a model nor blocks a line of sight.
- The rules find the layouts from the force dispositions of the armies. The
  first player chooses the pair here.
- A `Board` that a test or an example builds has no layout: it keeps the four
  markers, and strips of 5 inches as deployment zones (`open_table`).

## Secondary missions

[missions.rl](../src/missions.rl) has the 18 cards, and
[mission_state.rl](../src/mission_state.rl) what a player has of them. The state
is `board.missions`, and only `play()` enables it.

| When | What happens | Actions |
| --- | --- | --- |
| Before the battle | Tactical, or two fixed cards of four | `choose_secondary_approach`, `choose_fixed_secondary` |
| Start of the own turn | Burden of Trust: a guard for each objective | `guard_objective`, `leave_unguarded` |
| Start of the own Command phase | A tactical player draws two cards. Chance (player -1) gives the card | `draw_secondary`, `replace_secondary`, `choose_beacon`, `choose_embarked_beacon`, `choose_tempting_target` |
| End of the own Command phase | Once in the battle, 1CP to replace a card | `swap_secondary`, `keep_secondaries` |
| Own Shooting phase | The actions of two cards | `plunder`, `cleanse` |
| End of each turn | Both players score, the active one first. Fixed cards score by themselves | `score_secondary`, `finish_scoring` |
| After that, on the own turn | Discard cards, for 1CP in all | `discard_secondary`, `keep_secondaries` |

The limits are 45 victory points in the battle, 15 in a round and 20 from a
fixed card. The command point of a discard counts as the extra one of the round.

What the text leaves open, or is simpler here:

- An objective is in no man's land when its marker is in neither zone.
- The 2 points of Defend Stronghold need the 3 before them: "+" adds to a
  condition that is met.
- A terrain area is within a territory when a part of it is, so an area over
  the middle can be plundered by nobody.
- A unit in range of two objectives cleanses the first that no unit cleanses.
- Models that die between turns, as reserves that never arrive, count for no
  turn. Those removed for coherency count.

## Not implemented

The primary missions and their twists: the points of the four markers of the old
mission, 5 for each objective held in the Command phase, still are the primary
score. There are no rolls for the attacker and for the first turn: the first
player defends and has the first turn.
