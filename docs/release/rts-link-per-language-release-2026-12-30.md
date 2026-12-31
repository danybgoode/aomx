# A link per language for the strategy game · 2026-12-30

[PR #315](https://github.com/danybgoode/aomx/pull/315), merge commit `72da15ab7328`. No change to the rules (same simulation hash), the host or the database.

## Live
- Pages production `d60bfb18`, after preview `73f66c31`: `public-72da15ab7328`, `pocket-72da15ab7328`, Meteoro `d7f8fe560637`.
- itch RTS Web #2994094 and macOS #2994070. Pocket on itch stays on `pocket-2747f87fd608` (same game). Android stays on `7d3a95c36dd8`: its challenges still use the Spanish link.
- The itch page of Pocket is now titled "Battle for La Roma Pocket"; its address did not change.

## Checked
- All checks on the pull request, and `rts-tabla:integration` locally. `site:verify` 113/113 and `public:verify` 19/19 in production.
- `/en/play/rts/?reto=…` opens the game in Chrome with the challenge still in the address (preview).

## Not done
- The preview inside a real chat.
- Once the game is open the address is `/play/rts/`, so copying it from the bar shares the Spanish preview.
- Pocket and Meteoro still say it in both languages: the owner has been asked.
