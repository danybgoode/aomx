---
status: shipped   # AUTHORITATIVE epic status (SSOT) — scaffolded | in-progress | shipped | archived. Set shipped at epic close.
phase: Shipped       # the executive ladder — Shaping | Locking architecture | Building | Verifying | In review | Shipped.
                     # WRITTEN at each cadence event, never inferred. Shipped = merged AND deployed.
slug: complete-game-interfaces
title: "Complete the game interfaces"
area: 02-civilizations-and-world
risk: low
type: feature
sprints_total: 3
stories_total: 8   # the sum of every sprint's stories_total — keep it in step when a story is added
intent_match: 73   # copied from the seed by scaffold-epic (intent-match); the reader at the lock may update it
quote_low_usd: 50    # ≈ API $ — copied from the seed's `quote:` by scaffold-epic (finops); null = not quoted, never 0
quote_high_usd: 300
quote_basis: "L, n=0, wide"
hypothesis: "Readable text and controls with clear selection and feedback across setup, match and result flows will help new players finish a match; check uncoached tasks now and first-match completion after a real cohort matures."   # the result record — copied from the seed by scaffold-epic; null = no target (never an error)
target_metric: "first_match_completion"   # which number: a North Star input key (grounded) or free text (not grounded)
target_from: null   # from what, a number
target_to: null       # to what, a number
read_date: null       # YYYY-MM-DD; null = 30 days after shipping, derived by the extract and never written back
verdict: null        # proven | disproven | unclear — stamped by `node scripts/epic-read.mjs --epic <slug> --write`
verdict_actual: null
verdict_evidence: null   # https:// link · north-star:<input>@YYYY-MM-DD · ab:<experiment> (unclear: the reason)
verdict_at: null
persona: "New skirmish and multiplayer players using mouse/keyboard, then supported touch devices."   # for whom, doing which job — copied from the seed (grounded-bets D1)
grounded: false   # true = traced to a North Star input · false = funded anyway (reason below) · null = Bug/Chore or never asked
grounded_reason: "The existing HUD is builder-verified, but uncoached comprehension and platform-specific completion evidence are open."   # only with grounded: false
flag_key: null   # the epic's flag, decided at refine Stage 6b and copied from the seed; null = no flag. The epic page shows its state
target_segment: null   # the bet's measurement (one-bet-wired D1), copied from the seed: TARS target segment
adopted_event: null
retained_event: null
retention_days: null
satisfied_event: null
build_order: 20      # integer position in the ONE global build sequence — the SSOT once the epic
                     # exists (the seed's value is only a fallback). Fill it in at the betting
                     # table; plain integers, no "#2a" suffixes. See 00-ideas/README.md → Ordering.
---

# Epic: Complete the game interfaces

> **Area:** 02-civilizations-and-world · **Risk:** low · **Class:** Feature · **Scope seed:** [`00-ideas/seeds/complete-game-interfaces.md`](../../00-ideas/seeds/complete-game-interfaces.md)
<!-- Class (above) is the Stage-2 classification: Feature, Spike, Bug, or Chore — see SKILL.md's
     Stage 2 table; sourced from scaffold-epic.mjs's --type flag (a fixed 4-value enum, not free
     text — a longer description belongs in the Why section below, not here; this comment never names
     that heading literally, so an edit anchored on it cannot land inside the comment).
     Optional: if this epic was ALSO tagged with an archetype at refining (see spike-role-archetypes.md),
     append " · **Archetype:** <Prototyper|Builder|Sweeper|Grower|Maintainer>" after Class. Omit entirely
     for the Builder default — untagged is fine.
     Scope-seed link: always points at seeds/ — lifecycle lives in the seed's `status:` frontmatter, not
     in a folder path (see 00-ideas/README.md). If this epic was scaffolded from a doc that has no seeds/
     entry, link that doc instead and migrate it to seeds/ when convenient — don't fabricate a seeds/ file
     that doesn't exist. -->

## Closed · 2026-12-22

