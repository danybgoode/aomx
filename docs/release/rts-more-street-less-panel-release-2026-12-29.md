# More street, less panel · 2026-12-29

Slice 66. [PR #283](https://github.com/danybgoode/aomx/pull/283), merge commit `a0ec9f16b866`. Client only: no rules, host or database change.

## Live

- First-party site: Pages production `6ac4c7fb`, after preview `89151745`.
- RTS Web itch `#2966514`, ZIP SHA-256 `8c62e9cf2c03cfd10cd3ec4a1963a221ed6f28104d7940ea1e1a23ab272b00ce`. Previous: `#2965386`.
- RTS macOS itch `#2966515`, ZIP SHA-256 `1c83abcc9a471287c99bbd81b17c71c551c638307b460cc50e68bf385bd3a9e0`. Previous: `#2965387`.
- Pocket itch mirror `#2966513`, ZIP SHA-256 `b7a3b5892c4eafb094ef96cde820ff8373c3926f503273bf71831eab9c604b2f`. No Pocket feature change. Previous: `#2965385`.
- Match host stays at `fe89450`.

## Verified

- 86 Godot tests, `npm test` (115 pass, 5 skipped) and CI on the PR.
- City left visible at 1510×917 with a worker selected: 84% with normal text (was 80%), 78% with the biggest (was 54%). A test holds both.
- `site:verify` 81/81 local, 84/84 preview and production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.
- Live page at 1510×917 with the biggest text, in Chrome.

## Not verified

- A physical phone; the macOS app by eye.

## Roll back

Upload the previous builds. Nothing else depends on this one.
