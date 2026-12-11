# Meteoro mobile release · 2026-12-11

Meteoro's phone experience, rebuilt from the [mobile UX audit](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-11-meteoro-mobile-ux-audit) (six slices). The owner approved its four recommendations: Quick Match is always Party Elimination, portrait is supported, thumb zones are the default touch controls, and slices 1–2 ship first.

Only Meteoro changed. The RTS and Pocket on the site are the same builds as before (`public-0a8d10be9738`, `pocket-0a8d10be9738`), reassembled from a worktree at `0a8d10be9738` (the live source; `main` since then only adds docs).

## Releases

| | A · slices 1–2 | B · slices 3–6 |
|---|---|---|
| Meteoro PR | [meteoro#2](https://github.com/danybgoode/meteoro/pull/2) | [meteoro#3](https://github.com/danybgoode/meteoro/pull/3) |
| Meteoro commit | `d57f22ac6161` | `d7f8fe560637` |
| Pages preview | `370786c3` (alias `meteoro-mobile-a`) | `3e0065d8` (alias `meteoro-mobile-b`) |
| Pages production | `8bffac39` | `dffc5a82` |
| Match server | unchanged | `ghcr.io/danybgoode/meteoro@sha256:7faeabe6da6cc4220c16ac4453463bd795e6e85d39427ad365b80a14737ee012` via `./deploy/release.sh` |

Production `site-release.json` SHA-256 after release B: `a41c8ce0225977ffb4b9a804031a9459e1feea897e37f622c814bff8b06e38fe`.

## What players get

- **Fair start (1):** no screen-outs for 4 s after GO and 3 s after each pack reset; touch auto-gas waits for GO, so a press on the right half on GO is a turbo start; swipe down to brake; pause always on screen.
- **Thumb controls (2):** left half = analog steer with a floating centre, right half = hold to drift / swipe down to brake, double-tap left = horn, round item button. Each half follows its own finger. Arrows and tilt remain as options; a light steering assist (toggle) helps touch players.
- **Lean HUD (3):** one 44 px strip (position, everyone's points, chat, pause); quick chat opens from a button; banners under the strip; countdown without a card; results explain screen-outs.
- **Shared screen-out frame (4):** every device frames the same 1.6:1 area, screen-outs are judged with a camera of that shape, the HUD draws the edge, and each reset holds for 0.6 s.
- **Online modes (5):** Quick Match always plays Party Elimination; Cup stays in private rooms as "Lap Race (no screen-outs)".
- **Menus and full screen (6):** compact landscape menu, web manifest and iOS home-screen tags, an Add to Home Screen hint, and a first-race touch tutorial.

## Verification

- **CI:** Meteoro lint, build and online suite on both PRs and on `main`; the arm64 image built on `main` for B.
- **Online suite:** 32/32, including the new "Quick Match plays Party Elimination".
- **Local site check:** 76/76 (A) and 80/80 (B).
- **Remote site check:** 79/79 on preview and production (A); 83/83 on preview and production (B).
- **Idle phone player, solo Elimination:** before, lost 0–10 in 12.9 s. After A, finishes last with 2–3 points after 30–39 s (three runs).
- **Synthetic multi-touch (A):** steering held while drifting, brake by swipe, turbo start on GO, double-tap horn.
- **HUD size (B, 844×373):** the visible HUD is about 8% of the screen, down from about 40%.
- **Portrait race (B, 390×844):** scoreboard visible, frame centred.
- **Two devices online (B, local server):** a landscape host and a portrait guest in a private Party Elimination agreed on the score during the race and on the result (10–0, host screened out 5 times).
- **Live Quick Match on the B preview:** the production server matched Party Elimination, with the rule line in the lobby and the frame in the race.
- **After the server deploy:** health OK; every other VM container healthy; Tally answers 200.

## Not verified

- No physical iPhone or Android phone. Real multi-finger touch, tilt, haptics, Safari's bars and Add to Home Screen still need a device check.
- No online race between two real phones.
- The match server restart at release B ended any live races (rooms live in memory).
