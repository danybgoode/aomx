# Pocket polish release (slices 9–14) · 2026-12-09

From the [Pocket polish review](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-pocket-polish-review) (artifacts hub, private). Owner calls: gentrifier suits for enemies, parody street names kept, all six slices to production. Slice 9 merged in [PR #167](https://github.com/danybgoode/aomx/pull/167); slices 10–14 in [PR #169](https://github.com/danybgoode/aomx/pull/169), merged as `744d78d`.

## Live

- La Roma Pocket `pocket-744d78d0ba00` on itch `danybgoode/la-roma-pocket`, channel `html5-pocket`, build `#2657056` (patched from `#2656136`). ZIP SHA-256 `cfe4d0e2ac78d9d2f9c214043e12c9e261bc7c47add29444ee6b2cdd13e3f468`, 21.1 MB (was 23.3 MB).
- `npm run pocket:verify` passed 4/4 before the upload and 7/7 after it. Client only: rules and actor ids unchanged, no host deploy.

## What changed

- **9 · Layout:** sheets re-centre on every browser resize (the iPhone 15 Pro Max drift), hub tiles grow with their text and clip their art to rounded frames, cards keep head and feet in frame, and Hora Pico fills its sides with city.
- **10 · Crew:** Hora Pico's crew in club colours, facing the nearest street; gentrifiers in charcoal-and-gold suits.
- **11 · Surprises:** el camión del gas, el tamalero, Firulais and el pesero on the street with their own sounds (original synthesis) and voiced calls in ES and EN, all in `audio-rights.json`. Microbús → pesero.
- **12 · Board v2:** sidewalks, asphalt with curbs and lane marks, a crosswalk, streetlamps, planters and a landmark per map.
- **13 · Weather v2:** morning haze, golden rush hour with pigeons, night lamp pools, rain with puddles and splashes.
- **14 · Rótulo:** sign-board UI, press-to-sink buttons, pink Bungee main actions (SIL OFL) with a shine, sheets that slide up. Titles keep Anton so long names never wrap wider than the phone.
- Maqueta renders are quantized to 255 colours (pack 6.3 → 3.3 MB, nothing visible lost), and the Pocket export leaves out the RTS-only Maqueta art.

## Verified

- CI `verify` and CodeQL on the merged heads; the full Godot suite locally with each test from fresh settings; `npm test` 83/83 (one unrelated Node test flaked once and passed on rerun); `i18n:check`; the art validator (302 Maqueta sprites).
- New and extended tests: `pocket_layout_test.gd` (sheets inside the screen at 390 and 430 wide, also after a resize; hub tiles fit their text), `maqueta_pocket_test.gd` (every pack sprite loads, crew tiers and facing, suits, actors turn, a landmark per map).
- Phone captures at 430×932 of the hub, help, settings, Pleito, Hora Pico on four maps, every surprise actor and every weather.

## Not verified

- A physical iPhone 15 Pro Max and an Android phone; the owner's look at the new board, weather and UI.
- Hearing the new effects and voiced calls on a device.
