# Buildings that move and break, endings, 2 v 2 on the real-street maps · 2026-12-29

Slices 60–62. [PR #277](https://github.com/danybgoode/aomx/pull/277), merge commit `463453f079da`. Rules changed, so the match host went first.

## Live

- Match host and ingest `463453f` (were `4141886`), deployed with no live duels; `skirmish.gd` in the container matches the release commit. Restore drill passed.
- First-party site: Pages production `b2361207`, after preview `f7cb29c0`, with `public-463453f079da`, `pocket-463453f079da` and Meteoro `d7f8fe560637`.
- RTS Web itch `#2963615`, ZIP SHA-256 `225692c97ab2370660bd4bcd3e9a31564bffd60830f7b23a4705cdab86477a40`. Previous: `#2962399`.
- RTS macOS itch `#2963618`, ZIP SHA-256 `12c54456e8bcccaa2dc26b9d4ed7b66981c02e0d2dcad330455e0770fe56f266`. Previous: `#2962401`.
- Pocket itch mirror `#2963614`, ZIP SHA-256 `7fa804fa26965098ee4747be128f8ee7b747f6cdc11bcb1e7001c00d3dcc8573`. No Pocket feature change. Previous: `#2962398`.

## Saves and rooms

- Saves keep loading on every map: the second pair of homes lives apart from the maps, and the 1 v 1 pinned hashes did not move.
- Online rooms compare the rules' fingerprint, so between the host deploy and the client upload the previous build could not open or join a room. A page left open from before needs a reload.
- In 2 v 2, on the large La Roma map too, computer players now turn to the rival still standing once theirs is out.

## Verified

- CI on the PR and on `main`; 83 Godot tests and `npm test` (110 pass, 5 skipped) locally. `site:verify` 81/81 local, 84/84 on preview and twice on production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.
- Buildings: the 23 pictures that gained frames keep their still picture pixel for pixel.
- 2 v 2 homes: same walks and as much open ground as the first pair, asserted by `scripts/team_homes.py`; every resource reachable, saves and replays round trip, by test.
- Exported Web build in headless Chrome, left alone until it was lost: a 1 v 1 on La Roma and a 2 v 2 on Insurgentes. Both reached the losing scene and its card; 60 fps, no errors. The win and draw scenes were seen in the game run from source, at 1280×720 (all three) and at 390×844 and 844×390 (win and loss).
- Live page: a 2 v 2 on the stadium started, 60 fps, no errors; a private room on the stadium created and joined from two Chrome sessions.
- 2 v 2 balance with all four sides played by the computer, each attacking the rival across. Insurgentes, 70 matches: the player's team won 11 of 40 from the left and 15 of 30 from the right, so the test player is a little weaker and the left side wins about 4 in 10. Castle: 7 of 10, before its resources moved a few steps. Stadium: 4 of 6 with a different pairing.

## Not verified

- A physical phone, the macOS app by eye, a full 2 v 2 played by a person, the itch pages by hand.

## Notes

- A worker or fighter can still be shut in if a building goes up in the only gap between two others. It was there before; the new homes keep resources away from the cantina so it is less likely.
- To roll back: `deploy.sh 4141886` on the host, then the previous builds above.
