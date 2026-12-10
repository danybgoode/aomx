# Hora Pico slices 15–16 release (2026-12-09)

Owner feedback from the [Hora Pico art pass 2](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-hora-pico-art-pass-2) review.

| | |
|---|---|
| Source | main `27d80d4` (PR #172) |
| Pocket build | `pocket-27d80d47f231`, itch `html5-pocket` build #2657645 (from #2657056), 21.1 MB |
| Match host | unchanged (no rules change) |
| Checks | Pocket Godot suite and localization pass from fresh settings; `npm test` 83 pass, 0 fail; CI green; `pocket:verify` 7/7 after upload |

## What changed
- **Slice 15:** before waves 1, 4, 5 and 6 the "Bring two waves!" row asked for 460 px of a 374 px page and pushed the whole match screen off the right edge. Both bottom buttons now fit their font to the space, the label is shorter ("Two waves!"), and the event title trims. `pocket_layout_test` renders Hora Pico at 390 and 430 px in four states and fails on the old code.
- **Slice 16:** the hire sheet is replaced by a shelf of sticker cards under the board. First tap: that neighbor stands on the corner with their reach ring (and the Barista's boost ring). Second tap: hire. Chips for role, reach, hit and speed; "need $X more" when you can't pay.

## Still owed
The owner's look on a phone.
