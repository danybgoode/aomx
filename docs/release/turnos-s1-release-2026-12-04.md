# La Roma Pocket 30 Turnos release · 2026-12-04

This release puts sprint 1 of #34, La Roma en 30 Turnos, live in [La Roma Pocket](https://danybgoode.itch.io/la-roma-pocket): a turn-based hex map of the city against one to three computer rivals at three levels, from [PR #141](https://github.com/danybgoode/aomx/pull/141).

| What | Version |
| --- | --- |
| `danybgoode/la-roma-pocket:html5-pocket` | build `#2598816`, `pocket-f0af10891fda`, ZIP SHA-256 `456b6c52b434d206f396b048b61e36927dc8fffa4aa96e2c13880f05b313c56b` |
| Match host | unchanged at `90f4a78`. The game is offline in this sprint, so it needs no deploy. |

## Checks

- `npm run pocket:verify` passed 4/4 before the upload and 7/7 after it. The first upload attempt timed out at itch's API and was retried.
- CI on the merge commit: `turnos_test.gd` (content, fair maps, rules, replay and tamper checks, level order) and `pocket_client_test.gd` (a tapped-through game whose saved recording verifies, and the mode's `match_started` and `match_completed` events).
- The screens were captured at 390 × 844 in English and Spanish.

## Not verified

- A person playing on the live page, and a physical phone.
- How long a rival's turn takes in a phone browser. Headless, a whole 30-turn game with two rivals takes about 0.2 s.
- The owner read-through of the faction lines, the age-up cards and the Spanish copy.
