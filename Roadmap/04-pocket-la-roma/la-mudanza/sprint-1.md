---
epic: la-mudanza
sprint: 1
title: "Pack and renovate"
stories_total: 3
---

# La Mudanza: the packing puzzle with a renovation meta · Sprint 1: Pack and renovate

**Status:** ✅ Shipped 2026-12-09 · PR #157 · `pocket-14c981120acc` ([release record](../../../docs/release/la-mudanza-s1-release-2026-12-09.md))

## Stories

### ✅ S1.1 The packing puzzle

As a player, I fit moving-box pieces into the truck and room grid, clearing rows and columns, with special items like the garrafón, the speaker and the plant, each with its own rule.

### ✅ S1.2 Level generator and validator

As the owner, levels come from a seeded generator with a difficulty curve and a solvability check, with 60 tuned levels at launch.

### ✅ S1.3 The renovation meta

As a player, stars renovate my block, and the satire turns on me: landlord notes, rising rent, neighbours moving out.

## What shipped

- **The puzzle** (`game/pocket/mudanza/puzzle.gd`, rules `mudanza-1`): an 8 × 8 truck seen from the back doors, floor at the bottom. Drag a box from a tray of three (or tap it, then tap the truck); boxes don't turn. A full row or column gets loaded and leaves; two at once score four times one. Old boxes from the last tenant start in the truck. Specials, one rule each: the **garrafón** is heavy and sits on the floor or on something; the **speaker** blasts its row and column when its line is loaded (and sets off other speakers); the **plant** is fragile, nothing goes right on top of it, so you load it with its row. The level ends when the goal is met, the tray can't fit anywhere, or the boxes run out.
- **Levels** (`generator.gd`, `levels_cli.gd`, `content/mudanza.v1.json`): 60 levels from a seeded generator. The packer bot (`bot.gd`) plays each one; the supply is what it needed plus a spare that shrinks from 8 to 2 along the curve, while the goal climbs from 3 to 12 lines and the clutter from 0 to 16 boxes. Garrafones from level 6, speakers from 10, plants from 14. Each level ships with the bot's taps as proof it can be finished with three stars; `mudanza_test.gd` replays all 60.
- **The block** (`block.gd`): stars (best per level) pay for ten renovations, from painting the facade to renaming the building «Roma Lofts». Each one raises the rent, sends a landlord's note and empties a neighbor's window; the drawn street changes with every job. 112 stars buy the lot out of 180.
- Hub tile live, ES and EN, a moving-day cumbia loop, one-time tips for the line, garrafón, speaker and plant, `match_started` / `match_completed` with mode `mudanza`, apartment rewards, and `verify_cli.gd` checks La Mudanza recordings. Offline only: no host change.
