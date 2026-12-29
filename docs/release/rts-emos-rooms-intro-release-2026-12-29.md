# Emos, rooms on the real-street maps and the opening · 2026-12-29

An event for Insurgentes, private online rooms on the three real-street maps, and a short pixel art opening. [PR #275](https://github.com/danybgoode/aomx/pull/275), merge commit `4141886fea55`. Rules changed, so the match host went first.

## Live

- Match host and ingest `4141886` (were `08a8838`), deployed with no live duels; `skirmish.gd` in the container matches the release commit. Restore drill passed.
- First-party site: Pages production `64757e42`, after preview `264e5b64`, with `public-4141886fea55`, `pocket-4141886fea55` and Meteoro `d7f8fe560637`.
- RTS Web itch `#2962399`, ZIP SHA-256 `df19e11b318d49ff1e88987e8fb667afbd813c13beeffff420ce47e57e883b6d`. Previous: `#2961608`.
- RTS macOS itch `#2962401`, ZIP SHA-256 `b16991ff554fe4d1baa7da2ac219a985b15662c0260a964a8a7d6e884d2105ca`. Previous: `#2961610`.
- Pocket itch mirror `#2962398`, ZIP SHA-256 `27532b02a0c0c11de16768ac681a7cd6f499c997939fb9ac8409a92ac1d967b0`. No Pocket feature change.

## Saves and rooms

- Matches saved on Insurgentes before this release stop loading. The other maps' pinned hashes did not move.
- Online rooms compare the rules' fingerprint, so between the host deploy and the client upload the previous build could not open or join a room. A page left open from before needs a reload.

## Verified

- CI on the PR and on `main`; 81 Godot tests and `npm test` locally. `site:verify` 81/81 local, 84/84 on preview and twice on production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7.
- Rooms: integration test with two real clients on each of the four maps. In production, a room on Insurgentes with two native clients running the release commit, and a room on the castle created and joined from the live page in two Chrome sessions. The stadium room was played only against a local host.
- Opening: the exported Web build in headless Chrome at 1280×720 and 390×844: whole the first time, short after a reload, no errors.
- Balance on Insurgentes with the event on, 96 matches: corners 52–44, clubs between 40% and 60%.
- Event: a match on the live page in headless Chrome played past 6:10: the notice and countdown came on time, 61 fps, no errors. Fog hid the crowd there, because the rival had already defeated the workers sent to the roundabout. The crowd was checked by opening the live `index.pck` in Godot at those seconds, and from start to end with the source, in the pixel and Maqueta looks.

## Not verified

- A physical phone, the macOS app by eye, a whole online match played by two people, the itch pages by hand. The new voices were checked by transcription, not by ear.

## Notes

- The first export died when Godot crashed during an asset import; the same command passed on the second run.
- To roll back: `deploy.sh 08a8838` on the host, then the previous builds above.
