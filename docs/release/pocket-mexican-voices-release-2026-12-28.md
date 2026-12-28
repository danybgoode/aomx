# Pocket Mexican voices release · 2026-12-28

All 155 Spanish voice clips in La Roma Pocket are recorded again with Mexican voices; the old ones sounded like Spain. English clips, lines and rules are unchanged. [PR #255](https://github.com/danybgoode/aomx/pull/255), merge commit `e127df23067a`.

## Live

- First-party site: Pages production `40f23dbb`, after preview `966097c9`. It serves `public-e127df23067a` and `pocket-e127df23067a`. Previous: `ae4116de`.
- Pocket itch mirror `pocket-e127df23067a`, itch `#2943826`, ZIP SHA-256 `2ad74e2f6c5166b838164b724993a4e2ea4051c330eb5ff3a8cc2ffa80baff2a`. Previous: `#2937795`.
- Unchanged: the match host (`1bd4c5d`), all game rules, the RTS itch builds (`public-e89f36b2edd2`), Meteoro `d7f8fe560637`.

## Verified

- CI on the PR. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 on the package; `pocket:verify` 4/4 before and 7/7 after upload.
- The exported package holds all 155 new clips and none of the old ones.
- A speech recogniser followed the lines, and a sound recogniser found no Spain "th" in any finished clip.
- Headless Chrome at phone size on preview and production: Pocket opens in Spanish and Pleito starts.
- The owner approved the release.

## Not verified

- The voices by ear on a physical phone, and the itch page by hand.
- The recogniser was unsure of "¡Es ciclovía, no estacionamiento!", "Salven la bici." and "¿Hay fila VIP?".
