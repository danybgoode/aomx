# University Stadium map release · 2026-12-29

A seventh RTS map, from the real streets of Ciudad Universitaria: a stadium you walk into, with its pitch as the place to hold. [PR #267](https://github.com/danybgoode/aomx/pull/267), merge commit `044d4bfdc617`. The owner asked for it to go to production. `skirmish.gd` and `rules_content.gd` changed, so the match host moved first. Rules version, content version, saves and the older maps' hashes are unchanged; online rooms still use the small La Roma map.

## Live

- Match host and ingest `044d4bf`, deployed before the clients; both healthy, restore drill passed. Previous: `72a63f3`.
- First-party site: Pages production `2289079c`, after preview `cdef3b56`. It serves `public-044d4bfdc617` and `pocket-044d4bfdc617`. The landing page says seven maps.
- RTS Web itch `#2958515`, ZIP SHA-256 `2d416cad57ac949407bac9d11990dd388da27eba0329cb2f2e4ca5baf57d5d18`. Previous: `#2958171`.
- RTS macOS itch `#2958518`, ZIP SHA-256 `87e231b0e901cd21e8b91e32ba99d17b974b512d5403ecb5d466b19a483689c1`. Previous: `#2958174`.
- Pocket itch mirror `#2958516`, ZIP SHA-256 `a141b68dd3e398154fee0cb309126552c59f7a7fca6fdc127e6f3efa216a593c`. No Pocket feature change.
- Unchanged: Meteoro `d7f8fe560637`.

## Verified

- CI on the PR. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- The running match host has the same `skirmish.gd` as the clients, byte for byte.
- The production page in headless Chrome opens at desktop and phone size, about 60 frames a second.
- Balance: 96 rival matches on the map, clubs between 40% and 58%, corners 51 to 45.

## Not verified

- A match on this map in the production build, a physical phone, a whole match played by a person, a live online room after the host moved, the macOS app by eye, and the itch page by hand.

## Notes

- To roll back: `deploy.sh 72a63f3` on the host, then the previous builds above.
