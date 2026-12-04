# La Roma Pocket Hora Pico release · 2026-12-04

This release puts Hora Pico live in [La Roma Pocket](https://danybgoode.itch.io/la-roma-pocket). It covers #31, Hora Pico: defend your flat: sprint 1 (the tower defense, its five neighbors and four gentrifiers) and sprint 2 (cards, triques, tiered streets and today's rush hour), from [PR #138](https://github.com/danybgoode/aomx/pull/138) and the street names and triques rename in [PR #139](https://github.com/danybgoode/aomx/pull/139).

| What | Version |
| --- | --- |
| Match host (ingest and match images) | `90f4a78`, deployed by the owner before the upload |
| `pocket.hora_pico_enabled` | on in development, preview and production |
| `danybgoode/la-roma-pocket:html5-pocket` | build `#2597675`, `pocket-90f4a783d972`, ZIP SHA-256 `390e691766139438672276cd610bf7da35a7e8bc3ce16dd241dcd3a5adc54584` |

The host went first on purpose. Hora Pico runs are verified by a new branch of the headless verifier, and today's rush hour needs the host to name the day's street. An older host would have refused the mode.

## Checks on the live host

- Both containers came back healthy on `90f4a78`.
- Today's rush hour (2026-12-04) started with rules `hora-pico-2` on Polanco.
- A bot practice run on Polanco held all ten waves. It was re-simulated and verified with score 1809 and no share page or `run_id`. It is a test entry in the live data. It is not a daily run, so it isn't on the board.
- The same run with its score raised by 20 was quarantined as `result_mismatch`.
- A daily submission on a street other than today's was refused with `daily_mismatch` (409) before any replay.
- `npm run pocket:verify` passed 7/7 after the upload.

## Not verified

- A person playing on the live page: the street picker, the trique pick, the cards, unlocking tier II and III streets, and today's board. These are covered by `hora_pico_test.gd` and `pocket_client_test.gd`.
- A physical phone.
- The owner read-through of the street names, jokes and Spanish copy.
