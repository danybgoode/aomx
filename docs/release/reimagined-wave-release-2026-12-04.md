# Reimagined wave, first public release · 2026-12-04

This release ships the first epics of wave 2026-11 to players: [#25 A first match that works](../../Roadmap/01-core-play/first-match-that-works/README.md) (PR #126) and [#26 La Roma canon](../../Roadmap/02-civilizations-and-world/la-roma-canon/README.md) (PR #127), as they appear in the RTS. PR #128 (the Pocket shell and Pleito de Vecindad) is in the same commit and went out the same day on its own page; see [La Roma Pocket](#la-roma-pocket) below.

Both public builds were exported from merge commit `3d99f465659a` with a clean tree (`source_clean: true`), following the [public release runbook](public-release-runbook.md). Locales: es-MX and English.

| Public channel | Butler build | ZIP SHA-256 | Version |
| --- | --- | --- | --- |
| `danybgoode/battle-for-la-roma-play:html5-public` | `#2592684` (from `#2310032`) | `9faa2b0b37868ed80d33f5fc9a14352acefe8258314db70e9a46c5a7fecd7e86` | `public-3d99f465659a` |
| `danybgoode/battle-for-la-roma-play:mac-public` | `#2592685` (from `#2310033`) | `8761ba88d8816b22d627f23ffa4d54f9c159dfcfcc7fbb5db2ab66675d971303` | `public-3d99f465659a` |

Game version `godot-4.7.2-skirmish-13`, content `la-roma-world-7`, simulation hash `e90da574297bae459410fe0a5fc0e7eed7712638a89ab2f10a8659dfeb1c0c12`. The manifest is `dist/public/public-3d99f465659a.json` (ignored local artifact).

## Match host

The rules changed, so the host was redeployed **before** the upload. The owner ran `deploy/alpha/deploy.sh 3d99f46`, and both containers came back healthy: `ghcr.io/danybgoode/aomx-ingest:3d99f46` and `ghcr.io/danybgoode/aomx-match:3d99f46`. The host's simulation hash comes from the same `skirmish.gd` and `rules_content.gd` as the clients, so it equals the manifest hash above. Previously the host ran ingest `3cadc78` and match `e60fb1c`.

Old saves and replays from `skirmish-12` are refused with a version message and left on disk, as designed.

## Checks

- Before upload: the pre-upload check passed 10/10 (`dist/public/public-3d99f465659a-verify-before-upload.json`).
- After processing: `npm run public:verify` passed 14/14 (`dist/public/public-3d99f465659a-verify-after-upload.json`).
    - Both packages matched the manifest, which came from a clean tree.
    - Host `/healthz` returned 200. Preflight returned 204 from `https://html-classic.itch.zone` and 403 from a foreign origin.
    - Both channels serve `public-3d99f465659a`, and their downloads are byte-identical to the packages (9 files each).
    - The downloaded macOS app passed codesign, and a headless start exited 0.
    - The itch page and both landing pages returned 200.
- Before merge: CI `verify` was green on PRs #126, #127 and #128. The Godot headless suite passed, including `newcomer_opening_test.gd`, `first_match_client_test.gd` and `canon_test.gd`.
- A scripted newcomer reached its first fight before minute 4 on the three small maps at every difficulty.
- The Web build exported from `b50fd4a` (same simulation hash) was played in headless Chrome.

## Not verified

- A full match from the downloaded builds, played by a person.
- A human-played two-person online room on the new host.
- Two uncoached newcomers (the #25 Done-means read).
- The owner read-through of the cast and barks (D3).
- A physical phone.
- The itch-served Web page itself in a browser session. Its files were proven identical to the exported package.

Public builds send no play events, so no completion baseline is claimed.

## La Roma Pocket

The [La Roma Pocket page](https://danybgoode.itch.io/la-roma-pocket) was created on 2026-12-04 at the owner's request, with the settings now written in the runbook. It is public, has no payments, and is marked *In development*. The AI disclosure copies the RTS page's.

| Channel | Butler build | ZIP SHA-256 | Version |
| --- | --- | --- | --- |
| `danybgoode/la-roma-pocket:html5-pocket` | `#2592761` | `0cc567d791488f27137e0fdae0c8b9047c17b05e6d5a1a4cf74bd6a00c26e6ad` | `pocket-3d99f465659a` |

- Before upload: `npm run pocket:verify -- --before-upload` passed 4/4.
- After upload, with the page public: `npm run pocket:verify -- --build pocket-3d99f465659a` passed 7/7. The package matched the manifest from a clean tree, the download is 14.8 MB, and the page is set up for touch. The channel serves the build, all 9 downloaded files match, and the page returned 200.
- On the live page in desktop Chrome, the hub loaded and Pleito opened to its how-to-play card.

**Not verified:** a run played to the end on the live page, a physical iPhone or Android phone, and a cover image (the page has none yet). Pocket events stay test-tagged until D5.
