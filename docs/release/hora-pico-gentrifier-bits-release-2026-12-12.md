# Hora Pico gentrifier bits release · 2026-12-12

Slice 32, [Gentrifier bits that change the street](../../Roadmap/SLICES.md#slice-32--gentrifier-bits-that-change-the-street-rules), [PR #205](https://github.com/danybgoode/aomx/pull/205), released from merge commit `238b8ab7595a56845ccfc9222c0bcd5186769a63`. Rules `hora-pico-7`.

## Live

- Match host: `deploy/alpha/deploy.sh 238b8ab` on the VM after CI "Alpha images" passed on the merge commit; `aomx-ingest` and `aomx-match` images `238b8ab` both healthy, previous tag `47a497a` (rollback: `deploy.sh 47a497a`). The running container's content reads `"rules": "hora-pico-7"` and Airbnb host health 140.
- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `bf736dc1`, after release preview `b2798ae1` (`release-238b8ab`). The owner reviewed branch commit `5e69cb7` on the `feat-gentrifier-bits` preview and said "release".
- RTS Web: `public-238b8ab7595a`, itch `html5-public` build `#2685969`, ZIP SHA-256 `937f3dfb797c6a77d366346814f2c4463f7af02d98620be0af69728eb6997c52`.
- RTS macOS: `public-238b8ab7595a`, itch `mac-public` build `#2685970`, ZIP SHA-256 `becae8e5c5ae85762554220cef54c340d6c3343f65019c5f51b662b442419a4a`.
- La Roma Pocket: `pocket-238b8ab7595a`, itch `html5-pocket` build `#2685972`, ZIP SHA-256 `f7c75361acbf5f35f4af74c19dadc618c1e51ab87e54011221e7b3a0b10b7e81`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and on the merge commit: Project checks, Alpha images, CodeQL.
- Locally: `hora_pico_test` (the selfie stop, the shortcut and a Bicitaxista stopping it, the SE VENDE board silencing the corner the Broker passes, the board down when he's sent home or after 2 s, no board outlasting its wave; balance bands), `pocket_layout_test`, `pocket_client_test`, `maqueta_pocket_test`, `maqueta_art_test`, `art_pipeline_test`, `npm test` (83 pass), `pocket:integration`, `i18n:check`; captures.
- Before upload: `site:verify` 80/80, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 83/83; production 83/83.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Balance

Mixed bot win rate over 40 seeds, before (`hora-pico-6`) → after (`hora-pico-7`): roma 77 → 77, doctores 65 → 65, narvarte 72 → 72, condesa 80 → 65, tepito 35 → 35, polanco 50 → 55, santa_maria 57 → 42, santa_fe 35 → 57. Cheap bot 0% everywhere; all inside their tier bands. Santa Fe now plays easier than Tepito; a per-street retune is open if play bears it out.

## Notes

- `hora-pico-6` recordings no longer verify, as with every rules bump.
- The Broker's board was redesigned from the audit's "empty corner until a hire covers it", which never fired in 160 bot runs (every corner is taken by wave 6, when Brokers arrive).
