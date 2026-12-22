# RTS lore pass, sprint 2 release · 2026-12-21

[Epic #30 sprint 2](../../Roadmap/02-civilizations-and-world/rts-lore-pass/sprint-2.md), the city economy. [PR #230](https://github.com/danybgoode/aomx/pull/230), merge commit `204c812fb70b`. The owner approved production. [Rules, cards and jokes](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-21-rts-lore-pass-s2) (artifacts hub, private).

## Live

- Match host and ingest `204c812`, deployed before the clients; restore drill passed. Previous: `ae06139`.
- First-party site: Pages production `d447d9ae`, after preview `5c08a952`.
- RTS Web `public-204c812fb70b` itch `#2812552`, ZIP SHA-256 `38145443a3c2d84db3d7bde63a112f7d11a1747a74343ff0b3b772264efe28ec`.
- RTS macOS `public-204c812fb70b` itch `#2812554`, ZIP SHA-256 `553b3392fb8148f5fd34bbe8976549f602ae47e281d0f85616536280af3f86d8`.
- La Roma Pocket `pocket-204c812fb70b` itch `#2812555`, ZIP SHA-256 `f12731542ca1ad580863be1c0b8500bdf0526aaf15d18e44dec96235c638bf36` (no gameplay change).
- Rules `godot-4.7.2-skirmish-15`, `la-roma-world-9`, command schema 5, state schema 10. RTS saves and replays from earlier versions no longer load. Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and on `main`, including the new `city_economy_test.gd` and `city_client_test.gd`. Locally: RTS and Pocket Godot suites, four integrations, `npm test`, `i18n:check`, art validation, and a full export before merging. 96×96 render probe p95 18.2 ms (budget 33.3); a rush-hour version of it showed no measurable difference.
- AI pacing before and after, 48 matches per version (four maps, three levels, two objectives, two seeds): the AI never fell behind on rent, and matches end at about the same time, apart from two medium-map setups that end 50–100 seconds sooner.
- `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 and 7/7. Host preflights: 204 for both game origins, 403 for a foreign one.
- In Chrome on the preview: a match starts, both Metro stations show on the board and minimap, and a station explains itself.

## Not verified

- A full match by a person, rent, payday and the cards in the deployed Web build (seen only in local renders and tests), the downloaded macOS app by hand, a physical phone, and a live online match between two people.

## Notes

- CI failed twice before passing. First a Pocket test that depended on a random starting trinket (it also failed CI before this branch); it now starts from fixed lives. Then the Metro station had different frame sizes in the two art styles, which Pocket's art test caught.
- Notices shown in English in the Spanish game are translated now.
