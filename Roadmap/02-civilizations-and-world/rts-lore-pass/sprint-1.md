---
epic: rts-lore-pass
sprint: 1
title: "Archetypes on the battlefield"
stories_total: 3
---

# RTS lore pass: archetypes, the city economy and the four-act campaign · Sprint 1: Archetypes on the battlefield

**Status:** ✅ Shipped 2026-12-21 · [PR #227](https://github.com/danybgoode/aomx/pull/227), [record](../../../docs/release/rts-lore-pass-s1-release-2026-12-21.md), owner playthrough owed · with [slice 45](../../SLICES.md#slice-45--workers-in-front-meeting-points-fields-that-replant)

## Stories

### ✅ S1.1 Units become archetypes

As a player, I command people, not unit classes: worker → Foráneo, scout/raider → Bicitaxista, light melee → Asambleísta, ranged → Godín, heavy → Mirrey, siege → Broker, and a new support → Barista. Names, sprites and plain rule text come from the canon, and buildings are renamed from it too.

### ✅ S1.2 Barks and faction cards

As a player, units talk back when I select or order them or use an ability. The faction picker becomes four cards with art, one verb and a plain rule each, instead of a stat line.

### ✅ S1.3 Raider and support roles

As a player, I have new jobs to do. The Bicitaxista steals cargo from workers and will ignore traffic once it exists, and the Barista heals. The AI trains and uses both.

## As built

- **Names:** the canon's `rts` and `buildings` entries name every unit and building, with a plain rule beside each joke. Command post → Vecindad, recruitment post → Cantina, depot → Bodega, housing → Rooftop room (Cuarto de azotea), registry → Notary (Notaría). "Worker" and "fighter" stay as plain role words in instructions. Classic now draws the canon sprites too.
- **Barks:** a text bubble over the unit on select, order, ability and defeat, from the canon lines, one at a time; none in replays. No recorded voices in the RTS yet.
- **Bicitaxista:** trained at the Cantina; takes up to 3 cargo from an enemy worker, rides home at half speed and goes back for more. Ignoring traffic waits for sprint 2, when traffic exists.
- **Barista:** heals 2 health every 2 seconds to the most hurt person within 3 tiles; does not fight.
- **AI:** trains one Barista and, later in the match, one Bicitaxista, on every level.
