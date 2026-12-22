---
status: in-progress
phase: Verifying
slug: el-rotulo
title: "El rótulo: brand kit, HUD and home"
area: 02-civilizations-and-world
destination: fight-for-la-roma
type: feature
risk: low
sprints_total: 3
stories_total: 8
underwritten_by: wave-2026-12
build_order: 41
---

# El rótulo: brand kit, HUD and home

## Why

The HUD and menus were built piece by piece, with no shared rules and little of the brand. This epic writes the rules down once and applies them: pictures before words, one job per color, and only pressable things look pressable.

**Plan:** [RTS polish plan](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-22-rts-polish-plan) (artifacts hub, private), approved by the owner on 2026-12-22.

## Sprints

- [Sprint 1 · Brand kit](sprint-1.md) (2 stories)
- [Sprint 2 · The HUD](sprint-2.md) (3 stories)
- [Sprint 3 · Home, setup, settings and pause](sprint-3.md) (3 stories)

## Notes

Client only, so saves keep loading. Needs [Que se lea](../que-se-lea/README.md) first.

Owner decisions, 2026-12-22:

- **Logo:** the brush lettering is the official logo. It exists only inside a flat picture (`landing/assets/roma-hero.webp`), so sprint 1 redraws it as a clean asset with a small version for the app icon.
- **Art:** design against Maqueta first. The owner plays both styles and has not chosen one, so the Classic switch stays. Interface assets (logo, icons, panels, crests) belong to neither style; unit and building pictures come from the active style through `ArtCatalog`. A separate pixel art session can then upgrade Classic without touching the interface.

Covers the clubs re-skin of setup and menus noted after the Maqueta epic. The owner closed #20 and #11 on 2026-12-22 and moved their open checks here. City depth (#34) should follow this epic, because it needs HUD room. Branch: `feat/el-rotulo-sN`.

## Readability checks moved here

From [#20](../complete-game-interfaces/README.md) and [#11](../readable-battlefield-hud/README.md), never run there. Run them on the new screens, after sprint 3:

- [ ] The owner accepts text size and contrast, with no clipped action, at their usual window and at the larger text sizes.
- [ ] The owner and two people who get no help try the [command tasks](../../../docs/interface-review/qa.md); record misclicks, unreadable labels and hesitation.
- [ ] Every order, warning and side can be understood without color alone and with the sound off.
- [ ] A downloaded public build passes both victory routes, save and resume, and replay.
- [ ] Ten-heuristic findings are recorded, and severe ones fixed or moved on purpose.

## Done means

Merged to `main`; public Web and macOS builds from the merged commit uploaded through the [public release runbook](../../../docs/release/public-release-runbook.md) and `npm run public:verify` passing; ES and EN; owner look in a real match. Then set `status: shipped` here and sync the board.
