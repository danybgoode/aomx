---
epic: hora-pico-td
sprint: 2
title: "Roguelite and daily"
stories_total: 2
---

# Hora Pico: defend your flat (roguelite tower defense) · Sprint 2: Roguelite and daily

**Status:** 🟦 In review

## Stories

### ✅ S2.1 Chachivaches and more districts

As a returning player, run modifiers (chachivaches) and three more districts (Polanco, Tepito, Santa Fe) with difficulty tiers keep runs different.

### ✅ S2.2 The daily seed

As a competitor, I play the same daily seed as everyone else and rank on my colonia's verified leaderboard.

## Build notes

- Chachivaches: every run starts by choosing one of two, dealt from the seed: Grandma's Tupperware, a hand truck, a Bluetooth speaker, a thermos of café de olla, the good water jug or a Metro card. The choice is part of the recording.
- Three more streets with difficulty tiers: Tepito and Polanco (tier II) and Santa Fe (tier III). Each has its own ground and props. Holding a street opens the next tier, which is saved in the profile. The mixing bot holds tier I streets 70–87% of the time, tier II 60–65% and tier III 30%. `hora_pico_test.gd` holds each tier to its band.
- Today's rush hour: the pocket service deals one street and seed per Mexico City day (`map` in the start answer). It verifies runs with the same headless Godot (`verify_cli.gd` now handles both modes) and ranks them on Hora Pico's own colonia board. A daily run on another street is refused. Practice runs stay on the device, and Hora Pico has no share page. Rules are `hora-pico-2`.
- The colonia picker and the neighborhood board moved to `game/pocket/neighborhood.gd`, shared by Pleito and Hora Pico.
- Live needs: the host deployed from this commit **before** the Pocket upload, and the flag `pocket.hora_pico_enabled` switched on. Until both, the daily button answers "the neighborhood didn't answer" and the mode plays offline.
