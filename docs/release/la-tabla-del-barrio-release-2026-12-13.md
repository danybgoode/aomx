# La tabla del barrio release · 2026-12-13

Slices 33–37 ([Roadmap/SLICES.md](../../Roadmap/SLICES.md#slice-33--funkier-aliases)), from the [leaderboard pitch](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-13-leaderboard-pitch) (artifacts hub, private), [PR #212](https://github.com/danybgoode/aomx/pull/212), released from merge commit `b44170f65eaa44e0c0c4ddaeacce05d8b304a129`. The owner approved the calls and production on 2026-12-13.

## What shipped

- Funkier aliases: Wu-Tang-name-generator energy remixed with La Roma ("Lethal Tlacoyo", "Inspectah Pesero", "Pambazo Monk"), made from the install hash, never typed. Boards and run pages use them at read time, so earlier runs got the new names too.
- The board you can read: Today · Yesterday · This week, the podium, then the five around you, colonia dots and bars.
- The result card: "▲ You passed N neighbors" and what the run did for your colonia, in Pleito and Hora Pico.
- The fight for Cibeles: `POST /v1/match/pocket/week`, a Monday–Sunday Mexico City week across both daily modes, scaled per day and mode to the winner; last week's winner on the hub.
- Showing up: a Mon–Sun strip; five days in a week put the Cibeles fountain in your flat.

## Live

- Match host: `deploy/alpha/deploy.sh b44170f` on the VM after CI "Alpha images" passed on the merge commit; `aomx-ingest` and `aomx-match` images `b44170f` healthy, previous tag `238b8ab` (rollback: `deploy.sh 238b8ab`). No schema change. Live `/v1/match/pocket/week` answered with real standings (this week Roma Sur; last week Doctores).
- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `2a238e47`, after release preview `3a2b88c3` (`release-b44170f`).
- RTS Web: `public-b44170f65eaa`, itch `html5-public` build `#2701423`, ZIP SHA-256 `a1ffbb70f125069ae0f7fd456867a8e2a068297440e019ae322eea456923a2be`.
- RTS macOS: `public-b44170f65eaa`, itch `mac-public` build `#2701425`, ZIP SHA-256 `7698969bf73b996693be54aeb7a0324d9a4b274cb3c8cdfd20e07004ae6b6d1f`.
- La Roma Pocket: `pocket-b44170f65eaa`, itch `html5-pocket` build `#2701426`, ZIP SHA-256 `c1e3bebe171daad9f95cbaf9ba7fa91ab952df0f0789f18e6500cb2c914351b5`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and on the merge commit: Project checks, Alpha images, CodeQL. `godot-pocket` failed once on the PR on the existing Hora Pico "cuadra" check (it reads lives on screen while a wave may be running, so it depends on timing) and passed on re-run; it isn't touched by this change.
- Locally: `npm test` (85 pass), the Postgres store test on Postgres 17, `pocket:integration`, the Pocket Godot suite, `localization_test`, `i18n:check`; board captures at 390×844 in ES and EN.
- Before upload: `site:verify` 81/81, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 84/84; production 84/84.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Not verified

- A physical phone, and a real daily run submitted from the live client end to end (the live routes were checked with curl).

## Notes

- Stored ghost names keep their old aliases so a day's daily never changes mid-day; new ghosts carry the new names.
- The Cibeles fountain is granted on the client when the server reports 5 played days; it's cosmetic only.
- Alias lists in `src/pocket/service.mjs` are append-only: reordering them renames everyone.
