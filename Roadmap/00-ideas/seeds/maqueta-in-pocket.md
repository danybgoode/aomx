---
title: "Maqueta art in La Roma Pocket"
slug: maqueta-in-pocket
status: scaffolded
area: "04"
type: feature
appetite: S
underwritten_by: wave-2026-12
risk: low
epic: "04-pocket-la-roma/maqueta-in-pocket"
build_order: 2
updated: 2026-12-09
intent_ask: verbatim
hypothesis: "We believe Maqueta art in Pocket will make its five games read as one world with the RTS, because the same cast, cards and icons appear everywhere. We'll know when the owner keeps Maqueta on after playing each game."
persona: "Phone players of La Roma Pocket"
grounded: false
grounded_reason: "Pocket events are still test-tagged (D5), so no North Star input can be read; the owner funded the cascade after approving the RTS release."
target_metric: "Owner keeps Maqueta on after a pass through every Pocket game"
target_from: null
target_to: null
read_date: null
flag_key: null
target_segment: null
adopted_event: null
retained_event: null
retention_days: null
satisfied_event: null
satisfied_min_score: null
intent_match: null
---

# Pitch — Maqueta art in La Roma Pocket

Moves: not grounded — Pocket events are test-tagged until D5 · Tests: Value proposition (one distinctive world)

## The ask, as given

> looks pretty good, lots of UI small things to polish (smaller stuff, but i'll collect it all and send feedback) but overall great, lets cascade into la roma pocket please, keeping the switch to turn on or off maqueta

### Claims
1. Bring the Maqueta art into La Roma Pocket.
2. Keep a switch to turn Maqueta on or off there too.
3. UI polish waits for the owner's collected feedback.

**Teach-back:** yes — "You want Pocket in the same Maqueta look as the RTS, with its own on/off switch, and the small UI fixes later. Right?"

## Problem

Pocket still shows the AI pseudo-pixel cast, cards and icons while the RTS now shows Maqueta, so the two products no longer look like one world.

## Appetite

S: one sprint, shipped to the Pocket itch page.
quote: $20–120 (M, n=0, wide)

## Stage-2.5 bucket

Light enhancement: Pocket already draws through the same art catalog, so the Maqueta style seam cascades once the Pocket sprites exist.

## Bill of materials (What / Why)

| What | Why |
|---|---|
| 72 unit strips (12 archetypes × 2 colors × 3 tiers) at the canon's 64×64 frame | Same layouts, new cast; stars show their tier |
| 14 character cards, 23 trait and event icons, 4 home stages, the tamale cart | Every canon picture Pocket shows |
| Settings → Maqueta art (new look), saved in the Pocket profile, on by default | The owner's switch |
| Smooth filtering for Maqueta in Pocket's views | Sharp 2x art on phones |

## Scope
**In v1:** all of the above, Pocket Web.
**Out (no-gos):** UI polish (the owner is collecting notes), La Mudanza's procedurally drawn block, the hub's painted background, the RTS setup screen.

## What already exists (reuse, don't rebuild)
- The Maqueta pipeline and style seam from [Maqueta art in the RTS](../../02-civilizations-and-world/maqueta-art-in-the-rts/README.md).
- `game/pocket/profile.gd` settings and the Pocket settings sheet.

## Acceptance criteria
- Every canon id Pocket draws resolves to Maqueta at its classic size and pivot (`maqueta_pocket_test.gd`).
- The switch flips both ways and survives a save; the full Godot suite passes from fresh settings.
- Pocket Web is live and `pocket:verify` passes.

## Flags
Measure and Safety carved out: Pocket events are test-tagged (D5); the in-game switch restores Classic instantly.
