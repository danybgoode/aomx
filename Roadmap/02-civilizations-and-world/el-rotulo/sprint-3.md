---
epic: el-rotulo
sprint: 3
title: "Home, setup, settings and pause"
stories_total: 3
---

# El rótulo: brand kit, HUD and home · Sprint 3: Home, setup, settings and pause

**Status:** ✅ Live 2026-12-22 as `public-8c65b1b1153e` ([record](../../../docs/release/el-rotulo-s3-release-2026-12-22.md)). Owner look owed.

## Stories

### ✅ S3.1 Home as a Metro line

As a player, each section is a station with its own color, picture and layout. Done means five distinct sections on desktop and phone.

### ✅ S3.2 Match setup in pictures

As a player, I choose club, board and difficulty from pictures, with salsas for difficulty. Done means a match starts without opening a dropdown.

### ✅ S3.3 Settings and pause menu

As a player, I can tell switches, buttons and information apart, and support details stay out of the way. Done means the same settings screen opens from home and from a match.

## As built

- **The line** (`game/ui/home_rail.gd`): five stations, each with its color, and Quit apart on desktop. Words beside the line on a wide window, icons beside it on a low one, icons on top on a phone. Before this, a phone had no home menu at all.
- **Pictures instead of dropdowns** (`picture_choice.gd`, `picture_card.gd`): club, map, spice, act, teams, victory and rival. The map pictures are baked from the real maps with `game/tests/bake_boards.gd`; run it again if a map changes.
- **"With everything?"** holds teams, how you win and rival (map, spice and rival in the campaign). The mockup had no place for them, and most matches don't need them.
- **How to play** is four pictures and Practice, which starts act I against the slow rival.
- **Settings** is one sheet from home and from a match. In a match it is also the pause menu: opening it stops a solo match and closing it goes on. A shared match keeps running. Support details wait behind "Boring technical stuff".
- Room codes are 24 characters, so the mockup's six boxes became one field.
- The exact club rule stays on screen under the clubs; map and difficulty explanations are tooltips.
- Tests: `game/tests/el_rotulo_home_test.gd` covers both languages at six sizes and two text sizes.

## Smoke walkthrough

1. Open the game on a computer and click the five stations. Each has its own color and page.
2. In Quick match pick a club, a map and a salsa, then Start. The match starts with those three.
3. In the match press the menu button. The clock stops. Press Continue. It goes on.
4. Open Settings from home. It is the same sheet, without the match buttons.
5. Do 1 to 4 on a phone, upright and on its side.
