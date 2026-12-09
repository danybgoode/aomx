---
epic: maqueta-art-in-the-rts
sprint: 1
title: "The Maqueta block: pipeline, cast, buildings, terrain"
risk: low
phase: Verifying
stories_total: 3
stories:
  - id: S1.1
    title: "Pre-render pipeline and the Maqueta pack"
    as_a: "the builder"
    i_want: "the approved engine in the repo and a script that renders every Maqueta sprite at 2x into a hashed pack"
    so_that: "the art is reproducible and owned, never hand-edited"
    risk: low
    status: done
  - id: S1.2
    title: "The cast: six RTS units as archetypes, by tier"
    as_a: "a player"
    i_want: "worker, melee, ranged, armored, siege and bicitaxi drawn as Foráneo, Asambleísta, Godín, Mirrey, Broker and Bicitaxista in my team's color, looking stronger as my side ages up"
    so_that: "I can tell every unit apart at match zoom and see the canon in the fight"
    risk: low
    status: done
  - id: S1.3
    title: "The block: buildings, Cibeles, sites, terrain, and the Art style setting"
    as_a: "a player"
    i_want: "the five buildings, Cibeles, the resource sites, the terrain and the trees in Maqueta, crisp at every zoom, with a setting to go back to Classic"
    so_that: "the whole board is one coherent style and I can compare it with the old one"
    risk: low
    status: done
---
# Maqueta art in the RTS — Sprint 1: The Maqueta block: pipeline, cast, buildings, terrain

**Status:** ✅ built `75851e2` · live as `public-e6a2fa057138` (merge `e6a2fa0`)

## Stories

### Story 1.1 — Pre-render pipeline and the Maqueta pack ✅ `75851e2`
**As** the builder, **I want** the approved engine in the repo and a script that renders every Maqueta sprite at 2x into a hashed pack, **so that** the art is reproducible and owned, never hand-edited.
**Acceptance:** `npm run art:maqueta` renders the sprites headlessly into `game/assets/source/maqueta/` and exports `game/assets/render/maqueta/` plus `game/assets/maqueta-pack.json`; `node scripts/validate-art-manifest.mjs` accepts it; the pack stays under 4 MB.
**Risk:** low

### Story 1.2 — The cast: six RTS units as archetypes, by tier ✅ `75851e2`
**As** a player, **I want** worker, melee, ranged, armored, siege and bicitaxi drawn as Foráneo, Asambleísta, Godín, Mirrey, Broker and Bicitaxista in my team's color, looking stronger as my side ages up, **so that** I can tell every unit apart at match zoom and see the canon in the fight.
**Acceptance:** In a match with Maqueta on, each unit kind shows its archetype in blue or red, facing the way it walks; ages 1–2 show the ★ look, age 3 ★★, age 4 ★★★; selection and hover still pick the right unit.
**Risk:** low

### Story 1.3 — The block: buildings, Cibeles, sites, terrain, and the Art style setting ✅ `75851e2`
**As** a player, **I want** the five buildings, Cibeles, the resource sites, the terrain and the trees in Maqueta, crisp at every zoom, with a setting to go back to Classic, **so that** the whole board is one coherent style and I can compare it with the old one.
**Acceptance:** Settings shows Art style (Maqueta, Classic), saved between sessions, Maqueta by default; with Maqueta on no Classic sprite is visible on La Roma; zooming in stays sharp; Classic looks exactly like today.
**Risk:** low

## Sprint QA
- **Builder evidence (2026-12-09):** the full CI Godot suite passes with Maqueta on by default, including the new `maqueta_art_test.gd`; `npm test` 83/83; the art validator accepts 84 Maqueta sprites (1.69 MB); no change to `skirmish.gd`, `rules_content.gd` or `skirmish.v1.json`.
- **Tests:** `npm test` (includes the art manifest validator) and the Godot test suite pass; a new headless test loads the catalog in both styles and checks every id the match draws resolves to a Maqueta texture with a 1× size.
- **Determinism:** the simulation hash in the public manifest equals the live host's (no host deploy).
- **browser smoke owed:** yes, to the owner: the live Web build on a desktop browser (steps below). No money or auth steps.

## Sprint 1 — Smoke walkthrough (do these in order)
Env: production · https://danybgoode.itch.io/battle-for-la-roma-play (Web), or the macOS download from the same page.

1. Open https://danybgoode.itch.io/battle-for-la-roma-play and press Run game.
   → The menu loads; the build ID in the menu matches the release record.
2. Start a Quick match, then press **MENU** (top right).
   → The settings panel shows **Maqueta art (new look)** switched on.
3. Close the menu and look at La Roma.
   → The board is the toy-block city: Maqueta terrain, buildings, Cibeles and trees; your workers are Foráneos with a suitcase in blue.
4. Train a melee and a ranged unit.
   → An Asambleísta with a sign and a Godín with a laptop appear, in your color.
5. Zoom in all the way.
   → Units and buildings stay sharp, not pixelated.
6. MENU → switch **Maqueta art (new look)** off.
   → The board returns to the classic art; switch it back on.

If any step fails, note the step number + what you saw — that's the bug report.
