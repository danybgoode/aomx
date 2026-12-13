# La Tabla release · 2026-12-13

Slices 40–41 ([P0 par tables](../../Roadmap/SLICES.md#slice-40--p0--par-tables), [P1 La Tabla in Pocket](../../Roadmap/SLICES.md#slice-41--p1--la-tabla-in-pocket)) from the [La Tabla design](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-13-leaderboard-design). [PR #221](https://github.com/danybgoode/aomx/pull/221), merge commit `5b969cc6ef720efd5f80bdd159746d0e792b7409`. The owner approved all five calls and production; their own playthrough comes next.

## Live

- Database: `db/010_pocket_points.sql` applied before the image (`ALTER TABLE`, index, grant).
- Golden Frijoles: `pocket.mudanza_enabled` created, on in all three environments.
- Match host: images `5b969cc` via `deploy.sh`; operator link `/opt/aomx/releases/5b969cc`; restore drill passed. Previous tag `aea4a0c`. Live `POST /v1/match/pocket/tabla` answers (empty: points start with this release).
- First-party site: Pages production `8b78cf3e`, after preview `b29ee78c`. Checked in a browser: the hub's first tile reads "Leaderboard · finish a match to get on it", and the leaderboard shows This week / Today, the five game filters, "Play to climb", "Playing for … · Change" and "How points work".
- RTS Web `public-5b969cc6ef72` itch `#2703992`, ZIP SHA-256 `0065722e60567b480e6b9ae99540a0ca34450f0a0ac536ce4579ac738b8237c1`.
- RTS macOS `public-5b969cc6ef72` itch `#2703994`, ZIP SHA-256 `eac678f2a393563777850d94a745b13725470955469c151b98a1fbd1bc35cb66`.
- La Roma Pocket `pocket-5b969cc6ef72` itch `#2703996`, ZIP SHA-256 `5919f2fc0faa9ff152d7face4f9b3d297f6e26dbfcad1880d577140bf64bc28b`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and the merge commit. Locally: `npm test` (94), the Postgres tests (with 010), the Pocket Godot suite, `pocket:integration`, `i18n:check`. Real bot recordings from all four modes went through the real Godot re-simulation and the points code: Mudanza truck 300 at par 307, Pleito 132, 30 Turnos (2 level-2 rivals) 110, Hora Pico (Chilango, Tepito, early loss) 18.
- Before upload: `site:verify` 81/81, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Preview and production `site:verify --remote` 84/84. After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Notes

- Pocket is an installed web app with an offline cache. The browser loaded the previous build until its service worker updated, so a player may need to close and reopen Pocket to see the Leaderboard tile.
- Par comes from the bots until there are enough real players; then switch each mode's par to the players' median per setup. Re-run `game/tests/pocket_par.gd` after any Pocket rules change, or that mode earns no points.
- The CI flake in the Hora Pico "cuadra" check is fixed (the check now starts from no clean streak and ignores the in-wave display).
- Not yet: the RTS (P2), Meteoro (P3) and a site page (P4).
