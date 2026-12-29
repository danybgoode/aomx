# Chapultepec Castle map release · 2026-12-29

An eighth RTS map, from the real streets around Chapultepec Castle, with the six columns of the monument as the place to hold. [PR #268](https://github.com/danybgoode/aomx/pull/268) and [PR #269](https://github.com/danybgoode/aomx/pull/269), clients from merge commit `0caad899d7e4`. The owner asked for it to go to production. `skirmish.gd` and `rules_content.gd` changed in #268, so the match host moved first. Rules version, content version, saves and the older maps' hashes are unchanged; online rooms still use the small La Roma map.

## Live

- Match host and ingest `5ccc5e5` (the merge of #268), deployed before the clients; both healthy, restore drill passed. Previous: `044d4bf`. #269 is client only.
- First-party site: Pages production `528d67f9`, after preview `2bcfe6b8`. It serves `public-0caad899d7e4` and `pocket-0caad899d7e4`. The landing page says eight maps.
- RTS Web itch `#2959203`, ZIP SHA-256 `57360867112352e2c0ccebc208044ded21271070e0f389c9cf2ffb30053f8754`. Previous: `#2958515`.
- RTS macOS itch `#2959205`, ZIP SHA-256 `da0bda6196142d2cb2ff599b21cbb28a8d5c0da6a781eb688eb479bd824c7957`. Previous: `#2958518`.
- Pocket itch mirror `#2959202`, ZIP SHA-256 `fb5555fc3dda09808ab19276a2fc7661f543e0b26ac7cfcf88268c9a5e4b91c2`. No Pocket feature change.
- Unchanged: Meteoro `d7f8fe560637`.

## Verified

- CI on both PRs. On #268 one Node test failed because it ran across a minute change; the rerun passed and #269 fixes the test.
- `site:verify` 81/81 local, 84/84 on preview and production (the first production check ran before the page had settled and failed one line; the second passed); `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- The running match host has the same `skirmish.gd` as the clients, byte for byte.
- The castle card picked and a match started in headless Chrome, on the preview and on production, at desktop and phone size, about 60 frames a second.
- Balance: 192 rival matches on the map, clubs between 38% and 62%, corners 109 to 83. The Condesa home has a small edge (57%).

## Not verified

- A physical phone, a whole match played by a person, a live online room after the host moved, the macOS app by eye, and the itch page by hand.

## Notes

- Cloudflare refused one preview upload with an internal error; the retry worked.
- To roll back: `deploy.sh 044d4bf` on the host, then the previous builds above.
