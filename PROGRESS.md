# Progress

## Where we are
Battle for La Roma (RTS, Web and macOS) and La Roma Pocket (Pleito, Hora Pico, 30 Turnos, the apartment) are live. On 2026-12-08 the owner approved the Pocket feedback plan; the work is in [Roadmap/SLICES.md](Roadmap/SLICES.md), slices 1–7, accounts later.

## Next
0. **#35 La Mudanza:** both sprints are live (`pocket-c7ea8ab01c00`), waiting on phones and the owner read (D3) to close. Next in the wave: #30 RTS lore pass (needs a host deploy) or #33 Bronca. It's built as a regular epic (`Roadmap/04-pocket-la-roma/la-mudanza/`, branch `feat/la-mudanza`). Since 2026-12-09 the owner's middle ground: whole epics from the wave stay epics (so the live board and the roadmap view track them); small feedback fixes can still be plan-lite slices in `Roadmap/SLICES.md`.
1. Slices 1–7 are live (`pocket-5d8ccfb23d30`, host `0b14d5e`). New voice lines: `HF_HOME=~/tts-lab/hf ~/tts-lab/.venv/bin/python -I scripts/voice-pocket.py` voices only lines without a clip.
2. Owner calls still open: recast any voice from the audition (artifacts hub `laroma/2026-12-08-pocket-voice-audition`), accounts (review slice 8), Pleito's new bosses.

## Watch out
- A rules change (anything in `run.gd`, `wave.gd`, content `rules`) needs the match host redeployed (`deploy.sh <sha>`, run by the owner) before the Pocket build goes to itch.
- Headless Godot probes: zsh needs `${=args}` to split, and keep `--quit-after` off async tests.
- The VM's preview flag read key expires 2027-01-03; CLI 1.14.0 can mint one with `--expires never`.
- A voice clip needs its Godot `.import` file committed too, or `pocket:export` refuses the dirty tree: run `godot --headless --path game --import` after generating audio.
- The host deploy: `ssh -i ~/.ssh/panfleto_oci ubuntu@159.54.158.4`, then `cd /opt/aomx/repo && deploy/alpha/deploy.sh <sha>` once CI's Alpha images run for that commit has passed.
