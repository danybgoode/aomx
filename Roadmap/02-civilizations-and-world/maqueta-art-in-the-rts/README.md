---
status: in-progress   # AUTHORITATIVE epic status (SSOT) — scaffolded | in-progress | shipped | archived. Set shipped at epic close.
phase: Verifying       # the executive ladder — Shaping | Locking architecture | Building | Verifying | In review | Shipped.
                     # WRITTEN at each cadence event, never inferred. Shipped = merged AND deployed.
slug: maqueta-art-in-the-rts
title: "Maqueta art in the RTS: the style shoot-out, live"
area: 02-civilizations-and-world
destination: fight-for-la-roma
risk: low
type: feature
sprints_total: 2
stories_total: 6   # the sum of every sprint's stories_total — keep it in step when a story is added
intent_match: null   # copied from the seed by scaffold-epic (intent-match); the reader at the lock may update it
quote_low_usd: 20    # ≈ API $ — copied from the seed's `quote:` by scaffold-epic (finops); null = not quoted, never 0
quote_high_usd: 120
quote_basis: "M, n=0, wide"
hypothesis: "We believe Maqueta art will let RTS players tell every unit and building apart at match zoom, because each archetype reads by one prop. We'll know when 4 of 5 testers name each unit by its prop."   # the result record — copied from the seed by scaffold-epic; null = no target (never an error)
target_metric: "Archetypes named by prop at RTS zoom (owner + uncoached read)"   # which number: a North Star input key (grounded) or free text (not grounded)
target_from: null   # from what, a number
target_to: 4       # to what, a number
read_date: null       # YYYY-MM-DD; null = 30 days after shipping, derived by the extract and never written back
verdict: null        # proven | disproven | unclear — stamped by `node scripts/epic-read.mjs --epic <slug> --write`
verdict_actual: null
verdict_evidence: null   # https:// link · north-star:<input>@YYYY-MM-DD · ab:<experiment> (unclear: the reason)
verdict_at: null
persona: "Players familiar with classic RTS games who open the public Web or macOS build"   # for whom, doing which job — copied from the seed (grounded-bets D1)
grounded: false   # true = traced to a North Star input · false = funded anyway (reason below) · null = Bug/Chore or never asked
grounded_reason: "The public RTS build emits no play events, so no North Star input can be read yet; the owner funded the art direction on its own after the 2026-12-09 pitch."   # only with grounded: false
flag_key: null   # the epic's flag, decided at refine Stage 6b and copied from the seed; null = no flag. The epic page shows its state
target_segment: null   # the bet's measurement (one-bet-wired D1), copied from the seed: TARS target segment
adopted_event: null
retained_event: null
retention_days: null
satisfied_event: null
satisfied_min_score: null   # the score (1–5) a satisfaction_rated answer needs to count as satisfied · null = 4
build_order: 1       # integer position in the ONE global build sequence — the SSOT once the epic
                     # exists (the seed's value is only a fallback). Fill it in at the betting
                     # table; plain integers, no "#2a" suffixes. See 00-ideas/README.md → Ordering.
---

# Epic: Maqueta art in the RTS: the style shoot-out, live

> **Area:** 02-civilizations-and-world · **Risk:** low · **Class:** Feature · **Scope seed:** [`00-ideas/seeds/maqueta-art-in-the-rts.md`](../../00-ideas/seeds/maqueta-art-in-the-rts.md)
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

## Why
Players opening the public RTS see the approved Maqueta art instead of muddy pseudo-pixel sprites: the six units become their canon archetypes, buildings and Cibeles become the toy-board city, and a fight reads at match zoom. A setting switches back to Classic, so the owner can compare the two side by side in the real game.

**Design:** [pitch](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-art-direction-pitch) · [iteration 1](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-art-direction-iteration-1) · [turnarounds](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-character-turnarounds) (artifacts hub, private). Light process (owner, 2026-12-09): one run, no cross review, each sprint ships to the public builds.

## Platform-first note
The art catalog (`game/art_catalog.gd`) already owns every sprite through manifest packs. Maqueta is one more pack plus a style seam in the catalog, so the simulation, its hash, multiplayer and the draw calls stay as they are. No host deploy.

## What already exists (reuse, don't rebuild)
- `game/art_catalog.gd` (packs, strips, pivots, hit images) and `scripts/validate-art-manifest.mjs`.
- The `scripts/export-*-art.mjs` pattern (source hash, export hash, recipe per record).
- `game/skirmish_main.gd`: `_actor_art_id`, the entity draw loop, saved settings, `reduced_motion`, `cue_effects`.
- `game/ui/hud_skin.gd` for the Rótulo skin.
- The approved engine and designs in the artifacts hub (iteration 1 and the rotating turnaround recorder).
- `npm run public:export` / `public:verify` and the public release runbook.

## Scope — stories
| Sprint | Story | Risk |
|---|---|---|
| 1 | 1.1 Pre-render pipeline and the Maqueta pack | low |
| 1 | 1.2 The cast: six RTS units as archetypes, by tier | low |
| 1 | 1.3 The block: buildings, Cibeles, sites, terrain, and the Art style setting | low |
| 2 | 2.1 Damage you can see: hit flash, health states, SE VENDE rubble | low |
| 2 | 2.2 Critters on La Roma (view-only) | low |
| 2 | 2.3 The Rótulo HUD skin | low |

## Progress
- 2026-12-09 · Both sprints live in one release: PR #161 (`e6a2fa0`), public `public-e6a2fa057138` (Web #2652972, macOS #2652973), no host deploy. [Release record](../../../docs/release/maqueta-art-in-the-rts-release-2026-12-09.md). To close: the owner's browser smoke (both sprints) and the uncoached "name that unit" read (target 4 of 5). Then `status: shipped`.

## Deploy order
Re-cut 2026-12-09: sprint 2 finished before sprint 1's CI did, so both sprints ship in one release (one PR, one public build). Clients only: the simulation, rules and content hash don't change, so the live match host stays compatible. Each sprint: merge → `public:export` → `public:verify --before-upload` → butler push Web and macOS → `public:verify`.

## Definition of Done (epic)
- [ ] All sprints merged to `main` + smoke-tested (gaps stated — `node scripts/owed-ledger.mjs` counts what is still owed)
- [ ] Each `sprint-N.md` has its smoke walkthrough (real URLs)
- [ ] This README marked ✅; every sprint status ticked with commit refs
- [ ] `RETROSPECTIVE.md` written
- [ ] Product poster (`Roadmap/README.md`) updated
- [ ] Team memory + `MEMORY.md` index updated
- [ ] Durable learnings promoted to `Roadmap/LEARNINGS.md` (dedupe — sharpen, don't append)
- [ ] **Kill-switch (only if one was planned at refining — Stage 6b):** the flag slice shipped, the flag
      exists **in Golden Frijoles, in every env**, with the stated polarity, **and its switch is set there** —
      `frijoles flags get <key>` must print `on vN` or `off vN` in its PRODUCTION row (a bare `off` with no version
      means nothing is served there, so the app runs on its own built-in default). A newly synced flag goes live as written in its file; a sync never switches an existing one. *Verify-only — not a new gate; whether a high-risk epic needs one
      is decided at refining, not here.*
- [ ] Feature branch deleted; **this README's frontmatter `status: shipped`** (the SSOT — the board & Notion derive from it; run `node scripts/build-order.mjs`)
