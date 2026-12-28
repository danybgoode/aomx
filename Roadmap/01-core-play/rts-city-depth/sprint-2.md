---
epic: rts-city-depth
sprint: 2
title: "The city fights back"
stories_total: 2
---

# RTS city depth: faction verbs, city events and a contested Cibeles · Sprint 2: The city fights back

**Status:** ✅ Live 2026-12-27 ([record](../../../docs/release/rts-city-depth-release-2026-12-27.md)), awaiting the owner read-through

## Stories

### S2.1 City events with counterplay ✅

As a player, the city interrupts the war fairly. Marcha en Reforma, Lluvia de las 5, Obra eterna and Se fue la luz are announced 20 seconds ahead, apply to everyone, and can be toggled off in setup.

### S2.2 Cibeles control and plusvalía ✅

As a player, holding Cibeles is a fight. Holding it gives vision at 30 seconds, extra Varos at 60 and the win at 120, and only fighters can hold. My buildings spread plusvalía that flips neutral blocks, and enemy buildings inside it lose pop cap. The AI contests both. Includes the public release.

## As built

- **Events.** One every 2 minutes from 3:20, announced 20 seconds ahead, 30 seconds long, the same for both sides. The seed picks the order and no event repeats until all four have come. March: avenues at half speed and Asambleístas hit 50% harder. Rain: shooters reach one tile less. Roadworks: everyone 25% slower and 1 less damage per hit. Blackout: Godínez at half damage, speakers silent. On by default in solo and in online rooms, off in the campaign, with a remembered switch in setup.
- **Cibeles.** View at 30 s, 1 Varo every 2 s from 60 s, win at 120 s (it was 75 s). A fight stops the clock instead of resetting it. An empty or enemy-held center runs the hold back three times as fast. Only fighters count, as before.
- **Plusvalía.** Two more buildings than your rival within 6 tiles makes the block yours; after 60 s its empty building is too. A rooftop room inside a rival block fits 2 people, not 4.
- **The rival** builds rooms next to empty buildings and comes for Cibeles early when you are holding it. The easy one does neither.
- Measured over 144 rival matches: wins from 35 to 61% per club, 76 endings by Vecindad and 68 by Cibeles, no draws and no refused orders.
