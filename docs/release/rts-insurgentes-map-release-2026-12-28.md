# Insurgentes map release · 2026-12-28

A sixth RTS map, built from the real streets of Roma Norte, with the Glorieta de los Insurgentes as the plaza to hold. [PR #264](https://github.com/danybgoode/aomx/pull/264), merge commit `72a63f346c40`. The owner asked for it to go to production. `skirmish.gd` changed, so the match host moved first. Rules version, content version and saves are unchanged; online rooms still use the small La Roma map.

## Live

- Match host and ingest `72a63f3`, deployed before the clients; both healthy, restore drill passed. Previous: `1bd4c5d`.
- First-party site: Pages production `a2c75c85`, after preview `c24237c8`. It serves `public-72a63f346c40` and `pocket-72a63f346c40`. The landing page now says six maps.
- RTS Web itch `#2950136`, ZIP SHA-256 `d76509187d998ea8452b339c7c0784469e0bcdb57c2e458892253928b48ed536`. Previous: `#2949588`.
- RTS macOS itch `#2950140`, ZIP SHA-256 `1cbb3fa3cf0e5fcc8180032945bb4ef86ae86a42fe64b29ef8354ecaaa2743ec`. Previous: `#2949590`.
- Pocket itch mirror `#2950135`, ZIP SHA-256 `3e4429756f4b4724bba41c52ede43aa9eec1ff6cfd631ce90776aab607a3b7a4`. No Pocket feature change.
- Unchanged: Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on the merge commit. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- The running match host has the same `skirmish.gd` as the clients, byte for byte.
- The production page in headless Chrome: the Insurgentes card picked and a match started at desktop and phone size, about 60 frames a second.
- Balance: 96 rival matches on the map, clubs between 40% and 60%, corners 52 to 44.

## Not verified

- A physical phone, a whole match played by a person, a live online room after the host moved, the macOS app by eye, and the itch page by hand.

## Notes

- The export's setup check still expected five maps and hung instead of failing. It now expects six and gives up after two minutes.
- To roll back: `deploy.sh 1bd4c5d` on the host, then the previous builds above.
