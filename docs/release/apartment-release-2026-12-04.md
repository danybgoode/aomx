# La Roma Pocket apartment release · 2026-12-04

This release puts the apartment meta live in [La Roma Pocket](https://danybgoode.itch.io/la-roma-pocket). It covers #29, Del cuarto de azotea al rooftop: sprint 1 (stages, unlocks, collection, the quincena chest and moving out) and sprint 2 (idle rooms and the check-in), from [PR #136](https://github.com/danybgoode/aomx/pull/136).

| What | Version |
| --- | --- |
| Match host (ingest and match images) | `c35a71a`, deployed by the owner before the upload |
| `danybgoode/la-roma-pocket:html5-pocket` | build `#2596137`, `pocket-c35a71a0555b`, ZIP SHA-256 `bd8934e69fccb5e61f968b06ff46316b37156886a725a0f8a89cfed3367c8e22` |

The host went first on purpose. Practice runs now carry a `locked` list, the archetypes the player's apartment hasn't met yet, and the verifier must replay it. An older host would have quarantined those runs as `result_mismatch`.

## Checks on the live host

- Both containers came back healthy on `c35a71a`.
- A bot run with the stage-I market (Broker, Contadora, Influencer and Mirrey locked) faced live ghosts and was verified (run `XDt3BnlBOKr26CKU`). It is a fourth test entry in the live data. It is not a daily run, so it isn't on the board.
- A daily submission with a `locked` list was refused with `daily_mismatch` (409) before any replay, so the daily keeps one market for everyone.
- `npm run pocket:verify` passed 7/7 after the upload.

## Not verified

- A person playing on the live page: the apartment screens, the collection, collecting the rooms after real hours away, and a real Monday chest. These are covered by `depa_test.gd` and `pocket_client_test.gd` with a moved clock.
- A physical phone.
- The RTS feeding the apartment. That was re-cut to #36 (see the epic README).
