# Hora Pico La cuadra cambia release · 2026-12-11

Slice 30, [La cuadra cambia](../../Roadmap/SLICES.md#slice-30--la-cuadra-cambia), [PR #201](https://github.com/danybgoode/aomx/pull/201), released from merge commit `741609da099046288777be98f44989d35fd15c1f`. Presentation only: rules stay `hora-pico-6`, the match host stays on `47a497a`.

## Live

- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `8670f1c4`, after release preview `c419159e` (`release-741609d`). The owner reviewed branch commit `28067e7` on the `feat-cuadra-cambia` preview and said "Release".
- RTS Web: `public-741609da0990`, itch `html5-public` build `#2681507`, ZIP SHA-256 `9ec3808053810c2c01dbaffc1f516fb33c39078d692c02d96747f1fcb6c20e1f`.
- RTS macOS: `public-741609da0990`, itch `mac-public` build `#2681508`, ZIP SHA-256 `dc8cf6f200f30b16086d03efcc52e8541b759b0911d8457d229490ac2482f8f2`.
- La Roma Pocket: `pocket-741609da0990`, itch `html5-pocket` build `#2681509`, ZIP SHA-256 `6ebe8534ee520ebd40ce013278e899e778eae389365d4e10c7c565aaaf6cecfc`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR: Project checks (godot-pocket, godot-rts, node, integrations, pleito-balance, verify), CodeQL.
- Locally on the branch: `pocket_client_test` (a fresh block is ours, patience lost raises it and clean waves lower it, pieces turn in order, signs on free sidewalk, the run's hash untouched), `hora_pico_test`, `pocket_layout_test`, `maqueta_pocket_test`, `maqueta_art_test`, `art_pipeline_test`, `npm test` (83 pass), `pocket:integration`, `i18n:check`; captures at several patience levels in Maqueta and Ilustrado.
- Before upload: `site:verify` 80/80, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 83/83; production 83/83.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Notes

- New strings: CONCEPT STORE, TACOS, TORTAS, JUGOS (English JUICES).
- Rollback: redeploy the `pocket-82806128f9ce` site (production `eec94a16`); no host change.
