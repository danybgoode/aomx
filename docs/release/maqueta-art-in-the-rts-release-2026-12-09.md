# Maqueta art in the RTS release · 2026-12-09

Epic [Maqueta art in the RTS](../../Roadmap/02-civilizations-and-world/maqueta-art-in-the-rts/README.md), sprints [1 · The Maqueta block](../../Roadmap/02-civilizations-and-world/maqueta-art-in-the-rts/sprint-1.md) and [2 · Alive](../../Roadmap/02-civilizations-and-world/maqueta-art-in-the-rts/sprint-2.md), shipped together. [PR #161](https://github.com/danybgoode/aomx/pull/161), merged as `e6a2fa0`.

## Live

- Public Web `public-e6a2fa057138` on itch `danybgoode/battle-for-la-roma-play`, channel `html5-public`, build `#2652972` (patched from `#2592684`). ZIP SHA-256 `6201d63411f2b931e828f26763a435cd182b5440eaacc73125f636a2d1bcad5f`.
- Public macOS `public-e6a2fa057138`, channel `mac-public`, build `#2652973` (patched from `#2592685`). ZIP SHA-256 `8206385604a35f739d52516e229eb2c489cdf5e8be690f162342a50b9c9461d3`.
- Built with `npm run public:export` from a clean worktree of `main` at `e6a2fa0`. Simulation hash `e90da574297bae459410fe0a5fc0e7eed7712638a89ab2f10a8659dfeb1c0c12`.
- **No match-host deploy.** `skirmish.gd`, `rules_content.gd`, `skirmish.v1.json` and `versions.mjs` are identical to the live host (`0b14d5e`) and to the previous public client (`3d99f46`), so online rooms stay compatible.

## What players get

Maqueta art is the default; MENU → **Maqueta art (new look)** switches back to Classic.

- The six RTS units drawn as their canon archetypes in team colors: worker → Foráneo, melee → Asambleísta, ranged → Godín, armored → Mirrey, siege → Broker, bicitaxi → Bicitaxista. They have idle, walk and attack poses and change tier as the side ages up (ages 1–2 ★, age 3 ★★, age 4 ★★★).
- Maqueta terrain, the five buildings, Cibeles, the resource sites, trees, barricades and the city blocks at the map edge, drawn at 2× and filtered smoothly so they stay sharp when zoomed.
- Buildings flash, shake and shed debris when hit, crack below 70%, show scaffolding and a blue tarp below 40%, and leave a fenced SE VENDE lot for 20 seconds when they fall.
- Firulais, the palomas and the tlacuache wander the La Roma maps; palomas take off when a unit comes near.
- The in-match HUD wears the Rótulo skin (dark sign boards, cream lines, round corners, hard shadow).

Builder captures at 125%: [the cast](../screenshots/maqueta/roles-125.png), [buildings, damage, Firulais and the Rótulo HUD](../screenshots/maqueta/buildings-hud-125.png), [the center](../screenshots/maqueta/center-125.png).

## Verified

- CI `verify` (13 min 47 s) and CodeQL passed on the merged head. The full Godot suite also passed locally with each test started from fresh settings, where Maqueta is the default.
- `maqueta_art_test.gd`: every id the match draws resolves to a Maqueta sprite at 1× with mipmaps; tiers follow the age; damage stages, hit flash, debris, the SE VENDE lot, three critters on La Roma and the Rótulo HUD switch both ways; effects and critters never change the simulation state.
- `npm test` 83/83, `npm run i18n:check` (one new string, ES and EN), `node scripts/validate-art-manifest.mjs` (87 Maqueta sprites, 1.71 MB, hashed against `art/maqueta`).
- `npm run public:verify --before-upload` and after upload: both packages match the manifest; both channels serve `public-e6a2fa057138`, processed; both downloads are identical to the packages (9 files each); the downloaded macOS app passes codesign and a headless start; host preflight from the itch origin is 204 and from a foreign origin 403; the itch page and both landing pages return 200.

## Not verified

- **Host `/healthz` returned 403** in both verify runs. The proxy only lets the operator's IP range reach the ingest health route, and this Mac's current IP (`201.137.90.197`) isn't on it; the match service itself answered its own JSON on `/v1/match/*`. Nothing on the host changed in this release. Update the operator allowlist on the VM if this IP should count as the operator's.
- **Playing the itch-served Web build in a browser.** Headless Chrome stalls on the Godot loading screen, so the Web build's Maqueta rendering was not seen in a browser. Owed to the owner: the sprint smoke walkthroughs.
- Physical phones, Web frame time on La Roma Large, and the uncoached "name that unit" read (4 of 5 at RTS zoom), which is the epic's success target.
- The setup screen's faction cards and menu art still show the old portraits; the clubs re-skin is the next art epic.
