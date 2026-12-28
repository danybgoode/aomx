# Pocket back button release · 2026-12-27

The site's full-screen and home buttons no longer cover "‹" in Pocket: they show only on the hub. [PR #251](https://github.com/danybgoode/aomx/pull/251), merge commit `eaec415501ee`.

## Live

- First-party site: Pages production `eb2461ad`, after preview `c86d6811`. It serves `public-eaec415501ee` and `pocket-eaec415501ee`. Previous: `dcbbb389`.
- Unchanged: the match host (`1bd4c5d`), all game rules, Meteoro `d7f8fe560637`, and the itch builds, which never had these buttons (Pocket `pocket-1bd4c5d5c05e`, RTS `public-e89f36b2edd2`).

## Verified

- CI on the PR. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 and `pocket:verify` 4/4 on the packages.
- Headless Chrome at phone size, on preview and production: the buttons show on the hub and are gone in Your place, Pleito, Hora Pico and Bronca. Tapping "‹" returned to the hub from all but Hora Pico, where the street picker covers it and has its own way back.

## Not verified

- A physical Android phone; 30 Turnos, La Mudanza and Collection by hand (they open through the same code).
