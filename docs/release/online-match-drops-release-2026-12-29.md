# Friends stay in the match · 2026-12-29

Slice 73. [PR #293](https://github.com/danybgoode/aomx/pull/293), merge commit `ba7f761cb705`. Rules, content, saves and the simulation fingerprint are unchanged, so builds from `public-61917667363c` can still share a room.

## What happened

- An order more than 3 seconds late was refused without being counted, the client counted it, and every later order was out of sequence. The client rejoined in a loop until the join limit and gave up. Reproduced with the real client; the host keeps no request log, so the friend's own session could not be read.
- The release of `6191766` restarted the host at 03:44:27 UTC during the match, which ended it for the owner (seen in the proxy log).
- Every update rebuilt the board the long way and repainted the minimap ground.

## Live

- Match host and ingest: `ba7f761` (before: `6191766`). Restore drill passed. No match or duel was live.
- First-party site: Pages production `e1a959c9`, after preview `1bd8e213`.
- RTS Web itch `#2973492`, ZIP SHA-256 `dcba4edfb1a400f0f7c72238587c14bb34ecca0fcf503eccd5c4aafb84998db5`. Previous: `#2972837`.
- RTS macOS itch `#2973424`, ZIP SHA-256 `86e964e971e8b23ea1db0c1fe0150a60edfb92495b9124bb4795a1e34ca82da1`. Previous: `#2972839`.
- Pocket itch mirror `#2973421`, ZIP SHA-256 `98dafaeeab3140798bf58dc40b46ed21127fd9d27a43a844c478bb1295eeec57`. No Pocket feature change. Previous: `#2972838`.

## Measured

Four-player Insurgentes, the same recorded board fed five times a second to the exported Web build, Chrome on the development Mac:

| | Before | Now |
|---|---|---|
| Update handled, full speed | 27.2 ms | 10.6 ms |
| Update handled, processor slowed 3x | 87.7 ms | 34.4 ms |
| Frames a second, slowed 3x | 22 | 39 |
| Frames over 50 ms, slowed 3x | 52 | 0 |
| Size of an update | 46 KB | 10 KB |

## Verified

- CI on the PR and the merge. Locally 78 RTS Godot tests, `npm test` (117 pass, 0 fail, 5 skipped) and six integration scripts.
- Exported Web build in a room across origins with an order held 3.5 seconds: it stays, 76 packed updates read.
- Production room with two scripted players for 13 seconds: in step, packed; a late order is refused and the next two are accepted.
- `site:verify` 93/93 preview and production, `public:verify` 18/18, `pocket:verify` 7/7.

## Not verified

- A whole match between two people. Opera, and why solo play is choppy there.
- `deploy.sh` refusing while a match is live: the check is in place, and has not met a live match yet.

## Roll back

`deploy.sh ba7f761` replaced `6191766`: run it with that commit and publish the previous builds. The newer script cannot count matches on the older host, so rolling forward again asks for `AOMX_END_LIVE_MATCHES=1`.
