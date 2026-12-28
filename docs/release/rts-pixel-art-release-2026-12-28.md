# RTS pixel art release · 2026-12-28

Everything on the RTS match board is drawn in pixel art, and it is the default look. Maqueta stays in Settings; Classic left the switch. [PR #257](https://github.com/danybgoode/aomx/pull/257), merge commit `10d4338d801c`. The owner asked for the whole road to production. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `8e3afe08`, after preview `5901c7a5`. It serves `public-10d4338d801c` and `pocket-10d4338d801c`.
- RTS Web `public-10d4338d801c` itch `#2945236`, ZIP SHA-256 `7c8ce9542e04adf11dcb64d6afb147923e52df2a943d4dd6f70d2b2f25c296e3`. Previous: `#2926121`.
- RTS macOS `public-10d4338d801c` itch `#2945238`, ZIP SHA-256 `d3c454557b817894ad7c014f8d1116153a38fc264bda06117429484d4a97f4df`. Previous: `#2926122`.
- Pocket itch mirror `pocket-10d4338d801c` itch `#2945240`, ZIP SHA-256 `c821f6352158fbb790d32a9ec267470dbd0f52d7f7ad220386ea8c4d3894fa16`. No Pocket feature change.
- Unchanged: match host `1bd4c5d`, Meteoro `d7f8fe560637`.

## What players notice

- Everyone starts on pixel art once, even if they had picked Maqueta; the choice is remembered from then on.
- The Poblanos' close fighter is the Taquero, with the same numbers as the Asambleísta.
- Two older bugs are fixed: on a phone, a tap near the edge no longer slides the camera to the far corner, and building labels fit their whole name.

## Verified

- CI on the PR and on the merge commit. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- Headless Chrome on production at desktop and phone size, with play reporting blocked: a match starts in pixel art, about 60 frames a second at the start of a match, and the camera stays home after a tap.

## Not verified

- A physical phone, the inside of the macOS app by eye, the itch page by hand, and the frame rate of a long, crowded match in a browser.
