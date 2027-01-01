# A leaderboard that looks like one · 2027-01-01

Slice 90. [PR #341](https://github.com/danybgoode/aomx/pull/341), merge commit `ba001e34cd8d`. Client only: no change to the rules, points, host or database.

## Live
- Pages production `acab68c7`, after preview `9ad666d8`: `public-ba001e34cd8d`, `pocket-ba001e34cd8d`, Meteoro `306534b32c93`.
- RTS Web itch `#3031116`, ZIP SHA-256 `8ed06f49f7a2475cb6b4ec0223cba658f2ddbf08dc4d4582e6f960261a64bf19`.
- RTS macOS itch `#3031119`, ZIP SHA-256 `fb51a38c9fd26f0b7f8049a6e4726e2311f926a8ecbf3ed0631783f1dfab39ef`.
- Pocket itch `#3031117`, ZIP SHA-256 `c520ee3cbbae18aee990cde353ec74464dcfaf199b2f1758b399ddc6c0476c2d`. It also gets El Ángel as its tab icon (slice 89).
- Android stays on `a503c50707f3`: the old page, with the device buttons still on it.

## Checked
- All checks on the pull request, `rts-tabla:integration` with a real host, the menu and phone layout tests.
- `site:verify` 213/213 local, 218/218 preview; in production the known press ZIP failure only. `public:verify` 23/23, `pocket:verify` 7/7 after upload.
- In production, the page opened in Chrome at a narrow size, with its empty places.

## Not done
- A real phone. A real match earning RTS points in production: nobody has finished one since 2026-12-30.
