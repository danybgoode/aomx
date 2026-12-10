# Hora Pico slice 17 release: the board in curves (2026-12-09)

| | |
|---|---|
| Source | main `5849acd` (PR #174) |
| Pocket build | `pocket-5849acd95c66`, itch `html5-pocket` build #2657843 (from #2657645), 21.1 MB |
| Match host | unchanged (no rules change) |
| Checks | Pocket Godot suite and localization pass from fresh settings; `npm test` 83 pass, 0 fail; CI green; `pocket:verify` 7/7 after upload |

## What changed (Maqueta art; Classic unchanged)
- The street is one ribbon with rounded turns (curb, asphalt, grit, a lane mark that follows the curve).
- Gentrifiers, surprise actors, shots and speech bubbles are drawn on that curve through `field.street_at(d)`, while the rules keep counting on the grid. A client check keeps the drawing within a third of a tile of the rules' position, with no jumps and an exact match away from turns.
- A seamless sidewalk, soft camellón planters, swaying trees with time-of-day shadows, cables between lamps with palomas that take off when a wave starts, doormat corners with a chalk ✕.
- The street remembers the run: petals pile up, "WE LIVE HERE" after the first boss, "NOT FOR SALE" after the second.

## Still owed
The owner's look on a phone.
