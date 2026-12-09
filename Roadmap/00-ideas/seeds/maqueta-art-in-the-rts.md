---
title: "Maqueta art in the RTS: the style shoot-out, live"
slug: maqueta-art-in-the-rts
status: scaffolded
area: "02"
type: feature
appetite: M
underwritten_by: wave-2026-12
risk: low
epic: "02-civilizations-and-world/maqueta-art-in-the-rts"
build_order: 1
updated: 2026-12-09
intent_ask: verbatim
hypothesis: "We believe Maqueta art will let RTS players tell every unit and building apart at match zoom, because each archetype reads by one prop. We'll know when 4 of 5 testers name each unit by its prop."
persona: "Players familiar with classic RTS games who open the public Web or macOS build"
grounded: false
grounded_reason: "The public RTS build emits no play events, so no North Star input can be read yet; the owner funded the art direction on its own after the 2026-12-09 pitch."
target_metric: "Archetypes named by prop at RTS zoom (owner + uncoached read)"
target_from: null
target_to: 4
read_date: null
flag_key: null
target_segment: null
adopted_event: null
retained_event: null
retention_days: null
satisfied_event: null
satisfied_min_score: null
intent_match: null
---

# Pitch — Maqueta art in the RTS: the style shoot-out, live

Moves: not grounded — the public RTS emits no play events yet · Tests: Value proposition (a distinctive, readable setting)

## The ask, as given

> yep lets go for next step, remember we are using a light version from golden frijoles, see how sessions ran today went and follow suit, using the middleground we decided. refine is ok but right after you can take it to production

The "next step" it approves, from the turnarounds hand-off: "The next step is the one-sprint style test: one real block of the game rebuilt in Maqueta, with three archetypes, the damage states and a few critters."

### Claims
1. Put the approved Maqueta art into the real game, not a mock.
2. Include the archetypes, the building damage states and the critters.
3. Follow today's middle ground: a regular epic on the board, light process, no cross review.
4. Ship it to production right after refining.

**Teach-back:** yes — "You want the approved Maqueta art live in the real RTS, built the light way and shipped to players today. Right?" (answered by "yep lets go")

## Problem

The RTS shows muddy AI pseudo-pixel art: shield-and-spear soldiers in one dark value band, so the canon's archetypes never appear in a match. The owner approved the Maqueta replacement, agent-built.

## Appetite

M: one orchestrated run, two sprints, each shipped to the public Web and macOS builds.
quote: $20–120 (M, n=0, wide)

## Outcome & signal

After this ships, a player opening the public build sees Maqueta terrain, buildings, Cibeles and the six RTS units drawn as their canon archetypes, crisp at every zoom. Units change look as their side ages up. Buildings flash and shake when hit, crack, then show scaffolding, and leave a SE VENDE lot when destroyed. Firulais, palomas and the tlacuache wander the La Roma maps. **Settings → Art style** switches back to Classic, which is the side-by-side comparison. Signal: the owner's read on the live build, then the uncoached "name that unit" read (4 of 5 at RTS zoom).

## Stage-2.5 bucket

Genuinely new as art, but light as code: the art catalog already loads manifest packs with pivots and strips, so Maqueta is a new pack plus one lookup seam.

## Bill of materials (What / Why)

| What | Why |
|---|---|
| The approved engine as a repo module (`art/maqueta/`) | One source of truth for every sprite; the hub pages stay demos |
| A headless pre-render script → `maqueta-pack.json` + PNGs at 2× | The decided pipeline: pre-render to sprites, keep the 2D engine |
| `ArtCatalog` style seam: `mq_<id>` wins when the style is Maqueta | Zero changes to the 60+ draw calls, sim or multiplayer |
| 6 units × 2 team colors × 3 tiers, facing right (mirrored left) | The whole RTS cast becomes the canon cast |
| 5 buildings × 3 health states, Cibeles, resource sites, terrain, jacaranda | A coherent block, not a mix of styles |
| Hit flash, shake and debris; rubble with SE VENDE after a collapse | The approved damage design, view-only |
| Ambient critters on La Roma maps (view-only, seeded) | The approved wildlife, without touching the rules |
| Settings → Art style (Maqueta default, Classic) | The live shoot-out and a fallback |
| Rótulo HUD skin (cream panels, ink outline, hard shadow) | The approved UI half of the direction |

## Scope
**In v1:** everything in the table, in the RTS (public Web + macOS).
**Out of v1 (no-gos):** critter gameplay effects (they change the rules and need a host deploy; a later epic); Pocket re-skin; new unit kinds or the other six archetypes in the RTS; 8-direction sprites (right-facing + mirror only, like today); attack or death animation strips beyond what the engine already shows; any change to `skirmish.gd`, `rules_content.gd` or `skirmish.v1.json`.

## Rabbit holes
- **Crisp 2× art in a NEAREST-filtered board.** Load each Maqueta texture at 2× and give it a 1× size override, and switch the board's canvas items to linear filtering only in Maqueta mode.
- **Hit tests use pixel coordinates.** Keep a 1× hit image per Maqueta sprite so picking stays exact.
- **Determinism.** Critters and damage effects live only in the view, seeded from the map, never in the simulation or its hash.
- **Pack size on Web.** Budget the pack (≤ 4 MB of PNG) and keep sprites cropped.
- **Facing.** The engine's default view faces the camera; use the turnaround's right-¾ view so mirroring stays correct.

## What already exists (reuse, don't rebuild)
- `game/art_catalog.gd`: manifest packs, strips (`frames`), pivots, `faces`, hit images.
- `scripts/validate-art-manifest.mjs` and the `export-*-art.mjs` pattern (hashes, recipes).
- `game/skirmish_main.gd`: `_actor_art_id`, the draw loop, `reduced_motion`, saved settings, `cue_effects`.
- The approved engine and archetype designs: hub `laroma/2026-12-09-art-direction-iteration-1` and `laroma/2026-12-09-character-turnarounds` (the rotating recorder).
- `game/ui/hud_skin.gd` for the Rótulo skin.
- `npm run public:export` and `public:verify`, the [public release runbook](../../../docs/release/public-release-runbook.md).

## Acceptance criteria
- Godot tests and `npm test` pass; the art manifest validator accepts `maqueta-pack.json`.
- With Maqueta on, a quick match on La Roma shows no Classic sprite; with Classic on, nothing changed.
- The simulation hash is unchanged from the live host (no host deploy).
- Public Web and macOS builds are live and `npm run public:verify` passes.

## Flags
Measure: no, carved out. The public RTS sends no play events, so there's nothing to measure yet. Safety: the in-game **Art style** setting is the switch (Classic restores today's art instantly), so no Golden Frijoles flag.

## Visuals
System context: `art/maqueta/engine.js` → `scripts/render-maqueta-art.mjs` (headless Chrome) → `game/assets/source/maqueta/*.png` → `game/assets/render/maqueta/` + `maqueta-pack.json` → `ArtCatalog` (style seam) → `skirmish_main.gd` draw loop. The approved look: [iteration 1](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-art-direction-iteration-1) and [turnarounds](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-character-turnarounds) (private hub).

## Open risks
- Web performance with larger textures: watch frame time on La Roma Large.
- The faction portraits on the setup screen still show regional costumes; the clubs re-skin of the menus is the next epic.
