# Tu depa width release · 2026-12-28

"Your place" fits the phone again. The locked quincena chest's long label could not wrap and stretched the whole page past the right edge, in both languages. [PR #253](https://github.com/danybgoode/aomx/pull/253), merge commit `fbf1e776e006`.

## Live

- First-party site: Pages production `ae4116de`, after preview `b4c7098e`. It serves `public-fbf1e776e006` and `pocket-fbf1e776e006`. Previous: `eb2461ad`.
- Pocket itch mirror `pocket-fbf1e776e006`, itch `#2937795`, ZIP SHA-256 `28acec8d98af8fbde1197ef3bf77017f7f32a8f09377e29308966e647070ab3b`. Previous: `#2927607`.
- Unchanged: the match host (`1bd4c5d`), all game rules, the RTS itch builds (`public-e89f36b2edd2`), Meteoro `d7f8fe560637`.

## Verified

- CI on the PR. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 on the package; `pocket:verify` 4/4 before and 7/7 after upload.
- Headless Chrome at phone size on production, in Spanish and English: a new player's page fits from top to bottom.
- The layout test covers every stage of Your place, Collection and the hub at four phone sizes. Its Spanish pass used to run in English, because the hub picks its own language on start; it now runs in Spanish.

## Not verified

- A physical phone, and the itch page by hand.
