---
status: in-progress
phase: Building
slug: la-mudanza
title: "La Mudanza: the packing puzzle with a renovation meta"
area: 04-pocket-la-roma
destination: pocket-la-roma
type: feature
risk: medium
sprints_total: 2
stories_total: 5
underwritten_by: wave-2026-11
build_order: 37
---

# La Mudanza: the packing puzzle with a renovation meta

## Why

Puzzle is the biggest-earning category on phones, and moving house in this city is a puzzle already. You pack the moving boxes, then renovate the block with the stars you earn. The joke is that you're the gentrifier. It reaches the widest casual audience the canon can attract.

**Plan:** [La Roma, reimagined](../../00-ideas/seeds/la-roma-reimagined.md) · **Design:** [review and pocket prototype](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-11-26-mobile-reimagined) (artifacts hub, private) · **Canon:** `game/content/canon.v1.json` (from #26)

## Sprints

- [Sprint 1 · Pack and renovate](sprint-1.md) (3 stories)
- [Sprint 2 · Endless boxes](sprint-2.md) (2 stories)

## Notes

Needs #26 and #27. Monetization follows D8 (default: no ads, no paid lives). Branch: `feat/la-mudanza` (add `-sN` per sprint if useful). The builder may re-cut later sprints once an earlier one ships; record the re-cut here.

## Progress

- 2026-12-09 · Sprint 1 live: PR #157 (`14c9811`), Pocket `pocket-14c981120acc` (itch build #2651179). [Release record](../../../docs/release/la-mudanza-s1-release-2026-12-09.md). Still open for sprint 1: phones and the owner read-through (D3).
- 2026-12-09 · Sprint 2 live: PR #159 (`c7ea8ab`), Pocket `pocket-c7ea8ab01c00` (itch build #2651644), [release record](../../../docs/release/la-mudanza-s2-release-2026-12-09.md). 560 curated levels with a review tool, this week's move, earned boosters. Decision: no lives (D8 default: nothing paid, and unpaid lives only add waiting).

- Both sprints are live. To close the epic: physical iPhone and Android checks, and the owner read-through (D3). Then `status: shipped`.

## Done means

Merged to `main`; La Roma Pocket Web built from the merged commit, uploaded and verified live on iPhone Safari and Android Chrome; the match host redeployed when `src/pocket/` or migrations changed; ES and EN; every run emits `match_started` / `match_completed` with its `mode`; owner read-through (D3). Then set `status: shipped` here and sync the board.
