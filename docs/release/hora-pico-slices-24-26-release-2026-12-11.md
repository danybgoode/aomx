# Hora Pico slices 24–26 release · 2026-12-11

Three slices, merged in order and released together from merge commit `0a8d10be9738e7f707ee88ae10851a81ae124071`:

- Slice 24, [bigger board and an always-visible hire bar](../../Roadmap/SLICES.md#slice-24-hora-pico-a-bigger-board-and-a-hire-bar-thats-always-there), [PR #190](https://github.com/danybgoode/aomx/pull/190).
- Slice 25, [hire during the wave](../../Roadmap/SLICES.md#slice-25-hora-pico-hire-during-the-wave-rules-hora-pico-5), [PR #191](https://github.com/danybgoode/aomx/pull/191). Rules `hora-pico-5`.
- Slice 26, [streets as wide as the phone](../../Roadmap/SLICES.md#slice-26-hora-pico-streets-as-wide-as-the-phone), [PR #192](https://github.com/danybgoode/aomx/pull/192). 9×11 grid, same rules version.

## Live

- Match host: `deploy/alpha/deploy.sh 0a8d10b` on the VM; `aomx-ingest` and `aomx-match` images `0a8d10b` both healthy, previous tag `d969816` (rollback: `deploy.sh d969816`). The running container's content reads `"rules": "hora-pico-5"`, `"cols": 9`.
- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `ecd7cc47`, after preview `fe358ff5` (`release-0a8d10b`). The owner reviewed the same code on preview `b019c3b4` (`feat-hora-pico-wide-streets`) on an iPhone.
- RTS Web: `public-0a8d10be9738`, itch `html5-public` build `#2675172`, ZIP SHA-256 `7c18977fdb686db3111cc3379b7ed70287fa2dd9699aefb3a4f1feebadcac3b3`.
- RTS macOS: `public-0a8d10be9738`, itch `mac-public` build `#2675173`, ZIP SHA-256 `32831859ffea8ea846f41c6273ae105168e6f0d9fe142741a65b3ab6cd825a15`.
- La Roma Pocket: `pocket-0a8d10be9738`, itch `html5-pocket` build `#2675174`, ZIP SHA-256 `ce48b8e4f95af32227ceb913d066abce92e2b34517d9616f18398730c5e1f3a9`.
- Meteoro unchanged (`f0691c356e01`).

## Verified

- CI on each PR and on the merge commit: Project checks, Alpha images, CodeQL.
- Locally: `hora_pico_test` (mid-wave hire legality and determinism, a run with a mid-wave hire verifying after a JSON round trip, balance bands on the re-laid streets), `pocket_layout_test` (board rect constant in every state, over half the screen, street spanning ≥ 80% of the width, four sizes, English and Spanish), `pocket_client_test` (corner-first and card-first hires, a mid-wave hire settled equal to what was watched), `maqueta_pocket_test`, `pocket:integration`, `npm test` (83 pass, 4 skipped), `i18n:check`.
- Before upload: `site:verify` 76/76, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4.
- Pages preview `site:verify --remote` 79/79. Production failed once on `play/rts/index.pck` (decoded length of the previous version) right after the deploy and passed 79/79 45 s later: CDN propagation.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Notes

- `hora-pico-4` recordings no longer verify, as with every rules bump: a daily run started on the old client before the update is rejected on submit.
- Still open from the review: Hard mode is a wall for the plain bot (it usually loses by wave 2–3), and there is no in-wave progress bar.
