# Landing: Pocket card and single hero CTA · 2026-12-12

First small step from the [landing redesign mockup](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-12-landing-redesign). PR #208, merge commit `1b7209d1e85716a1311592e6b4823f4f62f43f92`.

## What changed
- The La Roma Pocket card shows three Ilustrado character cards (taquero in front) instead of the voxel phone (`landing/assets/pocket-cast.webp`).
- Pocket card copy: «Cinco juegos cortos para una mano.» + «La pelea por la colonia, en lo que llega el micro.» (EN: "Five short games for one hand. / The fight for the neighborhood, before your bus shows up.")
- The RTS hero has a single CTA, «Elige tu juego» / "Choose your game", linking to the games shelf (`#universo`).

## Build and deploy
| Item | Value |
|---|---|
| RTS export | `public-1b7209d1e857` (web zip sha256 `5dcf7226ba655989…`) |
| Pocket export | `pocket-1b7209d1e857` (web zip sha256 `f6a120502eb50043…`) |
| Meteoro | `d7f8fe560637` (unchanged, reused clean `build:site`) |
| Pages preview | https://0cc2f5a2.battle-for-la-roma.pages.dev |
| Pages production | https://778f86e8.battle-for-la-roma.pages.dev → https://battle-for-la-roma.pages.dev |

## Checks
- `npm test` (83 pass), `landing:check`, PR CI all green.
- `site:verify` local 81/81; `public:verify --before-upload` 14/14; `pocket:verify --before-upload` 4/4.
- `site:verify --remote` 84/84 on the preview and on production; live `/` and `/en/` serve the new copy and image.

## Not done
- itch mirrors were **not** re-pushed: no game code changed, so they stay at `public-238b8ab7595a` / `pocket-238b8ab7595a` and `public:verify`/`pocket:verify` against itch were not run.
- No host deploy (none needed). No physical-phone check; reviewed with 390 px and 1440 px renders.
- The Pocket export's first run crashed during Godot reimport; the second run was clean.

## Follow-up: hero tweaks (PR #210, `f16c537eb7035e59ac423ad8bedfdbfc7e75f0e7`)
- Hero lede drops «La renta sube sola. Tú vas a tener que ganártela.» / "The rent goes up on its own. You'll have to earn it."
- Hero gets a secondary CTA, «Conoce más» / "Learn more", linking to `#jugar`.
- Pocket card title is now "Battle for La Roma Pocket".

Builds `public-f16c537eb703` and `pocket-f16c537eb703`, Meteoro `d7f8fe560637` reused. Local `site:verify` 81/81, `public:verify --before-upload` 14/14, `pocket:verify --before-upload` 4/4. Preview https://00d47e38.battle-for-la-roma.pages.dev 84/84; production https://ff200b1b.battle-for-la-roma.pages.dev. The first remote check on production failed one item (Pocket `index.service.worker.js` decoded length) seconds after deploy; the re-run passed 84/84. itch mirrors not re-pushed (no game code changed).
