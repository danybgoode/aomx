# Public landing page

The promotional page for Battle for La Roma ships in Spanish (`/`, es-MX) and English (`/en/`) from one template. All copy follows the [voice and style guide](../docs/brand/voice.md); the [2026-11-05 review](../docs/brand/landing-review-2026-11-05.md) explains the structure.

## Layout

| Path | What it holds |
|---|---|
| `src/index.html` | Markup, styles and scripts, with `{{key}}` placeholders. There is no copy here. |
| `i18n/es-MX.json`, `i18n/en.json` | Every visible string, plus meta tags and alt text. Both files must carry the same keys. |
| `assets/` | WebP images, the share pictures (`share-*.jpg`), the favicon and the self-hosted Anton font (SIL OFL, `assets/fonts/OFL.txt`) |
| `static/` | Files copied to the site root as-is (Cloudflare `_headers` and `_redirects`, `robots.txt`) |
| `share/card.html` | The drawing behind the share pictures |
| `../scripts/build-landing.mjs` | Zero-dependency build that writes `dist/landing/` |

Template tags: `{{path.to.key}}`, `{{#each list}}…{{@field}}…{{/each}}` (`{{@}}` for string lists, `{{@index}}` for the position), and `{{json:path}}` for data the page script reads.

## Editing copy

1. Change the string in **both** locale files. English is written fresh, not translated: jokes may differ, but facts and claims must match.
2. Run `npm run landing:check`. It fails on missing or extra keys and on HTML inside attribute values, and it warns when the two languages differ in length by more than 40% (a sign a card may overflow).
3. Run `npm run landing:build`, then preview with `python3 -m http.server 8790 --directory dist/landing` and open `http://127.0.0.1:8790/` and `/en/`.

`tests/landing.test.mjs` runs inside `npm test`. It renders both pages and enforces the guide's Spanish spelling rules (*solo*, *coctel*, « » quotes).

## Sharing and search

- **Links to share:** `/` in Spanish, `/en` in English. Each has its own title, text and picture (`meta.og*` and `shareCard` in the locale files). Each game has a link per language too: `/play/<game>/` in Spanish and `/en/play/<game>/` in English, which opens the same game. The Spanish tags live in `game/web_shell.html` (RTS) and the assembler (Pocket, Meteoro); the English ones in `scripts/build-landing.mjs`.
- `npm run landing:cards` redraws the pictures after a change to the art or the hooks. They stay under 300 KB, because WhatsApp drops heavy ones. Chats keep an old picture for days: to replace one for good, give the file a new name.
- The build writes `sitemap.xml`, `llms.txt` (from the English copy), the structured data (from the same copy) and a `404.html` per language. Without that last file, Pages answers every wrong address with the home page.

## Language behavior

Each language has its own crawlable URL with `hreflang` alternates; `/` is canonical Spanish, so existing links keep working. Nothing redirects automatically. A small notice appears only when the browser language doesn't match the page and the visitor hasn't chosen yet. The ES | EN switch keeps the current section anchor and stores the choice in `localStorage` (`bflr-lang`).

## Publishing

The first-party site is a Cloudflare Pages Direct Upload project (`battle-for-la-roma`, production branch `master`) at <https://battleforlaroma.com/> (since 2026-12-31; DNS and the `www` redirect are in the same Cloudflare account). The first address, `battle-for-la-roma.pages.dev`, redirects its pages to the new one with `landing/static/_worker.js` (a Bulk Redirect list in the account never took effect on it); `landing/src/old-address-worker.js` moves phones that kept an offline copy. Saved games stay behind: the owner accepted it on 2026-12-31. That `master` is the Pages project's production label, not the git branch (git uses `main`); keep `--branch master` or deploys land as previews. It includes the RTS at `/play/rts/`, Pocket at `/play/pocket/`, Meteoro (the toy-car racer, built from `danybgoode/meteoro`) at `/play/meteoro/`, and a root PWA install that starts directly in Pocket. See the [public release runbook](../docs/release/public-release-runbook.md) for same-commit exports, deployment, byte-for-byte live verification, and itch mirrors.

Build matching public RTS and Pocket Web exports first, then assemble them with the landing page:

```sh
npm run public:export
npm run pocket:export
npm run site:assemble -- --public-build public-<sha> --pocket-build pocket-<sha>
npm run site:verify
wrangler pages deploy dist/landing --project-name battle-for-la-roma --branch master --commit-hash "$(git rev-parse HEAD)"
npm run site:verify -- --remote
```

Use `CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_API_TOKEN` from the operator environment. Locally, ignored `.env.local` stores them as `ACCOUNT_ID` and `API_TOKEN`; map those names in the shell without printing their values. The site assembler Brotli-compresses Godot's large `.wasm` and `.pck` files in place; `_headers` sets their content encodings and the wasm MIME type. For a review deployment, use Wrangler's `--branch` option and set `AOMX_FIRST_PARTY_SITE_ORIGIN` to the returned preview URL for the remote check. Do not publish `.env.local` or the root prototype HTML files.

The unified [itch.io RTS page](https://danybgoode.itch.io/battle-for-la-roma-play) and [Pocket page](https://danybgoode.itch.io/la-roma-pocket) stay as independent mirrors/fallbacks. macOS downloads remain on itch. The age cards and gameplay figure use real Godot captures; the hero, faction portraits, city map and closing poster are concept art, as the footer says.
