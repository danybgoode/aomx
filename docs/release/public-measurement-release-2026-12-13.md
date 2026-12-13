# Public measurement release · 2026-12-13

Finishes [track-launch-play-funnel](../../Roadmap/09-platform-and-measurement/track-launch-play-funnel/README.md): public play now reaches the North Star. The owner approved it on 2026-12-13, with everything to production. [PR #219](https://github.com/danybgoode/aomx/pull/219) at merge commit `aea4a0c396e915f9074e39d9e5c25ab9c50c5b1f`, plus [oracle-edge #49](https://github.com/danybgoode/oracle-edge/pull/49) (edge at `b842ce9`).

## Live

- Ingest and match: images `aea4a0c` via `deploy.sh`, which also moved the operator link to `/opt/aomx/releases/aea4a0c` and passed the restore drill. Previous tag `0b4a1c5`.
- Ingest settings (`/opt/aomx/ingest.env`, backup `ingest.env.before-public-measurement`): `GOLDEN_FRIJOLES_ENVIRONMENT=production` (was `preview`, which excluded every event), a new production flag-read key "aomx ingest production (public measurement) v2" (never expires), `AOMX_PUBLIC_EVENTS=1`, `AOMX_ALLOWED_ORIGINS` = the site and itch, `AOMX_CLIENT_IP_HEADER=X-Aomx-Client-IP`, `AOMX_GLOBAL_EVENTS_PER_MINUTE=1200`. A first key minted in this release was lost before use and revoked.
- Edge: `/v1/events` is public with a 16 KB body limit and the player address passed through; other ingest routes stay operator-only. Preflight returns 204 for the site and itch, 403 for any other origin.
- Publishing: `AOMX_VERIFIED_KEY_SHA256` was recorded in `operator.env` after the scrypt attestation confirmed the key is aomx's. `aomx-publish.timer` is enabled at 04:30 UTC daily. Dry run: 0 pending, 0 conflicts (no mature reading yet).
- First-party site: Pages production `51f10b33`, after preview `1d56cf54`, with a new FAQ entry (ES/EN) on the anonymous play stats.
- RTS Web `public-aea4a0c396e9` itch `#2703053`, ZIP SHA-256 `b01f12d21c37e6662648e705eb32403cb0f2313142b2797c2996ecf265561115`.
- RTS macOS `public-aea4a0c396e9` itch `#2703057`, ZIP SHA-256 `a71d50fdc6f808332be8684eabe62eda889ae2c997b2203acb0ad792f7e81086`.
- La Roma Pocket `pocket-aea4a0c396e9` itch `#2703059`, ZIP SHA-256 `7dc97374e1643aaa0902a857507b0a905d3fa1310c97c96eaf3073b61f427509`.
- Meteoro unchanged (`d7f8fe560637`).

## Validated live

From the production site in a real browser: Pocket `game_opened` **accepted** (`test_account: false`, `godot-4.7.2-pocket-1`), RTS `game_opened` **accepted** (`godot-4.7.2-skirmish-13`), and Pocket `match_started` (Hora Pico) **accepted**. Before cleanup, the hosted report showed `status: data` with 3 accepted events (Pocket 2, RTS 1). Both QA devices were then removed with `alpha-retention.mjs --apply --delete-player`, which also blocks their IDs. Another RTS device's backlog from older builds arrived as `excluded: test_account`, which is correct because those events were saved before this release.

## Verified

- CI on the PR and the merge commit. Locally: `npm test` (90), the Postgres tests (optional invite), `pocket_client_test`, `outbox_test`, `skirmish_client_test`, `pocket_layout_test`, `localization_test`, `i18n:check`. A headless Pocket client also synced open, start, board look and finish to a local ingest end to end.
- Before upload: `site:verify` 81/81, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Preview and production `site:verify --remote` 84/84. After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Open

- The first mature cohort: readings publish once a first-open or first-finish day's window closes (1 day for new players, 8 days for the completion rates). Close the epic when all four inputs have readings in Golden Frijoles.
- Public Wonder matches still don't count: the server requires a flag exposure proof that public builds don't carry.
- A match finish wasn't played to the end live; the finish path was verified end to end locally against the same ingest code.
- The RTS shows its privacy line in the sync/diagnostics text, not on the setup screen; the site FAQ and Pocket Settings carry it in full.
