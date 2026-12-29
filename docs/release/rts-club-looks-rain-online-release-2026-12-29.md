# Club buildings, rain that changes the street, 2 v 2 online · 2026-12-29

Slices 63–65. [PR #279](https://github.com/danybgoode/aomx/pull/279), [PR #280](https://github.com/danybgoode/aomx/pull/280) (one match of four at a time) and [PR #281](https://github.com/danybgoode/aomx/pull/281) (rejoining). Rules changed, so the host went before the clients.

## Live

- Database: `db/012_team_matches.sql`, after a fresh backup. A finished match can have two to four people.
- Match host and ingest `fe89450` (were `463453f`), deployed with no live duels; `skirmish.gd` in the container matches the commit. Restore drill passed.
- Clients `f93aa7a`, which differs from the host only in the client's rejoining. First-party site: Pages production `9a0e7ebc`, after preview `0648f55f`.
- RTS Web itch `#2965386`, ZIP SHA-256 `c08d25b63df4ead92fd779f872b70e679ba8b159d85eda0cf11bdbd6511a3075`. Previous release: `#2963615`.
- RTS macOS itch `#2965387`, ZIP SHA-256 `732d68966c408973df91c9a50a02331af14ed17a8ffc8cd27cc74591d0f02a46`. Previous release: `#2963618`.
- Pocket itch mirror `#2965385`, ZIP SHA-256 `bba01744975700312fcb096e98fd8e7e65bceed09ab0395bf6b911aa2fbb69c6`. No Pocket feature change. Previous release: `#2963614`.
- `fe89450` clients (`#2965057`, `#2965060`, `#2965058`, Pages `daa4959c`) were live for about 25 minutes in between.

## Found on the live page and fixed

A player coming back after a lost connection could be thrown out again and again: a question asked with the old token was refused after the new one had arrived. It needs network delay, so it did not show on one machine, and it affected 1 v 1 too. With 350 ms added each way: 12 rejoins in 12 seconds before, 1 after.

## Capacity

Measured with the release image on the production VM, with the container's limit of one CPU: one match of four takes 32 ms (p95 43) of every 100. Two at once reach p95 84 ms and skip ticks while the boards are still small. So one match of four at a time, with room for a 1 v 1 beside it. A long match with full boards was not measured on the VM.

## Verified

- CI on the three PRs; 85 Godot tests on the first one, plus `multiplayer_rejoin_test`; `npm test` 115 pass, 5 skipped; Postgres tests with the migration; integration with three and four real clients.
- `site:verify` 81/81 local, 84/84 on preview and twice on production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.
- Live page, three Chrome sessions and the computer on Insurgentes: room, chair change, start, orders, 63 seconds without connection, the computer in that chair, the return with one rejoin. Host at 27% of its CPU.
- One browser alone in a room for four: 60 fps against a local host.

## Not verified

- Four people on four connections, a physical phone, a whole 2 v 2 played online to the end by people, the rain by ear, the macOS app by eye.

## Notes

- Saves keep loading. A page left open from before needs a reload to use rooms.
- To roll back: `deploy.sh 463453f` on the host, then the previous builds. The migration can stay.
