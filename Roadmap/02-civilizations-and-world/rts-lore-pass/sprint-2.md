---
epic: rts-lore-pass
sprint: 2
title: "The city economy"
stories_total: 3
---

# RTS lore pass: archetypes, the city economy and the four-act campaign · Sprint 2: The city economy

**Status:** ✅ Shipped 2026-12-21 · [PR #230](https://github.com/danybgoode/aomx/pull/230), [record](../../../docs/release/rts-lore-pass-s2-release-2026-12-21.md), owner playthrough owed

## Stories

### ✅ S2.1 Renta

As a player, gentrification squeezes me. Each building has upkeep that rises with every age, and Terrenos reduce it. The HUD shows what's due, and the AI budgets for it.

### ✅ S2.2 The quincena and rush hour

As a player, time of day matters. From Edad Godín, income pulses every 90 seconds. Avenues slow to half speed during a visible rush-hour timer, and Metro stations let a garrison travel between them.

### ✅ S2.3 Age-up choice cards

As a player, each age-up is a choice between two cards, for example Fotocopias (techs −30%) or Aguas locas (+speed, −accuracy). Each card has a measurable effect, and the AI picks too.

## As built

Numbers live in `game/content/skirmish.v1.json` (`city` and `ages.cards`); text and jokes in the canon.

- **One city clock, 90 seconds.** Payday lands halfway (:45), rent at the end. The HUD shows both countdowns, and the rent turns red when you're behind.
- **Rent:** (finished buildings except the Vecindad − 1 per 8 Terrenos held) × 0/1/2/3 Varos by age. If you can't cover it, you pay what you have and recruiting, research and ages run at half speed until a full payment.
- **Payday:** from Edad Godín, 2 Varos per worker.
- **Rush hour:** once anyone reaches Edad Godín, avenues run at half speed for 20 seconds from each payday, for everyone except the Bicitaxista. Cars show it on the avenues you can see.
- **Metro:** two stations per map, open to each side from its Edad Godín. The ride takes 4 seconds, riders can't be hit and still count as population, and a rival sees nobody on the way.
- **Cards:** Universitaria: Fotocopias (research −30%) or Aguas locas (walk 25% faster, 1 attack in 5 misses). Godín: Vales de despensa (+2 Comida per worker each payday) or Horas extra (recruiting 30% faster). Gentrificación: Renta congelada (rent −50%) or Caseta de vigilancia (+2 building armor).
- **AI:** saves for rent in the last 20 seconds, picks its card by opening, army and building count, and rides the Metro when it beats walking by 12 tiles.
- **Versions:** `skirmish-15`, `la-roma-world-9`, command schema 5, state schema 10. Earlier saves and replays stop loading.
