# La Mudanza sprint 2 release · 2026-12-09

Epic [#35 La Mudanza](../../Roadmap/04-pocket-la-roma/la-mudanza/README.md), [sprint 2 · Endless boxes](../../Roadmap/04-pocket-la-roma/la-mudanza/sprint-2.md). [PR #159](https://github.com/danybgoode/aomx/pull/159), merged as `c7ea8ab`. Rules `mudanza-2`.

## Live

- La Roma Pocket `pocket-c7ea8ab01c00` on itch `danybgoode/la-roma-pocket`, channel `html5-pocket`, build `#2651644` (patched from `#2651179`). ZIP SHA-256 `8351dc0dfb4d9fd020ed182efb068200ab05e214f600958f622ccdb2fcd12f18`.
- Built with `npm run pocket:export` from a clean worktree of `main` at `c7ea8ab`. `npm run pocket:verify` passed 4/4 before the upload and 7/7 after it. The owner ran the `butler push`.
- Still offline only: no match-host deploy, no migration, no flag. The week's move is picked on the phone from the week number, so it's the same for everyone without a server.

## Verified

- CI `verify` (10 min 41 s): `mudanza_test.gd` replays the three-star proofs for all 560 levels and re-checks curation (a careless packer can't win any level from 25 on with stars to spare). It also covers boosters, stuck, undo and verifying boosted runs. `pocket_client_test.gd` covers the booster buttons, give-up, the week's move end to end (paid once) and paging.
- `npm test` and `npm run i18n:check` pass, with 28 new strings in ES and EN.
- Screens checked in 390 × 844 captures: the booster bar, the paged level list and the week's move.

## Not verified

- Physical phones, the owner's read-through (D3), and how hard real people find the endless levels. The review page [docs/pocket/mudanza-levels.md](../pocket/mudanza-levels.md) is the starting point for retuning.
- Stars on levels 25–60 from sprint 1 are kept, though curation changed a few of those trucks.
