---
epic: la-roma-en-30-turnos
sprint: 1
title: "Turn-based CDMX"
stories_total: 3
---

# La Roma en 30 Turnos: the micro turn-based 4X · Sprint 1: Turn-based CDMX

**Status:** 🟦 In review

## Stories

### ✅ S1.1 A hex map of the city

As a player, I expand across a seeded hex map built from the geography data, with colonias as cities, terrain and the four resources.

### ✅ S1.2 Expand and out-plan

As a player, I grow cities and recruit archetypes. Ages advance through a tech tree with age-up cards from the canon, each city pays rent, and I win on score after 30 turns or by conquest.

### ✅ S1.3 AI rivals

As a solo player, I face three AI levels that use the factions' verbs.

## Build notes

- `game/pocket/turnos/`: `game.gd` holds the map, the moves, combat, ages, income, the recording and `verify`; `ai.gd` is the rival brain at three levels (it never rolls dice); `bot.gd` plays the human seat for tests; `board.gd` and `turnos.gd` are the screen.
- One order per colonia per turn: grow it or hire someone. People walk one hex (two for fast ones), hit next door, or from two hexes away if they're ranged. Knock a colonia down and walk in to take it.
- Win on score after 30 turns, or early by holding every capital. Losing your last colonia ends the game.
- Every game reports `match_started` and `match_completed` with `mode: turnos` and feeds the apartment (#29).
- The game is offline in this sprint, so it needs no host deploy.
