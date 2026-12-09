---
status: in-progress
phase: Building
slug: la-roma-canon
title: "The La Roma canon: archetypes, traits, events and voice"
area: 02-civilizations-and-world
destination: fight-for-la-roma
type: feature
risk: medium
sprints_total: 2
stories_total: 5
underwritten_by: wave-2026-11
build_order: 27
---

# The La Roma canon: archetypes, traits, events and voice

## Why

Every mode in this wave, the RTS and all five pocket games, tells the same jokes. One canon file holds the archetypes, traits, city events, ages, rent curve, rival names, barks and art, and every mode reads its rules from it. Without it, each mode reinvents the lore and they drift apart. The satire targets urban archetypes and the gentrification machine. Factions stay playful strategies and never become claims about real regional people.

**Plan:** [La Roma, reimagined](../../00-ideas/seeds/la-roma-reimagined.md) · **Design:** [review and pocket prototype](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-11-26-mobile-reimagined) (artifacts hub, private) · **Canon:** `game/content/canon.v1.json` (from #26)

## Sprints

- [Sprint 1 · The canon file and its voice](sprint-1.md) (3 stories)
- [Sprint 2 · Archetype art](sprint-2.md) (2 stories)

## Notes

Prerequisite for #28 onward. The art sprint can start once the S1.1 roster is frozen. Branch: `feat/la-roma-canon` (add `-sN` per sprint if useful). The builder may re-cut later sprints once an earlier one ships; record the re-cut here.

**Released 2026-12-04** in the RTS as `public-3d99f465659a`, recorded in [the wave release record](../../../docs/release/reimagined-wave-release-2026-12-04.md). The Pocket build that loads it went live the same day as `pocket-3d99f465659a`. Still open before `shipped`: the owner read-through of the roster and barks (D3).

## Done means

Merged to `main`; canon validator in `npm test`; the RTS and the Pocket shell both load the canon in a released build (#25 or #27, whichever ships first); ES and EN; owner cultural read-through of the roster and barks (D3). Then set `status: shipped` here and sync the board.
