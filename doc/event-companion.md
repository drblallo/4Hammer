# Tables and missions of the Warhammer Event Companion

Source: https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/

A whole game (`play()` in [full_game.rl](../src/full_game.rl)) is on a table of
44 by 60 inches. After the armies each player chooses the force disposition of
its army. The two decide the primary mission of each player and which three
layouts there are. The first player chooses one, and then each player its
secondary missions.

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
  cover, hides the models within it and, when light or dense, blocks the line
  of sight between models outside it. It does not stop a model.
- A `Board` that a test or an example builds has no layout: it keeps the four
  markers, and strips of 5 inches as deployment zones (`open_table`).

## Force dispositions and primary missions

[primary_missions.rl](../src/primary_missions.rl) has the 25 missions, one for
each disposition against each other one, so that the players have different
missions unless both chose the same disposition.

- `choose_disposition` offers those of the detachments of the army. An army
  without detachments, as those that are ready to play, can take any.
- Points are given by themselves, so there is nothing to claim: in the own
  Command phase from the second to the fourth round, at the end of turns, and
  at the end of the battle. The limits are 45 in the battle and 15 in a round;
  what the end of the battle gives is in no round.

| When | What happens | Actions |
| --- | --- | --- |
| Before the first turn | Locate and Deny: five terrain areas get a marker | `choose_area` |
| Start of the own turn | Punishment: from one to three enemy units are condemned | `condemn_unit`, `finish_condemning` |
| Own Shooting phase | The action of the mission, by a unit that can start one | `operate`, and then `choose_site`, `choose_area` or `surveil_unit` when there is more than one |
| End of the own turn | A sensor sweep removes a marker; Consecrate marks objectives | `choose_area`, `consecrate_with`, `choose_site`, `finish_consecrating` |

The missions with an action are Death Trap (booby trap), Smoke and Mirrors
(decoy), Locate and Deny and Extract Relic (sensor sweep), Triangulation,
Surveil the Foe, Gather Intel, Secure Asset, Vital Link, Vanguard Operation and
Sabotage. Those of Death Trap and Surveil the Foe complete at once, and the
others at the end of the turn, if the unit is still able to and controls its
objective.

What a mission needs to remember is in two places: `board.missions.primary` has
the markers and points of each player, and `UnitHistory` where a unit started
the turn, if it is condemned or surveilled, and when it last destroyed one.
Whatever moves a unit calls `mission_move_ended`, and what destroys one
`record_mission_kill`.

What the text leaves open, or is simpler here:

- A terrain area is within a territory when a part of it is, so one over the
  middle is within both.
- Units in reserve that are destroyed because they did not arrive in time are
  not counted as destroyed in a turn.
- A unit of Surveil the Foe that ends a move near several markers removes all of
  them. To disembark and to arrive from reserves are moves here.
- When a unit is in reach of only one objective or area, it is not asked which.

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

There are no rolls for the attacker and for the first turn: the first player
defends and has the first turn. It also chooses its disposition before the
second one, which sees it. The companion has no twists.
