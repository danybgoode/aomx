---
epic: pleito-de-vecindad
sprint: 2
title: "Real neighbours"
stories_total: 3
---

# Pleito de Vecindad: the auto-battler · Sprint 2: Real neighbours

**Status:** 🟦 In review

## Stories

### ✅ S2.1 Live ghosts

As a player, I fight boards other people actually built. Each round's board uploads once it's verified. Later runs face ghosts matched by round and strength, falling back to preset rivals. Ghosts show their colonia and a generated alias.

### ✅ S2.2 Chamba del día

As a player, I come back for today's fixed seed, where everyone gets the same shop rolls and events, and I see my colonia's leaderboard. Scores come from verified runs only.

### ✅ S2.3 Balance and share

As the owner, I see that no trait dominates: a bot balance report over 1,000 simulated runs keeps each trait's win rate inside an agreed band. As a player, I can replay a run and share it as a link, with a GIF clip on Web.

## Build notes

- S2.1 and S2.2 ship with #27 S2 (the same pocket service). On opening Pleito with a colonia chosen, the run asks the host for neighbours. If the host doesn't answer within 6 s, or the flag is off, the preset rivals play. After the run, the end screen offers "Today's chamba" and the "Neighborhood board", and every online run is sent to be checked.
- S2.1 and S2.2 released 2026-12-04 ([release record](../../../docs/release/pocket-services-release-2026-12-04.md)). S2.3 is built:
- `npm run pleito:balance` plays 1,000 seeded bot runs: the plain bot, plus one bot per trait that builds toward it. It writes [the balance report](../../../docs/pocket/pleito-balance.md). The proposed band is ±12 points from the plain bot, and CI runs it with `--check`. On 2026-12-04 every trait was inside it (plain 21%, traits 19–30%). The report also shows the bot reaches the Mirreyes bonus in only 2% of runs. That is a reachability finding, not a power one.
- A checked run returns a `run_id`. The end screen then offers **Share this run**, which copies the link or opens the phone's share sheet on Web. The link is a page on the host (`/v1/match/pocket/run/<id>`), in Spanish or English by the reader's language. It shows each round's street, the rival's street, the event and the result. The host re-checks the run before showing it.
- **Re-cut:** the GIF clip on Web moves to a later sprint. It needs frame capture and encoding inside the Web build, which is a separate piece of work.
