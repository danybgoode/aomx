# Bronca en la Glorieta release · 2026-12-27

A three-minute live duel in La Roma Pocket: two lanes, two stands and a Cibeles each. All three sprints of #33 in [PR #249](https://github.com/danybgoode/aomx/pull/249), merge commit `1bd4c5d5c05e`. The owner asked for #33 to go all the way to production. [Every rule, card and joke](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-27-bronca-en-la-glorieta) (artifacts hub, private).

## Live

- Match host and ingest `1bd4c5d`, after a fresh backup and migration `011`; restore drill passed. Previous: `e89f36b`, which also works with the new tables.
- Flag `pocket.bronca_enabled`, on in all three environments. Turning it off closes live matches, submissions and shared replays; the computer stays playable.
- First-party site: Pages production `dcbbb389`, after preview `a834ef3c`. It serves `public-1bd4c5d5c05e` and `pocket-1bd4c5d5c05e`. Previous: `11852841`.
- Pocket itch mirror `pocket-1bd4c5d5c05e`, itch `#2927607`, ZIP SHA-256 `85a8efc5c42f087ae32b0e682eb05754fa42e526feb96f07425e59268ec64368`.
- Rules `bronca-1`. Unchanged: the RTS rules, the RTS itch builds (`public-e89f36b2edd2`), the other Pocket modes' rules, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on `main`, including two real clients playing a live match with a dropped connection.
- `site:verify` 81/81 local, 84/84 on preview and production; `pocket:verify` 4/4 before and 7/7 after upload.
- The running host has the same `duel.gd` and `bronca.v1.json` as the clients, byte for byte.
- On the production site, two headless Chrome windows at phone size played a full ranked match at normal speed. One reloaded the page mid-match and got its seat back; both saw the same checked result. The shared link opened on the last 25 seconds. Play reporting was blocked, and the test devices' data was deleted afterwards.
- Through the public address, turns arrived at most 214 ms apart.

## Not verified

- Two physical phones, iPhone Safari, Android Chrome, a real mobile connection, and a person playing or reading the copy.
- Many matches at once: the host allows 60 duels, but that load was not tested.

## Notes

- Restarting the host ends live duels without a result. `/healthz` shows how many are open.
- Found by playing the real Web build: a fallen stand drew a picture the Pocket export left out, which stopped the game. `tests/pocket-export-art.test.mjs` now guards that for every Pocket screen. The help arrow also had no glyph on the Web, in every mode.
- The site's full-screen button covers "‹" in Pocket on browsers that offer full screen (not iPhone). It was there before this release.
