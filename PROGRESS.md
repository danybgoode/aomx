# Progress

## Where we are
Battle for La Roma (RTS, Web and macOS) and La Roma Pocket (Pleito, Hora Pico, 30 Turnos, the apartment) are live. On 2026-12-08 the owner approved the Pocket feedback plan; the work is in [Roadmap/SLICES.md](Roadmap/SLICES.md), slices 1–7, accounts later.

## Next
1. The first slice in `Roadmap/SLICES.md` that is not shipped.

## Watch out
- A rules change (anything in `run.gd`, `wave.gd`, content `rules`) needs the match host redeployed (`deploy.sh <sha>`, run by the owner) before the Pocket build goes to itch.
- Headless Godot probes: zsh needs `${=args}` to split, and keep `--quit-after` off async tests.
- The VM's preview flag read key expires 2027-01-03; CLI 1.14.0 can mint one with `--expires never`.
