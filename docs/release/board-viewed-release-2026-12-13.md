# board_viewed release · 2026-12-13

Slice 38, [board_viewed, and the board read](../../Roadmap/SLICES.md#slice-38--board_viewed-and-the-board-read), [PR #214](https://github.com/danybgoode/aomx/pull/214), released from merge commit `e2fb6370071d7ca55fb7012c7ce1e18901d89e85`.

Board views are kept on the Pocket service, not the funnel: ingest rejects every non-test Pocket event until the owner's D5 call (`pocket_measurement_undecided`).

## Live

- Database: `db/009_pocket_board_views.sql` applied as `aomx_admin` by the owner before the host deploy (`BEGIN … COMMIT`, table, index and grants).
- Match host: `deploy/alpha/deploy.sh e2fb637` after CI "Alpha images" passed on the merge commit; `aomx-ingest` and `aomx-match` images `e2fb637` healthy, previous tag `b44170f` (rollback: `deploy.sh b44170f`; the table can stay). A live `POST /v1/match/pocket/week` with `seen: "week"` from a throwaway device wrote one `week` row; that device has no runs, so it never enters the read.
- First-party site: Pages production deployment `e938e3f3`, after release preview `c2b3fc64` (`release-e2fb637`).
- RTS Web: `public-e2fb6370071d`, itch `html5-public` `#2701878`, ZIP SHA-256 `c855f600f0a29410d59ec73ffe88d05b7339df2e5aba84511664e14d4735be8b`.
- RTS macOS: `public-e2fb6370071d`, itch `mac-public` `#2701880`, ZIP SHA-256 `4ab0fe0c1e75eea33e23dd60ec87bb26af425fa011cdb0a1a27e12eacf3b233c`.
- La Roma Pocket: `pocket-e2fb6370071d`, itch `html5-pocket` `#2701881`, ZIP SHA-256 `aa626e40ae4058f8754d4e238b8a60828ca155d80b646777c6f54fea5085452b`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and the merge commit: Project checks, Alpha images, CodeQL.
- Locally: `npm test` (87), Postgres tests on Postgres 17 (grants, upsert, retention and device deletion, the read), `pocket_client_test`, `pocket:integration`, `i18n:check`.
- Before upload: `site:verify` 81/81, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4; preview and production `site:verify --remote` 84/84. After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Not done

- The VM's operator checkout `/opt/aomx/repo` still links to `5baa01b` (2026-11-05). Its retention timer therefore deletes neither Pocket runs (already known since the 2026-12-04 Pocket release) nor board views, and `scripts/pocket-board-read.mjs` isn't on the VM yet. Moving the release link stays the reviewed manual step in `deploy/alpha/README.md`; until then, nothing older than 30 days is removed from the Pocket tables.
- The first read is due once the cohort starting 2026-12-14 has had seven days: `node scripts/pocket-board-read.mjs --from 2026-12-14` with the retention role.
