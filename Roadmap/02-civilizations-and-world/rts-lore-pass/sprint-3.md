---
epic: rts-lore-pass
sprint: 3
title: "De la caguama al maridaje"
stories_total: 1
---

# RTS lore pass: archetypes, the city economy and the four-act campaign · Sprint 3: De la caguama al maridaje

**Status:** ✅ Shipped 2026-12-21 · [PR #232](https://github.com/danybgoode/aomx/pull/232) · `public-0cadd50807c3` · [record](../../../docs/release/rts-lore-pass-s3-release-2026-12-21.md)

## Stories

### S3.1 The four-act campaign

As a player, the campaign tells the story from your lore draft: one mission per age, each with a twist rule (Hora pico, a march, a rent hike, then El Desarrollador). Story cards quote the lore, and the old tutorial checklist folds into Act I. Includes the public release.

## As built (2026-12-21)

- `game/content/campaign.v2.json` replaces the first chapter. Every act has a story card (quote, narration and stamp from the landing page's ages), a twist with its rule in plain words, up to five goals and a closing line. The match waits behind the card.
- **I · Origins** (Copilco): the old lessons, with rush hour and the Metro from the first day.
- **II · Awakening** (Narvarte): a march fills the avenues 30 of every 90 seconds. Asambleístas hit 50% harder; everyone else crosses at half speed, except Bicitaxistas. The center opens at 4:00.
- **III · The fall** (La Roma): both sides start in the University Age. After every rent day each building costs 1 Varo more.
- **IV · Final boss** (La Roma, medium): both sides start in the Godín Age. El Desarrollador arrives at 5:00 with 300 health, walks to the nearest building and every 6 seconds does 8 damage to buildings and 2 to people within 2 tiles. He leaves the Vecindad for last. Beating him, after reaching the last age, ends the campaign.
- Winning the whole match finishes any act.
- Twists exist only inside a mission, so the rules and content versions stay (`skirmish-15`, `la-roma-world-9`): ordinary saves still load, saves from the middle of an old campaign mission don't.
- Finishing the old chapter's two lessons counts as Act I. The funnel accepts both chapters' mission ids; only the last mission of each is a full match.
- Alert rings on the board are diamonds now, like every other mark.
