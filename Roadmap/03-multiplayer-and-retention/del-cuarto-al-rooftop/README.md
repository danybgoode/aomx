---
status: in-progress
phase: Building
slug: del-cuarto-al-rooftop
title: "Del cuarto de azotea al rooftop: the meta and the idle layer"
area: 03-multiplayer-and-retention
destination: reasons-to-return
type: feature
risk: medium
sprints_total: 2
stories_total: 5
underwritten_by: wave-2026-11
build_order: 30
---

# Del cuarto de azotea al rooftop: the meta and the idle layer

## Why

Nothing in the game today brings a player back tomorrow, yet the North Star is returning commanders. Your own lore line already describes the progression: the character didn't change, their rent did. A persistent apartment moves from a rooftop room through a shared flat and a Narvarte flat to a rooftop bar with reservations. It's fed by every mode, it unlocks archetypes and cosmetics but never stat power, and it adds an idle tycoon layer for quick check-ins. This replaces a standalone 4X/tycoon game.

**Plan:** [La Roma, reimagined](../../00-ideas/seeds/la-roma-reimagined.md) · **Design:** [review and pocket prototype](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-11-26-mobile-reimagined) (artifacts hub, private) · **Canon:** `game/content/canon.v1.json` (from #26)

## Sprints

- [Sprint 1 · The apartment](sprint-1.md) (3 stories)
- [Sprint 2 · The idle layer](sprint-2.md) (2 stories)

## Notes

Needs #27. Rewards from the RTS arrive through the profile on Web; native RTS builds are out of scope. Branch: `feat/del-cuarto-al-rooftop` (add `-sN` per sprint if useful). The builder may re-cut later sprints once an earlier one ships; record the re-cut here.

**Re-cut (2026-12-04):** RTS matches don't feed the apartment yet. The RTS and Pocket are separate itch pages, so the RTS can't reach the Pocket profile without an account or a shared store, and the epic already rules out native RTS builds. The apartment counts finished matches in every Pocket mode; RTS rewards move to #36, which brings shared identity through colonias. Sprint 1 also chose these defaults:

- Stages follow city experience: 10 per finished match, plus 10 for a win and 5 for the daily. The thresholds are 0, 60, 180 and 400.
- An archetype unlocks at the stage that matches its canon `unlock_age`. People you haven't met stay out of your Pleito market, and that list is part of the checked recording. The daily always has everyone, and the host refuses a daily run that narrows the market. A bot run with only the first age's people wins as often as one with everyone (33% against 31% over 600 seeds), so an unlock adds variety, not strength.
- The quincena chest opens once a week, Monday to Monday in Mexico City, from the Narvarte flat (stage III) on, as in the prototype. Each chest holds one item you don't own yet.
- Moving out from the rooftop bar resets the stage only. You keep your collection, a moving-day ring and everyone you've met.

**Both sprints released 2026-12-04** as `pocket-c35a71a0555b` with host `c35a71a`, recorded in [the apartment release record](../../../docs/release/apartment-release-2026-12-04.md). Owner read-through and a phone check remain.

## Done means

Merged to `main`; shipped in every client it touches (Pocket Web, and the RTS builds where noted) from the merged commit and verified live; host redeployed when the server changed; ES and EN; owner read-through. Then set `status: shipped` here and sync the board.
