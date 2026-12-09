# Maqueta art in La Roma Pocket release · 2026-12-09

Epic [Maqueta art in La Roma Pocket](../../Roadmap/04-pocket-la-roma/maqueta-in-pocket/README.md), [sprint 1](../../Roadmap/04-pocket-la-roma/maqueta-in-pocket/sprint-1.md). [PR #163](https://github.com/danybgoode/aomx/pull/163), merged as `b81bee6`.

## Live

- La Roma Pocket `pocket-b81bee69f14f` on itch `danybgoode/la-roma-pocket`, channel `html5-pocket`, build `#2654734` (patched from `#2651852`). ZIP SHA-256 `65e161ffcd81da9c7454b905620f5cddcee7eb10c34cbfb3d71b16413ebbbf65`, 23.3 MB.
- Built with `npm run pocket:export` from a clean worktree of `main` at `b81bee6`. `npm run pocket:verify` passed 4/4 before the upload and 7/7 after it.
- Client only: no rules change, no host deploy, no migration, no flag.

## What players get

Maqueta art is on by default; Settings → **Maqueta art (new look)** switches back to Classic, saved in the Pocket profile.

- The 12 archetypes in both team colors and three tiers, at the canon's 64×64 frame and pivot, so no layout moves. Pleito and Hora Pico show the ★★ and ★★★ looks.
- 14 character cards (with the landlord and the developer), 23 trait and event icons, the four apartment stages and a tamale cart for the decor.

Builder captures at 390×844: [hub, Pleito, the age screen](../screenshots/maqueta/pocket-hub-pleito-age-390.png) and [Hora Pico, Turnos, La Mudanza, the apartment](../screenshots/maqueta/pocket-horapico-turnos-mudanza-depa-390.png).

## Verified

- CI `verify` (10 min 5 s) and CodeQL passed on the merged head; the full Godot suite also passed locally with each test started from fresh settings.
- `maqueta_pocket_test.gd`: every canon id has a Maqueta version with the same size and pivot (all poses), star tiers resolve, Maqueta textures filter smoothly, and the switch flips both ways and survives a save.
- `npm test` 83/83, `npm run i18n:check`, `node scripts/validate-art-manifest.mjs` (201 Maqueta sprites, 4.93 MB).

## Not verified

- Physical phones (iPhone Safari, Android Chrome) and the owner's smoke walkthrough.
- La Mudanza's block and the hub's painted background are drawn outside the art catalog and keep their look; UI polish waits for the owner's collected notes.
- The public RTS builds still carry the earlier Maqueta pack (`public-e6a2fa057138`); the Pocket sprites reach them at the next RTS release, with no visible change there.
