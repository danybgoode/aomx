# RTS on the phone, stage 4: a match for the phone · 2026-12-29

Slices 70–72. [PR #291](https://github.com/danybgoode/aomx/pull/291), merge commit `61917667363c`. The simulation fingerprint changed, so the match host went first. Rules, content and save versions are unchanged.

## Live

- Match host and ingest: `6191766` (before: `e8df139`). Restore drill passed.
- First-party site: Pages production `83fc8fa1`, after preview `1497de61`.
- RTS Web itch `#2972837`, ZIP SHA-256 `47896fb2c73ab681f889fe5b24d0b1f50c78dcc53018698a0e49e988e6b23161`. Previous: `#2971890`.
- RTS macOS itch `#2972839`, ZIP SHA-256 `fec4290a7102f193d4cd83f195a4f952c405f6d92627909e3dcbaf1d60c83a5a`. Previous: `#2971891`.
- Pocket itch mirror `#2972838`, ZIP SHA-256 `a2f1375b09061b734f5afd5a41f776371fc72be8cfea7f0e371a67fbb75ec064`. No Pocket feature change. Previous: `#2971889`.

## Measured

`npm run quick:balance`, computer against computer, 64 matches per level (at least 61 of them different):

| | Verde | Roja | Habanero |
|---|---|---|---|
| Middle match | 5:52 | 4:10 | 4:50 |
| Shortest and longest | 5:13, 7:00 | 3:50, 6:07 | 3:46, 7:00 |
| Ended before the clock | 89% | 100% | 98% |
| Regios / Poblanos / Oaxaqueños / Veracruzanos | 33 / 63 / 54 / 46 | 25 / 58 / 54 / 63 | 58 / 75 / 33 / 33 |

Overall: Regios 39%, Poblanos 65%, Oaxaqueños 47%, Veracruzanos 47%. Inside the 30–70% band overall, not in every level (24 matches per cell).

## Verified

- CI on the PR. Locally 79 RTS Godot tests (before the last fixes; CI ran them all again after) and `npm test` (115 pass, 0 fail, 5 skipped).
- The long match against the version before: same content on the 8 maps and the same final state in 48 matches.
- `quick_match_test`: doing only what the lessons say wins at 390×844, 844×390 and 360×640. The same first match played by emulated touch on the exported build, upright, won at about 3:45.
- `site:verify` 90/90 local, 93/93 preview and production; `public:verify` and `pocket:verify` after upload.
- Production room with two scripted players: in step; another fingerprint gets `version_mismatch`.
- Preview and live site by emulated touch, no page errors.

## Not verified

- A physical phone, and a real newcomer.
- The worker panel in an online match (it sends ordinary gather orders).

## Known limits

- Play data does not say whether a match was short or long: both go as an ordinary solo match.
- Fighters without an order only hit who comes within reach, as in the long match.
- A page left open from before needs a reload to use rooms.

## Roll back

Host first (`deploy.sh e8df139`), then the previous builds. A saved short match will not open in them; long ones will.
