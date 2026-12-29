# Influencers release · 2026-12-29

Two passers-by with a phone on a stick, who stop near your corner to take pictures. [PR #266](https://github.com/danybgoode/aomx/pull/266), merge commit `47632f332c7b`. Client only: the match host stayed at `72a63f3`.

## Live

- First-party site: Pages production `060d88ad`, after preview `d2826efb`, with `public-47632f332c7b` and `pocket-47632f332c7b`.
- RTS Web itch `#2958171`, macOS `#2958174`, Pocket mirror `#2958170`. Replaced the same day by the stadium release.

## Verified

- CI on the PR; `site:verify` 81/81 local, 84/84 on preview and on production (the first production check ran before the page had updated and failed one line; the second passed); `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.
- The production page played in headless Chrome until 2:50: both arrive, pose and speak.

## Notes

- In that play they stopped behind the taco stand and were half hidden. The stadium release makes them stop where nothing covers them.
- The first public export in the release folder left no build; a second run of the same commit worked. The cause was not found.
