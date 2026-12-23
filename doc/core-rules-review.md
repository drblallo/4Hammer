# Review of the core rules against the published ones

Compared on 2026-12-23: <https://wahapedia.ru/wh40k11ed/the-rules/core-rules/>
with its FAQ and errata, against the engine and
[the reference it was written from](11th-edition-core-rules-procedural.txt).
The reference predates the errata, so most differences are errata.

## Fixed

| Rule | Was | Now |
| --- | --- | --- |
| Hidden (13.09) | Only dense areas hid a model | Light and dense areas do |
| Stealth (24.33) | -1 to hit, for attacks that Orks make | The target has cover, whoever attacks |
| Ignores Cover (24.18) | Also removed the cover of Stealth | Has no effect on units with Stealth |
| Monsters and Vehicles (17.01) | Could not cross enemy models | Cross them in normal and advance moves, except enemy monsters and vehicles |
| Super-heavy Walker (24.35) | A 1 caused Battle-shock | A 1 causes D3 mortal wounds |
| Ongoing consolidation (12.08) | Only an engaging one made enemies fight | Both do |
| Emergency disembark (18.05) | Models without an unengaged place were destroyed | They are set up engaged instead |

Each has a test named `test_core_errata_*`, or an updated test, in
`tests/baseline.rl`.

## Known differences

- A stratagem whose cost was raised beyond the available CP counts as used
  (15.01 FAQ). The engine never offers it, so it does not count.
- Visibility, terrain features and non-circular bases are approximated as
  ROADMAP.md says. The grid allows whole inches only.
- Missions are the four-marker fixture, not a published mission pack.
