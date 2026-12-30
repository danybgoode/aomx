# A first match you can win · 2026-12-30

Slice 75. [PR #299](https://github.com/danybgoode/aomx/pull/299), merge commit `2435b4fa8566`. Client only: rules, content, saves and the match host (`ba7f761`) are unchanged.

Doing what the first match's lessons ask, and nothing more, lost 5 of 15 openings, all with the same city surprises. The surprises (march, downpour, roadworks, blackout) now stay out of the match with lessons and come back in the next one.

## Live

- First-party site: Pages production `b3a8f330`, after preview `e7b1873e`.
- RTS Web itch `#2981812`, ZIP SHA-256 `141361048f940fe66e2ce9490265d7d7e591a07ab50f52a92f51612a708b602c`. Previous: `#2981455`.
- RTS macOS itch `#2981815`, ZIP SHA-256 `c0ffc591b77248db4576b7a39c72a03c4d6704957a1da13a6ba9f5e3b912b249`. Previous: `#2981456`.
- Pocket itch mirror `#2981813`, ZIP SHA-256 `e7354aa4894fa2993dfbb55b811008fc4ac6544ec35df48b8997aafbd2867269`. No Pocket feature change. Previous: `#2981454`.

## Verified

- The same 15 openings, scripted, in three screen sizes: 10 of 15 won before, 15 of 15 now.
- CI on the PR and the merge. Locally 79 RTS Godot tests and `npm test` (117 pass, 0 fail, 5 skipped).
- `site:verify` 93/93 preview and production, `public:verify` 18/18, `pocket:verify` 7/7. The live site opens in Chrome with no page errors.

## Not verified

- Real new players on real phones.

## Roll back

Publish the previous builds (`public-63aa0596f1cf`, `pocket-63aa0596f1cf`). The host does not change.
