# The giant axolotl · 2027-01-01

Slice 92. [PR #346](https://github.com/danybgoode/aomx/pull/346), merge commit `0f9d78c8b5c3`. Changes the rules on La Romita and Xochimilco: saved matches from before stop loading on those two maps. No migration.

## Live
- Host: ingest, match and operator code at `0f9d78c` (from `7d88e8a`), with no live matches at the time; restore drill passed. It went first: online rooms compare the rules' hash.
- Pages production `a1b8a8b5`, after preview `0c611573`: `public-0f9d78c8b5c3`, `pocket-0f9d78c8b5c3`, Meteoro `306534b32c93`.
- RTS Web itch `#3035531`, ZIP SHA-256 `e08ed574af3abb3eec8842a7aa25d081e323ee4d3739e7e907460f84c4d4df56`.
- RTS macOS itch `#3035534`, ZIP SHA-256 `da71cf92ef5ddb4b8d2e4e8a04f4f9c6cf87581daf664c18930d0fe671fa0263`.
- Pocket itch `#3035532`, ZIP SHA-256 `951335a095ef90b79a1404cf5265c06734d84a15bad1d5c5107a0fc2fcc49684`.
- Android itch `#3035530`, APK SHA-256 `ed95b2c8146a205f4b58982065b863b7c3234bb7c4363509f8425e6fc88827c4`.

## Checked
- All checks on the pull request; room, replay and leaderboard integrations with a real host.
- Balance, computer against computer: clubs win 44–56% over La Romita and Xochimilco, 42–63% in the short-match report (Poblanos 75% of 24 at one of its three levels).
- `site:verify` 218/218 preview and 222/222 production, `public:verify` 23/23, `pocket:verify` 7/7 after upload.
- Seen in the real client from source, in both looks and at phone size.

## Not done
- A match played by a person, a real phone, and the Android app opened after this build.
