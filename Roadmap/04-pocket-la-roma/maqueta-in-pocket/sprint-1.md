---
epic: maqueta-in-pocket
sprint: 1
title: "The Pocket cast, cards, icons and stages, with the switch"
risk: low
phase: Verifying
stories_total: 2
stories:
  - id: S1.1
    title: "The Pocket art set at the canon's sizes, with star tiers"
    as_a: "a Pocket player"
    i_want: "the cast, cards, icons and apartment stages in Maqueta, with ★★ and ★★★ looks"
    so_that: "Pocket and the RTS look like one world"
    risk: low
    status: done
  - id: S1.2
    title: "The Maqueta switch in Pocket settings"
    as_a: "a Pocket player"
    i_want: "a Maqueta art switch in Settings, on by default and saved"
    so_that: "I can go back to Classic"
    risk: low
    status: done
# Maqueta art in La Roma Pocket — Sprint 1: The Pocket cast, cards, icons and stages, with the switch

**Status:** ✅ built · live as `pocket-b81bee69f14f` (merge `b81bee6`)

## Stories

### Story 1.1 — The Pocket art set at the canon's sizes, with star tiers ✅ `b81bee6`
**As** a Pocket player, **I want** the cast, cards, icons and apartment stages in Maqueta, with ★★ and ★★★ looks, **so that** Pocket and the RTS look like one world.
**Acceptance:** 72 unit strips (12 archetypes × 2 colors × 3 tiers) at the canon's 64×64 frame and pivot, 14 cards, 23 icons, 4 stages and the tamale cart; Pleito and Hora Pico show the tier look for ★★ and ★★★; every canon id keeps its size and pivot.
**Risk:** low

### Story 1.2 — The Maqueta switch in Pocket settings ✅ `b81bee6`
**As** a Pocket player, **I want** a Maqueta art switch in Settings, on by default and saved, **so that** I can go back to Classic.
**Acceptance:** Settings shows "Maqueta art (new look)"; switching redraws the hub in the chosen style; the choice survives a save and an import.
**Risk:** low

## Sprint QA
- **Builder evidence (2026-12-09):** `maqueta_pocket_test.gd` checks every canon id's Maqueta version keeps its size and pivot, the tier picks, the texture filter and the switch both ways; the full CI Godot suite passes from fresh settings; `npm test` 83/83; the art validator accepts 201 Maqueta sprites (4.93 MB); phone captures at 390×844 of the hub, Pleito, the age screen, Hora Pico, Turnos, La Mudanza and the apartment.
- **browser smoke owed:** yes, to the owner, on a phone.

## Sprint 1 — Smoke walkthrough (do these in order)
Env: production · the La Roma Pocket itch page, on a phone.

1. Open La Roma Pocket.
   → The hub's game cards show Maqueta characters (taquero, repartidor, broker, foráneo).
2. Start Pleito de Vecindad and hire a few people.
   → The market cards and the street show the Maqueta cast; merge three into a ★★ and its look changes.
3. Open your place (the apartment).
   → The stage picture is the Maqueta rooftop room.
4. Settings → switch **Maqueta art (new look)** off.
   → The hub returns to the classic pictures; switch it back on.

If any step fails, note the step number + what you saw — that's the bug report.