The owner closed this epic on 2026-12-22. Its interface is live in the public Web and macOS builds. **The human checks left unticked below were never run**: they are not passed, they moved to [El rótulo](../el-rotulo/README.md#readability-checks-moved-here), which redesigns the same screens. Testing the old layout first would measure something about to be replaced.

## Why
Players need to read and operate the game at a normal viewing distance. The current small HUD hides otherwise playable choices, commands and recovery paths. This epic makes the existing rules understandable from setup to result.

## Architecture and design lock
- **D1 — Authority:** `game/skirmish.gd` and versioned content remain the sole rule authority; UI projects state and issues semantic commands through `skirmish_main.gd`.
- **D2 — Scale:** keep critical 18-unit and secondary 16-unit text at 100%; 44×44 logical targets; offer 100/125/150/200% settings. At 200%, cap the HUD footprint at 150% and grow text the remaining amount so board picking survives.
- **D3 — Flow:** reuse setup, persistence, replay, Restricted join and current result events. Explain unavailable paths; do not create public mode or a new funnel event.
- **D4 — Evidence:** local client checks and rendered captures are builder proof. Signed Restricted download, owner and two uncoached reads are the acceptance gate and remain owed.
- **Sprint contracts:** S1 makes existing choices/recovery clear; S2 makes match information and commands readable without changing legality or fog; S3 makes the result and accessibility options explicit, then records human QA.
- game/skirmish.gd and versioned content remain the only gameplay authority. UI projects state and issues existing semantic commands.
- Reuse game/ui/battle_hud.gd, command_button.gd, minimap_panel.gd and hud_skin.gd; rebuild only what their current structure cannot present readably.
- The owner's small text, button and selection finding is an open check in the original HUD epic. Transfer or close it explicitly; do not count it twice.
- Keep minimap and board visibility identical. Never expose unseen opponents, new game rules or unavailable public modes.
- Desktop keyboard/mouse is the proof surface. Touch gesture design is included; device certification belongs to cross-platform play.
- User-facing text lives outside flattened concept art. Alpha invite, support ID and sync diagnostics remain accessible in settings.
- The current versioned Restricted owner channel is the safety rail. No new feature flag or measurement schema; the North Star baseline is unknown.

## What already exists (reuse, don't rebuild)
- game/skirmish_main.gd: setup, input adapter, save/resume, replay, audio and Restricted join.
- game/ui/: responsive HUD, command feedback, queue, objective and minimap.
- game/tests/skirmish_client_test.gd and related save/replay/online tests.
- HUD epic, current run guide and art coverage review: existing behavior and concept limits.

## Scope — stories
| Sprint | Stories | Outcome | Risk |
| --- | --- | --- | --- |
| 1 · Choose and recover | S1.1–S1.2 | Available setup, save/replay recovery and honest Restricted state. | low |
| 2 · Read select and command | S2.1–S2.3 | Human-scale HUD, selection, legal orders, progress and fair minimap. | low |
| 3 · Finish and verify | S3.1–S3.3 | Clear result, keyboard/accessibility paths and uncoached read. | low |

## Delivery order
Build a local desktop slice, check current Godot client and simulation contracts, then capture 1024×700 and 1280×800 at 100%, 150% and 200% UI scale. A signed Restricted download and owner/uncoached tasks are separate QA; a merge alone does not ship the interface. The L appetite is approved for this run, with review boundaries between sprints.

## Definition of Done (epic)
- [x] Builder implementation for setup, match, result, scale and reduced motion is recorded in the [current component spec](../../../docs/art/ui-component-spec.md).
- [x] Local Godot client checks, including result, UI scaling, selection and board/minimap separation, pass; existing save/replay, fog and event contracts remain intact.
- [ ] Owner accepts rendered size, contrast and no clipped essential actions at specified windows/scales on the signed download.
- [ ] Owner and two uncoached reviewers complete the scripted readability and command tasks; record misclicks, unreadable labels, hesitation and failures.
- [ ] A signed downloaded Restricted build passes both victory routes, save/resume and replay; preserve test-event exclusions and admission policy.
- [ ] Ten-heuristic findings are recorded and severe findings resolved or explicitly re-scoped.
- [ ] Poster, generated board, retrospective and durable learnings reflect the actual result. Keep status in-progress while owner QA is owed.

## Builder evidence · 2026-10-22

- [Interface review package](../../../docs/interface-review/qa.md) contains local screenshots, a ten-heuristic inspection and the exact owner/uncoached tasks.
- `game/tests/skirmish_client_test.gd` passed on Godot 4.7.2 after the code changes. The 1024×700 and 1280×800 graphical captures show default and enlarged layouts; these are local debug captures, not signed owner-build evidence.
- Signed Restricted preview `preview-04c443da8993` is ready as Butler build `#2190017`. An authenticated independent fetch matched the local extracted app byte for byte, passed strict signature and bounded startup checks, and rendered the faction setup. The owner download and full interactive walkthrough remain open.
- The owner readability finding in the earlier HUD epic is transferred to this epic for the implementation and human acceptance pass. That epic's historical downloaded-build and blind-task obligations remain separate.

## Owner finding · 2026-10-23

The owner's `preview-222748c6be7a` screenshot at the currently labeled 200% scale shows clipped and overlapping objectives, settings, selection, command and context content. The owner finds this physical text size appropriate as the new 100% default and also reports competing persistent unit indicators. Treat these as open severe S3.3/DoD findings; the previous local captures do not close them. The [review and proposed interface contract](../../00-ideas/audits/2026-10-23-owner-interface-movement-map.md) records the exact states and acceptance checks. D2's 150% footprint cap needs a revised design before owner acceptance.

## Approved landing and home references · 2026-11-04

The owner approved `battle-for-la-roma-landing-lore-v3.html` and `battle-for-la-roma-match-setup-lore-v2.html` as the visual, UX and writing references for the public landing page and native home screen. The player outcome is a readable match configuration flow that starts the existing solo game without losing save/resume, campaign, private join or replay access. The public page explains the fiction and the currently available play without implying a public release.

This slice uses the existing `skirmish_main.gd` setup and action methods. The landing is served publicly from `landing/`, and the public solo build exposes Campaign and Wonder on every supported solo map. Private matches and event sync remain on the separate Restricted channel. The supplied concept images are local assets, with no remote image runtime.

Acceptance checks: render the native setup at 1280×800 and 390×844; confirm readable controls, scroll and touch-sized launch; run solo start, campaign, Wonder save, solo resume, private match and replay regressions; inspect the landing at desktop and phone widths, its faction switch and availability FAQ. The local results are recorded in the implementation branch. Signed downloaded-build QA, uncoached tasks and a public-site deployment decision remain open under this epic's existing DoD.
## Owner home-screen follow-up · 2026-11-04

The owner made the entry screen a priority and supplied `references/homescreenart/homescreen.jpg`. The new [local review](../../../docs/interface-review/home-screen-followup.md) records the live logo/tagline/navigation layout, desktop and narrow captures, and focused client checks. The player outcome is a clear route from opening the game to a new solo match, available campaign, controls and settings. This is builder evidence only; the signed downloaded owner acceptance gate above remains open.

## Owner in-match follow-up · 2026-11-05

The owner supplied `regios-worker-build.png` and requested 100% layout, HUD, resource, fog and worker-order polish for both public builds. The [builder review](../../../docs/interface-review/in-match-polish-2026-11-05.md) records the home-screen reference comparison, implemented behavior and local checks. This is builder evidence; the owner and uncoached readability acceptance in the Definition of Done remains open.
