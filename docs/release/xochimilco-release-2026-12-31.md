# The Assault Trajinera, Xochimilco and the Mexican voices · 2026-12-31

Slices 84, 85 and 86. [PR #329](https://github.com/danybgoode/aomx/pull/329) and [PR #330](https://github.com/danybgoode/aomx/pull/330), merge commit `a503c50707f3`.

## Live
- Host and ingest `a503c50` (were `4de87a1`), updated before the clients with no match in progress. Restore drill passed. Simulation hash `d625a797…`.
- Pages production `6d2c23fe`, after preview `402347f7`: `public-a503c50707f3`, `pocket-a503c50707f3`, Meteoro `0bb3265d9861`.
- itch: Web #3009112, macOS #3009114, Android #3009111 (`android-a503c50707f3`), Pocket #3009113.

## Checked
- 92 game tests, 131 Node tests and every check on the pull request. The state hashes of the existing maps didn't change.
- Club balance on Xochimilco, 48 matches per club with two sets of seeds: every club between 33% and 67%. The Veracruzanos won 33% and 42%. The standard report: 35% to 61%.
- `site:verify` 197/197 local, 202/202 preview, 206/206 production; `public:verify` 23/23; `pocket:verify` 7/7.
- In production, in Chrome: a match on Xochimilco as the Veracruzanos, and the page in both languages. On the live server: a Xochimilco room with two native clients, each on its own side.

## Worth knowing
- The voices come from Microsoft Edge, which publishes no licence for reusing its audio. The owner knows and decided to use them. Two free Mexican voices with clear licences exist (Piper `es_MX-claude-high` and `es_MX-ald-medium`); changing the engine is one function in `scripts/voice-mexico.py`.
- A room needs the exact current version: whoever has the earlier game open must reload or update before joining one. Reopening older recordings was not checked.
- `public-room-integration` opens every map's rooms at once and needed more than the server's eight; only the check lifts that limit.

## Not done
- A real phone. Installing the new Android build on a device.
- Sailing the trajinera in a whole match in production; she was looked at in staged matches.
- Nobody has measured how a person uses the canal; computers seldom build her.
