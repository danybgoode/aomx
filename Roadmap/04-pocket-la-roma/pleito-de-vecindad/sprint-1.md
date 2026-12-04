---
epic: pleito-de-vecindad
sprint: 1
title: "The run"
stories_total: 4
---

# Pleito de Vecindad: the auto-battler · Sprint 1: The run

**Status:** 🟦 In review

## Stories

### ✅ S1.1 A deterministic street fight

As a player, I watch a fight I can trust and replay. `game/pocket/pleito/battle.gd` is a fixed-tick integer simulation covering targeting, movement, range and canon abilities (stun, splash, heal, back-line jump, aura). Traits and the round's event apply to both sides the same way. Done when headless tests and a cross-platform hash test pass.

### ✅ S1.2 Tianguis, bench, merges and board

As a player, I build my crew with one thumb. The shop's odds depend on the age, re-rolls cost 1 Varo, three copies merge into ★★ and ★★★, the board cap grows each round, and selling refunds the cost. A traits panel shows the plain rule for each trait. Everything works with taps; drag is optional.

### ✅ S1.3 The street economy

As a player, money is the strategy. Income is a base plus a win bonus, plus the Tanda (1 per 5 Varos saved, max 2), the Contadora's quincena, and the Mirreyes' tarjetazo on wins, minus rent of 0/1/2/3 by age. Events like Quincena (+3) and Subió la renta change it. An income breakdown shows after every round. The Depósito (10 lives) ends the run.

### ✅ S1.4 Six rounds and a boss

As a player, a run is a story: 6 rounds across the four ages, rival boards named from the canon, and El Desarrollador as the boss with a unique ability. It has win and lose screens, barks, hit feedback and 1× / 2× speed. A full run takes 6–8 minutes and counts as a completed match.

## Builder notes · 2026-12-04

- `battle.gd` is whole-number, 50 ms ticks; `run.gd` records every action, so a run replays from its seed. Hashes are pinned in `tests/fixtures/pleito-hashes.v1.json`; change them only together with `RULES_VERSION`.
- **Re-cut:** El Casero (the Landlord) is a mid-run boss in round 4, because the canon has two bosses and the run needed a beat before the end.
- A greedy bot that pairs and places sensibly wins about 3 runs in 10; a careless one about 1 in 13. Nearly every run reaches the final boss, so nearly every run counts as finished.
