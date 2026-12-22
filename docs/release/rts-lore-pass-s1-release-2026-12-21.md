# RTS lore pass, sprint 1 + slice 45 release · 2026-12-21

[Epic #30 sprint 1](../../Roadmap/02-civilizations-and-world/rts-lore-pass/sprint-1.md) and [slice 45](../../Roadmap/SLICES.md#slice-45--workers-in-front-meeting-points-fields-that-replant). [PR #227](https://github.com/danybgoode/aomx/pull/227) (`ae06139`) and [PR #228](https://github.com/danybgoode/aomx/pull/228) (export check only, `af48a01a91be1d2b4413d67c8fa9e147df3e752b`). The owner approved production. [Names, lines and cards](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-21-rts-lore-pass-s1) (artifacts hub, private).

## Live

- Match host and ingest `ae06139`, deployed before the clients; no migration; restore drill passed. Both builds come from `af48a01`, which differs only in `scripts/public-export.mjs`.
- First-party site: Pages production `e767d97e`, after preview `24311710`.
- RTS Web `public-af48a01a91be` itch `#2812043`, ZIP SHA-256 `b397ede4ed1d7d2f1b2f3b6802664adecc5faa227530ccaadacf85d97bc2fe87`.
- RTS macOS `public-af48a01a91be` itch `#2812044`, ZIP SHA-256 `7fe30adea90c31e3c4463e1575228fee9f362c666850788cd17ffbf0cea9f0b0`.
- La Roma Pocket `pocket-af48a01a91be` itch `#2812042`, ZIP SHA-256 `9877de8574aa5adc1095969ba0d136dce97b04d8cfd0b2f31938a580fa722b44` (no gameplay change).
- Rules `godot-4.7.2-skirmish-14`, `la-roma-world-8`, command schema 4, state schema 9. RTS saves and replays from earlier versions no longer load. Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on both PRs, including the new `rts_roles_test.gd` and the wider `multiplayer:integration`. Locally: RTS and Pocket Godot suites, all four integrations, `npm test`, `i18n:check`, art validation. 96×96 render probe p95 18.2 ms (17.2 last release, budget 33.3), run just after the upload.
- `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 and 7/7. Host preflights: 204 for both game origins, 403 for a foreign one.
- In Chrome on the preview: faction cards, a new worker coming out front and going straight to Materials from the meeting point, and a text bubble on selection.

## Not verified

- A full match by a person, the downloaded macOS app by hand, a physical phone, and a live online match between two people.

## Notes

- The first Alpha images run failed on a registry error (`unknown blob`) and passed on rerun.
- The export's language check looked for "Worker" → "Obrero", which this release retired; it now looks for "Notary" → "Notaría".
