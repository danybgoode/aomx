# Hora Pico Ilustrado style key release · 2026-12-11

Slice 28, [Ilustrado style key in the engine](../../Roadmap/SLICES.md#slice-28--ilustrado-style-key-in-the-engine), [PR #197](https://github.com/danybgoode/aomx/pull/197), released from merge commit `b3b211fac59d95182bf6f406357276fcc9d30432`. Client only: rules stay `hora-pico-6`, the match host stays on `47a497a`.

## Live

- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `dc4fa4bd`, after release preview `819af391` (`release-b3b211f`). The owner reviewed branch commit `8123ef7` on preview `2cbeab90` (`feat-hora-pico-ilustrado-key`) and said "Release".
- RTS Web: `public-b3b211fac59d`, itch `html5-public` build `#2681151`, ZIP SHA-256 `b6ce72ac2a0c5221cf9b71d58a37542088b0af98557d3212aeb27783a72e5423`.
- RTS macOS: `public-b3b211fac59d`, itch `mac-public` build `#2681152`, ZIP SHA-256 `7a7db72a7d7c5d80f410742c35c13a75a15b6c1f43733e95c765d5ff018c2263`.
- La Roma Pocket: `pocket-b3b211fac59d`, itch `html5-pocket` build `#2681153`, ZIP SHA-256 `a88d964b42de62f6f577d304219d2adf7a4d6c62f22e21fa68e21c6c121d210e`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR: Project checks (godot-pocket, godot-rts, node, integrations, pleito-balance, verify), CodeQL.
- Locally on the branch: `maqueta_pocket_test` (switch off by default and saved, Hora Pico only, tiers, views, portraits, pivots), `maqueta_art_test`, `art_pipeline_test`, `hora_pico_test`, `pocket_layout_test`, `pocket_client_test`, the art validator, `pocket:integration`, `npm test` (83 pass), `i18n:check`.
- Before upload: `site:verify` 80/80, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 83/83; production 83/83.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Notes

- The switch, Settings → "Hora Pico: Ilustrado art (preview)", is off by default while only the Taquero, the Airbnb host and the Mirrey are drawn; everyone else falls back to Maqueta.
- Rollback: redeploy Pages from `pocket-47a497a80c26`'s site (production `35ce9b5b`); no host change.
