# Pocket mobile polish release · 2026-12-10

Slice 22, [Pocket stays steady and alive](../../Roadmap/SLICES.md#slice-22-pocket-stays-steady-and-alive), merged in [PR #182](https://github.com/danybgoode/aomx/pull/182) as `caeb57e209909800c7000489e32a2f6d2fc27462`.

## Live

- First-party site: [battle-for-la-roma.pages.dev](https://battle-for-la-roma.pages.dev/), Cloudflare Pages production deployment `835a3fed`. The same assembled artifact was checked on preview deployment `f6ebae77` before promotion.
- RTS Web: `public-caeb57e20990`, itch `danybgoode/battle-for-la-roma-play:html5-public`, build `#2668768`, ZIP SHA-256 `ec379faf889cfd57f2b37cfc6472ad1f2f679a7976da7aaeb48125933af671f7`.
- RTS macOS: `public-caeb57e20990`, itch `danybgoode/battle-for-la-roma-play:mac-public`, build `#2668774`, ZIP SHA-256 `fa01bc61f6f7ef3cb8912a350a8623dc738cd33a25f40271514754359f794b16`.
- La Roma Pocket: `pocket-caeb57e20990`, itch `danybgoode/la-roma-pocket:html5-pocket`, build `#2668778`, ZIP SHA-256 `52a4bf0fcbf6a04dbc6e464f041ed20eb6a499c66468f9b6e0c11ab432028a50`.
- Match host stayed on image `d969816`; this release changes no match rules.

## Verified

- The clean exports for RTS Web/macOS and Pocket share commit `caeb57e20990`; the site assembler confirmed the matching builds.
- Earlier CI and local checks passed: `npm test` (83 passed, 4 skipped), landing check, Pocket layout/art/embedding checks, and localization check with a fresh QA profile.
- Before upload: `site:verify` 71/71 local checks; `public:verify --before-upload` 14/14; `pocket:verify --before-upload` 4/4.
- Pages preview and production each passed `site:verify --remote` (73/73), including file hashes, install settings, game routes and Pocket WebAssembly MIME type.
- After upload: `public:verify` 18/18 and `pocket:verify` 7/7. The fetched RTS Web/macOS and Pocket files matched their release ZIPs; itch pages returned 200; the macOS app passed its signature and headless-start checks.
- All three itch uploads processed: Web #2668768, macOS #2668774 and Pocket #2668778.

## Still to verify

- A physical iPhone Safari walkthrough of the first-party page and an installed PWA has not been done. Slice 22's device acceptance check remains open; the release was published as requested, and this hands-on check is the remaining follow-up.
- No human gameplay walkthrough was performed on the newly downloaded builds. The automated release checks verify served bytes and routes, not play feel on a phone.
