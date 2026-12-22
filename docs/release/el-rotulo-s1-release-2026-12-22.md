# El rótulo sprint 1 release · 2026-12-22

The brand kit in the RTS: real logo, Ángel app icon, club crests, one icon set and one button rule. [PR #238](https://github.com/danybgoode/aomx/pull/238), merge commit `fdca3c6d841c`. The owner approved production. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `8fd3b8c6`, after preview `00636051`. It serves `public-fdca3c6d841c` and `pocket-fdca3c6d841c`.
- RTS Web `public-fdca3c6d841c` itch `#2828088`, ZIP SHA-256 `dbd7a81e5b86450b17d129ccf8af0487cf77d64d103da1e353bac892ea3a2ad9`.
- RTS macOS `public-fdca3c6d841c` itch `#2828090`, ZIP SHA-256 `022481742919d16f1b8c94e65b09a585e028505ddaf4ad98e297f1b63ad8b112`.
- Unchanged: match host `0cadd50`, the Pocket itch mirror `pocket-0cadd50807c3` (no Pocket change), Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on `main`. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- The live site in headless Chrome at 2× scale, with play reporting blocked: home, settings and a match show the new kit.
- The Ángel icon inside the exported Mac and Web packages; Pocket keeps its own install icon.

## Not verified

- The Mac app by eye, a physical phone, and the itch-served page by hand.

## Note

The first production check ran seconds after the deploy and still got the old manifest. The same check passed a few minutes later. Wait a moment before `site:verify -- --remote`.
