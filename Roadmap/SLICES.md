# Slices

One slice = one shippable piece. Keep the status line current; the next agent starts here.
When this outgrows a list (several agents, sprints, a board), upgrade: `frijoles-kit add plan-epics` turns each slice into a seed.

Since 2026-12-08 new Pocket work is planned here (plan-lite), not as epics. The owner approved every recommendation in the [Pocket feedback review](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-08-pocket-feedback-review) (artifacts hub, private): reward calling waves early, difficulty ladder Tranqui · Normal · Chilango · Pesadilla de Renta (score ×1 to ×2), stock voices from an audition pack, music on at low volume with a mute in every match, build order 1 → 7. Accounts (review slice 8) wait. No cross review; every slice ships to production (a Pocket build on itch, and the match host when the rules change).

Since 2026-12-09 epics from the La Roma, reimagined wave (next: #35 La Mudanza) are built as regular epics again so the board shows them; this file stays for small feedback slices.

## Slice 1 — Pocket polish
- **Goal:** the frustrating bits stop: help you can't close, health that jumps after the wave, "what is a run?", no mute, the hidden merge rule.
- **Inputs:** `game/pocket/**`, `game/content/hora_pico.v1.json`.
- **Deliverables:** closable help sheets with ✕; a mute button in every match bar; live patience bar and Varos in Hora Pico (from replay `leak` / `evict` events) and a live deposit in Pleito; card and trique duration badges (whole run · next wave · right now) with portrait, stat chip and the run explained; "own 2 of 3" pips and a gold glow on Pleito market cards.
- **Acceptance:** Godot tests pass; tapping outside or ✕ closes help; ♥ drops during the wave and ends equal to the rules' count; the Pocket build is live on itch and `pocket:verify` passes.
- **Status:** ✅ shipped 2026-12-09 · PR #149 · `pocket-c11256db8d7b` ([release record](../docs/release/pocket-feedback-releases-2026-12.md))

## Slice 2 — Instructions you can see, and first-time tips
- **Goal:** a new player understands each game from pictures, and gets one tip at the moment it matters.
- **Inputs:** slice 1; canon sprites.
- **Deliverables:** 3-panel sprite strips for Pleito, Hora Pico and Turnos help; one-time tips (first leak, first affordable ★2, boss next, own 2 of 3, group bonus one away, Turnos first turn) saved in the profile, reset from Settings; Pleito's "3 questions every round" card.
- **Acceptance:** each tip fires once on a fresh profile; help opens from ❔; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #150 · `pocket-e4aad85a6534`

## Slice 3 — Barks 2.0
- **Goal:** speech bubbles stay fresh.
- **Inputs:** `canon.v1.json` barks (96 lines, 2 per moment, picked by `turn % 2`).
- **Deliverables:** 10+ lines per moment in ES and EN, new moments (merge, low health, boss, leak), rival exchanges; a shuffle bag saved in the profile so no line repeats until all have played; bubbles in Hora Pico.
- **Acceptance:** canon validation and i18n checks pass; no line repeats within a bag; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #151 · `pocket-29d5e8a2a742`

## Slice 4 — Audio library v1
- **Goal:** Pocket sounds like a place: effects, a music loop per game, voiced barks.
- **Inputs:** local tools (Chatterbox Multilingual MIT, Piper, sox, ffmpeg, the project synth); licenses checked first.
- **Deliverables:** an audio generation script with an `audio-rights.json` manifest; an audition pack in the artifacts hub; effects for hire, upgrade, hit, leak, coins, card, merge; a loop per game; Music and Effects switches.
- **Acceptance:** every file has a rights line; mute silences everything; Web build stays within its size budget; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #152 · `pocket-0b14d5e568ce` ; all 304 voiced lines in `pocket-5d8ccfb23d30` (PR #155)

## Slice 5 — Hora Pico looks alive
- **Goal:** the street and your flat tell the story without text.
- **Inputs:** slice 1.
- **Deliverables:** the flat in 4 states that follow patience; ★2/★3 looks (size, gold trim, aura); animated decor (stalls, petals, microbús); time-of-day tints; new streets starting with the Condesa · Ámsterdam oval.
- **Acceptance:** tests pass, including map validity; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #152 · `pocket-0b14d5e568ce`

## Slice 6 — Hora Pico 3: director, call early, difficulty, bosses
- **Goal:** runs stop going stale and difficulty has a ladder.
- **Inputs:** slices 1 and 5; rules `hora-pico-2`.
- **Deliverables:** rules `hora-pico-3`: a barrio director that reacts to your build, surprise actors, a call-early bonus with a streak multiplier, the four difficulty levels with score multipliers (dailies at Normal), new canon bosses (Pleito uses them too).
- **Acceptance:** balance bands hold per difficulty; the verifier accepts new recordings and old ones stay readable; host deployed; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #153 · host `0b14d5e` · `pocket-0b14d5e568ce`. Pleito still uses its two canon bosses (giving it the new ones changes Pleito's rules: a later slice).

## Slice 7 — 30 Turnos onboarding
- **Goal:** someone who has never played a 4X finishes a first game knowing what to do and why.
- **Inputs:** `game/pocket/turnos/**`.
- **Deliverables:** a 6-turn scripted first match; an always-visible score strip by source; an advisor button with the top move and its reason.
- **Acceptance:** tests pass; tutorial completes headlessly; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #154 · `pocket-15509446bab0`

## Slice 8 — Maqueta walkers turn, and an Influencer you can spot
- **Goal:** in Hora Pico the gentrifiers face where they walk, and the Influencer (the most common one, the Airbnb host) is readable from every side. Owner feedback on Maqueta in Pocket, 2026-12-09.
- **Inputs:** the Maqueta engine (`art/maqueta`), `game/art_catalog.gd`, `game/pocket/hora_pico/field.gd`.
- **Deliverables:** front and back views for the 12 red walkers; `ArtCatalog.facing()` picks front, back or a mirrored side view from the street ahead; the Influencer gets a high blond ponytail with pink tips, a pink bag and a selfie stick with a small glowing ring light from ★ on (the tripod light and drone stay for ★★ and ★★★).
- **Acceptance:** `maqueta_pocket_test.gd` covers the facing picks and frame sizes; the full Godot suite passes from fresh settings; Hora Pico captures show walkers turning; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #165 (`a1b5ab3`) · `pocket-a1b5ab3e19b6` (itch #2656136), `pocket:verify` 7/7. Phones and the owner's look still owed.

Slices 9–14 come from the [Pocket polish review](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-pocket-polish-review) (artifacts hub, private). Owner calls, 2026-12-09: enemies wear gentrifier suits (charcoal and gold), street names keep the parody, all six slices ship to production.

## Slice 9 — Layout fits the phone
- **Goal:** nothing runs off the screen on a 430-wide phone, the hub's card art sits inside its frame, and Hora Pico's board has no dead space on the sides.
- **Deliverables:** sheets and their grids clamp to the safe width; a steady scroll gutter; square hub crops clipped to the card corners; the Hora Pico field fills its sides with city.
- **Acceptance:** captures at 390×844 and 430×932 show the help sheet's ✕ inside the screen and no horizontal overflow; tests pass; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #167 · `pocket-744d78d0ba00` (itch #2657056, with slices 10–14)

## Slice 10 — Your crew in club colors, facing the street
- **Goal:** at ★ every hire is easy to tell apart on the Hora Pico board.
- **Deliverables:** crew drawn in their club color with four views (front, back, side, mirrored side) chosen from the nearest street; enemies in charcoal-and-gold gentrifier suits.
- **Acceptance:** a test checks each slot faces its street; captures show the colors; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #169 · `pocket-744d78d0ba00` (itch #2657056)

## Slice 11 — Surprise actors you can see and hear
- **Goal:** the gas truck, the tamalero, Firulais and the pesero appear on the street, do their thing and sound like themselves.
- **Deliverables:** four Maqueta sprites with entrances, their effect shown on the board, effects and voiced calls with every clip in `audio-rights.json`; "microbús" becomes "pesero" in ES and EN.
- **Acceptance:** each actor plays in a capture; mute silences them; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #169 · `pocket-744d78d0ba00` (itch #2657056)

## Slice 12 — Board v2
- **Goal:** Hora Pico's streets look like Maqueta CDMX streets.
- **Deliverables:** asphalt with lane marks and curbs, sidewalks with pavers, crosswalks, street signs (parody names kept), one landmark per map, the city filling the sides.
- **Acceptance:** every map renders in a capture; taps and slots unchanged; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #169 · `pocket-744d78d0ba00` (itch #2657056)

## Slice 13 — Weather v2
- **Goal:** weather changes the street, not just a tint.
- **Deliverables:** rain with wet asphalt, puddles and splashes; night with windows and lamp pools; golden rush hour; contingencia haze; reduced motion drops the particles.
- **Acceptance:** each weather in a capture; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #169 · `pocket-744d78d0ba00` (itch #2657056)

## Slice 14 — Rótulo for Pocket
- **Goal:** Pocket's UI matches the world: sign-painter boards and motion.
- **Deliverables:** the Rótulo skin across the hub and the five games, Bungee display lettering (SIL OFL), press, shine, pop and slide motion; Classic keeps today's UI.
- **Acceptance:** captures of every screen; text contrast holds; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #169 · `pocket-744d78d0ba00` (itch #2657056). Bungee goes on the main action buttons; titles keep the condensed Anton so long names never wrap wider than the phone (the drift this review fixed).
