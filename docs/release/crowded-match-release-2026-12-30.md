# A crowded match stays playable · 2026-12-30

Slice 74. [PR #297](https://github.com/danybgoode/aomx/pull/297), merge commit `63aa0596f1cf`. Client only: rules, content, saves and the match host (`ba7f761`) are unchanged.

## What happened

A tester's solo match in Chrome started fine and became hard to play. In two ten-minute matches measured in Chrome, memory, objects and sound stayed level; the cost of a frame followed the number of people on the board. Everybody was looked at again on every drawn frame, though the match steps ten times a second. A street cry was also restarted in every frame while it played.

## Live

- First-party site: Pages production `05e4e3e1`, after preview `124140a5`.
- RTS Web itch `#2981455`, ZIP SHA-256 `7c0b7213fe7c39b2800d2a5ca4f60dfa1a68a477322ca8c50538d7d998f54441`. Previous: `#2973492`.
- RTS macOS itch `#2981456`, ZIP SHA-256 `ef49390a9d0f06a3272c730f6f5769a6cc30deeff4adfa7e25c0cad8867e579c`. Previous: `#2973424`.
- Pocket itch mirror `#2981454`, ZIP SHA-256 `810fcf58c5277e3c009bf8960c98ebc45e5a773debb487783ef8c3cb1bdc5a4c`. No Pocket feature change. Previous: `#2973421`.

## Measured

Exported Web build, Chrome on the development Mac, processor slowed 4x, frames a second:

| People on the board | Before | Now |
|---|---|---|
| 30 | 50 | 56 |
| 60 | 26 | 40 |
| 90 | 15 | 24 |

## Verified

- CI on the PR and the merge. Locally 79 RTS Godot tests, `npm test` (117 pass, 0 fail, 5 skipped) and three multiplayer integrations.
- The same 15 seeds of the short match end the same way before and after.
- `site:verify` 93/93 preview and production, `public:verify` 18/18, `pocket:verify` 7/7. The live site opens in Chrome with no page errors.

## Not verified

- The tester's own computer, and Opera.
- A whole match played by hand on the live build.

## Found on the way

A player who does only what the first match's lessons ask loses in 5 of 15 seeds, before and after this change. Open balance question.

## Roll back

Publish the previous builds (`public-ba7f761cb705`, `pocket-ba7f761cb705`). The host does not change.
