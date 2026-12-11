# Meteoro launch release · 2026-12-11

Meteoro, the La Roma toy-car racer, is the third game on the first-party site, at [`/play/meteoro/`](https://battle-for-la-roma.pages.dev/play/meteoro/), with a card on the landing page in both languages.

## Release

- **aomx source:** `b665183b5ae2`. It includes:
  - [#184](https://github.com/danybgoode/aomx/pull/184): the lore book.
  - [#185](https://github.com/danybgoode/aomx/pull/185): Meteoro on the site and the landing page.
  - [#186](https://github.com/danybgoode/aomx/pull/186): tracks the Godot-generated `pwa-icon.svg.import`, which made a fresh checkout export dirty.
- **Meteoro source:** [`danybgoode/meteoro@f0691c3`](https://github.com/danybgoode/meteoro/commit/f0691c356e01b8d929a5fb8ebc6a5746fb5bcdc4), from [meteoro#1](https://github.com/danybgoode/meteoro/pull/1).
  - What changed: online rebuild, La Roma names, CI, deploy.
  - Static build: `npm run build:site`.
- **First-party site:**
  - Pages production deployment: [`109ed15c.battle-for-la-roma.pages.dev`](https://109ed15c.battle-for-la-roma.pages.dev/).
  - Preview: [`774625b3`](https://774625b3.battle-for-la-roma.pages.dev/), alias `meteoro-launch`.
  - `site-release.json` SHA-256: `a47ec94e98b1e100e20bdf30cdfa7651c42496c1590ecdea0fac6db6823619c1`.
- **Meteoro match server:** a new Oracle VM tenant, `meteoro`, registered in [oracle-edge#48](https://github.com/danybgoode/oracle-edge/pull/48).
  - Container `meteoro-server`, 0.25 CPU and 256 MB.
  - Image `ghcr.io/danybgoode/meteoro@sha256:36a5eab0863e1867dfbe282248805d84ecde52bef5e0cae79f65c22ab9019d8c`, built from commit `f0691c3`.
  - Socket: `wss://meteoro.159.54.158.4.sslip.io/ws`. It accepts only the site's origin and its Pages previews.
  - Deployed with Meteoro's `./deploy/release.sh`.
- **aomx match host:** unchanged.

| Build | itch channel | Butler build | ZIP SHA-256 |
|---|---|---:|---|
| `public-b665183b5ae2` Web | `danybgoode/battle-for-la-roma-play:html5-public` | #2673860 | `ae2fd575e6ca4c0b4d3f319fdeb16c3ada0d045dd52f6511fda6cfddc8ef99cc` |
| `public-b665183b5ae2` macOS | `danybgoode/battle-for-la-roma-play:mac-public` | #2673861 | `5c5684e23e380195d08da50ebf05a0e1e3c7ade726c2ecd39d0ca6edd8aa4438` |
| `pocket-b665183b5ae2` Web | `danybgoode/la-roma-pocket:html5-pocket` | #2673863 | `6c2ef57e250a0143ed2f5a6326adef05ee7fd5f5bb1413740be848da8a306653` |

## Verification

- **Pull requests:** CI passed on all aomx PRs (Project checks, Godot RTS/Pocket and CodeQL) and on Meteoro (lint, build, and the 31-check online protocol suite).
- **Before upload:**

  | Check | Result |
  |---|---|
  | `site:verify` (local) | 76/76 |
  | `public:verify --before-upload` | 14/14 |
  | `pocket:verify --before-upload` | 4/4 |

- **Remote site check:** `site:verify --remote` passed 79/79 on the preview and 79/79 on production. That includes Meteoro's files, and its match server answering its health check.
- **Online play on the preview, in two tabs:**
  1. One tab created a private room.
  2. The second joined through the invite link (`?room=`), saw "The host picks these", and tapped Ready.
  3. The host started the race. Both tabs entered the same race on the Vecindad Patio with matching scores.
  4. The server reported 1 room and 2 players. There were no console errors.
- **Match server:**
  - Health is 200, and the bare host redirects to the site.
  - The site and preview origins connect. `https://example.com` gets 401.
  - The other tenants (tally, golden-frijoles, panfleto-site, aomx alpha) still answer 200 after the proxy reload.
- **After upload:** `public:verify` passed 18/18 and `pocket:verify` 7/7.
- **Landing page:** checked at 1400 px and 390 px. The Meteoro card is third on desktop, second on phones, and there is no horizontal scroll.

## Not verified

- No physical phone. Meteoro's touch controls weren't exercised on a device.
- No full online race to the podium was played on production, and no Quick Match with strangers. Both were covered by the automated suite against the hardened container.
- The match server keeps rooms in memory. A redeploy or restart ends any races in progress.
