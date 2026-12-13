---
status: scaffolded
phase: Shaping
slug: semestres-y-colonias
title: "Semestres y colonias: seasons, clans and sharing"
area: 03-multiplayer-and-retention
destination: reasons-to-return
type: feature
risk: high
sprints_total: 2
stories_total: 6
underwritten_by: wave-2026-11
build_order: 38
---

# Semestres y colonias: seasons, clans and sharing

## Why

The top-grossing games run on seasons, and creators run on clips. A Semestre brings a new district, two archetypes and a free Pase de quincena. Colonias are clans with no free text, competing in a weekend fight for Cibeles across every mode. Replays from the RTS, Pleito and Bronca become shareable links.

**Plan:** [La Roma, reimagined](../../00-ideas/seeds/la-roma-reimagined.md) · **Design:** [review and pocket prototype](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-11-26-mobile-reimagined) (artifacts hub, private) · **Canon:** `game/content/canon.v1.json` (from #26)

## Sprints

- [Sprint 1 · Semestres](sprint-1.md) (3 stories)
- [Sprint 2 · Colonias and sharing](sprint-2.md) (3 stories)

## Notes

Needs #29, plus at least two pocket modes shipped. The paid pass track waits for #37. Branch: `feat/semestres-y-colonias` (add `-sN` per sprint if useful). The builder may re-cut later sprints once an earlier one ships; record the re-cut here.

**Re-cut 2026-12-13:** the weekly fight for Cibeles (colonia standings across modes) shipped early as [slice 36](../../SLICES.md#slice-36--the-fight-for-cibeles-from-38), with the board and a showing-up reward (slices 33–37). Sprint 2 keeps colonia membership screens and sharing.

## Done means

Merged to `main`; shipped in every client it touches (Pocket Web, and the RTS builds where noted) from the merged commit and verified live; host redeployed when the server changed; ES and EN; owner read-through. Then set `status: shipped` here and sync the board.
