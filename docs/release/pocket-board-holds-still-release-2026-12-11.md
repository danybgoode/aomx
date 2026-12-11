# Hora Pico board holds still release · 2026-12-11

Slice 23, [Hora Pico board holds still](../../Roadmap/SLICES.md#slice-23-hora-pico-board-holds-still-root-cause-of-the-resizing), merged in [PR #188](https://github.com/danybgoode/aomx/pull/188) as `4f07c0ea209e937bfb6083e4126a712838b5287c`.

## Live

- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Cloudflare Pages production deployment `1e2ac2cd`. The same assembled artifact was checked first on preview deployment `29c01694` (`release-4f07c0e`). The PR head was reviewed by the owner on an iPhone on preview `bb30f36e` before merge.
- RTS Web: `public-4f07c0ea209e`, itch `danybgoode/battle-for-la-roma-play:html5-public`, build `#2674120`, ZIP SHA-256 `901524b1ade3a9996430be536b6c2ce1087830848a3b4f3232541710be9d3318`.
- RTS macOS: `public-4f07c0ea209e`, itch `danybgoode/battle-for-la-roma-play:mac-public`, build `#2674122`, ZIP SHA-256 `5821a594c763c7658d3efce11a467e533a665308dd0bf4f98d514d134b4ece9d`.
- La Roma Pocket: `pocket-4f07c0ea209e`, itch `danybgoode/la-roma-pocket:html5-pocket`, build `#2674125`, ZIP SHA-256 `9050eb88477a018d839ff7923e2d7951e247b2591e0a1b2d3d0466dba8e01644`.
- Meteoro: unchanged, `f0691c356e01` at `/play/meteoro/`.
- No match-host deploy: this release changes no match rules.

## Verified

- PR #188 CI passed: verify, godot-pocket, godot-rts, node, integrations, pleito-balance and CodeQL.
- Locally: `pocket_layout_test` (board rect constant across every twist, visitor, shelf pick and wave at 430×873, 390×844, 390×760 and 375×667, English and Spanish), `hora_pico_test`, `pocket_client_test`, `maqueta_pocket_test`, `i18n:check`.
- Before upload: `site:verify` 76/76; `public:verify --before-upload` 14/14; `pocket:verify --before-upload` 4/4.
- Pages preview and production each passed `site:verify --remote` 79/79.
- After upload: `public:verify` 18/18, `pocket:verify` 7/7.
- Owner on iPhone (PR preview): "it is definitely steady now".

## Owner feedback carried forward

- The board is steady but too small. Slice 24 (bigger board, always-visible hire bar, two-tap hiring) and slice 25 (hire during waves) follow.
