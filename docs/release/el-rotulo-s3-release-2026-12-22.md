# El rótulo sprint 3 release · 2026-12-22

RTS home as a Metro line, match setup in pictures, How to play with Practice, and one sheet for settings and pause. [PR #240](https://github.com/danybgoode/aomx/pull/240), merge commit `8c65b1b1153e`. The owner approved production. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `fdc452e5`, after preview `d0138456`. It serves `public-8c65b1b1153e` and `pocket-8c65b1b1153e`.
- RTS Web `public-8c65b1b1153e` itch `#2829725`, ZIP SHA-256 `8bd93e1ec458159b587500321ac887cca3ed25e9f85e4e254593c7fb799e0690`.
- RTS macOS `public-8c65b1b1153e` itch `#2829726`, ZIP SHA-256 `863b67e71103751ffe6150a160a638c16a8a22c2cc730f77d6600df3155fd73d`.
- Unchanged: match host `0cadd50`, the Pocket itch mirror `pocket-0cadd50807c3`, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on `main`. All 62 local game tests. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- The live site in headless Chrome, with play reporting blocked: every station, a match started from the pictures, and the menu pausing it.

## Not verified

- The Mac app by eye, a physical phone, a real online room from the new screen, and the itch-served page by hand.

## Note

The match image job failed on this commit with `unknown blob` while pushing to the registry. This release does not use that image, but the next host deploy needs a successful one.
