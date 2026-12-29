# Match day and school visit release · 2026-12-29

One event of its own for the University Stadium and one for Chapultepec Castle. [PR #273](https://github.com/danybgoode/aomx/pull/273), merge commit `08a883825033`. Rules changed, so the match host went first.

## Live

- Match host and ingest `08a8838` (were `5ccc5e5`), deployed with no live duels; `skirmish.gd` in the container matches the release commit.
- First-party site: Pages production `c322d671`, after preview `b5b308d0`, with `public-08a883825033`, `pocket-08a883825033` and Meteoro `d7f8fe560637`.
- RTS Web itch `#2961608`, macOS `#2961610`, Pocket mirror `#2961609`.

## Saves

Matches saved on the stadium and castle maps before this release stop loading. The other maps' pinned hashes did not move, so their saves still open.

## Verified

- CI on the PR; 80 Godot tests locally. `site:verify` 81/81 local, 84/84 on preview and twice on production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.
- Balance with the events on, 96 matches per map: corners 51–45 at the stadium and 56–40 at the castle; every club won between 37% and 63%.
- The exported Web build, before upload, played past 6:10 in headless Chrome on both maps: about 50 fps, no errors. The school visit was seen from start to end and paid. At the stadium the notice, the stopped clock and the full stands were seen; the rival had already defeated the workers sent there, so teams, fans and goal were checked by opening the same exported game file in Godot at those seconds. On production both maps were started and walked into (first minute).

## Not verified

- A physical phone, the macOS app by eye, a person playing through an event, the itch pages by hand.
