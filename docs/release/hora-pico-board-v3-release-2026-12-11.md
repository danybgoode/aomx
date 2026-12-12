# Hora Pico board v3 release · 2026-12-11

Slice 27, [Hora Pico board v3: six columns, loud units on a quiet street](../../Roadmap/SLICES.md#slice-27-hora-pico-board-v3-six-columns-loud-units-on-a-quiet-street-rules-hora-pico-6), [PR #195](https://github.com/danybgoode/aomx/pull/195), released from merge commit `47a497a80c26a2c29a5d13b2e1b72d1d8f1ccf63`. Rules `hora-pico-6`. It comes from the [Hora Pico art audit](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-11-hora-pico-art-audit) (artifacts hub, private).

## Live

- Match host: `deploy/alpha/deploy.sh 47a497a` on the VM; `aomx-ingest` and `aomx-match` images `47a497a` both healthy, previous tag `0a8d10b` (rollback: `deploy.sh 0a8d10b`). The running container's content reads `"rules": "hora-pico-6"`, `"cols": 6`.
- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `35ce9b5b`, after release preview `cb69fb51` (`release-47a497a`). The owner reviewed the branch commit `57e57b7` on preview `73be1411` (`feat-hora-pico-board-v3`) on an iPhone and said "release it, is looking amazing".
- RTS Web: `public-47a497a80c26`, itch `html5-public` build `#2680140`, ZIP SHA-256 `23aabdcc883ca7cc5551f0ef5867f66aaa2d668c44c6248d7a65f180b5d00869`.
- RTS macOS: `public-47a497a80c26`, itch `mac-public` build `#2680143`, ZIP SHA-256 `8c0d568b95a07fe9db81b6ad3431c54b874601f1bf4d77a0ad32e18dff76cbc5`.
- La Roma Pocket: `pocket-47a497a80c26`, itch `html5-pocket` build `#2680144`, ZIP SHA-256 `108bd58c81288e6ba0cedb9df45d19d996be1d9f85cfcda932a11ae6c1b29abd`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and on the merge commit: Project checks, Alpha images, CodeQL.
- Locally: `hora_pico_test` (legality, balance bands, determinism, a recorded run verifying, every symbol in a shipped font), `pocket_layout_test` (four phones, English and Spanish), `pocket_client_test`, `maqueta_pocket_test`, `pocket:integration`, `npm test` (83 pass, 4 skipped), `i18n:check`; captures of all eight streets.
- Before upload: `site:verify` 80/80, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 83/83; production 83/83.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Balance

Mixed bot win rate over 40 seeds, before (9×11, `hora-pico-5`) → after (6×7, `hora-pico-6`): roma 80 → 77, doctores 62 → 65, narvarte 72 → 72, condesa 77 → 80, tepito 35 → 35, polanco 50 → 50, santa_maria 55 → 57, santa_fe 32 → 35. Cheap bot 0% everywhere. Levers: pace ×0.75 (`HURRY` 1500 → 1120), arrivals 8 → 11 ticks apart, tier health 100/104/116 → 147/153/171, corner positions searched per street (same counts).

## Notes

- `hora-pico-5` recordings no longer verify, as with every rules bump.
- The shipped Web fonts also lack "→" (Mudanza, how-to sheets) and "⬢" (Turnos); Hora Pico's own uses are fixed and tested, the others are open.
