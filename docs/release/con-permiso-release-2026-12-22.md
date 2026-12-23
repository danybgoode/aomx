# Con permiso release, sprints 1 and 2 · 2026-12-22

Friends give way, sight is round, and La Roma, Narvarte and Copilco are 40×40 with homes in opposite corners. [PR #243](https://github.com/danybgoode/aomx/pull/243) and [PR #244](https://github.com/danybgoode/aomx/pull/244), merge commit `4cba330bbf2f`. The owner approved production. [Before and after](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-22-con-permiso-s2) (artifacts hub, private).

## Live

- Match host and ingest `4cba330`, deployed before the clients; restore drill passed. Previous: `0cadd50`.
- First-party site: Pages production `b8ade1c6`, after preview `37309ab5`. It serves `public-4cba330bbf2f` and `pocket-4cba330bbf2f`.
- RTS Web `public-4cba330bbf2f` itch `#2832185`, ZIP SHA-256 `fd52570add6fad9dcfae5b35ef07d9fc2a9dd224ecaff9d5bb5f7e2ccd9b2066`.
- RTS macOS `public-4cba330bbf2f` itch `#2832173`, ZIP SHA-256 `e9270219ee8a9efb93954d4679a765f016b8e9a27178f1395791a9cf1e674b58`.
- Rules `godot-4.7.2-skirmish-16`, content `la-roma-world-10`. RTS saves and replays from earlier versions no longer load.
- Unchanged: the Pocket itch mirror `pocket-0cadd50807c3`, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on `main`. Locally 63/63 game tests and the four integrations, including two native clients in one online room on these rules.
- `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- The running match host reports the same rules, simulation hash and content hash as the clients.
- The live site in headless Chrome, with play reporting blocked: setup shows the new boards, and matches start on small and large La Roma.

## Not verified

- An online room between two people on the live host, a full match by a person, the Mac app by eye, a physical phone, and the itch-served page by hand.

## Notes

- Standard and challenger are harder for a beginner than before (34 and 31 wins of 48; were 47 and 45). See [sprint 2](../../Roadmap/01-core-play/con-permiso/sprint-2.md).
- The 80-unit stress probe's 95th-percentile tick rose from 2.7 ms to 5.5 ms (debug build, this Mac), over its unenforced 4 ms budget. Sprint 1 accounts for 5.0. At the real population cap it is 5.4 ms against a budget of 8. Watch it on phones.
