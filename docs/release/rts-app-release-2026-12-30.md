# The RTS as an app, stage 5: Android and the iPhone's home screen · 2026-12-30

Slices 76–77. [PR #303](https://github.com/danybgoode/aomx/pull/303) and [PR #304](https://github.com/danybgoode/aomx/pull/304), merge commit `e91f2d751991`. Client only: the simulation fingerprint did not change and the match host was not touched.

## Live

- First-party site: Pages production `75fe8ef5`, after preview `a8ef0bfb`.
- RTS Android, new itch channel `android`: `#2983132`, `android-e91f2d751991`, version code 799, APK SHA-256 `6b57346e8055f0b760141469a531f7ba1388960e130f906e78d1c3d6042f37f0`, signed by `8cc64ee4…b95e57`.
- RTS Web itch `#2983133`, ZIP SHA-256 `21948d1ba2406d9e5aad23ab054ebc73100f870fc15ef06f53eeec4eba6cbee3`.
- RTS macOS itch `#2983136`, ZIP SHA-256 `a17ee991be108ebdcd0429dd383524a78574934cd2c6b7c447568c410f5268c5`.
- Pocket itch mirror `#2983134`, ZIP SHA-256 `7167cea9688886873978676312de61b74fc048d96e6e3bced8ad8eaf45cd82db`. No Pocket change.
- The first release of the day, `3db0f9980221`, was live for about half an hour. Its offline copy could keep an old file while Pages was still spreading the release; #304 checks each file's SHA-256.
- The AAB for Google Play is built (SHA-256 `3f742ef6b062dea9f0a5d0ac2c192d1764c9cc9560d4df61fca178c4aac04985`) and not uploaded anywhere.

## Verified

- CI on both PRs. Locally 81 RTS Godot tests: three failed on a HUD on its way out, fixed and rerun; CI ran them all again.
- Emulated Pixel 8, Android 16, with a camera hole: opens, plays by touch, turns, Back, returns with the match after being killed, opens in airplane mode. The release APK was installed there; uninstalled without sending play.
- Simulated iPhone 16 Pro, iOS 18.5: card, Add to Home Screen, icon, opening picture, opened with the server off, upright and on its side.
- Chromium: opens offline, moves to a newer build before starting, refuses a half-delivered release and takes it once whole. Offline also on the preview and on production.
- `site:verify` 93/93 local, 96/96 preview and production; `public:verify` 18/18, `pocket:verify` 7/7 after upload; a production room with two scripted players in step.

## Not verified

- A physical phone of either kind; sound and vibration in the Android app; iOS 26 or later; Android before 16.
- Late edges after opening upright on the iPhone were fixed after the simulator run and are covered by `phone_edges_test`, not by a second run there.

## Known limits

- Play data does not say which device a match came from.
- Google Play needs the owner's account, a public privacy page and the store form.

## Roll back

Previous builds: Web `#2981812`, macOS `#2981815`, Pocket `#2981813`, site from `2435b4fa8566`. A phone that keeps the game would stay on this build until the next one: roll back by publishing a new build of the old code, so its `service-worker.js` replaces this one.
