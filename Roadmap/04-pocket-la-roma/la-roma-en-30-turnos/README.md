---
status: in-progress
phase: Shaping
slug: la-roma-en-30-turnos
title: "La Roma en 30 Turnos: the micro turn-based 4X"
area: 04-pocket-la-roma
destination: pocket-la-roma
type: feature
risk: medium
sprints_total: 2
stories_total: 5
underwritten_by: wave-2026-11
build_order: 36
---

# La Roma en 30 Turnos: the micro turn-based 4X

## Why

This is the closest translation of the RTS for strategy fans on phones, and it stays playable on a bus. A hex map of CDMX where each colonia is a city, 30-turn games, and the four factions, ages and resources carried over almost as-is. It can be played pass-and-play or asynchronously with friends through room codes.

**Plan:** [La Roma, reimagined](../../00-ideas/seeds/la-roma-reimagined.md) · **Design:** [review and pocket prototype](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-11-26-mobile-reimagined) (artifacts hub, private) · **Canon:** `game/content/canon.v1.json` (from #26)

## Sprints

- [Sprint 1 · Turn-based CDMX](sprint-1.md) (3 stories)
- [Sprint 2 · Play with friends](sprint-2.md) (2 stories)

## Notes

Needs #26 and #27. Reuses the geography data and the private-room codes on the match host. Branch: `feat/la-roma-en-30-turnos` (add `-sN` per sprint if useful). The builder may re-cut later sprints once an earlier one ships; record the re-cut here.

## Re-cut and decisions (2026-12-04)

- **The map.** A 7 × 9 hex map, odd rows shifted half a hex. Terrain (park, market, building site, offices, empty lot, Periférico) gives the four RTS resources; colonia names come from `colonias.v1.json`. No real geometry, the same rule as the RTS map.
- **Fair starts.** Every capital gets the same ring of terrain, and every seat gets its own free colonias at the same distances, nearer to it than to any rival. Moving first is still worth something, so each later seat starts with 6 more Comida, Materiales and Varos per seat after the first (`catch_up`).
- **Factions keep their RTS verbs.** Regios: 1 more Varo per colonia and they can buy free colonias. Poblanos: tougher colonias that hit back harder and grow for half the Materiales. Oaxaqueños: tequio, growth costs 30% less Comida. Veracruzanos: one more hex of movement and 2-for-1 trades, at 1 more Varo per hire (their RTS combat cost).
- **Ages and cards from the canon.** The four canon ages with their rent and hiring limits; every age-up offers two of six cards taken from the canon's class and faction traits.
- **Rival levels.** Learner plays cautiously on 80% income; Standard grows, ages up on a schedule and attacks; Challenger also trades toward the next age, focuses hits and picks cards, and gets a small bonus every turn. The setup screen says so.
- **Balance (bot runs, 160 games per row).** Seat 0's win rate against equal rivals: 46% with one rival, 28% with two, 36% with three (fair shares 50/33/25). Each faction wins 20–40% of the games it's in, except Veracruzanos one-on-one at about 65%. `turnos_test.gd` keeps the three rival levels in order (Standard player against two of each: about 75%, 33%, 5%).
- **Sprint 2 needs the host.** Sprint 1 is offline and needs no host deploy. Sprint 2 adds pass-the-phone and rooms on the match host, behind `pocket.turnos_enabled`, with migration 008 (see [sprint 2](sprint-2.md)).

## Done means

**Sprint 1 released 2026-12-04** as `pocket-f0af10891fda`, recorded in [the 30 Turnos release record](../../../docs/release/turnos-s1-release-2026-12-04.md). Sprint 2 (pass-and-play and async rooms), the owner read-through and a phone check remain. **Sprint 2 released 2026-12-05** with host `6318a9c` and `pocket-6318a9cb21c6`, recorded in [the rooms release record](../../../docs/release/turnos-s2-release-2026-12-05.md). The owner read-through and phone checks (including two phones in one room) remain.

Merged to `main`; La Roma Pocket Web built from the merged commit, uploaded and verified live on iPhone Safari and Android Chrome; the match host redeployed when `src/pocket/` or migrations changed; ES and EN; every run emits `match_started` / `match_completed` with its `mode`; owner read-through (D3). Then set `status: shipped` here and sync the board.
