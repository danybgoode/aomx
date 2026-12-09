---
epic: maqueta-art-in-the-rts
sprint: 2
title: "Alive: damage, critters and the Rótulo HUD"
risk: low
phase: Verifying
stories_total: 3
stories:
  - id: S2.1
    title: "Damage you can see: hit flash, health states, SE VENDE rubble"
    as_a: "a player"
    i_want: "buildings and units to flash and shake when hit, buildings to crack and then show scaffolding as they lose health, and a fenced SE VENDE lot where one falls"
    so_that: "I can read a fight at a glance and the satire lands"
    risk: low
    status: done
  - id: S2.2
    title: "Critters on La Roma (view-only)"
    as_a: "a player"
    i_want: "Firulais, the palomas and the tlacuache to wander the La Roma maps"
    so_that: "the city feels alive"
    risk: low
    status: done
  - id: S2.3
    title: "The Rótulo HUD skin"
    as_a: "a player"
    i_want: "the in-match HUD panels and buttons in the Rótulo style (cream panels, ink outline, hard shadow, pink accent) when Maqueta is on"
    so_that: "the UI matches the world"
    risk: low
    status: done
---
# Maqueta art in the RTS — Sprint 2: Alive: damage, critters and the Rótulo HUD

**Status:** ✅ built `2cb5b17` · live as `public-e6a2fa057138` (merge `e6a2fa0`)

## Stories

### Story 2.1 — Damage you can see: hit flash, health states, SE VENDE rubble ✅ `2cb5b17`
**As** a player, **I want** buildings and units to flash and shake when hit, buildings to crack and then show scaffolding as they lose health, and a fenced SE VENDE lot where one falls, **so that** I can read a fight at a glance and the satire lands.
**Acceptance:** Hitting a building flashes it and throws debris; below 70% it shows cracks, below 40% scaffolding and a tarp; a destroyed building leaves a SE VENDE lot for 20 seconds; reduced motion turns shake and debris off.
**Risk:** low

### Story 2.2 — Critters on La Roma (view-only) ✅ `2cb5b17`
**As** a player, **I want** Firulais, the palomas and the tlacuache to wander the La Roma maps, **so that** the city feels alive.
**Acceptance:** On La Roma maps up to three critters wander grass and plaza tiles, placed from the map seed; palomas scatter when a unit comes near; they can't be selected and never touch the simulation (hash unchanged).
**Risk:** low

### Story 2.3 — The Rótulo HUD skin ✅ `2cb5b17`
**As** a player, **I want** the in-match HUD panels and buttons in the Rótulo style (cream panels, ink outline, hard shadow, pink accent) when Maqueta is on, **so that** the UI matches the world.
**Acceptance:** With Maqueta on, the top bar, panels and command cards use the Rótulo skin and stay readable; with Classic on the HUD is unchanged; text keeps its contrast.
**Risk:** low

## Sprint QA
- **Builder evidence (2026-12-09):** `maqueta_art_test.gd` checks damage thresholds, hit flash and debris, the SE VENDE lot, three critters on La Roma, the Rótulo HUD switching both ways, and that the simulation state never changes; full CI Godot suite and `npm test` pass.
- **Tests:** Godot suite plus a headless test that steps damage states and critter placement from a fixed seed and checks the simulation hash is untouched.
- **browser smoke owed:** yes, to the owner: the live Web build (steps below).

## Sprint 2 — Smoke walkthrough (do these in order)
Env: production · https://danybgoode.itch.io/battle-for-la-roma-play (Web), or the macOS download from the same page.

1. Open https://danybgoode.itch.io/battle-for-la-roma-play and start a Quick match on La Roma with Maqueta on.
   → Firulais, palomas or a tlacuache wander near the plaza.
2. Walk a unit next to the palomas.
   → They fly off.
3. Attack an enemy building with several units.
   → It flashes and throws debris on each hit; it cracks, then shows scaffolding and a blue tarp.
4. Destroy it.
   → A fenced lot with a SE VENDE sign stays where it stood.
5. Look at the HUD.
   → Rótulo panels: dark sign boards with cream lines, round corners and a hard shadow. MENU → switch **Maqueta art (new look)** off and the old HUD returns.

If any step fails, note the step number + what you saw — that's the bug report.
