---
epic: hora-pico-td
sprint: 1
title: "Defend your flat"
stories_total: 3
---

# Hora Pico: defend your flat (roguelite tower defense) · Sprint 1: Defend your flat

**Status:** 🟦 In review

## Stories

### ✅ S1.1 Streets as paths

As a player, I defend a real-feeling block. Three maps (Roma, Doctores, Narvarte) come from `content/geography`, with intersections as build slots, and wave and tower logic run in a deterministic simulation.

### ✅ S1.2 Defenders and waves

As a player, my neighbours are the defence. Taquero splash, Asambleísta march slow, Bicitaxi intercept, Godín ranged and Barista buff come from the canon. Waves of Airbnb hosts, valets, Mirreyes and brokers end in a boss, and rush-hour waves change the pace.

### ✅ S1.3 A card after every wave

As a player, I choose one of three cards after each wave (defender upgrades or city events) across a 10-wave run. The run earns meta rewards and emits funnel events.

## Build notes

- `game/pocket/hora_pico/`: `wave.gd` is the fixed-tick wave (100 ms, whole numbers), `run.gd` holds ten waves, the economy, cards, the recording and `verify`, `bot.gd` is the test and balance player, and `field.gd` and `hora_pico.gd` are the screen.
- Defenders: Taquero splash, Asambleísta march slow, Bicitaxista intercept (double damage on fast gentrifiers), Godín ranged and Barista boost. Their stats come from the canon. Gentrifiers: Airbnb hosts, valets, Mirreyes and brokers, with El Casero at wave 5 and El Desarrollador at wave 10.
- Every run reports `match_started` and `match_completed` with `mode: hora_pico` and feeds the apartment (#29).
- The run is offline in this sprint. Server checking and the daily come with sprint 2, which needs a host deploy.
