# RTS on the phone, stage 3: Feel · 2026-12-29

Slice 69. [PR #289](https://github.com/danybgoode/aomx/pull/289), merge commit `e8df13958748`. The rules file changed how it searches, not its results, so the match host went first. Rules, content and save versions are unchanged.

## Live

- Match host and ingest: `e8df139` (before: `fe89450`). Restore drill passed.
- First-party site: Pages production `2ec41d86`, after preview `a4dc06a2`.
- RTS Web itch `#2971890`, ZIP SHA-256 `f13e10c41c721b52c2b4ec114982d7599eea72993681cd0d278cdbfabf44ec57`. Previous: `#2970709`.
- RTS macOS itch `#2971891`, ZIP SHA-256 `960819842bdb515464eae8803871df8e77fbc36b8e481f049ae0f29c739299e5`. Previous: `#2970714`.
- Pocket itch mirror `#2971889`, ZIP SHA-256 `4106a31833365e24cf14e22887b3513aa697f39499df24faff8c896df197f422`. No Pocket feature change. Previous: `#2970717`.

## Measured

A fight of 77 people in an emulated phone, 844×390, on the development computer. "A quarter" means its processor slowed four times.

| | Before | Now |
|---|---|---|
| Drawing calls | 2,436 | about 215 |
| Mean frame, a quarter | 149.8 ms | 32.9 ms (p95 44.5) |
| Mean frame, a third | not measured | 21.4 ms (p95 32.1) |
| Web download, brotli | 27.6 MB | about 17 MB |

The goal of a steady 60 in the biggest fight is not met on this stand-in.

## Verified

- CI on the PR. Locally 78 RTS Godot tests and `npm test` (115 pass, 0 fail, 5 skipped).
- Old and new rules side by side: 324 random fights, 84,240 steps, no difference.
- Exported build, preview and live site by emulated touch in both positions: an order vibrates once, the vibration switch shows, no page errors. In the exported build also full screen on an emulated Android, and the iPhone instructions with an iPhone's identity.
- `site:verify` 90/90 local, 93/93 preview and production; `public:verify` 18/18; `pocket:verify` 7/7 after upload.
- Production room on Insurgentes with two scripted players sending the release's fingerprint: both in step for 12 seconds; another fingerprint gets `version_mismatch`.

## Not verified

- A physical phone: speed, vibration, sound with the iPhone on silent, keeping it on the home screen.
- An online match by touch, and the macOS app by eye.

## Known limits

- A page left open from before needs a reload to use rooms.
- An iPhone's browser cannot vibrate; the switch is hidden there.
- The engine itself is 8.3 MB of the 17.

## Roll back

Host first (`deploy.sh fe89450`), then the previous builds. Saves and settings keep loading.
