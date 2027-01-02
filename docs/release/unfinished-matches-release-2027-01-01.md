# Matches left halfway count a little · 2027-01-01

Slice 91. [PR #343](https://github.com/danybgoode/aomx/pull/343), merge commit `7d88e8a7b2c3`. No migration, no change to the rules of the game.

## Live
- Host: ingest, match and operator code at `7d88e8a` (from `a503c50`), with no live matches at the time; restore drill passed. It went first: an older ingest refuses the minute marks.
- Pages production `f30b4c3f`, after preview `d86c3473`: `public-7d88e8a7b2c3`, `pocket-7d88e8a7b2c3`, Meteoro `306534b32c93`.
- RTS Web itch `#3033605`, ZIP SHA-256 `c9c2ff0b2a49a00e84757b7d017941cc273accbfeb4d50a5c0f1b84cf858da81`.
- RTS macOS itch `#3033608`, ZIP SHA-256 `6074309642e0bd74bda52a93d0a00909e2d28739eade2d550cebd78b2df98d06`.
- Pocket itch `#3033606`, ZIP SHA-256 `7120e4d73a0e1b5a9972fe868022bd61b1d2458dd1f3da05747ac19b9aaa7aff`.
- Android itch `#3033657`, APK SHA-256 `b3b3ab217a4a4d57631d752b8c8a9c7858057afbd2eaabc3a4242899ea679e14`, same signing key. It also brings the leaderboard page of slice 90.

## Checked
- All checks on the pull request; `rts-tabla:integration` with a real host: left from the menu, resumed and finished, closed tab.
- The new queries planned with `EXPLAIN` on the production schema as the match role. The live boards answer.
- `site:verify` 213/213 local, 218/218 preview; in production the known press ZIP failure only. `public:verify` 23/23, `pocket:verify` 7/7 after upload.
- The Android app opens on an emulator without a connection, so it added no player. Opening a public build online counts as one.

## Not done
- A real match left halfway in production, and a real phone.
