# Hora Pico sent-home release · 2026-12-12

Slice 31, [Sent home, each in its own way](../../Roadmap/SLICES.md#slice-31--sent-home-each-in-its-own-way), [PR #203](https://github.com/danybgoode/aomx/pull/203), released from merge commit `4039b77ac78da0bc5663b3ddff6e3bcf15183a12`. Looks only: rules stay `hora-pico-6`, the match host stays on `47a497a`.

## Live

- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Pages production deployment `56377f58`, after release preview `1ce187a0` (`release-4039b77`). The owner reviewed branch commit `785eae7` on the `feat-sent-home` preview and said "release".
- RTS Web: `public-4039b77ac78d`, itch `html5-public` build `#2685484`, ZIP SHA-256 `3bdb82db3bc6d78dcac6051f825e5d46d83a6a3d9db07e44a74948fc3fb0f19f`.
- RTS macOS: `public-4039b77ac78d`, itch `mac-public` build `#2685485`, ZIP SHA-256 `321cf2f09d64dbd9ab136fce8ee0ad43740f5c77d30e5fe75125d4e9d6a3daeb`.
- La Roma Pocket: `pocket-4039b77ac78d`, itch `html5-pocket` build `#2685488`, ZIP SHA-256 `08860eb1efab68eb5b877bf0714385f68c875fa93045630a5b7ff26dbd7f4d3f`.
- Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR: Project checks (godot-pocket, godot-rts, node, integrations, pleito-balance, verify), CodeQL.
- Locally on the branch: `maqueta_pocket_test` (the bare Mirrey loads and walks), the art validator (74 sprites, 2.09 MB), `hora_pico_test`, `pocket_layout_test`, `pocket_client_test`, `maqueta_art_test`, `art_pipeline_test`, `npm test` (83 pass), `pocket:integration`, `i18n:check`; staged captures of each exit.
- Before upload: `site:verify` 80/80, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Release preview `site:verify --remote` 83/83.
- Production: the first `site:verify --remote` right after deploy failed one check (`play/pocket/index.service.worker.js` served a stale copy at the edge); a recheck a minute later passed 83/83.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.

## Notes

- Slice 31 was split from the original plan: the rules bits (the Valet's shortcut, the Broker's SE VENDE board, the selfie stop) are slice 32.
- Rollback: redeploy the `pocket-741609da0990` site (production `8670f1c4`); no host change.
