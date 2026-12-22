# Que se lea release · 2026-12-22

The RTS at a readable size: Retina scale on macOS, command buttons that hold still, working home sections and a softer fog. [PR #236](https://github.com/danybgoode/aomx/pull/236), merge commit `73853261263a`. The owner approved production. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `22a1db47`, after preview `b7ea827f`. It serves `public-73853261263a` and `pocket-73853261263a`.
- RTS Web `public-73853261263a` itch `#2826089`, ZIP SHA-256 `ecf1a8002bf8d54c41e10b7c959e6b16613f976585716cc509df80d290c75cad`.
- RTS macOS `public-73853261263a` itch `#2825966`, ZIP SHA-256 `df16d3f4cf1ba80d183e8fa46c2dd2e82b0485e7cbfdbbb0d32d99a6c22bc4a5`.
- Unchanged: match host `0cadd50`, the Pocket itch mirror `pocket-0cadd50807c3` (no Pocket change), Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on `main`. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- The live site in headless Chrome at 2× scale, with play reporting blocked: Settings opens from home and a match starts with the smoothed fog.
- Window of the macOS app exported from the PR branch, same game code: 1280×800 points, against 640×400 for the previous release on the same Retina screen.

## Not verified

- The inside of the macOS app by eye, a physical phone, and the itch-served page by hand.

## Note

The first itch Web upload failed on a shell typo: in zsh, `$T:html5-public` needs braces, `${T}:html5-public`. `public:verify` caught it, and the second upload passed.
