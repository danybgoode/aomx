# Pocket counts, board_viewed in the funnel, and the operator link · 2026-12-13

Owner calls of 2026-12-13: (A) move the VM's operator code with every deploy, (B) count La Roma Pocket toward the North Star, reported per game (D5), and (C) send `board_viewed` through the funnel too. [PR #216](https://github.com/danybgoode/aomx/pull/216) (A) and [PR #217](https://github.com/danybgoode/aomx/pull/217) (B, C, [slice 39](../../Roadmap/SLICES.md#slice-39--pocket-counts-toward-the-north-star-d5-and-board_viewed-in-the-funnel)), released from merge commit `0b4a1c5fe4cd4069d486efbdb256e29b8cfd5ae8`.

## Live

- Match host and ingest: images `0b4a1c5`, both healthy. Previous tag `e2fb637`. Deployed by bootstrapping the new `deploy.sh` from GitHub once (`curl …/0b4a1c5/deploy/alpha/deploy.sh` then `bash … 0b4a1c5`). From now on, `/opt/aomx/repo/deploy/alpha/deploy.sh <sha>` does the same.
- Operator code: `/opt/aomx/repo` → `/opt/aomx/releases/0b4a1c5` (was `5baa01b-wonder-all-maps`, 2026-11-05). The restore drill passed right after the move. Dry runs with the new code: retention plans 0 rows in each table and now covers `pocket_runs`, `pocket_rooms` and `pocket_board_views`; `pocket-board-read.mjs` runs; the health service passed; `alpha-report.mjs` (without `--record`) returns `by_game` for RTS and Pocket. Rollback: `deploy.sh e2fb637` moves the images and the link together.
- First-party site: Pages production `49b53f63`, after preview `7c82891e` (`release-0b4a1c5`).
- RTS Web `public-0b4a1c5fe4cd` itch `#2702565`, ZIP SHA-256 `c0062e456313c60f14537623a019cca97b4a1140397a9ae354f7feafeb93e759`.
- RTS macOS `public-0b4a1c5fe4cd` itch `#2702566`, ZIP SHA-256 `66e0b51cbe6c81ac068c30db634b2c2f44e17eb46df10458adf3d78754f8c664`.
- La Roma Pocket `pocket-0b4a1c5fe4cd` itch `#2702568`, ZIP SHA-256 `c2507d1b331ea868fbbde39d6968ccd9ec18367975ad120df2f2bb96e2f3d0e2`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on both PRs and the merge commit (Project checks, Alpha images). Locally: `npm test` (89), `pocket_client_test`, `outbox_test`, `pleito_test`, `hora_pico_test`, `i18n:check`. The staging step was tested in a throwaway VM folder before merging: the archive extract, `npm ci --omit=dev` and importing every module the operator scripts use.
- Before upload: `site:verify` 81/81, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Preview and production `site:verify --remote` 84/84. After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## What this does not change yet

Public builds send no funnel events: `public-export.mjs` and `pocket-export.mjs` write `ENDPOINT := ""` and `TEST_ACCOUNT := true` (track-launch-play-funnel is still in progress). D5 and `board_viewed` are ready in ingest, the report and the client, but the live report stays `no_data` until public measurement is turned on. The Pocket-service read from slice 38 is the one collecting real data now.
