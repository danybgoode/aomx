---
epic: que-se-lea
sprint: 1
title: "Size, buttons, home and fog"
stories_total: 4
---

# Que se lea: the RTS at a readable size · Sprint 1: Size, buttons, home and fog

**Status:** ✅ Shipped 2026-12-22 · [PR #236](https://github.com/danybgoode/aomx/pull/236) · `public-73853261263a` · [record](../../../docs/release/que-se-lea-release-2026-12-22.md), owner look owed

## Stories

### ✅ S1.1 Right size on Mac

As a Mac player, I see the menus and HUD at the size they were designed for. The macOS build applies the display scale as the Web build does, and the interface size setting also reaches the home navigation and logo. Done means an exported Mac app on a Retina screen shows the same layout size as the Web build, at 100%, 125% and 150%.

### ✅ S1.2 Buttons stay put

As a player, I click Foráneo twice fast and get two Foráneos. Starting, growing or emptying a queue moves no command button. Done means a client test compares every button's position before and after queueing.

### ✅ S1.3 Home buttons work

As a player, I can tell which section I am in, and every button does something I can see. Settings opens settings, Multiplayer opens the room controls, and the current section is lit. Done means a client test walks each section in ES and EN.

### ✅ S1.4 Softer fog

As a player, I can read ground I have already explored, and edges are smooth. Closed blocks light up with their edges, so no black pits remain on the Large map. The minimap keeps its fog. Done means a before and after capture of the same moment on Small and Large, and enemies still hide outside current sight.

## As built

- **Size:** on the same Retina screen the live macOS build opens at 640×400 points; this one opens at 1280×800, like the Web build. Measured on the exported app's window. A look inside the exported app is owed to the owner.
- **Buttons:** Cancel and the queue keep their place even when empty, also while aiming an order. `que_se_lea_test.gd` compares every button at four window sizes and three interface sizes.
- **Home:** Settings opens the full settings panel (art style and sound included) without the match-only actions. Phones keep the single scrolling form, because the navigation is hidden there.
- **Fog:** lighter memory and a smoothing shader; closed blocks take the light of the ground beside them. Drawing only: what you can see is unchanged.
