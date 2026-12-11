# Progress

## Where we are
Battle for La Roma (RTS, Web and macOS) and La Roma Pocket (Pleito, Hora Pico, 30 Turnos, the apartment) are live. On 2026-12-08 the owner approved the Pocket feedback plan; the work is in [Roadmap/SLICES.md](Roadmap/SLICES.md), slices 1–7, accounts later.

## Next
0. **First-party game hub** (approved 2026-12-10): responsive landing, same-commit RTS and Pocket Web games on Cloudflare Pages, Pocket PWA install, and itch mirrors. In progress on `feat/first-party-game-hub`; release records and live verification still due.
0. **Hora Pico art pass 2** (owner approved 2026-12-09, slices 15–20 in [Roadmap/SLICES.md](Roadmap/SLICES.md)): 15 (fits the phone) and 16 (hire shelf) are live ([record](docs/release/hora-pico-shelf-release-2026-12-09.md)); 17 (board in curves, [record](docs/release/hora-pico-curves-release-2026-12-09.md)) and 18 (crew moves, [record](docs/release/hora-pico-moves-release-2026-12-09.md)) are live; 19 (surprise set pieces) and 20 (Bichos del barrio) are live as rules `hora-pico-4` on host `aa4fa96` and `pocket-aa4fa9651ef9` ([record](docs/release/hora-pico-set-pieces-release-2026-12-09.md)). The whole art pass 2 (slices 15–20) is shipped; owed: the owner's look on a phone.
0. **Maqueta art in La Roma Pocket** (wave 2026-12, #2): live as `pocket-b81bee69f14f` (itch #2654734), [release record](docs/release/maqueta-in-pocket-release-2026-12-09.md); Settings switch on by default. Waiting on the owner's phone smoke and their collected UI notes.
0. **Maqueta art in the RTS** (wave 2026-12, #1): both sprints are live as `public-e6a2fa057138` (Web #2652972, macOS #2652973), [release record](docs/release/maqueta-art-in-the-rts-release-2026-12-09.md). Waiting on the owner's browser smoke and the uncoached "name that unit" read to close. Re-render art with `node scripts/render-maqueta-art.mjs` after any change under `art/maqueta/` (the validator fails otherwise). Next art step: the clubs re-skin of the setup screen and menus.
0. **#35 La Mudanza:** both sprints are live (`pocket-c7ea8ab01c00`), waiting on phones and the owner read (D3) to close. Next in the wave: #30 RTS lore pass (needs a host deploy) or #33 Bronca. It's built as a regular epic (`Roadmap/04-pocket-la-roma/la-mudanza/`, branch `feat/la-mudanza`). Since 2026-12-09 the owner's middle ground: whole epics from the wave stay epics (so the live board and the roadmap view track them); small feedback fixes can still be plan-lite slices in `Roadmap/SLICES.md`.
1. Slices 1–7 are live (`pocket-5d8ccfb23d30`, host `0b14d5e`). New voice lines: `HF_HOME=~/tts-lab/hf ~/tts-lab/.venv/bin/python -I scripts/voice-pocket.py` voices only lines without a clip.
2. Owner calls still open: recast any voice from the audition (artifacts hub `laroma/2026-12-08-pocket-voice-audition`), accounts (review slice 8), Pleito's new bosses.

## Watch out
- Pocket export needs `GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot` and `AOMX_PUBLIC_MATCH_URL=https://alpha-api.159.54.158.4.sslip.io` (without it the build ships with no match endpoint); butler lives at `~/.local/share/butler/butler`. After pulling new art, run `godot --headless --path game --import` before local captures or tests.
- Client tests start from saved settings in Godot's user folder (`BattleForLaRomaPrototype`), and Maqueta is now the default: a test that checks Classic art ids must call `_set_art_style(false)`. To mirror CI, run tests with `ui-settings.v2.json` removed.
- `public:verify` fails host `/healthz` with 403 when this Mac's IP isn't on the VM's operator allowlist (Caddy `@operator`); match routes are unaffected.
- A rules change (anything in `run.gd`, `wave.gd`, content `rules`) needs the match host redeployed (`deploy.sh <sha>`, run by the owner) before the Pocket build goes to itch.
- Headless Godot probes: zsh needs `${=args}` to split, and keep `--quit-after` off async tests.
- The VM's preview flag read key expires 2027-01-03; CLI 1.14.0 can mint one with `--expires never`.
- A voice clip needs its Godot `.import` file committed too, or `pocket:export` refuses the dirty tree: run `godot --headless --path game --import` after generating audio.
- The host deploy: `ssh -i ~/.ssh/panfleto_oci ubuntu@159.54.158.4`, then `cd /opt/aomx/repo && deploy/alpha/deploy.sh <sha>` once CI's Alpha images run for that commit has passed.
