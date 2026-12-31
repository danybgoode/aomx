# A link per language for Pocket and Meteoro · 2026-12-31

[PR #317](https://github.com/danybgoode/aomx/pull/317), merge commit `9ad72a9c66be`, and [meteoro#4](https://github.com/danybgoode/meteoro/pull/4), merge commit `84be5ed2f207`. No change to the rules, the hosts or the database.

## Live
- Pages production `44e08ec2`, after preview `725b0767`: `public-9ad72a9c66be`, `pocket-9ad72a9c66be`, Meteoro `84be5ed2f207`.
- itch Pocket #3000482. The RTS on itch stays on `public-72da15ab7328` (same game).

## Checked
- All checks on both pull requests. `site:verify` 119/119 in production, `pocket:verify` 7/7.
- On the preview, in Chrome: `/en/play/pocket/?duelo=…` and `/en/play/meteoro/?room=…` hand their code to the game (made-up codes, so each game answers that it doesn't exist).

## Not done
- The previews inside a real chat, and a real invite between two phones.
- Meteoro itself is only in English, also from its Spanish link.

## Watch out
- Godot 4.7.2 sometimes crashes (signal 11) in the import step of `pocket:export`, before packaging. It happened twice in five runs; the export stops with an error, and running it again works.
