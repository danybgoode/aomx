# First-party game hub release · 2026-12-10

## Release

- **Source:** merge commit [`d969816abce688df50037d4cca41f12a81c46f3d`](https://github.com/danybgoode/aomx/commit/d969816abce688df50037d4cca41f12a81c46f3d), PR [#180](https://github.com/danybgoode/aomx/pull/180).
- **First-party site:** [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Cloudflare Pages project `battle-for-la-roma`; production deployment [`0577bb5a.battle-for-la-roma.pages.dev`](https://0577bb5a.battle-for-la-roma.pages.dev/). Pages serves the RTS at `/play/rts/`, Pocket at `/play/pocket/`, and the root PWA starts installed apps at `/play/pocket/`.
- **Match host:** both `aomx-ingest` and `aomx-match` run image tag `d969816`. Browser CORS allows exactly `https://battle-for-la-roma.pages.dev` and `https://html-classic.itch.zone`.

| Build | itch channel | Butler build | ZIP SHA-256 |
|---|---|---:|---|
| `public-d969816abce6` Web | `danybgoode/battle-for-la-roma-play:html5-public` | #2667977 | `9939f3009f53b8e9073bba7831e44c1cc07e42638c27c918b8136355bbb6bc01` |
| `public-d969816abce6` macOS | `danybgoode/battle-for-la-roma-play:mac-public` | #2667979 | `ec03e7a2c458e14295529890c592de58729ecf8e74de8b5f87e1078d43f4c0aa` |
| `pocket-d969816abce6` Web | `danybgoode/la-roma-pocket:html5-pocket` | #2667981 | `cba5b38b04e0faf8730e7a345bde1d1f23eeab86db86a041a12a3417c5e0770c` |

The Pages deployment's `site-release.json` SHA-256 is `c2a079d54eacfaa909e93be2f403b95f2d6f8e2107bc0d0dfb1701b014eb755d`.

## Verification

- PR Project checks and CodeQL passed on the merged source.
- `site:verify`: 71 local checks and 73 remote checks passed. The remote check fetched every listed asset and verified its SHA-256, Brotli-decoded game payloads, routes, PWA manifest and WebAssembly MIME/encoding.
- RTS release: 4/4 pre-upload checks and 18/18 production checks passed. This includes host health, 204 CORS preflights from both allowed origins, 403 from `https://example.com`, processed itch builds whose downloads match the local packages, and 200 responses from the Pages and itch pages. The downloaded macOS app passed its codesign check and headless start.
- Pocket release: 4/4 pre-upload checks and 7/7 production checks passed. The processed itch download matches the local package, the Pocket page is reachable, and its Web ZIP is 21.2 MB.

## Not verified

- No physical iOS or Android installation or standalone gameplay session was exercised. The PWA manifest, install metadata and routes were checked remotely; device-specific install prompts and fullscreen behavior still need a phone smoke.
- No human RTS match or Pocket run was started from a browser during this release.
- The match service stores public room state in memory, and a restart ends any active room without a result. The health endpoint does not expose active-room counts, so active room state could not be checked during deployment.
