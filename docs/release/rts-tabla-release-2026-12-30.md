# The RTS on La Tabla, the fight of the day and the website · 2026-12-30

Slices 78–79. [PR #306](https://github.com/danybgoode/aomx/pull/306) (website) and [PR #307](https://github.com/danybgoode/aomx/pull/307), merge commit `7d3a95c36dd8`. The simulation fingerprint did not change. No database migration.

## Live

- Host: ingest and match `7d3a95c`, deployed before the clients; restore drill passed. Flag `pocket.rts_enabled` on in the three environments of the `aomx` project.
- First-party site: Pages production `63bd944f`, after preview `8be14c1a`.
- RTS Web itch `#2985238`, ZIP SHA-256 `d04e7cbf1c8a278c2e95364ba55b64d1aa45cef710fecad31342707604d9bf3e`.
- RTS macOS itch `#2985241`, ZIP SHA-256 `9052944dd06f40dfb57bf7070d041f89f946130481fc8861a0f263f0bf682785`.
- RTS Android itch `#2985239`, `android-7d3a95c36dd8`, version code 806, APK SHA-256 `b2e7fbc6bbf6d44d5cb1069392613f36c084c8c48bbd5fc4f5e233187bb2ad3c`.
- Pocket itch mirror `#2985237`, ZIP SHA-256 `c36229b1b4fc55af9dca2aec8bf4c55a8691089bd81136d57525cb9a98cf5959`.

## Verified

- CI on both PRs and on the merge commit. Locally 92 Godot tests, Node, `pocket:integration` and `rts-tabla:integration`.
- On the production host: the four new routes answer our site's preflight; a real played match with a false label was played again (6.7 s) and quarantined; a name code works once.
- `site:verify` 91/91 local, 94/94 preview and production; `public:verify` and `pocket:verify` after upload; opens offline from its kept copy; a production room with two scripted players in step.
- The live leaderboard page opened at a phone's size and showed today's fight. No match was finished there, so the checks left no player on the board.

## Not verified

- A physical phone; the share sheet and WhatsApp on one; the new APK on the emulator (the RTS client is the same tree that ran in the other builds).
- A finished match earning points in production: seen only against a local host with the same code.

## Known limits

- Up to eight matches wait to be checked at once; the rest stay on the device and are sent later. The longest, a 2 v 2 on the big map, took 16 s to replay on the development Mac and takes longer on the host, at the lowest priority.
- A name code waits in the match server's memory: a restart forgets it.
- A name brought from another device leaves that device's earlier points under its old name.

## Roll back

Turn off `pocket.rts_enabled`: the game keeps finished matches on the device. Host: `deploy.sh 1fa15e2 ba7f761`. Clients: the `e91f2d751991` builds; a phone that keeps the game needs a new build of the old code (see [the app release](rts-app-release-2026-12-30.md)).
