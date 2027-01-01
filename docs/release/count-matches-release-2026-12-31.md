# Visits and started matches are counted · 2026-12-31

Slice 88. [PR #336](https://github.com/danybgoode/aomx/pull/336), merge commit `9a31fbf0e3de`, and [Meteoro PR #6](https://github.com/danybgoode/meteoro/pull/6), merge commit `306534b32c93`. Website and the three browser games: no change to the rules, the host or the database.

## Live
- Pages production `7f59c067`, after preview `2f1fbe9e`: `public-9a31fbf0e3de`, `pocket-9a31fbf0e3de`, Meteoro `306534b32c93` (was `0bb3265d9861`).
- itch and Android stay on their earlier builds and count nothing new.

## What is counted
- A visit to `/play/rts/`, `/play/pocket/` and `/play/meteoro/`, in both languages, with the counter the website already used (Tally, project `laroma`).
- `match_start` with `game` (`rts`, `pocket`, `meteoro`) and `mode`. It is the goal "Started a match". Coming back to a match after losing the connection is not counted again.

## Checked
- All checks on the pull request. `site:verify` 213/213 local, 218/218 preview; `public:verify` 19/19; `pocket:verify` 4/4.
- In Chrome, before the release and in production: a match started in each game sends one `match_start` with the right game and mode.
- Tally accepts events from https://battleforlaroma.com and refuses another origin.

## Worth knowing
- `site:verify -- --remote` has one failure in production until Cloudflare's copy of `battle-for-la-roma-prensa.zip` expires (it may be kept for seven days). The copy served has the same files with the same contents; building the ZIP again changes its bytes. The new deployment serves the new one.

## Not done
- Seeing a `match_start` stored in Tally. The test matches were answered but not stored; most likely because Tally leaves out the owner's own network, where they were played. The first match from anywhere else is the proof.
