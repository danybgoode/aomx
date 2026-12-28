---
epic: rts-city-depth
sprint: 1
title: "Verbs"
stories_total: 2
---

# RTS city depth: faction verbs, city events and a contested Cibeles · Sprint 1: Verbs

**Status:** ✅ Live 2026-12-27 ([record](../../../docs/release/rts-city-depth-release-2026-12-27.md)), awaiting the owner read-through

## Stories

### S1.1 Faction verbs ✅

As a player, each faction plays differently. Oaxaqueños have Tequio, where shared builds go superlinear. Veracruzanos have Bocinas, a placed area claim that spreads and buffs. Poblanos have Talavera walls and Mole, a long-cooking timed buff. Regios have dollarized Varos, an exchange rate that swings so they can bank and convert. The AI uses all four, and the scenario report keeps faction win rates in a band.

### S1.2 Archetype verbs ✅

As a player, my units have tricks. The Godín's Junta stuns a group. The Asambleísta's march blocks a road for 20 seconds. The Mirrey's tarjetazo buys a neutral building but needs a valet parking spot. The Broker converts a building with a mixed-use render. The AI uses each one.

## As built

- **Club verbs.** Oaxaqueños build faster together (two like three, three like six). Poblanos get the Talavera wall (up to 4; people within 2 tiles take 1 less damage) and Mole (cooks 60 s, serves 45 s). Veracruzanos get the speaker wall (up to 2; fighters in earshot hit faster, reach grows with time). Regios buy and sell dollars at a price that moves every 15 s, the same for everyone.
- **Street tricks.** Junta (stuns a group 3 s), Plantón (closes an avenue 20 s; Bicitaxistas slip through), Tarjetazo (a Mirrey buys an empty building for 18 Varos once he is parked on its valet spot) and Render (a Broker takes an enemy building in 12 s for 14 Varos; one hit cancels it).
- **Empty buildings** stand on every map, mirrored for both corners.
- **Tuning.** Regio fighters no longer cost extra. Veracruzano workers fill up more slowly and their fighters cost 2 more Varos. `npm run club:balance` plays 144 rival matches and fails outside 30 to 70%; it runs in CI.
- Two older rival bugs went with it: refused orders at a full Cibeles, and training into a full line.
- Rules `skirmish-17`, content `la-roma-world-11`. Older saves and replays do not load.
