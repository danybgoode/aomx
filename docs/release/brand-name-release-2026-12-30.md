# Always Battle for La Roma · 2026-12-30

[PR #313](https://github.com/danybgoode/aomx/pull/313), merge commit `2747f87fd608`. Names, tagline and share pictures: no change to the rules or the database.

## Live
- Pages production `c289f15c`, after preview `6ea3fae9`: `public-2747f87fd608`, `pocket-2747f87fd608`, Meteoro `d7f8fe560637`.
- itch Pocket `pocket-2747f87fd608` (build #2993857). The RTS on itch and Android stays as it was: only its Web page and manifest changed.

## Checked
- All checks on the pull request and the merge commit. `site:verify` 105/105 local, 110/110 preview and production; `pocket:verify` 7/7.
- Both games open from the preview in Chrome, with the full name in the tab. In production, `/` and `/en` carry the new share title and picture.

## Not done
- The shared-run page (`src/pocket/page.mjs`) shows the full name after the next host deploy.
- The itch page of Pocket still has the title "La Roma Pocket": it is edited by hand.
- The preview inside a real chat, and the home-screen names on a real phone.
