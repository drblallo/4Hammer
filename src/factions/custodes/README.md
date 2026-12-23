# Custodes rule modules

| Module | Responsibility |
| --- | --- |
| `datasheets.rl` | The factory of each unit, its options and sizes, and whom each character can lead |
| `types.rl` | Ka'tahs, timing choices and the moments of the stratagems and the rule codes |
| `effects.rl` | Granting effects that end by themselves, and counting uses |
| `katahs.rl` | Readying units, using a ka'tah, Aquila Commander, and the abilities that are always on |
| `combat.rl` | What the army changes in an attack, choices before one and what follows it |
| `movement.rl` | Advance and charge re-rolls, Calistus, Corner the Quarry and leaving transports |
| `timing.rl` | Rules used at the start or end of a round or phase |
| `enhancements.rl` | Choosing detachments and enhancements, and asking who has one |
| `detachments.rl` | What detachments, enhancements and lasting effects of stratagems change |
| `stratagems.rl` | Who can use each stratagem and when, the menu that offers them, and what they do |
| `roster.rl` | The ready army, and building one unit by unit |

Rule codes: 250 to 283 for abilities and detachments, 362 to 399 for the
effects of stratagems (300 and the value of the card) and 431 to 459 for
enhancements.

The core calls these through the [dispatch modules](../README.md), never
directly. Rule codes share one space with those of the
[Orks](../orks/README.md): a new faction must pick a range that is free.

What is missing or simplified is in the
[faction document](../../../doc/factions/custodes/README.md).
