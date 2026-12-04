---
epic: pocket-shell
sprint: 2
title: "Pocket services"
stories_total: 2
---

# La Roma Pocket: the shell and its services · Sprint 2: Pocket services

**Status:** 🟦 In review

## Stories

### ✅ S2.1 Ghost boards, daily seeds and leaderboards

As a pocket player, I face real neighbours without waiting for them. `src/pocket/` on the existing match host and migration `db/007_pocket.sql` store run snapshots, match ghosts by mode, round and strength, publish one daily seed per mode, and keep leaderboards per colonia chosen from a preset list (D4). Each mode is gated by a `pocket.<mode>_enabled` flag through the Golden Frijoles SDK.

### ✅ S2.2 Verified results

As a competitor, I trust the leaderboard. The headless Godot worker re-simulates each submitted run from its seed and inputs before the run can rank or become a ghost. Mismatches are quarantined and never rank. Done when an integration test like `multiplayer:integration` passes, including a tampered submission.

## Build notes

- `src/pocket/` on the match host, routes under `/v1/match/pocket/` so the existing edge route reaches them. Migration `db/007_pocket.sql`; runs and ghosts follow the 30-day retention.
- Ghosts are matched by round and taken from the middle half of that round's boards by strength. Boss rounds keep their preset rival. A normal run never meets its own device's streets.
- The daily run (Chamba del día) turns over at midnight in Mexico City. Everyone gets the same seed and the same ghosts, chosen from boards made before that day. A run ranks only if its seed and ghosts match, and it must arrive by the next day.
- Colonias come from `game/content/colonias.v1.json` (18 presets, no free text). Aliases are an archetype name and a number.
- `pocket.pleito_enabled` was created off in every environment on 2026-12-04. It opens after the host runs this code.
- Verified by `tests/pocket-service.test.mjs`, the real-Postgres store test, and `npm run pocket:integration`. The integration uses real HTTP, the headless Godot verifier and bot runs, and drives the Pleito client itself. It checks a tampered score and extra moves, and both are quarantined. A verified run takes about 0.35 s on an M-series Mac; the ARM host is not measured yet.

**Released 2026-12-04:** host `1c1c254`, Pocket `pocket-1c1c254e8eca`, flag on. See [the release record](../../../docs/release/pocket-services-release-2026-12-04.md).
