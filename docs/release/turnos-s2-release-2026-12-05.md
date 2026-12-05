# La Roma Pocket 30 Turnos rooms release · 2026-12-05

This release puts sprint 2 of #34 live: pass-the-phone games and online rooms between friends, with every turn checked by the match host. It comes from [PR #143](https://github.com/danybgoode/aomx/pull/143).

| What | Version |
| --- | --- |
| Migration | `db/008_pocket_rooms.sql`, applied by the owner before the deploy |
| Match host (ingest and match images) | `6318a9c`, deployed by the owner |
| `pocket.turnos_enabled` | on in development, preview and production |
| `danybgoode/la-roma-pocket:html5-pocket` | build `#2605235`, `pocket-6318a9cb21c6`, ZIP SHA-256 `999d1ccd5245610b7145203e5b74a595e2623db5d66ace416a0d1ad2967c9ad0` |

## Checks on the live host

- Both containers came back healthy on `6318a9c`.
- Two test devices made room `VF44C3` (two people and a Learner rival), and the second joined with the code.
- The headless game checked one bot turn from each person in about 1 second each, and the move passed to the next seat.
- An illegal turn was refused with `illegal_action` (422). A turn sent on an old version got `stale` (409) and the current room.
- `room/mine` showed whose move it is. A device outside the room got `room_unknown`.
- The room stays as test data. Retention removes it 30 days after its last move.
- `npm run pocket:verify` passed 4/4 before the upload and 7/7 after it.

## Not verified

- Two people on two physical phones, and a pass-the-phone game on a phone.
- Copying the code to the clipboard in a phone browser.
- The owner read-through of the new Spanish and English lines.
