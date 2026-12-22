# RTS lore pass, sprint 3 release · 2026-12-21

[Epic #30 sprint 3](../../Roadmap/02-civilizations-and-world/rts-lore-pass/sprint-3.md), the four-act campaign. [PR #232](https://github.com/danybgoode/aomx/pull/232), merge commit `0cadd50807c3`. The owner approved production. [Story cards and copy](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-21-rts-lore-pass-s3) (artifacts hub, private).

## Live

- Match host and ingest `0cadd50`, deployed before the clients; restore drill passed. Previous: `204c812`.
- First-party site: Pages production `dee8257d`, after preview `4a05cad4`.
- RTS Web `public-0cadd50807c3` itch `#2813558`, ZIP SHA-256 `9d1aa3e6600f57a8a2a7366c9d2b9ce71027d2c71ca328ab079ef210ef91cbb9`.
- RTS macOS `public-0cadd50807c3` itch `#2813559`, ZIP SHA-256 `1b63706913c26358b91f50627e9c68742aac6e1769c0587e06fcee4fe04d6885`.
- La Roma Pocket `pocket-0cadd50807c3` itch `#2813560`, ZIP SHA-256 `55a798e74ffba618951cc70cda7cf193bcae77616d1db61ac0a93fb5c5f28616` (no gameplay change).
- Rules `godot-4.7.2-skirmish-15` and `la-roma-world-9` unchanged: ordinary saves still load. Saves from the middle of an old campaign mission don't. Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and on `main`, including the new `campaign_acts_test.gd` (twists, the Developer, save and replay in every act). Locally: 52 RTS and 9 Pocket Godot suites, four integrations, `npm test` 97/0, `i18n:check`, `landing:check`, art validation, and a full export before merging.
- 96×96 render probe p95 20.9 ms with a march on screen, 20.7 ms with rush hour (budget 33.3).
- `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 and 7/7.
- In Chrome on the preview: the campaign setup, Act I's story card, the match waiting behind it, and the start.
- A scripted player (the game's own AI plus a simple push for the goal), six matches per act: it won all six of Act I, three of six in Act II, three of six in Act III and three of six in Act IV.

## Not verified

- Any act played through by a person. The difficulty numbers above come from a script, including losses on the easiest level in Acts II to IV.
- Acts II to IV in the deployed Web build (seen in local renders and tests only), the downloaded macOS app by hand, and a physical phone.

## Notes

- "Alpha images" failed twice for the merge commit with GitHub registry errors (`unknown blob`, then `manifest unknown`). A fresh manual run for the same commit succeeded, and the host runs those images.
- The itch page description was updated by hand later the same day ([record](map-place-label-release-2026-12-21.md)); uploading a build doesn't change it.
