# Public release runbook · Web and macOS

This is how a merged change reaches players on the [public itch.io page](https://danybgoode.itch.io/battle-for-la-roma-play). It consolidates the steps used for the [unified release](../public-consolidation-release-2026-11-05.md) and the [in-match release](../interface-review/in-match-public-release-2026-11-05.md), plus the gaps found reviewing them on 2026-11-05. Each release adds its own dated record; this file holds the procedure.

| Platform | itch.io channel | Package |
|---|---|---|
| Web (HTML5) | `danybgoode/battle-for-la-roma-play:html5-public` | `battle-for-la-roma-public-<sha>-web.zip` |
| macOS | `danybgoode/battle-for-la-roma-play:mac-public` | `battle-for-la-roma-public-<sha>-macos.zip` (ad-hoc signed) |
| La Roma Pocket Web | `danybgoode/la-roma-pocket:html5-pocket` | `la-roma-pocket-<sha>-web.zip` |

**First-party site:** `https://battleforlaroma.com/` (also at its first address, `https://battle-for-la-roma.pages.dev/`; `battle-for-la-roma` Pages project, production branch `master`). RTS Web is `/play/rts/`, Pocket is `/play/pocket/`; installing the root PWA starts at `/play/pocket/`. The site puts Pocket first on phones and RTS first on wider screens.

**Public match origin:** `https://alpha-api.159.54.158.4.sslip.io`, which is the value of `AOMX_PUBLIC_MATCH_URL`. The host allows only the exact Web origins `https://html-classic.itch.zone` (itch mirror) `https://battleforlaroma.com` and `https://battle-for-la-roma.pages.dev` (first-party site). On Apple Silicon, install butler from the `darwin-arm64` channel (`https://broth.itch.zone/butler/darwin-arm64/LATEST/archive/default`); the `darwin-amd64` build needs Rosetta.

## 1 · Before exporting

1. The change is merged to `main` through a PR, and **Project checks** (`verify`) and **CodeQL** passed on the merge commit.
2. Check out exactly that commit. The export refuses uncommitted or untracked files under `game/` or `src/`, because the build ID names the commit.
3. This release changes match-server origin checks. After CI builds the image, deploy this reviewed commit with `deploy/alpha/deploy.sh <sha>` (with backup and restore checks per [deploy/alpha/README.md](../../deploy/alpha/README.md)). The script waits for both containers to become healthy. Verify `/healthz`, 204 preflights for both exact Web origins, and 403 for a foreign origin before publishing the clients.
4. Tools: Godot 4.7.2 with export templates (`GODOT_BIN`), `butler` logged in to the itch account (`butler login`), and the public match origin (`AOMX_PUBLIC_MATCH_URL`).

## 2 · Export matching builds

```sh
export GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot
export AOMX_PUBLIC_MATCH_URL=<public match origin>
npm run public:export
npm run pocket:export
```

These write `public-<sha>.json` and `pocket-<sha>.json` plus the public Web/macOS and Pocket Web ZIPs. Both exports must be clean and from the same checked-out commit. `npm run android:export` adds the RTS APK and AAB in `dist/android/` ([tools and key](../../native/android/README.md)). The RTS export fails unless:
- the setup smoke passes (campaign, Wonder, eight maps, 2 v 2, public rooms),
- Spanish and English translations load, and
- both packages contain the translation catalogs.

## 3 · Assemble and check locally

```sh
# Meteoro: in a clean checkout of danybgoode/meteoro on origin/main, run `npm run build:site` first.
npm run site:assemble -- --public-build public-<sha> --pocket-build pocket-<sha> --meteoro-dist ../meteoro/dist
npm run site:verify
npm run public:verify -- --before-upload
npm run pocket:verify -- --before-upload
```

The assembler checks both clean exports are from the current same commit, adds the Pocket home/full-screen controls and root install manifest, compresses Godot's WebAssembly/PCK payloads with Brotli, and enforces Cloudflare's Direct Upload limit of 25 MiB per file. Meteoro's static build is copied to `/play/meteoro/` only if it is a clean `build:site` from a commit on Meteoro's `origin/main`. Its online matches use the Meteoro match server on the Oracle VM (tenant `meteoro`, deployed from the Meteoro repo with `./deploy/release.sh`); the remote site check fails if that server does not answer. The root PWA manifest starts at `/play/pocket/` in standalone portrait mode. The Pocket export retains Godot's offline service worker. The RTS has its own manifest and `service-worker.js` (`web/rts/`): it keeps one whole build for playing without internet and brings the next one before the game starts. On iOS, install from Safari's Share → Add to Home Screen; Android Chrome can offer its native install prompt. The local site check verifies every assembled file against its release manifest. RTS and Pocket pre-upload checks confirm their packages; the RTS check also verifies the host allows the itch and Pages origins (204) and rejects foreign origins (403).

By hand: unzip and serve the Web package (`python3 -m http.server`), open it in a browser, start a quick match, and switch the language under Settings.

## 4 · Deploy the first-party site and publish itch mirrors

Once the reviewed commit is merged, export all three builds from that same clean commit. Deploy a review branch first and check its returned URL:

```sh
wrangler pages deploy dist/landing --project-name battle-for-la-roma --branch <review-branch> --commit-hash <full-commit>
AOMX_FIRST_PARTY_SITE_ORIGIN=<preview-origin> npm run site:verify -- --remote
```

After review, deploy to the Pages production branch and run the same byte-for-byte live check:

```sh
wrangler pages deploy dist/landing --project-name battle-for-la-roma --branch master --commit-hash <full-commit>
npm run site:verify -- --remote
```

The remote check downloads every listed file and checks SHA-256, install settings and game routes, and verifies Pocket WebAssembly has the correct MIME type. `public:verify` also checks `/`, `/en/`, both first-party game routes and the existing itch page.

```sh
V=public-<sha>
butler push dist/public/battle-for-la-roma-$V-web.zip   danybgoode/battle-for-la-roma-play:html5-public --userversion $V
butler push dist/public/battle-for-la-roma-$V-macos.zip danybgoode/battle-for-la-roma-play:mac-public  --userversion $V
butler push dist/android/battle-for-la-roma-android-<sha>.apk danybgoode/battle-for-la-roma-play:android --userversion android-<sha>
butler status danybgoode/battle-for-la-roma-play
P=pocket-<sha>
butler push dist/pocket/la-roma-$P-web.zip danybgoode/la-roma-pocket:html5-pocket --userversion $P
```

Wait until the RTS Web and macOS channels and Pocket channel show their new versions as processed.

## 5 · Verify what players get

```sh
npm run site:verify -- --remote
npm run public:verify
npm run pocket:verify
```

Don't rely on uploads having succeeded; `public:verify` checks the RTS files fetched from both itch channels against their local packages, the macOS app, the host and site routes. `pocket:verify` checks the Pocket mirror. Attach both reports and `dist/landing/site-release.json` to the release record.

By hand: open the itch-served Web build in a browser and start a match. The script proves its files are identical to the package you tested in step 3, but it doesn't play it.

## 6 · Record and sync

- Add a dated release record next to the feature's docs. Include the commit, both butler build numbers, ZIP hashes, which checks ran, the host image if it changed, and what was **not** verified (for example a physical phone or a full downloaded match).
- Update the epic's Definition of Done and run the [roadmap sync](../../Roadmap/WAYS-OF-WORKING.md#golden-frijoles-roadmap-sync).

## La Roma Pocket

Pocket is a second product from the same commit: portrait, its own save folder, its own itch page (D6, `danybgoode/la-roma-pocket`, channel `html5-pocket`).

```sh
GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot \
AOMX_PUBLIC_MATCH_URL=<public match origin> npm run pocket:export     # dist/pocket/
npm run pocket:verify -- --before-upload
V=pocket-<sha>
butler push dist/pocket/la-roma-$V-web.zip danybgoode/la-roma-pocket:html5-pocket --userversion $V
npm run pocket:verify
```

The itch page exists since 2026-12-04: [danybgoode.itch.io/la-roma-pocket](https://danybgoode.itch.io/la-roma-pocket) (project 5516996, public). Set `AOMX_POCKET_ITCH` if its address ever changes. If it has to be recreated, a person signed in to itch.io does this:

1. **Create new project** (`itch.io/game/new`): title *La Roma Pocket*, URL `la-roma-pocket`, kind **HTML**, release status *In development*, pricing **No payments**, genre Strategy. Copy the AI disclosure from the RTS page (generated graphics, same statement). Save it as **Draft**.
2. `butler push` the Pocket ZIP to `html5-pocket` as shown above. Butler creates the channel.
3. Open **Edit game** again. On the upload, tick **This file will be played in the browser**. Then set the embed to 390×844, **Mobile friendly** with **Portrait** orientation, and **Fullscreen button** on. itch drops the embed settings if they are saved before a browser-playable upload exists, so set them in this step.
4. Set visibility to **Public**, save, and run `npm run pocket:verify` (it fails with 404 while the page is a draft).

The Pocket has no effect on the skirmish simulation hash, so it never forces a match-host update by itself; it needs one only when `src/pocket/` or its migrations change.

## Rollback

Keep the previous release's ZIPs in `dist/public/`. Push them back to both channels with their original `--userversion`. If the host image changed, roll it back too with `deploy/alpha/deploy.sh <previous-sha>`.

## Known gaps (2026-11-05 review)

- **macOS builds are ad-hoc signed and not notarized** (`codesign/codesign=1`, `notarization=0`). Players who download the ZIP in a browser get Gatekeeper's "cannot verify the developer" prompt and must right-click → Open. The itch app does not quarantine downloads. Fixing this needs an Apple Developer ID and notarization in the export.
- **The macOS bundle version never changes** (`0.1.0`, build `1`), so Finder and crash reports can't tell releases apart. Set it from the build ID at export.
- Before 2026-11-05 the export accepted a dirty working tree under a clean commit ID, did not check that translations shipped, and checks after the upload were manual. All three are now scripted.
