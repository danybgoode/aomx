# Ways of Working

This is the working agreement for Battle for La Roma at its planning stage. Update it when the game stack, deployment, and review tools are chosen.

## Roles and the unit of work

The product owner sets direction and approves product bets. The agent drafts and implements small, reviewable slices. A story should describe a player or operator outcome and observable acceptance checks.

## The cadence

Capture idea → refine scope → approve a bet → build a slice → verify behavior → review → merge → record the result. A merged document is not a shipped game feature. The default branch is `main`; a merge is not a deployment.

## Epic-mode builds

Before code, record the intended player outcome, scope, key decisions, acceptance checks, and verification method in the epic README and sprint file. Keep each sprint small enough to review and test. Use a separate branch for substantial changes. The `refine` skill scaffolds approved work.

## Light epics

Since 2026-11-26, new work uses the light shape (as in horroroftoday), because epics get built quickly:

1. **Fund it:** add a row to `bets/wave-YYYY-MM.md`. A plan or umbrella seed in `00-ideas/seeds/` holds the pitch, the decisions and their defaults; no `refine` pitch is needed.
2. **Scaffold:** `<NN-area>/<slug>/README.md` with the light frontmatter (`status`, `phase`, `slug`, `title`, `area`, `destination`, `type`, `risk`, `sprints_total`, `stories_total`, `underwritten_by`, `build_order`), a `## Why`, the links, the `## Notes` and the `## Done means`. Add one `sprint-N.md` per sprint, each with a `**Status:**` line and chunky stories (`### S1.1 Title`, then one paragraph that ends in what "done" means).
3. **Build:** branch `feat/<slug>`, one sprint at a time. Tick stories with `✅` in the heading and set the sprint `**Status:**` to 🏗 In progress, 🟦 In review or ✅ Shipped. Re-cut later sprints freely once an earlier one ships, and record the re-cut in the README.
4. **Done means a real build,** as each README states. Then set `status: shipped` and sync the board (below).

Older epics keep their full frontmatter; don't migrate them.

## Slices (plan-lite), from 2026-12-08

New work is planned in [`SLICES.md`](SLICES.md), the kit's `plan-lite` module (`golden-frijoles.config.json` → `menu`), with [`../PROGRESS.md`](../PROGRESS.md) as the handoff. One slice is one shippable piece: goal, inputs, deliverables, acceptance and a status line. There is no seed, epic scaffold or cross review for a slice: build it on a `feat/<slug>` branch, run the tests, merge, and ship it to production (the Pocket build on itch, and the match host when the rules change). Record the release in `docs/release/` and set the slice's status. The epics below stay as history.

## Betting & appetite

Use a session-sized appetite when refining work:

| Size | Planning commitment |
| --- | --- |
| S | One bounded builder session. |
| M | Several connected slices needing an architecture decision and review. |
| L | A larger epic that must be re-evaluated between waves. |

The owner approves scope and what it displaces. A raw backlog seed is not funded work. Record approved bets with the `refine` skill before scaffolding an epic.

## Review & merge

Review code, game behavior, and measurements against the approved acceptance checks. Use a second reviewer for changes that affect player data, security, payments, or the integrity of North Star reporting. Verify the working tree and tests before merge. A merge to `main` does not imply a deployment until a deploy process is established.

### Landing stacked PRs

A PR merged into another feature branch has only joined that branch. It has not
landed on `main`, even if GitHub labels the PR **Merged**. For a stack, merge
the bottom PR into `main`, retarget the next PR to `main`, verify its diff and
required checks, then merge it; repeat upward. A single integration PR from the
fully assembled top tree to `main` is also acceptable when its full diff is
reviewed and checked. Confirm the final commit is reachable from `origin/main`
before recording the stack as landed. Neither path deploys a game build.

## Escalate, don't guess

Ask the product owner when a decision changes core game rules, audience, cultural portrayal, privacy, spending, deployment, or the agreed North Star. Document the decision where future work will find it. Routine implementation details can be resolved by the builder.

## Permissions

Agents may inspect and edit this repo, prepare branches and pull requests, and run local checks for authorized work. Do not expose credentials or commit local environment files. Obtain the owner's decision before an unapproved external release, spending commitment, or production data change.

## Definitions of Done

- **Story:** The observable behavior works, its acceptance checks pass, and relevant docs reflect the result.
- **Epic:** Its stories are complete, the outcome has been checked in a real build, and the result and learnings are recorded.
- **Measurement:** Events are sent with stable player identity, deduplicated and checked against a known play path; derived readings match the agreed North Star definition.

## Automated QA

