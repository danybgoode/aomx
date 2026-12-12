# Hora Pico Ilustrado cast release · 2026-12-11

Slice 29, [The whole cast in Ilustrado](../../Roadmap/SLICES.md#slice-29--the-whole-cast-in-ilustrado), [PR #199](https://github.com/danybgoode/aomx/pull/199), released from merge commit `82806128f9ce1060c75cda0ccaca3a46f1e60d9d`. Client only: rules stay `hora-pico-6`, the match host stays on `47a497a`.

## Live

- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `eec94a16`, after release preview `1b81380c` (`release-8280612`). The owner reviewed branch commit `c404224` on preview `7d7b8955` (`feat-hora-pico-ilustrado-cas`) and said "Release".
- RTS Web: `public-82806128f9ce`, itch `html5-public` build `#2681391`, ZIP SHA-256 `e378929ef223ffffb7b6dd46d276963613de1d387ac80542e27c0db5bac4c2e2`.
- RTS macOS: `public-82806128f9ce`, itch `mac-public` build `#2681392`, ZIP SHA-256 `261abf546732af70afa1520dd5c09461714748707640a1763de610483e8d0e8c`.
- La Roma Pocket: `pocket-82806128f9ce`, itch `html5-pocket` build `#2681393`, ZIP SHA-256 `ec834ee4be56d1443ec2b136cf592be8cfcfeef7ccd1d784be7d3707ec38a57d`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR: Project checks (godot-pocket, godot-rts, node, integrations, pleito-balance, verify), CodeQL.
- Locally on the branch: `maqueta_pocket_test` (every sprite Hora Pico draws resolves to Ilustrado: each defender in each tier and view, the portraits, every enemy, boss, mid-boss and final), `hora_pico_test`, `pocket_layout_test`, `pocket_client_test`, `maqueta_art_test`, `art_pipeline_test`, the art validator (72 sprites, 2.03 MB of a 3 MB budget), `pocket:integration`, `npm test` (83 pass), `i18n:check`; captures of six streets.
- Before upload: `site:verify` 80/80, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 83/83; production 83/83.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Notes

- The Settings switch, "Hora Pico: Ilustrado art (preview)", stays off by default; turning it on by default is the owner's open call. Buildings, landmarks and the pesero are still Maqueta until slice 30.
- Rollback: redeploy the `pocket-b3b211fac59d` site (production `dc4fa4bd`); no host change.
