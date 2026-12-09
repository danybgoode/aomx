# La Roma Pocket feedback releases · December 2026

The owner's feedback plan ([Roadmap/SLICES.md](../../Roadmap/SLICES.md)) ships one slice at a time to the itch page `danybgoode/la-roma-pocket`, channel `html5-pocket`. Client-only slices need no match-host deploy. Every build is checked with `npm run pocket:verify` before and after upload.

| Slice | PR | Build | itch build | ZIP SHA-256 | Checks |
| --- | --- | --- | --- | --- | --- |
| 1 · Pocket polish | [#149](https://github.com/danybgoode/aomx/pull/149) | `pocket-c11256db8d7b` | `#2646700` | `f84d45aca981bfd8aeb38307de4c99454ed66c236f84f00f7c5a8a73643d1f2d` | 4/4 before, 7/7 after |
| 2 · Picture help and tips | [#150](https://github.com/danybgoode/aomx/pull/150) | `pocket-e4aad85a6534` | `#2646808` | `8c309841b642d24fd4e4d7876c55e87eb4b394956ad486180ae27fdd5a50b359` | 4/4 before, 7/7 after |
| 3 · Barks 2.0 | [#151](https://github.com/danybgoode/aomx/pull/151) | `pocket-29d5e8a2a742` | `#2646901` | `dd51041ff4cbc0b62c6f91ecd2e451629ef70c41d04070ad0292429979982d9b` | 4/4 before, 7/7 after |
| 4–6 · Audio, Hora Pico looks, Hora Pico 3 | [#152](https://github.com/danybgoode/aomx/pull/152), [#153](https://github.com/danybgoode/aomx/pull/153) | `pocket-0b14d5e568ce` | `#2647059` | `c85269977408312e458ca1c7755c3719704a28802e3f73776a295cd44bef4c1d` | 4/4 before, 7/7 after; 18.1 MB |
| 7 · 30 Turnos onboarding | [#154](https://github.com/danybgoode/aomx/pull/154) | `pocket-15509446bab0` | `#2647160` | `a65975d546301b36e4e1d6d796a51332043d985965d0a8e3fb8c865b74df0b63` | 4/4 before, 7/7 after |
| 4 · All 304 voiced lines | [#155](https://github.com/danybgoode/aomx/pull/155) | `pocket-5d8ccfb23d30` | `#2647415` | `035e985c4a341627419b79a4ff169304eea7b5ba349633e22f57df9aa78f516e` | 4/4 before, 7/7 after; 20.1 MB |

## Match host

Slice 6 changed Hora Pico's rules to `hora-pico-3`, so the host moved from `6318a9c` to `0b14d5e` (ingest and match images built by CI, `deploy/alpha/deploy.sh 0b14d5e`, both containers healthy) before the Pocket build was uploaded. Checked live: `/v1/match/pocket/start` answers `hora-pico-3` (the daily street that day was the new Santa María la Ribera), and a daily recording at Pesadilla de Renta is refused with `daily_mismatch`.

## Not verified

- Physical iPhone and Android checks of each build.
- An owner read-through of the new Spanish lines.
