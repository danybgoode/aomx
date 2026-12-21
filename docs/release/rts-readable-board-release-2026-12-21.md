# RTS readable board release · 2026-12-21

Slices 42–44 ([one mark per action](../../Roadmap/SLICES.md#slice-42--one-mark-per-action), [fog you can read](../../Roadmap/SLICES.md#slice-43--fog-you-can-read), [never lose a worker](../../Roadmap/SLICES.md#slice-44--never-lose-a-worker)). [PR #225](https://github.com/danybgoode/aomx/pull/225), merge commit `fff5c0f77dbaeccf2a561de1c8e605f1ce1953ef`. The owner approved production. [Before and after](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-21-rts-readable-board) (artifacts hub, private).

## Live

- First-party site: Pages production `699b1c07`, after preview `2cce3122`.
- RTS Web `public-fff5c0f77dba` itch `#2811146`, ZIP SHA-256 `15e0047388e70a03871a1d552e1c5ad05dc2102c2d984077cdd1202ad4ffdefc`.
- RTS macOS `public-fff5c0f77dba` itch `#2811114`, ZIP SHA-256 `6951b3c3cff1935c7b32defee7ec57372e67c2e3244bc81f9a4e18823f978356`.
- La Roma Pocket `pocket-fff5c0f77dba` itch `#2811112`, ZIP SHA-256 `5540748705879059b1d5398dcbd9937c56ea66dd3974ae7cc42a985063955fa0` (no Pocket changes; rebuilt because the site needs both games from one commit).
- Match host unchanged (`5b969cc`): no rules or content change, and saves stay valid. Meteoro unchanged (`d7f8fe560637`).

## Verified

- CI on the PR and the merge commit, including the new `readable_board_test.gd`. Locally: the RTS and Pocket Godot tests, `npm test`, `i18n:check`. 96×96 render probe p95 17.2 ms (16.7 before, budget 33.3).
- Before upload: `site:verify` 81/81, `public:verify --before-upload` 14/14 (the first run had one network failure loading the itch page), `pocket:verify --before-upload` 4/4. Preview and production `site:verify --remote` 84/84. After upload: `public:verify` 18/18, `pocket:verify` 7/7.
- In Chrome on the preview site: a La Roma match in Maqueta with the hidden-unit outline, idle workers, one fading order mark, and Land on the board and minimap.

## Not verified

- A full match, the downloaded macOS app by hand, a physical phone, and a live online match (the invited player's field fix is covered by a test only).
