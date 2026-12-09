# La Mudanza sprint 1 release · 2026-12-09

Epic [#35 La Mudanza](../../Roadmap/04-pocket-la-roma/la-mudanza/README.md), [sprint 1 · Pack and renovate](../../Roadmap/04-pocket-la-roma/la-mudanza/sprint-1.md). [PR #157](https://github.com/danybgoode/aomx/pull/157), merged as `14c9811`.

## Live

- La Roma Pocket `pocket-14c981120acc` on itch `danybgoode/la-roma-pocket`, channel `html5-pocket`, build `#2651179`. ZIP SHA-256 `ee22e958d25d3cd2957b397a91c5ae957bae6e279215f8099e0633db63c621a0`, 19.4 MB.
- Built with `npm run pocket:export` from a clean worktree of `main` at `14c9811`. `npm run pocket:verify` passed 4/4 before the upload and 7/7 after it.
- La Mudanza runs on the phone only: no match-host deploy, no migration, no flag. The host's `verify_cli.gd` can check La Mudanza recordings once a later sprint submits them.

## Verified

- CI `verify` on the PR: every Godot suite, including the new `mudanza_test.gd`, which checks the rules and replays the three-star proof for all 60 levels, and the La Mudanza flow in `pocket_client_test.gd`. That flow covers a drag, a tap-tap placement, a whole level, a saved recording that verifies, events with mode `mudanza`, the apartment reward and a renovation.
- `npm test` and `npm run i18n:check` pass, with 98 new strings in ES and EN.
- Screens checked in 390 × 844 captures (`POCKET_CAPTURE=md_*` in `game/tests/pocket_capture.gd`): help, level list, play, drag, win, loss, block and the landlord's note.

## Not verified

- A person playing on a physical iPhone or Android phone (drag feel, thumb reach).
- The owner's read-through of the copy and the gentrification satire (D3).
- Level difficulty with real players: the curve comes from the packer bot, so a human may find the late levels easier or harder.
