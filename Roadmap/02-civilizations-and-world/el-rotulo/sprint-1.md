---
epic: el-rotulo
sprint: 1
title: "Brand kit"
stories_total: 2
---

# El rótulo: brand kit, HUD and home · Sprint 1: Brand kit

**Status:** ✅ Built; the owner approved the [kit](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-22-el-rotulo-brand-kit) and chose the Ángel icon on 2026-12-22. Live as `public-fdca3c6d841c` ([record](../../../docs/release/el-rotulo-s1-release-2026-12-22.md)).

## Stories

### ✅ S1.1 The logo as an asset

As a player, I see the real logo at home and in the app icon. Done means a clean transparent logo and a small mark that read at home size and at 32 px.

### ✅ S1.2 Icons, crests and the button rule

As a player, I recognize actions by picture. About 30 solid icons, four club crests that read small, and one theme where only buttons have the thick lower edge. Done means a capture sheet of every piece in both art styles.

## As built

- **Assets:** `game/assets/brand/` holds the logo, app icon, four crests and 36 icons as SVG. They belong to neither art style.
- **One skin:** `game/ui/hud_skin.gd` replaces the separate Classic and Rótulo skins. The art switch now changes only the art.
- **Button rule:** only pressable things have a lip. Cream is an action, pink starts something, yellow is chosen, red destroys. `game/tests/el_rotulo_test.gd` checks every visible button and board in both art styles and both languages.
- **Crests replace the faction portraits**, which showed regional costumes against the lore book.
- **Resource pictures** are the same ones with their dark background removed.
- **Pocket keeps its own icon.** `scripts/pocket-export.mjs` drops the RTS icon.
- **Also fixed, both already live:** MENU was cut off in Spanish at 1280 wide, and settings could not shrink after being wide, which hid Close on a phone.

Left for later sprints: the top bar's layout and text buttons (S2), and settings switches, which still use the engine's default look (S3).
