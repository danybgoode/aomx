# La Roma Pocket services release · 2026-12-04

This release puts real neighbours, a daily run and checked boards live in [La Roma Pocket](https://danybgoode.itch.io/la-roma-pocket). It covers #27 S2 (Pocket services) and #28 S2.1 and S2.2 (live ghosts and Chamba del día), from [PR #131](https://github.com/danybgoode/aomx/pull/131), plus the image fix in [PR #132](https://github.com/danybgoode/aomx/pull/132).

| What | Version |
| --- | --- |
| Match host (ingest and match images) | `1c1c254` |
| Migration | `db/007_pocket.sql`, applied by the owner on 2026-12-04 |
| Flag | `pocket.pleito_enabled`: created off, then switched on in development, preview and production |
| `danybgoode/la-roma-pocket:html5-pocket` | build `#2593712`, `pocket-1c1c254e8eca`, ZIP SHA-256 `2df8b26ba4f470e762510b9d29dd6f7423f43b91b2f02e388bd9c6d052ba4590` |

## What happened on the way

- **Expired flag key.** After the first deploy (`1bdf34a`) the host still answered `closed`. Its flag read key ("aomx alpha VM preview") had expired on 2026-11-13, so the match host had been reading every flag as off since then. That includes `multiplayer.private_match_enabled`; public rooms don't read it. At the owner's request a new preview `flag_read` key was minted with the CLI and written to `/opt/aomx/match.env` and `/opt/aomx/ingest.env` over stdin. The previous files were kept as `*.prev-key`. The key never appeared in any output. **The new key expires on 2027-01-03.** The CLI mints flag keys for 30 days and has no option for no expiry, so the key must be replaced before then.
- **Verifier missing the import cache.** On `1bdf34a` every submission returned `verify_unavailable`. The image's `game/` had no `.godot/` cache, so the global class `Canon` didn't resolve. `1c1c254` builds the cache into the image. CI now runs the verifier inside the built image on a bot run and on a tampered copy.

## Checks on the live host

- `/healthz` returned 200. The preflight for `/v1/match/pocket/submit` from `https://html-classic.itch.zone` returned 204.
- `start` with `daily: true` returned today's seed (`2026-12-04`), with no ghosts yet. `board` returned an empty board.
- A bot run played on macOS was verified by the arm64 host with the same score (400), in about 0.9 s round trip. A copy with a changed score was quarantined (`result_mismatch`). These two are test entries in the live data. The verified run's streets are the first ghosts; it was not a daily run, so it is not on the board.
- A browser on the itch game origin reached `board`.
- `npm run pocket:verify` passed 7/7 after the upload.

## Not verified

- A person playing an online run on the live page from start to finish, including Today's chamba. The client path is covered by `pocket_online_test.gd` in `npm run pocket:integration`, against a local host.
- A physical phone.
- Host load with many submissions. Verification runs one at a time, a few hundred milliseconds each.
- The VM's `/opt/aomx/repo` checkout is still older than this code, so the retention timer does not delete Pocket rows yet. Moving the release symlink stays the reviewed manual step in `deploy/alpha/README.md`.

## Update: balance and sharing (#28 S2.3), same day

[PR #134](https://github.com/danybgoode/aomx/pull/134) shipped the same afternoon: the host moved to `8d27d81`, and Pocket `pocket-1c1c254e8eca` was replaced by `pocket-8d27d81ca1fc`. That is html5-pocket build `#2594003`, ZIP SHA-256 `92687e1672f06d610226f7b6671fb70f25328e023de1ea974121705893557f34`. `pocket:verify` passed 7/7.

- On the live host, a bot run met the earlier test run's streets as ghosts in rounds 1, 2, 3 and 5, and was verified. Its share page (`/v1/match/pocket/run/<id>`) returned 200 as Spanish HTML. It is the third test entry in the live data.
- The balance report is in [docs/pocket/pleito-balance.md](../pocket/pleito-balance.md). CI checks it on every PR.
- The GIF clip on Web is re-cut to a later sprint.