The local funnel prototype uses Node 24: run `npm ci`, `npm test`, `npm run funnel:fixtures`, and `npm run funnel:report`. Its [event contract and audit walkthrough](../docs/launch-funnel-contract.md) explain the output. The Godot 4.7.2 solo skirmish has [run, headless and contract check commands](../game/README.md). The private alpha branch adds `npm run alpha:export`, the [staging and restricted-download runbook](../deploy/alpha/README.md), and a [local download QA walkthrough](../docs/alpha-local-qa.md); a preview export or upload is not a released build. Rendered economy, combat and terminal states were checked locally. The owner waived the separate-Mac check on 2026-10-14; downloaded-build QA on the owner Mac remains required.

## Golden Frijoles roadmap sync

The epic README and sprint files are the source of truth. `Roadmap/horizon.md` declares destinations; each epic links to one with `destination:` in frontmatter. The kit's live board combines those docs with remote Git branches and PR state. Use `feat/<epic-slug>` and optional `-sN` for work branches; `codex/` is not a recognized branch prefix. A draft PR appears as **Building**, a ready or merged PR as **QA**, unless a later sprint is genuinely still planned. The committed `Roadmap/00-ideas/BUILD-ORDER.md` is generated from docs alone and can say Ready while the live board says QA. Put an explicit `**Status:**` line in every sprint: the extractor does not use sprint frontmatter `phase:` or nested `stories[].status` to decide whether a sprint has started. Story progress comes from `✅` on story headings; keep those ticks and nested statuses in sync with verified behavior.

Read the columns as workflow signals, not claims that a game feature shipped. **Backlog** holds raw seeds that need `refine`; **Refining** holds a scope pitch awaiting a decision. **Ready** holds work genuinely waiting to begin, including an explicitly planned later sprint after an earlier sprint merged. **QA** holds a review-ready or merged PR when no later sprint is still planned and close-out remains; owner playthrough and acceptance can still be open. The epic README's `status:` remains authoritative for completion. A merged PR can therefore appear in QA while its README says `in-progress`. Close or re-scope the epic only after its own Definition of Done is checked. Keep a retrospective draft undated until actual epic close: the extractor treats any date in `RETROSPECTIVE.md` as a shipped signal. The live extractor may also print a derived shipped status from GitHub while the authoritative README remains in progress; do not copy that derived value into the roadmap without outcome evidence.

From a checkout with the latest roadmap files, run the pinned provider tools headlessly:

```sh
npx -y @golden-frijoles/cli@1.5.1 whoami --json
npx -y @golden-frijoles/kit@1.21.0 preflight
npx -y @golden-frijoles/kit@1.21.0 roadmap-extract --live --require-live
AOMX_ENV_FILE=/absolute/path/to/the/connected/checkout/.env.local
npx -y @golden-frijoles/kit@1.21.0 roadmap-push --dry-run --env-file "$AOMX_ENV_FILE"
npx -y @golden-frijoles/kit@1.21.0 roadmap-push --env-file "$AOMX_ENV_FILE"
```

The push requires this project's ignored ingest key (`GROWTH_ENGINE_API_KEY` or `SELF_PROJECT_API_KEY`) and reports an artifact version. It is a clean **skip** without a key, so an exit code of zero alone is not proof of sync. Check the output for `✓ roadmap pushed`. Kit 1.9.2 or later is required to carry Horizon declarations and epic destinations. The `setup` skill's `npx skills` install has no automatic build-view hook or verifier agent; run the live extract and sync deliberately after a change. If a headless connection fails, run `npx -y @golden-frijoles/cli@1.5.1 doctor --json` and report the failing check. Do not switch to a browser as a workaround.

This repo has no automatic roadmap-push workflow. After a seed or epic status change, sprint wrap, branch or PR change, run the live extract and push from the connected checkout; a GitHub merge alone does not refresh the hosted artifact. Inspect the affected rows in the dry-run before pushing, then verify their columns and artifact freshness in the Hub.

## Documentation map

`Roadmap/README.md` is the product poster. `docs/design/GDD.md` is the full-game design reference, while `full-game-build-path.md` orders proposed capabilities and `docs/architecture-review-2026-10-16.md` records implementation evidence; neither funds an epic. `horizon.md` names declared destinations. `00-strategy/` holds agreed strategy and assumptions. `00-ideas/seeds/` holds raw or refined ideas; `BUILD-ORDER.md` is generated from source status. Epic and sprint documents record funded work. `LEARNINGS.md` holds only findings relevant to this project.

## Conventions

Use English for planning and technical documentation. The game's copy and localization policy will be chosen with the first playable slice. Keep cultural references legible to players who do not know the jokes. The default branch is `main` (renamed from `master` on 2026-11-26); older records that say `master` mean the same branch.

## Tooling

The project scoped skills live in `.agents/skills/`. Golden Frijoles is linked as product `aomx`; `npx -y @golden-frijoles/cli@1.5.1 status` checks the remote connection. Local keys live in ignored `.env.local`. The kit can generate the build-order board and push the roadmap; use the matching skill instructions for the installed version.
