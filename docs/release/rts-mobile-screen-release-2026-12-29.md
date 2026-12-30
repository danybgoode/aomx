# RTS on the phone, stage 2: Screen · 2026-12-29

Slice 68. [PR #287](https://github.com/danybgoode/aomx/pull/287), merge commit `59da40ba78b5`. Client only: no rules, save format, host or database change.

## Live

- First-party site: Pages production `fda472af`, after preview `9fa579c0`.
- RTS Web itch `#2970709`, ZIP SHA-256 `82507ec36745927c02b317088f2673767434b5b29c85e8bcc81b282f84c152b9`. Previous: `#2969825`.
- RTS macOS itch `#2970714`, ZIP SHA-256 `c7d78d81caa3e29db1ac9d86ac5fef14c64fdcd32d6448e58dcc355ef08bf3b4`. Previous: `#2969828`.
- Pocket itch mirror `#2970717`, ZIP SHA-256 `6c4514944bb5ababc0acef9629f2fd0c270dc4a28db1c913ec94bb5fe7b978ee`. No Pocket feature change. Previous: `#2969824`.
- Match host stays at `fe89450`.

## Verified

- CI on the PR, with every RTS and Pocket Godot test. On the merge commit CI skipped the Godot jobs. Locally: 77 RTS Godot tests and `npm test` (115 pass, 0 fail) before the last two commits, which changed only the touch tests; the touch tests again after them.
- City left with 16 people selected: 83% at 390×844 (was 49%), 81% at 844×390 (was 57%). At 1510×917 the four measured shares are the same as before this release.
- `touch_screen_test`: 80% held in both positions, no message over a selected person, no overlapping buttons at four sizes in both languages, a real held touch changes a crew, and a tap gives steal, attack, repair and Metro, whose buttons the phone hides.
- Exported Web build played with emulated touch: crews and placing a building in both positions, a second visit, a match resumed after a reload. The crew steps again on the preview and the live site.
- `site:verify` 81/81 local, 84/84 preview and production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.

## Not verified

- A physical phone, vibration, a full match by touch, and online by touch.
- Five new players giving their first order without help.
- The macOS app by eye.

## Known limits

- With workers selected the city keeps 78% upright and 76% sideways: their buildings need a second row.
- People are 23% bigger sideways but only 9% upright; more pushes the first bricks off the screen.

## Roll back

Upload the previous builds. Saves and settings keep loading; the previous build ignores the remembered match setup.
