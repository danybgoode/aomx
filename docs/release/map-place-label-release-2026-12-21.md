# Map place label release · 2026-12-21

The place name over the center of Narvarte and Copilco lost its last letters ("COPILCO SMAL"). [PR #234](https://github.com/danybgoode/aomx/pull/234), merge commit `d6f81e2c583e`. The owner approved production. Drawing only: rules, content and saves unchanged.

## Live

- First-party site: Pages production `f45066ea`, after preview `51d71f1e`. It serves `public-d6f81e2c583e` and `pocket-d6f81e2c583e`.
- RTS Web `public-d6f81e2c583e` itch `#2814361`, ZIP SHA-256 `0e39bdf008ecded988a9856a433b937f6b3383317ed2b7564356110eb69017bd`.
- RTS macOS `public-d6f81e2c583e` itch `#2814363`, ZIP SHA-256 `8b42e38791794b507cb173fe6d7431f4e1f84b3e41d41ec7bef8d0dface4d1b0`.
- itch page description: the Spanish and English campaign lines now match `docs/store/itch/description.html` (four acts).
- Unchanged: match host `0cadd50`, the Pocket itch mirror `pocket-0cadd50807c3`, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on `main`. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- Local renders of both maps in Spanish and Narvarte in English show the whole name. The public itch page shows the new text.

## Not verified

- The label in the deployed Web build or the downloaded macOS app by eye, and a physical phone.
