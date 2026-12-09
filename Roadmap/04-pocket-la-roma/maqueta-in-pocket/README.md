---
status: in-progress   # AUTHORITATIVE epic status (SSOT) — scaffolded | in-progress | shipped | archived. Set shipped at epic close.
phase: Verifying       # the executive ladder — Shaping | Locking architecture | Building | Verifying | In review | Shipped.
                     # WRITTEN at each cadence event, never inferred. Shipped = merged AND deployed.
slug: maqueta-in-pocket
title: "Maqueta art in La Roma Pocket"
area: 04-pocket-la-roma
destination: pocket-la-roma
risk: low
type: feature
sprints_total: 1
stories_total: 2   # the sum of every sprint's stories_total — keep it in step when a story is added
intent_match: null   # copied from the seed by scaffold-epic (intent-match); the reader at the lock may update it
quote_low_usd: 20    # ≈ API $ — copied from the seed's `quote:` by scaffold-epic (finops); null = not quoted, never 0
quote_high_usd: 120
quote_basis: "M, n=0, wide"
hypothesis: "We believe Maqueta art in Pocket will make its five games read as one world with the RTS, because the same cast, cards and icons appear everywhere. We'll know when the owner keeps Maqueta on after playing each game."   # the result record — copied from the seed by scaffold-epic; null = no target (never an error)
target_metric: "Owner keeps Maqueta on after a pass through every Pocket game"   # which number: a North Star input key (grounded) or free text (not grounded)
target_from: null   # from what, a number
target_to: null       # to what, a number
read_date: null       # YYYY-MM-DD; null = 30 days after shipping, derived by the extract and never written back
verdict: null        # proven | disproven | unclear — stamped by `node scripts/epic-read.mjs --epic <slug> --write`
verdict_actual: null
verdict_evidence: null   # https:// link · north-star:<input>@YYYY-MM-DD · ab:<experiment> (unclear: the reason)
verdict_at: null
persona: "Phone players of La Roma Pocket"   # for whom, doing which job — copied from the seed (grounded-bets D1)
grounded: false   # true = traced to a North Star input · false = funded anyway (reason below) · null = Bug/Chore or never asked
grounded_reason: "Pocket events are still test-tagged (D5), so no North Star input can be read; the owner funded the cascade after approving the RTS release."   # only with grounded: false
flag_key: null   # the epic's flag, decided at refine Stage 6b and copied from the seed; null = no flag. The epic page shows its state
target_segment: null   # the bet's measurement (one-bet-wired D1), copied from the seed: TARS target segment
adopted_event: null
retained_event: null
retention_days: null
satisfied_event: null
satisfied_min_score: null   # the score (1–5) a satisfaction_rated answer needs to count as satisfied · null = 4
build_order: 2       # integer position in the ONE global build sequence — the SSOT once the epic
                     # exists (the seed's value is only a fallback). Fill it in at the betting
                     # table; plain integers, no "#2a" suffixes. See 00-ideas/README.md → Ordering.
---

# Epic: Maqueta art in La Roma Pocket

> **Area:** 04-pocket-la-roma · **Risk:** low · **Class:** Feature · **Scope seed:** [`00-ideas/seeds/maqueta-in-pocket.md`](../../00-ideas/seeds/maqueta-in-pocket.md)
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
La Roma Pocket shows the same Maqueta world as the RTS: the cast with ★/★★/★★★ looks, character cards, trait and event icons and the four apartment stages. A switch in Settings brings Classic back. Owner ask 2026-12-09; light process, ships straight to the Pocket itch page.

## Platform-first note
Pocket draws through the same `ArtCatalog`, so the Maqueta style seam from the RTS epic cascades once Pocket's sprites exist. No rules change, no host deploy.

## What already exists (reuse, don't rebuild)
- The Maqueta pipeline (`art/maqueta`, `scripts/render-maqueta-art.mjs`) and the catalog seam from [Maqueta art in the RTS](../../02-civilizations-and-world/maqueta-art-in-the-rts/README.md).
- `game/pocket/profile.gd` settings and the Pocket settings sheet in `pocket_main.gd`.

## Scope — stories
| Sprint | Story | Risk |
|---|---|---|
| 1 | 1.1 The Pocket art set at the canon's sizes, with star tiers | low |
| 1 | 1.2 The Maqueta switch in Pocket settings | low |

## Progress
- 2026-12-09 · Live: PR #163 (`b81bee6`), Pocket `pocket-b81bee69f14f` (itch build #2654734), [release record](../../../docs/release/maqueta-in-pocket-release-2026-12-09.md). To close: the owner's phone smoke. Then `status: shipped`.

## Deploy order
Client only: Pocket Web through `pocket:export` → `pocket:verify --before-upload` → butler push → `pocket:verify`. The public RTS builds also carry the new sprites at their next release.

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
