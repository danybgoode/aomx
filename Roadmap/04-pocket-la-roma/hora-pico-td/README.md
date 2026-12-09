---
status: in-progress
phase: Building
slug: hora-pico-td
title: "Hora Pico: defend your flat (roguelite tower defense)"
area: 04-pocket-la-roma
destination: pocket-la-roma
type: feature
risk: medium
sprints_total: 2
stories_total: 5
underwritten_by: wave-2026-11
build_order: 32
---

# Hora Pico: defend your flat (roguelite tower defense)

## Why

Streets and traffic make natural tower-defense paths. Gentrification arrives in waves (Airbnb hosts, valets, brokers, El Desarrollador) down real CDMX streets, and you hold the intersections with taquerías, marches and bicitaxis. After each wave you pick one card. It's quick to build, plays with one thumb, and uses the shared canon and pocket services.

**Plan:** [La Roma, reimagined](../../00-ideas/seeds/la-roma-reimagined.md) · **Design:** [review and pocket prototype](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-11-26-mobile-reimagined) (artifacts hub, private) · **Canon:** `game/content/canon.v1.json` (from #26)

## Sprints

- [Sprint 1 · Defend your flat](sprint-1.md) (3 stories)
- [Sprint 2 · Roguelite and daily](sprint-2.md) (2 stories)

## Notes

Needs #26 and #27. Map paths come from the existing CDMX geography data. Branch: `feat/hora-pico-td` (add `-sN` per sprint if useful). The builder may re-cut later sprints once an earlier one ships; record the re-cut here.

**Re-cut (2026-12-04):** `content/geography` holds names and authored-map references only, with no street geometry, so the three streets are authored, stylized blocks in `game/content/hora_pico.v1.json`. Each one points to a listed colonia (Roma Norte, Doctores, Narvarte). Street names mix real and spoofed ones, approved by the owner: Álvaro Hipstersson, Dr. Lavista, Petén, Tenochtitianguis, Masarych and Vasca de Quiroga. The run modifiers are called triques. Sprint 1 also chose these defaults:

- You build between waves, and each wave then plays out. That keeps it one-thumb and makes every run replayable and checkable, like Pleito.
- City events come from the canon's `hora_pico` effects. Events that change nothing on the street (healing, free rerolls) don't come up.
- Balance: the plain mixing bot holds tier I streets 70–87% of the time, tier II 60–65% and Santa Fe (tier III) about 30%. A bot that only hires the cheapest neighbor never wins. `hora_pico_test.gd` keeps each tier inside its own band: 50–92%, 30–80% and 15–65%.

## Done means

**Both sprints released 2026-12-04** as `pocket-90f4a783d972` with host `90f4a78`, recorded in [the Hora Pico release record](../../../docs/release/hora-pico-release-2026-12-04.md). Owner read-through and a phone check remain.

Merged to `main`; La Roma Pocket Web built from the merged commit, uploaded and verified live on iPhone Safari and Android Chrome; the match host redeployed when `src/pocket/` or migrations changed; ES and EN; every run emits `match_started` / `match_completed` with its `mode`; owner read-through (D3). Then set `status: shipped` here and sync the board.
