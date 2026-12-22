---
status: in-progress
phase: Verifying
slug: que-se-lea
title: "Que se lea: the RTS at a readable size"
area: 02-civilizations-and-world
destination: accessible-cross-platform-release
type: bug
risk: low
sprints_total: 1
stories_total: 4
underwritten_by: wave-2026-12
build_order: 40
---

# Que se lea: the RTS at a readable size

## Why

The owner's 2026-12-22 review found the RTS hard to read and easy to misclick. The macOS build ignores Retina scaling, so everything draws at half size; the command bar slides when a queue starts, so a second click hits another action; two home buttons only move keyboard focus; and explored ground is too dark to follow.

**Plan:** [RTS polish plan](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-22-rts-polish-plan) (artifacts hub, private), approved by the owner on 2026-12-22.

## Sprints

- [Sprint 1 · Size, buttons, home and fog](sprint-1.md) (4 stories)

## Notes

Client only: no rules or content change, so saves keep loading and the host stays as it is. Works the same in both art styles (Maqueta and Classic). The round sight shape changes the rules, so it waits for [Con permiso](../../01-core-play/con-permiso/README.md). The new look waits for [El rótulo](../el-rotulo/README.md). Branch: `feat/que-se-lea`.

## Done means

Merged to `main`; public Web and macOS builds from the merged commit uploaded through the [public release runbook](../../../docs/release/public-release-runbook.md) and `npm run public:verify` passing; the size checked in the exported Mac app, not only in the editor; ES and EN; owner look in a real match. Then set `status: shipped` here and sync the board.
