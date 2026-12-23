# Adeptus Custodes

The source is <https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/>, read
on 2026-12-23. The code is in
[src/factions/custodes](../../../src/factions/custodes/README.md).

## What is there

- The 34 datasheets that are not Forge World, seven of them Legends, with
  every weapon, wargear option and unit size.
- The army rules: Martial Ka'tah with its six ka'tahs, Aegis of the Emperor,
  Daughters of the Abyss and Aquila Commander.
- Every ability printed on those datasheets.
- The 13 detachments, with their rules, 29 enhancements and upgrades and 38
  stratagems. An army takes up to three detachments, one shield host at most.
  Detachment prices are not counted.
- A ready army, "Adeptus Custodes", and one gathered unit by unit, "Adeptus
  Custodes, with your own units".

## What is missing

- Points, which this game does not count for any army.
- Forge World datasheets.

## Where the game is simpler than the rules

| Rule | In the game |
| --- | --- |
| Ka'tah Salvus | The player chooses which modifiers of the skill and of hit rolls to ignore. Those of wound rolls that hurt are always dropped, and those that help are kept. |
| Master of Ka'tahs | Used by itself when a unit that is no longer readied uses a ka'tah. |
| Archeotech Teleport-shunter | Used at the start of the Movement phase, with the ingress move right after it. Declining the ingress leaves the unit in reserve. |
| Sweeping Advance | The distance is that of the slowest model. An engaged unit that is battle-shocked cannot use it, since the game has no desperate escape there. |
| Purity of Execution, Disintegration Beams | Asked once: at the start of the Shooting phase, and when the unit is selected to shoot. |
| Hero of Lion's Gate | A save can be changed only when Valerian is the last model of his unit, because the saves of a unit are rolled together. |
| Swift Ruin | The free Rapid Ingress is not counted among the stratagems used. |
| Bearers of His Light | As for Salvus: the player chooses for hit rolls, and what hurts the wound rolls is dropped. |
| Inexorable | Modifiers that slow the unit are dropped, and those that help are kept. |
| Eagle's Eye | Asked when the unit is targeted. The save counts until the end of the phase. |
| Pareldor's Caducatrix, Inspirational Exemplar | Only while the bearer is on the battlefield, not from reserves or a transport. |
| Honoured Interred | Used at the start of the player's Shooting phase or of the Fight phase, not in the middle of one. |
| Superhuman Focus, Gilded Champion | Offered at the end of each phase. |
| Huntress' Eye, Sally Forth | Used at the start of the Movement phase and of the Charge phase. |
| Gilded Champion | Gives back Sweeping Advance, Vengeful Surge, the Teleport-shunter or Hero of Lion's Gate, the once per battle abilities of units with a character. |
| Avenge the Fallen and the other cards | A unit can be the target of one stratagem in a phase, as in the core rules, so the game offers no second card for it. |
| Bases that are not round | Circles as wide as the longer side. Hulls without a printed size are circles of 140 mm for the Rhino and 160 mm for the Land Raider. |

## Checks

`tests/baseline.rl` has a section for this army. The movement, toughness,
save, wounds, leadership, objective control, invulnerable save, Feel No Pain
and size of each datasheet, and its 94 weapon rows, were also compared with
the text of the source.
