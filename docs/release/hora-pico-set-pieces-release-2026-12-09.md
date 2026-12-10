# Hora Pico slices 19–20 release: surprise set pieces and Bichos del barrio (2026-12-09)

| | |
|---|---|
| Source | main `aa4fa96` (PR #178) |
| Rules | `hora-pico-4` |
| Match host | `aa4fa96` (Alpha images run 48472070395, `deploy/alpha/deploy.sh aa4fa96`, ingest and match healthy). Live `/v1/match/pocket/start` answers `"rules":"hora-pico-4"`. |
| Pocket build | `pocket-aa4fa9651ef9`, itch `html5-pocket` build #2658212 (from #2657977), 21.1 MB; uploaded after the host |
| Checks | Pocket Godot suite, `maqueta_art_test` and localization pass from fresh settings; `npm test` 83 pass, 0 fail; art manifest OK; CI green (including the Pocket verifier integration); `pocket:verify` 7/7 after upload |

## What changed
- **Visitors (slice 19):**
  - The rules announce a visitor, it arrives 15 ticks later, and only then does it act.
  - Each street has a regular.
  - Offers taken before the wave: the gas truck's honk (pushes the leader back half a block instead of stopping the street) and the tamalero's tamales ($3, crew 20% faster from when he parks).
  - On the board, visitors come from a side street or lot. They park on the curb or cut across at their target, and are depth-sorted with the walkers. Motion is timed to the rules' ticks and eased, with wheel frames following distance.
- **Critters (slice 20):** in about half the waves a critter comes by, seeded: palomas, tlacuache, ardilla, Xolo or Ajolote, each with one small effect. Tapping one befriends it (profile only). The Collection has a Bichos shelf.
- **Adjusted from the approved design:** the offers are taken before the wave in a "Coming this wave" banner, because a wave's result is settled by the rules when it starts.

## Balance
The mixed bot stays inside every street's band. Roma moved from 72% to 90% (band 50–92%) with the tamalero as its regular; watch it.

## Still owed
The owner's look on a phone.
