# A link for every mission · 2027-01-01

Slice 93. [PR #349](https://github.com/danybgoode/aomx/pull/349), merge commit `25a91d62590c`. New kind of solo match on La Romita and Insurgentes; ordinary matches and their saves don't change. No migration.

## Live
- Links: `/ajolote/`, `/emos-contra-punks/`, `/en/axolotl/`, `/en/emos-vs-punks/`.
- Host: ingest, match and operator code at `25a91d6` (from `0f9d78c`), with no live matches at the time; restore drill passed. It went first, so these matches can be checked for the leaderboard. `deploy.sh` takes the short, 7-letter commit ID: the images carry only that tag.
- Pages production `c6f5e405`, after preview `91db5136`: `public-25a91d62590c`, `pocket-25a91d62590c`, Meteoro `306534b32c93`.
- RTS Web itch `#3037092`, ZIP SHA-256 `e24c99d7a5fbf7338c6d840c7eca42dd10bcf83bf40189c9a3a3a6a6d5de668a`.
- RTS macOS itch `#3037093`, ZIP SHA-256 `56e5585861c1ac0c9fb8825bbe9f032580420b8715e40765b6511874cba2cf26`.
- Pocket itch `#3037091`, ZIP SHA-256 `cef73cd64acfe8e34f9922d93d09b1a3c1ef35c77b4fa677f3388a81ad0f374f`.
- Android itch `#3037090`, APK SHA-256 `e24617a7a80fd43ff0adc0bb0cc7ef51f400ae65ee65ab0d19d1f53623bd0c8d`.

## Checked
- All checks on the pull request. Of the 101 Godot tests run on the Mac, six need a live server and failed there for that reason; the integrations check covers those paths.
- Computer against computer, 144 mission matches: clubs win 37–61%; medians 3:22 to 9:20 by map and level. Poblanos won 11 of 12 on La Romita at the middle level.
- Somebody who only follows the hint at the easiest level wins all 48 simulated matches, in 1:34 to 2:18.
- Both links opened in the exported Web build, in a desktop browser without a connection, one of them at phone size.
- `site:verify` 230/230 preview and 234/234 production, `public:verify` 23/23, `pocket:verify` 7/7 after upload.

## Not done
- A match played by a person, a real phone, the preview as each chat app shows it, and the Android app opened after this build.
