---
epic: pleito-de-vecindad
sprint: 2
title: "Real neighbours"
stories_total: 3
---

# Pleito de Vecindad: the auto-battler · Sprint 2: Real neighbours

**Status:** 🟨 In progress

## Stories

### ✅ S2.1 Live ghosts

As a player, I fight boards other people actually built. Each round's board uploads once it's verified. Later runs face ghosts matched by round and strength, falling back to preset rivals. Ghosts show their colonia and a generated alias.

### ✅ S2.2 Chamba del día

As a player, I come back for today's fixed seed, where everyone gets the same shop rolls and events, and I see my colonia's leaderboard. Scores come from verified runs only.

### S2.3 Balance and share

As the owner, I see that no trait dominates: a bot balance report over 1,000 simulated runs keeps each trait's win rate inside an agreed band. As a player, I can replay a run and share it as a link, with a GIF clip on Web.

## Build notes

- S2.1 and S2.2 ship with #27 S2 (the same pocket service). On opening Pleito with a colonia chosen, the run asks the host for neighbours. If the host doesn't answer within 6 s, or the flag is off, the preset rivals play. After the run, the end screen offers "Today's chamba" and the "Neighborhood board", and every online run is sent to be checked.
- S2.1 and S2.2 released 2026-12-04 ([release record](../../../docs/release/pocket-services-release-2026-12-04.md)). S2.3 (balance report and sharing) is next.
