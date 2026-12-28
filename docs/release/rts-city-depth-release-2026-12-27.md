# RTS city depth release, sprints 1 and 2 · 2026-12-27

Each club plays differently, each fighter has a street trick, the city interrupts the match, and Cibeles pays in steps. [PR #246](https://github.com/danybgoode/aomx/pull/246) and [PR #247](https://github.com/danybgoode/aomx/pull/247), merge commit `e89f36b2edd2`. The owner asked for #32 to go all the way to production. [Every new rule with its joke](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-27-rts-city-depth) (artifacts hub, private).

## Live

- Match host and ingest `e89f36b`, deployed before the clients; restore drill passed. Previous: `4cba330`.
- First-party site: Pages production `11852841`, after preview `f5e319d3`. It serves `public-e89f36b2edd2` and `pocket-e89f36b2edd2`.
- RTS Web `public-e89f36b2edd2` itch `#2926121`, ZIP SHA-256 `1848362dee291d07b593976b33f32eade8ebe38abb855d8f4f15f438b10127b9`.
- RTS macOS `public-e89f36b2edd2` itch `#2926122`, ZIP SHA-256 `dc0748c8ab8154f9718af38796082d06953e39f220d913878786d6d583946a98`.
- Rules `godot-4.7.2-skirmish-17`, content `la-roma-world-11`. RTS saves and replays from earlier versions no longer load.
- Unchanged: the Pocket itch mirror `pocket-0cadd50807c3`, Meteoro `d7f8fe560637`.
- The same day, before this release, the match host's flag read key was replaced with one that never expires.

## Verified

- CI on both PRs and on `main`, including the new club balance job (144 rival matches).
- Locally: 59 RTS tests on the final rules, 9 Pocket tests just before the last change to the event calendar, the integrations, Node tests (four that need a database run in CI only) and the performance probes, which match the previous version's speed.
- `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- The running match host has the same `skirmish.gd` as the clients, byte for byte.
- The live site in headless Chrome, with play reporting blocked: a match started and the first event, rain, was announced and arrived on time.

## Not verified

- A person playing any of it: a full match, an online room between two people, the Mac app by eye, a physical phone, and the itch-served page by hand.

## Notes

- Rival against rival, wins per club went from 26 to 82% to 35 to 61%. Regios are the weakest at 35%.
- A scripted beginner who goes for Cibeles wins 45 of 48 on easy (44 before), 46 on standard (42) and 19 on challenger (24).
- Rivals seldom use the Broker's render: 11 times in those 144 matches.
- In an online room, a rooftop room inside a rival block you can't see still counts as 2 people on the host, while your counter may show 4.
