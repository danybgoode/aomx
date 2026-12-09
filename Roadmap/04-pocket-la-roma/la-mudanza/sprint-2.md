---
epic: la-mudanza
sprint: 2
title: "Endless boxes"
stories_total: 2
---

# La Mudanza: the packing puzzle with a renovation meta · Sprint 2: Endless boxes

**Status:** ✅ Shipped 2026-12-09 · PR #159 · `pocket-c7ea8ab01c00` ([release record](../../../docs/release/la-mudanza-s2-release-2026-12-09.md))

## Stories

### ✅ S2.1 Curated generated levels

As a regular, more than 500 curated generated levels and a weekly event keep me going, with tooling to review and tune them.

### ✅ S2.2 Lives and boosters

As a player, boosters are earned by playing. Paid lives and ads only arrive if the owner says yes to D8.

## What shipped

- **560 levels** (rules `mudanza-2`): the 60 that climb, then 500 endless trucks that cycle through the hard half of the curve in waves of ten. Curation: from level 25 on, a level is thrown out if a careless packer (every box in the first place it fits) wins it with two stars or more; no two levels are the same truck. Every level still ships with the packer bot's three-star proof, and `mudanza_test.gd` replays all 560 and re-checks the curation.
- **Tooling:** `levels_cli.gd -- [count] [--from N] [--report FILE]` regenerates all levels or only a stretch (to retune one part of the curve) and writes the review page [docs/pocket/mudanza-levels.md](../../../docs/pocket/mudanza-levels.md): the curve by band of 20, specials, how often a careless packer still wins, and the tightest and loosest levels. `POCKET_CAPTURE=md_play POCKET_LEVEL=<n>` shows any single level.
- **This week's move:** five endless trucks, the same for everyone that week (Monday to Sunday, UTC), picked from the week number on the phone; no server needed. Load all five for one of each booster, paid once a week.
- **Boosters, earned and never sold:** Undo (replays the level without the last action), Small box (a 1 × 1 box anywhere free) and Hammer (knocks one box out, never a plant). Everyone starts with one of each; the first win of each level pays one (they take turns), and the week's move pays one of each. They are actions in the recording, so a boosted level still verifies. A truck where nothing fits is now *stuck*, not lost: use a booster or give up.
- **No lives.** D8's default is no paid lives and no ads, and lives that can't be bought only add waiting, so there are none. If the owner says yes to D8, lives or paid boosters would be a later, separate change.
- The level list is paged (40 a page) so 560 levels stay quick on phones. ES and EN (28 new strings).
