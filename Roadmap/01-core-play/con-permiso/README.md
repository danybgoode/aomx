---
status: in-progress
phase: Building
slug: con-permiso
title: "Con permiso: units give way and small boards get room"
area: 01-core-play
destination: complete-solo-battle
type: feature
risk: high
sprints_total: 2
stories_total: 4
underwritten_by: wave-2026-12
build_order: 42
---

# Con permiso: units give way and small boards get room

## Why

On the small boards units spend almost half their walking time held up. In a scratch test a bigger board alone barely helped (48% to 45% on Narvarte); letting friends give way cut it to 14%. The small boards also place both bases in one part of the map, so there is little to scout.

**Plan:** [RTS polish plan](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-22-rts-polish-plan) (artifacts hub, private), approved by the owner on 2026-12-22.

## Sprints

- [Sprint 1 · Friends give way, sight is round](sprint-1.md) (2 stories)
- [Sprint 2 · Three small boards at 40×40](sprint-2.md) (2 stories)

## Notes

Changes the rules, so versions go up, the host deploys first and older RTS saves stop loading. The owner accepted that on 2026-12-22. In the same test the scripted beginner lost every finished match on 40×40 boards, so sprint 2 includes balance. Independent of [El rótulo](../../02-civilizations-and-world/el-rotulo/README.md), which goes first by the owner's order. Branch: `feat/con-permiso-sN`.

## Done means

Merged to `main`; public Web and macOS builds from the merged commit uploaded through the [public release runbook](../../../docs/release/public-release-runbook.md) and `npm run public:verify` passing; the match host redeployed first on the same rules and content versions; ES and EN; owner look in a real match. Then set `status: shipped` here and sync the board.
