---
epic: del-cuarto-al-rooftop
sprint: 1
title: "The apartment"
stories_total: 3
---

# Del cuarto de azotea al rooftop: the meta and the idle layer · Sprint 1: The apartment

**Status:** 🟦 In review

## Stories

### ✅ S1.1 Four apartment stages

As a player, every finished match in any mode earns city experience, and my apartment moves through four stages with art and a running rent gag. Each stage unlocks pocket archetypes according to the canon's unlock age, never a stat boost.

### ✅ S1.2 Cosmetics and the collection

As a player, I earn board skins, token frames and apartment decor by playing, and I see them in a collection screen. Nothing is sold in this epic.

### ✅ S1.3 The quincena chest and prestige

As a regular, a weekly quincena chest gives cosmetics and decor. After stage IV I can reset to the rooftop room with a prestige badge.

## Build notes

- `game/pocket/depa.gd` holds the apartment in the profile's `extra.depa`, so it moves with "Copy my progress". A damaged or edited save is cleaned on load.
- The hub shows "Your place" above the modes. Its screen has the stage art, the rent gag, the wall, the people you've met, the quincena chest, moving out and the collection. The collection has 26 items: 4 street skins, 6 rings, 4 decor pieces and a poster for each of the 12 archetypes. Street skins and rings change how the Pleito street looks, nothing else.
- Pleito sends a `locked` list with practice runs. The host's verifier replays it, so **deploy the host before uploading the Pocket build**; an older host would quarantine those runs.
- Tests: `game/tests/depa_test.gd` (logic, the week boundary, the locked market and its checks), new hub checks in `pocket_client_test.gd`, and a host test that refuses a narrowed daily run.
