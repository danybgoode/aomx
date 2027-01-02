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

Slices 15–20 come from the [Hora Pico art pass 2](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-09-hora-pico-art-pass-2) (artifacts hub, private). Owner calls, 2026-12-09: the board shelf over the fixed list; surprise actors get a choice (pay the tamalero, honk the truck); critters have small effects; the five signature moves are approved. Caveat on the actors: they must also leave the road (sidewalk, curb, a planter) so they never jam into the gentrifiers' lane; the bar is "looks and feels top shelf", not "matches the mockup".

## Slice 15 — Hora Pico fits the phone in every state
- **Goal:** the match screen never runs past the right edge, whatever the wave.
- **Cause:** before waves 1, 4, 5 and 6 the "Bring two waves!" button sat next to "Here they come" and the row asked for 460 px of a 374 px page, which widened every row above it.
- **Deliverables:** both bottom buttons shrink their font to fit instead of widening the page; a shorter "Two waves!" label; the event title trims; `pocket_layout_test` renders Hora Pico at 390 and 430 px while building (with ×2 offered), with the shelf open, with a pick, and during a wave.
- **Acceptance:** the layout test fails on the old code (460 of 374) and passes now; Pocket suite passes; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #172 (`27d80d4`) · `pocket-27d80d47f231` (itch #2657645), `pocket:verify` 7/7. No host deploy (no rules change). Phones and the owner's look still owed.

## Slice 16 — The hire shelf
- **Goal:** you choose who holds a corner while seeing the street, and you can see their reach before you pay.
- **Deliverables:** a shelf of sticker cards under the board (the board shrinks a little and stays whole); the first tap shows that neighbor on the corner, see-through, with their reach ring (the Barista's boost ring too, with this run's cards and trique); a second tap hires; role and reach/hit/speed chips; "need $X more" instead of a grey card; ✕ closes it; replaces the hire sheet whose text spilled out of its cards.
- **Acceptance:** client test hires with two taps on a card; layout test keeps the shelf under the board at 390/430; captures; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #172 (`27d80d4`) · `pocket-27d80d47f231` (itch #2657645), `pocket:verify` 7/7. No host deploy (no rules change). Phones and the owner's look still owed.

## Slice 17 — Board v3: curves
- **Deliverables:** the street drawn as one rounded ribbon (curb, asphalt, grit, a lane mark that follows the turns) with gentrifiers, surprise actors, shots and bubbles on the same curve (rules stay on the grid); one seamless sidewalk with staggered pavers; soft camellón planters with moving tufts and flowers; trees that sway out of step with time-of-day shadows; short cables between streetlamps with palomas that take off when a wave starts and sneakers over one; corners as doormats with a glowing chalk ✕; the street remembering the run (petals pile up on the asphalt, "WE LIVE HERE" after the first boss, "NOT FOR SALE" after the second). Each map keeps its landmark. Classic art is unchanged.
- **Acceptance:** a client test keeps the drawn walker within a third of a tile of the rules' position, with no jumps and an exact match away from turns; Pocket suite passes; captures of Roma, Narvarte, Condesa, Polanco and Santa María (rain, night, mid-wave); live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #174 (`5849acd`) · `pocket-5849acd95c66` (itch #2657843), `pocket:verify` 7/7. No host deploy. Phones and the owner's look still owed.

## Slice 18 — Crew moves v1
- **Deliverables:** five signature attacks, one shape each: the Taquero's taco in an arc that leaves salsa on the asphalt (★★ a second taco, ★★★ a trail), the Asambleísta's megaphone waves, the Bicitaxista riding out to the target and back with dust and a "¡ZAS!" on double damage, the Godín's paper plane, the Barista's coffee splash plus steam curling to the neighbors they boost with a cup over each. Every attack has a windup squash and a release; the hit's flash, squash and number wait until the thing lands. Evicted gentrifiers stay until the hit lands, then leave with a rolling suitcase while a coin flies to the Varos counter, which bumps. A 50 ms hit-stop on boss hits and ★★★ evictions only. Reduced motion drops squash, lunge, hit-stop and particles. Classic keeps its lines.
- **Acceptance:** the client test drives the field through a whole wave: attacks are thrown, hits show numbers, every eviction sends a coin, nobody is left waiting or halfway off; Pocket suite passes; captures; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #176 (`2632ed7`) · `pocket-2632ed761c3a` (itch #2657977), `pocket:verify` 7/7. No host deploy. Phones and the owner's look still owed.

## Slice 19 — Surprise set pieces
- **Deliverables:** rules `hora-pico-4`: visitors are announced, arrive 1.5 s later and only then act, then leave; each street has a regular who comes three times as often; the gas truck and the tamalero have an offer. Visitors drive in from a side street or a lot off the board's edge, park on the curb (half on the sidewalk) or cut across the street at who they're after, and leave the same way, depth-sorted with the walkers. Motion follows the rules' ticks at any speed, with eased arrival and departure, a bounce on the road, rocking to a stop, exhaust and wheels that turn with distance (no flicker when parked). An arrow on the board's edge shows where they'll come in. The honk shows rings and pushes the leader back; tamales fly to every crew member.
- **Owner decision, adjusted:** the offer is made **before the wave**, in a "Coming this wave" banner with a button ("Buy tamales $3", "Ask for a honk"), not by tapping the actor mid-wave. Each wave's result is settled by the rules when it starts (that's what lets the server check runs), so a mid-wave tap can't change it. The deal plays out on screen when they park.
- **Status:** ✅ shipped 2026-12-09 · PR #178 (`aa4fa96`) · host `aa4fa96` (rules `hora-pico-4`) · `pocket-aa4fa9651ef9` (itch #2658212), `pocket:verify` 7/7. Phones and the owner's look still owed.

## Slice 20 — Bichos del barrio
- **Deliverables:** in rules `hora-pico-4`, a critter comes by in about half the waves, picked from the run's seed: palomas on the cables (they take off before a wave), the tlacuache (walks out and plays dead: the leader stops for a second), the ardilla (by day: steals a Varo for you), the Xolo (rare: at night after a boss, the next leak costs 1 less patience) and the Ajolote (legendary: rain only, heals 2 patience once a run). Tap a critter on the board, before or during a wave, to befriend it (profile only, not rules). The Collection gets a Bichos shelf: silhouettes with a hint until you meet them, then bronze, silver and gold by how often. New Maqueta renders (`mq_bicho_*`) including a new Xolo.
- **Acceptance:** rules tests for every effect, the offer's legality and cost, regular visitors, the Ajolote's once-a-run and rain-only rule, and a run that takes every offer verifying; client test for the banner, the deal, befriending and the shelf; layout test with the banner at 390/430; host deployed before the client; live on itch.
- **Status:** ✅ shipped 2026-12-09 · PR #178 (`aa4fa96`) · host `aa4fa96` (rules `hora-pico-4`) · `pocket-aa4fa9651ef9` (itch #2658212), `pocket:verify` 7/7. Phones and the owner's look still owed.

## Slice 21 — First-party game hub
- **Goal:** players can start the game that fits their device in one tap from our own site, then keep using itch as a fallback.
- **Deliverables:** responsive universe cards (Pocket first on phones, RTS first on desktop); first-party `/play/rts/` and `/play/pocket/` routes built from clean Web exports at the same commit; Pocket PWA install from iOS and Android with its launch URL opening Pocket; touch-safe home and fullscreen controls; exact CORS origin allowlist for both Pages and itch; release assembly, byte-for-byte live verification and documented Cloudflare Pages deploy.
- **Acceptance:** local release verification checks the PWA manifest, offline worker, both game routes and file-size limits; production serves both Web games from the Pages origin; the host allows only the two intended Web origins; matching RTS Web/macOS and Pocket builds remain on itch as mirrors; record the deployment and checks.
- **Status:** ✅ shipped 2026-12-10 · PR #180 (`d969816`) · [release record](../docs/release/first-party-game-hub-release-2026-12-10.md) · Pages deployment `0577bb5a` · host `d969816` · itch `public-d969816abce6` (Web #2667977, macOS #2667979), `pocket-d969816abce6` (#2667981) · `public:verify` 18/18, `pocket:verify` 7/7. Physical phone install and live gameplay remain unverified.

## Slice 22 — Pocket stays steady and alive
- **Goal:** Pocket keeps a stable portrait layout beneath iOS system chrome on the first-party site and installed iOS PWA, and its neighbors feel alive between actions.
- **Inputs:** Pocket shell, hire shelf, critter field and run summaries.
- **Deliverables:** game-column width stays tied to viewport width as mobile browser chrome moves; the installed PWA reserves the iOS status area and hides the redundant site-home overlay during a match; hire stat chips use Web-safe text and wrap within the shelf; street critters wander, animate while perched and react when befriended; summary art is drawn smoothly at a size suited to its source.
- **Acceptance:** at 390×844 and 430×932, opening and closing sheets or the hire shelf does not shift the game width or put controls beyond the screen; the status bar never obscures the match HUD and the external home link does not cover match controls; all shelf chips remain readable; visible critters move and react to a tap, with reduced motion respected; both result screens show smooth art; the first-party page and installed PWA pass an iPhone Safari walkthrough before release.
- **Status:** 🚀 live 2026-12-10 · PR #182 · commit `caeb57e20990` · [release record](../docs/release/pocket-mobile-polish-release-2026-12-10.md) · Pages `835a3fed` · itch `public-caeb57e20990` (Web #2668768, macOS #2668774), `pocket-caeb57e20990` (#2668778). Physical iPhone Safari acceptance smoke remains open.

## Slice 23 — Hora Pico board holds still (root cause of the resizing)
- **Goal:** the Hora Pico board keeps one size and one place for the whole run on the installed iPhone PWA, and the hire shelf's cards are always fully on screen.
- **Root cause (owner's iPhone report, 2026-12-10):** the match screen was one vertical stack with the board taking "whatever is left", and the board draws itself to fit that space. Every other row changed height with its content (the event's text running to two lines, the visitor banner coming and going, the hint wrapping, the hire shelf opening and then growing when a pick added a description and a second row of chips), so the board zoomed in and out several times per wave. When the stack's minimum was taller than the phone, the bottom of the shelf was pushed off screen, under the home bar. Slices 9, 15 and 22 checked width only; nothing checked height or the board's rect.
- **Deliverables:** a fixed-height strip container (`game/pocket/band.gd`): the event strip and the bottom dock never change height, and they clip their own content instead of growing. The dock shows either the build controls (visitor banner, hint, go buttons) or the hire shelf, one at a time. The event rule is cut at two lines; tapping it reads the whole rule. The picked card says "Hire!" (or what you're missing), the shelf title carries the price, and the stat chips fit one row. Pocket pads the iPhone's safe area (home bar) on the Web, read from CSS `env()`, and on native mobile.
- **Acceptance:** `pocket_layout_test` drives every twist, every visitor with and without its deal, the shelf with each pick and the "need more" warning, closing it and a wave, at 430×873, 390×844, 390×760 and 375×667 in English and Spanish: the board's rect never changes, both strips fit their content, nothing ends below the phone's bottom edge. Pocket suite passes; captures; owner's iPhone PWA look.
- **Status:** ✅ shipped 2026-12-11 · PR #188 (`4f07c0e`) · [release record](../docs/release/pocket-board-holds-still-release-2026-12-11.md) · Pages `1e2ac2cd` · itch `public-4f07c0ea209e` (Web #2674120, macOS #2674122), `pocket-4f07c0ea209e` (#2674125). Owner confirmed it's steady on iPhone; board too small → slice 24.

## Slice 24 — Hora Pico: a bigger board and a hire bar that's always there
- **Goal:** the board gets most of the phone, and hiring is two taps, like planting a seed packet (owner, 2026-12-11: "it is definitely steady now, but the actual game area is very small").
- **Deliverables:** the event is a chip beside patience (tap for the rule); one ticker over the hire bar says what matters now (the pick and its stats, a problem, who's coming this wave with their offer as a button, or what to do next; tap it to read more); the five neighbors sit in a hire bar under the board at all times. Pick a card, then a glowing corner: hired. Or a corner first: the pick shows there with its reach, and a second tap hires. The modal hire shelf is gone. Cards dim when you can't pay or during a wave. Strips stay fixed-height (slice 23).
- **Acceptance:** `pocket_layout_test`: board rect unchanged through every twist, visitor, corner and card pick (both orders), warning, message and wave at 430×873, 390×844, 390×760 and 375×667 in English and Spanish; the board is over half the screen; strips fit their content. Client test hires corner-first and card-first. Pocket suite and `pocket:integration` pass; captures; owner's phone look.
- **Status:** ✅ shipped 2026-12-11 · PR #190 · [release record](../docs/release/hora-pico-slices-24-26-release-2026-12-11.md) · Pages `ecd7cc47` · `pocket-0a8d10be9738` (#2675174).

## Slice 25 — Hora Pico: hire during the wave (rules hora-pico-5)
- **Goal:** waves are something you play, not something you watch: like Plants vs. Zombies, you can put neighbors on corners while the gentrifiers are coming.
- **Deliverables:** during a wave the hire bar stays live. Pick a neighbor, tap a glowing corner, and they join before the next tick, paid from what you had at the start plus what the wave has paid so far (coins can make someone affordable mid-wave). Upgrades and send-homes still wait for the wave to end. Rules `hora-pico-5`: the `wave` action takes `hires` [{tick, slot, id}] in tick order. The screen plays the wave live and settles it with those hires when it ends, and the rules replay each hire at its tick, so the host still checks every run. Pre-wave funds now include the tax event on screen too (`wave_funds()`).
- **Acceptance:** rules tests for a legal mid-wave hire matching the on-screen wave tick for tick, unaffordable, taken corner, out-of-order, after-the-wave and fractional ticks all refused without changing the run, and a full run with a mid-wave hire verifying after a JSON round trip. Client test hires during a wave and checks the settled wave equals what was watched. Pocket suite, `pocket:integration` and `npm test` pass. Host deployed with this commit before the client.
- **Status:** ✅ shipped 2026-12-11 · PR #191 · [release record](../docs/release/hora-pico-slices-24-26-release-2026-12-11.md) · host `0a8d10b` (rules `hora-pico-5`) · `pocket-0a8d10be9738` (#2675174).

## Slice 26 — Hora Pico: streets as wide as the phone
- **Goal:** the street fills the phone's width instead of a narrow column (owner, 2026-12-11: "the map could use much more width, playable area is very stretched").
- **Why the grid:** every street was laid on a 7×11 grid (0.64 wide per tall); the board's space is about 0.8 in the installed app and near 1.0 in Safari, so no amount of trimming the controls could fill it. The grid is now 9×11 (rules `hora-pico-5`, shipping with slice 25).
- **Deliverables:** all eight streets re-laid on 9 columns: turns spread across the width, and each corner moves with the stretch of street it guards, then is nudged to the best-covering spot nearby (corner count unchanged), tuned so every map's bot win rate stays in its tier's band and close to before (roma 90→80, doctores 55→62, narvarte 60→72, condesa 80→77, tepito 40→35, polanco 45→50, santa_maria 45→55, santa_fe 25→32). The board runs edge to edge; the rows around it keep their margins. The event chip's ⓘ (a missing glyph on the Web, shown as a box) is a drawn badge; the ticker drops its empty icon gap; the flat's RENOVATED sign fits its banner.
- **Acceptance:** `hora_pico_test` (path and corner legality, balance bands, cheap-bot check); `pocket_layout_test` adds "the street spans at least 80% of the screen's width" at every size and language; Pocket suite, `pocket:integration`, `npm test`; captures of all eight streets; owner's phone look.
- **Status:** ✅ shipped 2026-12-11 · PR #192 · [release record](../docs/release/hora-pico-slices-24-26-release-2026-12-11.md) · host `0a8d10b` · `pocket-0a8d10be9738` (#2675174). Owner approved on iPhone preview.

Slices 27–31 come from the [Hora Pico art audit](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-11-hora-pico-art-audit) (artifacts hub, private). Owner calls, 2026-12-11: direction **A · Ilustrado CDMX** (2D hand-drawn cast, thick ink outlines, big faces and props, on a quiet street; cut-out animation); a **portrait board 6 columns** wide; the art stays **agent-built** (no illustrator); the board size may change (new rules version, host deploy, balance retune). The street-entry glyph fix ships along the way.

## Slice 27 — Hora Pico board v3: six columns, loud units on a quiet street (rules hora-pico-6)
- **Goal:** on a phone, the people on the board are the first thing you see: cells about 1.4× bigger, gentrifiers taller than a cell, outlined units, and a street with fewer things competing with them.
- **Why 6 × 7:** the board's space is 390 wide and 428–513 tall on every phone Pocket supports; six columns by seven rows keeps the street ≥ 80% of the width on the shortest screen (6 × 8 would drop the cell to 53).
- **Deliverables:** rules `hora-pico-6` on a 6 × 7 grid (cells 61–65 instead of 43): all eight streets re-laid with their character (entry side, turn count, where the flat sits). A short street makes every corner see more of it, so gentrifiers walk at 75% of their old pace (about the same speed on screen, the Bicitaxista's "in a hurry" line scaled with it), arrive 1.1 s apart instead of 0.8 s (bigger walkers no longer pile up), and the tiers' health went up; then each street's corners were moved by a search until the plain bot's win rate matched today's (same corner counts). Board: units sized from the cell (gentrifiers ≈ 1.25 cells, bosses bigger, crew ≈ 1.05 plus their star growth), a dark ink outline around every unit, fewer planters and trees. Glyphs the Web fonts lack, which showed as boxes: the street-entry "▼" is a drawn arrow that points the way the street comes in, stat lines say "+30%"/"−20%" instead of "▲"/"▼", the how-to arrow is "›"; `hora_pico_test` now fails on any symbol Hora Pico draws that no shipped font has.
- **Acceptance:** `hora_pico_test` (legality, balance bands, determinism, a recorded run verifying, shipped glyphs); `pocket_layout_test` at all four phones in both languages (board still, over half the screen, street ≥ 80% wide); Pocket suite, `pocket:integration`, `npm test`, `i18n:check`; captures of all eight streets; owner's look on the iPhone preview. Host deployed before the client.
- **Status:** ✅ shipped 2026-12-11 · PR #195 (`47a497a`) · [release record](../docs/release/hora-pico-board-v3-release-2026-12-11.md) · host `47a497a` (rules `hora-pico-6`) · Pages `35ce9b5b` · `pocket-47a497a80c26` (#2680144). Owner approved on the iPhone preview.

## Slice 28 — Ilustrado style key in the engine
- **Goal:** the Taquero, the Airbnb host and the Mirrey, plus the street, drawn in Ilustrado CDMX and playable, so the owner can compare it with Maqueta on a phone.
- **Deliverables:** an `art/ilustrado` pipeline: the cast as layered SVG parts posed per frame (cut-out: legs round the hip, arms round the shoulder, the head bobs), rendered at 3× in headless Chrome by `scripts/render-ilustrado-art.mjs` into `il_*` sprites and `game/assets/ilustrado-pack.json`; the art validator checks the pack (sources hash, contract, frames, every `il_` id standing in for a Maqueta one, 3 MB budget). Taquero in ★/★★/★★★ (gold band, then a gold-banded toque) with idle and throw; the Airbnb host (selfie phone, pink suitcase) and the Mirrey (aviators, sweater on the shoulders, key fob) walking in three views; their portraits. `ArtCatalog.ilustrado` draws `il_` art over Maqueta; Settings has "Hora Pico: Ilustrado art (preview)" (off by default while the cast is incomplete), and only Hora Pico turns it on, while it's open. With it on, the street is warm cantera with an inked curb and a string of papel picado.
- **Acceptance:** `maqueta_pocket_test` (switch off by default and saved, Hora Pico only, tiers, views, portraits, pivots); art validator; Pocket suite, `pocket:integration`, `npm test`, `i18n:check`; captures in both looks; owner's look.
- **Status:** ✅ shipped 2026-12-11 · [PR #197](https://github.com/danybgoode/aomx/pull/197), `b3b211f`, client only (host stays `47a497a`), Pages `dc4fa4bd`, `pocket-b3b211fac59d` #2681153 ([record](../docs/release/hora-pico-ilustrado-key-release-2026-12-11.md)).

## Slice 29 — The whole cast in Ilustrado
- **Goal:** every neighbor, gentrifier and boss in Hora Pico in the new look, each told apart by silhouette, animated.
- **Deliverables:** the rest of the cast in `art/ilustrado/cast.js`, each with a prop that reads at phone size. Crew in ★/★★/★★★ and three views, idle and attack: the Asambleísta (afro and bandana, a placard held high, the megaphone shouts on attack), the Bicitaxista (rider and canopied cab; rings the bell, wheels spin), the Godín (square glasses, lanyard, laptop under the arm, memos thrown as paper planes), the Barista (man bun, beard, apron, raises a latte with a heart). Gentrifiers walking in three views: the Valet (vest, gold bow tie, valet cap, a cone and a twirling key ring, leans forward), the Broker (wide suit, silver swoop, a glass tower model and a briefcase). The two mid-bosses that borrow crew ids: El Coach de Coworking on the Godín's red id (puffer vest, headset, a chart that only goes up) and La del Brunch on the Barista's (mimosa, a dog in her tote). Portraits for all six. Tiers: ★★ a gold piece (bandana, cap, tie, apron straps), ★★★ more gold (megaphone, canopy fringe, glasses and a rosette, apron trim). 72 sprites, 2.03 MB.
- **Acceptance:** `maqueta_pocket_test` checks every defender in every tier and view, every portrait, and every enemy, boss, mid-boss and final by the sprite id the field picks, all resolving to Ilustrado; archetypes Hora Pico doesn't use stay Maqueta. Art validator; Pocket suite, `pocket:integration`, `npm test`, `i18n:check`; captures; owner's look.
- **Status:** ✅ shipped 2026-12-11 · [PR #199](https://github.com/danybgoode/aomx/pull/199), `8280612`, client only (host stays `47a497a`), Pages `eec94a16`, `pocket-82806128f9ce` #2681393 ([record](../docs/release/hora-pico-ilustrado-cast-release-2026-12-11.md)). Switch still off by default.

## Slice 30 — La cuadra cambia
- **Goal:** the block visibly gentrifies as you leak (façades go gray, rótulos become CONCEPT STORE, SE RENTA signs) and gets its color back after clean waves. Presentation only, from the `leak` events.
- **Deliverables:** a block level in the field, 0 to 1: patience lost ×1.6, minus 0.22 per clean wave in a row (a leak during the wave cancels the streak); it eases toward its target so pieces turn one at a time, live during a wave. In order: a FOR RENT sign on a post, the papel picado goes beige flag by flag, a hand-painted rótulo (TACOS / TORTAS / JUGOS) flips into a black CONCEPT STORE board, camellones are poured into concrete cubes with one succulent, WE LIVE HERE gets rolled over in gray, a rental scooter dock, a second FOR RENT sign, the façades round the board go gray, and the sidewalk cools. Clean waves run it back. Signs stand on free sidewalk near the street, clear of corners, tags and your flat, and hang toward the middle of the board. Both Maqueta and Ilustrado; the flat's own four states stay.
- **Acceptance:** `pocket_client_test` (a fresh block is ours, patience lost raises it and clean waves lower it, pieces turn in order, signs on free sidewalk, the run's hash untouched); the Pocket suite, `pocket:integration`, `npm test`, `i18n:check`; captures at several patience levels in both looks; owner's look.
- **Status:** ✅ shipped 2026-12-11 · [PR #201](https://github.com/danybgoode/aomx/pull/201), `741609d`, presentation only (host stays `47a497a`), Pages `8670f1c4`, `pocket-741609da0990` #2681509 ([record](../docs/release/hora-pico-cuadra-cambia-release-2026-12-11.md)).

## Slice 31 — Sent home, each in its own way
- **Goal:** the payoff beat when a gentrifier is evicted, plus the bits that need no rules change. (Split from the original slice 31 on 2026-12-11 so the rules bits ship on their own as slice 32.)
- **Deliverables:** sent-home exits that last 1.3 s: the Airbnb host drags her pink suitcase off; la grúa tows the Mirrey's red car while he runs after it; the Valet chases his bouncing key ring; the Broker's render blows away and he follows it; everyone else walks off. Exits stay solid and fade only at the end, and the ink outline fades faster so they don't leave dark ghosts. The Mirrey's aviators spin off at half health and he finishes the street shocked (an Ilustrado `_bare` sprite in side and front views; the validator lets a `_bare` id stand in for the id without it). The Airbnb host's phone flashes a selfie every few seconds. Looks only.
- **Acceptance:** `maqueta_pocket_test` (the bare Mirrey loads and walks); art validator; Pocket suite, `pocket:integration`, `npm test`, `i18n:check`; staged captures of each exit; owner's look.
- **Status:** ✅ shipped 2026-12-12 · [PR #203](https://github.com/danybgoode/aomx/pull/203), `4039b77`, looks only (host stays `47a497a`), Pages `56377f58`, `pocket-4039b77ac78d` #2685488 ([record](../docs/release/hora-pico-sent-home-release-2026-12-12.md)).

## Slice 32 — Gentrifier bits that change the street (rules)
- **Goal:** the Valet cuts through a parking lot as a shortcut unless a Bicitaxista is in reach; the Broker plants a SE VENDE board on an empty corner that blocks hiring there until a neighbor's reach clears it; the Airbnb host stops for a selfie (a second standing still, a gift for the Taquero's splash). A rules version, a host deploy and a balance pass.
- **Deliverables (rules `hora-pico-7`):** each Airbnb host stops once for a selfie 45% of the way in, for 0.8 s. Each Valet cuts two tiles ahead through a parking lot 30% of the way in, unless a Bicitaxista has him in reach then ("No shortcuts!"). Each Broker plants SE VENDE on the first corner he passes (within 1.2 tiles): whoever stands there stops working and nobody can be hired there until he's sent home or 2 s pass. The original "empty corner until a hire's reach clears it" never fired: by wave 6, when Brokers arrive, the bot has filled every corner. Balance: Airbnb host health 135 → 140. Mixed bot over 40 seeds, before → after: roma 77 → 77, doctores 65 → 65, narvarte 72 → 72, condesa 80 → 65, tepito 35 → 35, polanco 50 → 55, santa_maria 57 → 42, santa_fe 35 → 57; cheap bot 0%; all inside their bands. The view shows a selfie flash and "Selfie!", the Valet's dash across, the board on the corner with the neighbor dimmed, and "Board down!". The screen refuses a hire on a boarded corner.
- **Acceptance:** `hora_pico_test` (the selfie stop, the shortcut and a Bicitaxista stopping it, the board planted on the passed corner and silencing it, the board down when the Broker goes home or after 2 s, no board outlasting its wave; balance bands); the Pocket suite, `pocket:integration`, `npm test`, `i18n:check`; captures; owner's look; host deploy before the client ships.
- **Status:** ✅ shipped 2026-12-12 · [PR #205](https://github.com/danybgoode/aomx/pull/205), `238b8ab`, host `238b8ab` (rules `hora-pico-7`), Pages `bf736dc1`, `pocket-238b8ab7595a` #2685972 ([record](../docs/release/hora-pico-gentrifier-bits-release-2026-12-12.md)).

Slices 33–37 come from the [leaderboard pitch](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-13-leaderboard-pitch) (artifacts hub, private). Owner calls, 2026-12-13: start with Pocket only (the RTS and Meteoro wait for verified results), the reward is the Cibeles fountain, the fight for Cibeles comes forward from #38, aliases stay but get funkier in the spirit of the Wu-Tang name generator, and everything ships to production. They ship together on one branch, `feat/la-tabla-del-barrio`.

## Slice 33 — Funkier aliases
- **Goal:** the names on the board are fun to pass: Wu-Tang-generator energy remixed with La Roma, still never typed by anyone (D4).
- **Deliverables:** `aliasFor` picks one of three shapes from the install hash: style + street thing ("Lethal Tlacoyo"), title + thing ("Inspectah Pesero", "Ol' Dirty Bolillo") or thing + rank ("Pambazo Monk"), from append-only lists in `src/pocket/service.mjs` (about 1,560 names; no real members' names). Boards and run pages name players from the device hash at read time, so older runs get the new names too; stored ghost names stay as they were so a day's daily never changes mid-day.
- **Acceptance:** `npm test` (stable per device, rarely repeated, two or three words, no numbers).
- **Status:** ✅ shipped 2026-12-13 with slices 34–37 · [PR #212](https://github.com/danybgoode/aomx/pull/212), `b44170f`, host `b44170f`, Pages `2a238e47`, `pocket-b44170f65eaa` #2701426 ([record](../docs/release/la-tabla-del-barrio-release-2026-12-13.md)).

## Slice 34 — The board you can read
- **Goal:** the podium, then the five around you, instead of a top-8 list where you're usually missing.
- **Deliverables:** `board()` also returns `podium`, `around` (two above you, you, two below) and `mine_colonia` (your colonia's rank and whether your run is in its three best). The board sheet gets Today · Yesterday · This week tabs, colonia color dots, your row highlighted, colonia bars, and "resets at midnight in Mexico City".
- **Acceptance:** `npm test` (window, colonia counting), `pocket_client_test` (podium, gap, window, Today/Yesterday ask for the right Mexico City day); captures at 390×844 in ES and EN.
- **Status:** ✅ shipped 2026-12-13 · [PR #212](https://github.com/danybgoode/aomx/pull/212), `b44170f`, host `b44170f`, Pages `2a238e47`, `pocket-b44170f65eaa` #2701426 ([record](../docs/release/la-tabla-del-barrio-release-2026-12-13.md)).

## Slice 35 — The result card
- **Goal:** right after a checked daily run: how many neighbours you passed, and what you did for your colonia.
- **Deliverables:** `submit` returns `moved` (places climbed from last place or your earlier best; a worse run never moves you down). Pleito and Hora Pico show "▲ You passed N neighbors", "It counts for Roma Sur" and "Roma Sur is #2 of the colonias today" under the checked line.
- **Acceptance:** `npm test`; `pocket_client_test`.
- **Status:** ✅ shipped 2026-12-13 · [PR #212](https://github.com/danybgoode/aomx/pull/212), `b44170f`, host `b44170f`, Pages `2a238e47`, `pocket-b44170f65eaa` #2701426 ([record](../docs/release/la-tabla-del-barrio-release-2026-12-13.md)).

## Slice 36 — The fight for Cibeles (from #38)
- **Goal:** a weekly reason to come back for your colonia.
- **Deliverables:** `POST /v1/match/pocket/week`: Monday to Sunday in Mexico City, every mode with a daily; each day and mode, scores are scaled to that day's winner (100) and a colonia adds its three best; cached a minute, last week's winner too. The week tab shows the standings and last week's winner; the hub shows "Last week Condesa took Cibeles".
- **Acceptance:** `npm test` (scaling, week bounds, last week); `pocket_client_test`.
- **Status:** ✅ shipped 2026-12-13 · [PR #212](https://github.com/danybgoode/aomx/pull/212), `b44170f`, host `b44170f`, Pages `2a238e47`, `pocket-b44170f65eaa` #2701426 ([record](../docs/release/la-tabla-del-barrio-release-2026-12-13.md)). #38 keeps seasons, colonia membership screens and replays.

## Slice 37 — Showing up, and the Cibeles fountain
- **Goal:** a board anyone can top: days played, not score.
- **Deliverables:** the server counts the Mexico City days this week with a verified run (`playedDays`); the week tab shows a Mon–Sun strip; five days put the Cibeles fountain (`decor_cibeles`, art `prop_cdmx_cibeles`) in your flat, granted from the week tab or the hub.
- **Acceptance:** `depa_test`, `pocket_client_test`, the Postgres store test; captures.
- **Status:** ✅ shipped 2026-12-13 · [PR #212](https://github.com/danybgoode/aomx/pull/212), `b44170f`, host `b44170f`, Pages `2a238e47`, `pocket-b44170f65eaa` #2701426 ([record](../docs/release/la-tabla-del-barrio-release-2026-12-13.md)).

## Slice 38 — board_viewed, and the board read
- **Goal:** the pitch's measurement: does looking at the board go with coming back on a later day?
- **Why not the funnel:** ingest rejects every Pocket event that isn't test traffic until the owner decides whether Pocket counts toward returning commanders (D5, `pocket_measurement_undecided`), so a funnel `board_viewed` would be thrown away. Board views are kept on the Pocket service instead, next to the verified runs they're compared with, under the same pseudonymous install hash and the same 30-day retention.
- **Deliverables:** migration `009_pocket_board_views.sql` (one row per device, Mexico City day, surface and mode, with a count and best rank shown). The host records a look when the board's Today or Yesterday tab or the week tab asks (`seen`), and the result card on a ranked daily; the hub's banner check doesn't count. A failed write never costs the board. Retention deletes views with the runs. `npm run pocket:board-read` (read-only, retention role) prints devices whose first verified run is in the window, split by whether they opened a board tab that day, with how many finished another verified run on a later Mexico City day within seven days; young cohorts are pending, and under 100 players the read is directional.
- **Acceptance:** `npm test` (counting, the banner not counting, a failed write, the read), the Postgres test (grants, upsert, retention and device deletion), `pocket_client_test` (each tab sends `seen`); migration applied on the VM before the host deploy.
- **Status:** ✅ shipped 2026-12-13 · [PR #214](https://github.com/danybgoode/aomx/pull/214), `e2fb637`, migration 009, host `e2fb637`, Pages `e938e3f3`, `pocket-e2fb6370071d` #2701881 ([record](../docs/release/board-viewed-release-2026-12-13.md)). The VM operator link moved to `0b4a1c5` on 2026-12-13 ([PR #216](https://github.com/danybgoode/aomx/pull/216)); retention now covers Pocket rows.

## Slice 39 — Pocket counts toward the North Star (D5), and board_viewed in the funnel
- **Goal:** the owner's calls of 2026-12-13: Pocket play counts toward returning commanders, reported per game; `board_viewed` also goes through the funnel.
- **Deliverables:** ingest no longer refuses real Pocket events (`pocket_measurement_undecided` is gone). A new event type, `board_viewed`, is Pocket-only, with no match and a `surface` of `result`, `today`, `yesterday` or `week`. The report adds `by_game` (RTS · Pocket returning commanders, accepted events and observed baseline) and `by_game.pocket.board`, the board read over funnel events. The Godot outbox queues one look per mode, surface and UTC day from the board tabs and the result card. The North Star doc, event contract and D5 row are updated.
- **Limit:** no public build sends funnel events yet: public exports have no ingest endpoint and mark play as test traffic (see track-launch-play-funnel). Until public measurement is turned on, the Pocket-service read from slice 38 is the one with real data.
- **Acceptance:** `npm test` (D5, board_viewed validation, per-game report and board read), `pocket_client_test` (one look per tab and day), `outbox_test`.
- **Status:** ✅ shipped 2026-12-13 · [PR #217](https://github.com/danybgoode/aomx/pull/217), `0b4a1c5`, host `0b4a1c5`, Pages `49b53f63`, `pocket-0b4a1c5fe4cd` #2702568 ([record](../docs/release/pocket-counts-and-operator-link-release-2026-12-13.md)). Live numbers wait on public measurement.

Slices 40–41 come from the [La Tabla design](https://github.com/danybgoode/artifacts/tree/main/laroma/2026-12-13-leaderboard-design) (artifacts hub, private), which replaces the earlier leaderboard pitch. Owner calls, 2026-12-13: yes to all five recommendations, start with Pocket, keep it as plain as any game's leaderboard, and ship to production; the owner plays it afterwards.

## Slice 40 — P0 · Par tables
- **Goal:** one fair unit, Puntos de barrio, across every Pocket mode.
- **Deliverables:** `game/tests/pocket_par.gd` runs the practice bots and writes `game/content/pocket_points.v1.json`. Par is a good run (75th percentile) on each mode's normal setting: Pleito, Hora Pico per street at Normal, 30 Turnos per rival count against the easiest computer, La Mudanza per level. `src/pocket/points.mjs`: points = 200 × min(3, score ÷ par) × difficulty × handicap, with difficulty capped at 2. Difficulty steps: Hora Pico ×0.8–×1.6 by level × street weight; 30 Turnos ×1/1.3/1.6 by computer level × ×1/1.15/1.3 by rivals; La Mudanza ×1 at truck 1 to ×2 at truck 560. Handicap: Pleito locked people +3% each (max +20%); La Mudanza boosters −15% each, counted by the server.
- **Acceptance:** `tests/pocket-points.test.mjs` (the table matches every rules version, par is about 200, harder setups are worth more, the cap, unknown setups earn nothing). Re-run `pocket_par.gd` after any rules change.
- **Status:** ✅ shipped 2026-12-13 · [PR #221](https://github.com/danybgoode/aomx/pull/221), `5b969cc`, migration 010, host `5b969cc`, Pages `8b78cf3e`, `pocket-5b969cc6ef72` #2703996 ([record](../docs/release/la-tabla-release-2026-12-13.md)).

## Slice 41 — P1 · La Tabla in Pocket
- **Goal:** a plain leaderboard where every finished Pocket match counts.
- **Deliverables:** the hub submits every finished match (Pleito, Hora Pico on any street and level, 30 Turnos solo, La Mudanza) to be replayed and scored. Migration `010_pocket_points.sql` adds `points`. `POST /v1/match/pocket/tabla` returns this week or today, all games or one: a player's total is their 2 best matches per mode per day, with the top 20, the players around you and who's just ahead. Client:
  - a "Leaderboard" tile first on the hub, showing your rank;
  - the leaderboard screen (This week / Today, game filters, a "Play to climb" button, "How points work");
  - "+N points · #rank this week" first on every result screen, with apartment rewards in one line;
  - a colonia chosen automatically and changeable in Settings.
  
  Pleito and Hora Pico "Board" buttons open the leaderboard. The `pocket.mudanza_enabled` flag was created (on).
- **Acceptance:** `npm test`, the Pocket Godot suite, `pocket:integration`, `i18n:check`; real recordings from all four modes re-simulated by headless Godot and scored.
- **Status:** ✅ shipped 2026-12-13 · [PR #221](https://github.com/danybgoode/aomx/pull/221), `5b969cc`, migration 010, host `5b969cc`, Pages `8b78cf3e`, `pocket-5b969cc6ef72` #2703996 ([record](../docs/release/la-tabla-release-2026-12-13.md)).

Slices 42–44 come from the owner's RTS feedback of 2026-12-21 (fog, lost workers, fields, duplicate marks). Owner calls the same day: starting resources show from 0:00, blue markers over yellow circles, release to production. They change no rules, so the match host stays as it is. Slice 45 (workers appear in front, rally points, optional field auto-renew) changes rules and invalidates saves; it waits to ship with the RTS lore pass (#30).

## Slice 42 — One mark per action
- **Goal:** the board says each thing once, in blue.
- **Deliverables:** every ground mark is the same diamond: soft under your units, larger and brighter when selected, 2×2 under a selected building. An accepted order leaves one blue diamond on its tile that fades in a second. Gone: the yellow selection circle, the marker that never cleared, the flash ring with text and the "+" rings. A refused order still explains itself in red.
- **Acceptance:** `game/tests/readable_board_test.gd`; before and after renders in Maqueta and Classic.
- **Status:** ✅ shipped 2026-12-21 · [PR #225](https://github.com/danybgoode/aomx/pull/225), `fff5c0f`, client only (host stays `5b969cc`), Pages `699b1c07`, `public-fff5c0f77dba` #2811146 / #2811114 ([record](../docs/release/rts-readable-board-release-2026-12-21.md)). The owner's look still owed.

## Slice 43 — Fog you can read
- **Goal:** know what you know, and see where to scout.
- **Deliverables:** your four starting sources show dimmed on the board and minimap from 0:00 on every map; expansions, discoveries and enemy sources still need scouting. Unexplored ground is clearly darker than explored. Any known source can be clicked and gathered from in fog.
- **Acceptance:** `readable_board_test.gd` on all five maps; `large_map_render_probe.gd` p95 within budget.
- **Status:** ✅ shipped 2026-12-21 · [PR #225](https://github.com/danybgoode/aomx/pull/225), `fff5c0f`, client only (host stays `5b969cc`), Pages `699b1c07`, `public-fff5c0f77dba` #2811146 / #2811114 ([record](../docs/release/rts-readable-board-release-2026-12-21.md)). The owner's look still owed.

## Slice 44 — Never lose a worker
- **Goal:** find, select and employ every worker.
- **Deliverables:** units at least 40% hidden by a building show an outline; units in front of a building are always drawn in front of it (they could be drawn behind); an "Idle workers" button and the period key cycle through idle workers; right-clicking an empty field (or Gather, then the field) plants it again, and a notice says when a field runs out. Online, the invited player now sees and renews their own fields (the two lists were swapped).
- **Acceptance:** `readable_board_test.gd`.
- **Status:** ✅ shipped 2026-12-21 · [PR #225](https://github.com/danybgoode/aomx/pull/225), `fff5c0f`, client only (host stays `5b969cc`), Pages `699b1c07`, `public-fff5c0f77dba` #2811146 / #2811114 ([record](../docs/release/rts-readable-board-release-2026-12-21.md)). The owner's look still owed.

## Slice 45 — Workers in front, meeting points, fields that replant
- **Goal:** new people are where you can see them, and routine work repeats itself.
- **Deliverables:** units come out in front of their building; the Vecindad and the Cantina have a meeting point (right-click or the button), and workers sent to a resource start gathering it; an empty field is planted again by its worker for the usual 4 Materials and 2 Varos, on by default with a switch on the Vecindad. Online rooms now accept planting, which the match service was refusing.
- **Rules:** `godot-4.7.2-skirmish-14`, `la-roma-world-8`, command schema 4, state schema 9. Older saves and replays no longer load; the host goes first.
- **Acceptance:** `game/tests/rts_roles_test.gd`, `npm run multiplayer:integration` (planting, meeting points and privacy online), `newcomer_opening_test.gd`, `opponent_scenario_report.gd`.
- **Status:** ✅ shipped 2026-12-21 with [#30 sprint 1](02-civilizations-and-world/rts-lore-pass/sprint-1.md) · [PR #227](https://github.com/danybgoode/aomx/pull/227), host `ae06139`, Pages `e767d97e`, `public-af48a01a91be` #2812043 / #2812044 ([record](../docs/release/rts-lore-pass-s1-release-2026-12-21.md)). The owner's playthrough still owed.

## Slice 46 — Pocket speaks Mexican
- **Goal:** the Spanish voices sound like Mexico City, not Spain. Owner feedback of 2026-12-28.
- **Deliverables:** all 155 Spanish clips recorded again with an es-MX/LatAm model (MIT) and 17 invented speakers made from public domain Mexican recordings (`scripts/mexican_voice.py`). A take is rejected when a recogniser can't follow the words or hears Spain's "th". English clips, lines and rules are unchanged, so the match host stays as it is.
- **Acceptance:** `tests/pocket-audio.test.mjs` accepts only the Mexican source for Spanish clips; the Pocket Godot suite; the owner's ear.
- **Status:** ✅ shipped 2026-12-28 · [PR #255](https://github.com/danybgoode/aomx/pull/255), `e127df2`, client only (host stays `1bd4c5d`), Pages `40f23dbb`, `pocket-e127df23067a` #2943826 ([record](../docs/release/pocket-mexican-voices-release-2026-12-28.md)).

## Slice 47 — The RTS in pixel art
- **Goal:** a match looks drawn by hand and could only be Mexico City. Owner calls of 2026-12-28: big heads at 32 px, tools of their trade as weapons, pixel replaces Classic and becomes the default once complete, RTS only.
- **Deliverables:** the street (`art/pixel/juego.py`), the eight characters in eight directions (`art/pixel/taquero.py`, `elenco.py`, packed by `hoja.py`), the Taquero as the Poblanos' close fighter with his own words, his stand as their avenue closure, construction sites, paper planes and notices in flight. Maqueta stays in Settings. Also: a tap near the edge of a phone no longer sends the camera away, and stands are drawn in depth order.
- **Acceptance:** the manifest check fails if anything a match draws has no pixel twin; `pixel_art_test`; the exported Web build played in a browser; the owner's look.
- **Status:** ✅ shipped 2026-12-28 · [PR #257](https://github.com/danybgoode/aomx/pull/257), `10d4338`, client only (host stays `1bd4c5d`), Pages `8e3afe08`, `public-10d4338d801c` Web #2945236, macOS #2945238 ([record](../docs/release/rts-pixel-art-release-2026-12-28.md)). Waiting on the owner's look.

## Slice 48 — Morning to night
- **Goal:** the match clock moves the light, so every minute of a match looks different. Owner's pick of 2026-12-28.
- **Deliverables:** early morning, noon at 3:00, golden hour when Cibeles opens (4:45), sunset at 6:00, night by 8:00 and dawn as the 15:00 limit nears (`game/ui/daylight.gd`). Windows light one by one, new street lamps stand on the corners, Cibeles and the taco stand are lit, and "Se fue la luz" turns it all off. The art tags what glows in its alpha (`tag` in `art/pixel/px.py`); marks, bars and labels keep their colour. Pixel art only, no rules touched.
- **Acceptance:** `daylight_test` (no jumps, every art pixel tagged, a rival you can't see gives no light); the exported Web build played into the night; the owner's look.
- **Status:** ✅ shipped 2026-12-28 · [PR #259](https://github.com/danybgoode/aomx/pull/259), `7c4a84c`, client only (host stays `1bd4c5d`), Pages `d6169212`, `public-7c4a84c3b30e` Web #2947490, macOS #2947493 ([record](../docs/release/rts-morning-to-night-release-2026-12-28.md)). Owner: the night is right.

## Slice 49 — Street life
- **Goal:** the city passes by on its own, and you can tell the time by who is shouting. Owner's pick of 2026-12-28.
- **Deliverables:** the garbage bell at 0:25 (a bell man walks ahead of the truck), the gas truck at 1:40, the scrap truck at 3:10, a torta stand at 3:40, a pesero's horn when Rush hour starts and a quesadilla stand from 8:00 (`game/ui/street_life.gd`). Each one is heard, and says its line in a bubble. Three more yellow dogs walk, scratch and sleep near home. Trucks only take open streets and are drawn only where you can see. Pixel art only; nobody bumps into them and no rule knows they are there.
- **Acceptance:** `street_life_test` (every map has a way through, nothing shows where you can't see, mute is mute, the match hash never moves); the exported Web build played; the owner's look.
- **Status:** ✅ shipped 2026-12-28 · [PR #261](https://github.com/danybgoode/aomx/pull/261), client only (host stays `1bd4c5d`), Pages `919ea2c2`, `public-156e1ce87689` #2948829 / #2948795 ([record](../docs/release/rts-street-life-release-2026-12-28.md)).

## Slice 50 — Menus and icons in pixel
- **Goal:** the menus belong to the same city as the board. Owner's pick of 2026-12-28.
- **Deliverables:** 46 icons, the four goods, four club crests, three salsas, four campaign pictures and five maps drawn as whole pixels in full color (`art/pixel/menu.py`); pixel boxes with a market awning on every page (`game/ui/pixel_box.gd`); Jersey 15 for names, buttons and numbers, while sentences keep the plain font; the Glorieta de Cibeles behind the menus, in the light of the player's own clock (`game/ui/home_square.gd`). The brush logo stays. One interface for both art styles, so Maqueta players get it too. Pocket keeps its own look.
- **Acceptance:** `pixel_menu_test` (every picture is whole pixels, the letters cover both languages, the light never jumps), the three rótulo tests; the exported Web build played; the owner's look.
- **Status:** ✅ shipped 2026-12-28 · [PR #263](https://github.com/danybgoode/aomx/pull/263), `fd13a8b`, client only (host stays `1bd4c5d`), Pages `ce1dd118`, `public-fd13a8b2984b` Web #2949588, macOS #2949590 ([record](../docs/release/rts-pixel-menus-release-2026-12-28.md)).

## Slice 51 — Insurgentes, a map of real streets
- **Goal:** fight in the real neighbourhood, with the Glorieta de los Insurgentes as the plaza to hold. Owner's ask of 2026-12-28.
- **Deliverables:** a sixth map, 64×48 tiles of 20 metres, built from OpenStreetMap by `scripts/insurgentes_map.py`: Chapultepec, Insurgentes, Oaxaca, Monterrey, Florencia and Álvaro Obregón as avenues, thirteen Roma streets with their real spacing plus the southern Juárez grid, Cibeles and Plaza Río de Janeiro where they stand. The generator refuses a board that isn't fair. A map can now say what each tile is (`ground`), where slanted avenues cut a tile in half (`halves`) and what stands on closed tiles (`scenery`). New drawings: the round station, the red brick house with the pointed tower, the square's statue and four closed houses. Only avenues jam in Rush hour. The credit "© OpenStreetMap contributors" is in the menu, the README and the geography registry.
- **Acceptance:** `insurgentes_map_test` (real avenues, equal walks from both homes, every wall is something you can see, save and replay); 96 rival matches with every club between 30 and 70% (got 40 to 60%, corners 52 to 44); older maps keep their hashes; the exported Web build played; the owner's look.
- **Status:** ✅ shipped 2026-12-28 · [PR #264](https://github.com/danybgoode/aomx/pull/264), host `72a63f3`, Pages `a2c75c85`, `public-72a63f346c40` Web #2950136, macOS #2950140 ([record](../docs/release/rts-insurgentes-map-release-2026-12-28.md)). Rules and content versions stay, so saves still load. Owner on 2026-12-29: "it's great".

## Slice 52 — The influencers
- **Goal:** the two people every pretty street in the neighbourhood has, taking pictures of themselves in it. Owner's ask of 2026-12-29.
- **Deliverables:** her (straw hat, linen set) and him (top knot, holiday shirt), drawn from eight sides like the crew, with a phone on a stick and no ring light: four picture poses each with a flash, a look at the results, and a video of the street. They walk in along the avenue twice a match (2:25, and 4:50 in the golden hour), stop for 22 seconds and leave. Two new lines with Mexican voices. View only and pixel art only: no rule, no save and no online match knows they are there.
- **Acceptance:** `street_life_test` (both seen from home, each line heard once, open streets only, on five maps); the exported Web build played; the owner's look.
- **Status:** ✅ shipped 2026-12-29 · [PR #266](https://github.com/danybgoode/aomx/pull/266), `47632f3`, client only (host stays `72a63f3`), Pages `060d88ad`, `public-47632f332c7b` Web #2958171, macOS #2958174. approved by the owner 2026-12-29.

## Slice 53 — The University Stadium, a map you can walk into
- **Goal:** fight for the pitch of the 1952 stadium in Ciudad Universitaria. Owner's ask of 2026-12-29.
- **Deliverables:** a seventh map, 64×48 tiles of 20 metres, built from OpenStreetMap by `scripts/estadio_map.py`: Insurgentes Sur slanting between the stadium and the campus, the stadium's ring road, the campus circuits, Avenida Universidad. The stadium is a bowl with seats, a stone picture outside and three tunnels; hold the pitch to win. In front of it the library with its mosaic, the rectory, faculties, the mirror of water, Las Islas and lava rock with agaves. New kinds of ground: field, track, water. The influencers now stop where nothing covers them.
- **Acceptance:** `estadio_map_test` (each tunnel leads out by itself, equal walks from both homes, every wall is something you can see, save and replay, Maqueta has ground too); 96 rival matches with every club between 30 and 70% (got 40 to 58%, corners 51 to 45); older maps keep their hashes; the production page opened; the owner's look.
- **Status:** ✅ shipped 2026-12-29 · [PR #267](https://github.com/danybgoode/aomx/pull/267), `044d4bf`, host `044d4bf`, Pages `2289079c`, `public-044d4bfdc617` Web #2958515, macOS #2958518. approved by the owner 2026-12-29.

## Slice 54 — Chapultepec Castle, and the six columns at its foot
- **Goal:** fight below the only royal castle in North America. Owner's ask of 2026-12-29.
- **Deliverables:** an eighth map, 64×48 tiles of 20 metres, built from OpenStreetMap by `scripts/castillo_map.py`: Paseo de la Reforma, Circuito Interior, Constituyentes, Avenida Chapultepec and the slanted streets of Condesa. The castle stands on its wooded hill, drawn from heights like the stadium. Hold the six columns of the Altar a la Patria to win. Around it the lions, the lake with its boats, two museums, the Stele of Light, the towers of Reforma, and old ahuehuete trees.
- **Acceptance:** `castillo_map_test` (you can walk between the columns, nobody climbs the hill, equal walks from both homes, every wall is something you can see, save and replay, Maqueta has a lake too); 192 rival matches with every club between 30 and 70% (got 38 to 62%, corners 109 to 83); older maps keep their hashes; a match on it played in the exported Web build; the owner's look.
- **Status:** ✅ shipped 2026-12-29 · [PR #268](https://github.com/danybgoode/aomx/pull/268) and [#269](https://github.com/danybgoode/aomx/pull/269), host `5ccc5e5`, Pages `528d67f9`, `public-0caad899d7e4` Web #2959203, macOS #2959205. approved by the owner 2026-12-29.

## Slice 55 — The campaign in pixel art
- **Goal:** the four acts look like the rest of the game, and winning one shows how it ends.
- **Inputs:** owner's pick after slices 52–54 (2026-12-29); `game/content/campaign.v2.json` (text unchanged).
- **Deliverables:** eight animated scenes, one place per act as it opens and as it ends, with the same newcomer, speaker and yellow dog in all of them; four rule icons; the campaign page's posters cut from the scenes; a picture on the win and defeat cards; on a phone held sideways, the picture and the act's rule beside the story. Drawn by `art/pixel/campana.py`, played by `game/ui/story_picture.gd`. The other look and Pocket are unchanged.
- **Acceptance:** Godot and Node tests pass; pictures only show at whole-pixel sizes; reduced motion keeps them still; rules, saves and the match host are untouched.
- **Status:** ✅ shipped 2026-12-29 · [PR #271](https://github.com/danybgoode/aomx/pull/271), `2bb0273`, client only (host stays `5ccc5e5`), Pages `9a4a2e21`, `public-2bb0273a6705` Web #2959800, macOS #2959802 ([record](../docs/release/rts-campaign-pictures-release-2026-12-29.md)).

## Slice 56 — Match day and the school visit
- **Goal:** the stadium and the castle each have something happen that only happens there.
- **Inputs:** owner's request after slice 55 (2026-12-29); city events from #32.
- **Deliverables:** match day (tunnels packed for 45 seconds, hold clock stopped, 1 Varo every 2 seconds for a club alone on the pitch; full stands, two teams, a referee, fans) and the school visit (truce at the monument, 1 Comida every 2 seconds for each club there; bus, teacher, twelve children, a rope). At 6:10, 10:10 and 14:10, announced 20 seconds before, with City surprises on, never in the campaign. Numbers in the map files (`happening`), rules in `game/skirmish.gd`, the scene in `game/ui/map_events.gd`, art in `art/pixel/fiestas.py`. Pocket unchanged.
- **Acceptance:** Godot and Node tests pass; the other maps' pinned hashes do not move; 96 computer matches per map stay balanced; both events seen in the exported Web build.
- **Status:** ✅ shipped 2026-12-29 · [PR #273](https://github.com/danybgoode/aomx/pull/273), `08a8838`, host first, Pages `c322d671`, `public-08a883825033` Web #2961608, macOS #2961610 ([record](../docs/release/rts-map-events-release-2026-12-29.md)).

## Slice 57 — Emos against punks
- **Goal:** Insurgentes has something happen that only happens there.
- **Inputs:** owner's request after slice 56 (2026-12-29); the stand-off of March 2008 at the real roundabout.
- **Deliverables:** for 45 seconds at 6:10, 10:10 and 14:10 the hold clock runs double for whoever holds the roundabout alone, announced 20 seconds before. Emos and punks face off, singers come out of the Metro and it becomes a party. Nobody is hit and no religion is named. Numbers in `game/content/maps/insurgentes.json`, scene in `game/ui/map_events.gd`, art in `art/pixel/fiestas.py`.
- **Acceptance:** Godot and Node tests pass; the other maps' pinned hashes do not move; 96 computer matches stay balanced.
- **Status:** ✅ shipped 2026-12-29 · [PR #275](https://github.com/danybgoode/aomx/pull/275), `4141886`, host first, Pages `64757e42`, `public-4141886fea55` Web #2962399, macOS #2962401 ([record](../docs/release/rts-emos-rooms-intro-release-2026-12-29.md)).

## Slice 58 — Private rooms on the real-street maps
- **Goal:** two people can play each other on Insurgentes, the stadium and the castle.
- **Inputs:** owner's request after slice 56 (2026-12-29); private rooms only used the small La Roma map.
- **Deliverables:** a map picker for whoever opens the room; the host checks the map's fingerprint; the second player's client builds the map from its own corner; scenery, street life and fog survive each message from the host.
- **Acceptance:** integration test with two real clients on each of the four maps; a room created and joined in production.
- **Status:** ✅ shipped 2026-12-29 · [PR #275](https://github.com/danybgoode/aomx/pull/275), `4141886`, host first, Pages `64757e42`, `public-4141886fea55` Web #2962399, macOS #2962401 ([record](../docs/release/rts-emos-rooms-intro-release-2026-12-29.md)).

## Slice 59 — The opening
- **Goal:** the game opens with a short pixel art scene.
- **Inputs:** owner's request after slice 56 (2026-12-29).
- **Deliverables:** from the Metro at dawn to Cibeles in eight seconds, then only the three-second ending on later visits. Any key or tap skips it. Not shown with reduced motion, in Maqueta or with a room code waiting. No sound on the Web. `art/pixel/intro.py`, `game/ui/intro.gd`.
- **Acceptance:** ends once, skips, fills the window, never runs in tests; seen in the exported Web build at desktop and phone size.
- **Status:** ✅ shipped 2026-12-29 · [PR #275](https://github.com/danybgoode/aomx/pull/275), `4141886`, host first, Pages `64757e42`, `public-4141886fea55` Web #2962399, macOS #2962401 ([record](../docs/release/rts-emos-rooms-intro-release-2026-12-29.md)).

## Slice 60 — Buildings that move and break
- **Goal:** the buildings are as alive as the people around them.
- **Inputs:** owner's request after slice 59 (2026-12-29).
- **Deliverables:** every building has a calm loop (washing, a neon letter about to go, a cat on the bodega's boxes, the notary's clock, speakers) and four have a busy one while your side trains, researches or delivers. Dust where they are hit or built, smoke when badly hurt, and a collapse that sinks into its own dust. A rival's building never shows that it is busy. `art/pixel/juego.py`, `game/ui/building_life.gd`. View only; Maqueta unchanged.
- **Acceptance:** Godot tests pass; the still pictures are unchanged; reduced motion shows only the still picture.
- **Status:** ✅ shipped 2026-12-29 · [PR #277](https://github.com/danybgoode/aomx/pull/277), `463453f`, host first, Pages `b2361207`, `public-463453f079da` Web #2963615, macOS #2963618 ([record](../docs/release/rts-buildings-endings-2v2-release-2026-12-29.md)).

## Slice 61 — The endings
- **Goal:** winning, losing and drawing each have a scene.
- **Inputs:** owner's request after slice 59 (2026-12-29).
- **Deliverables:** on the street of the opening: your club at Cibeles with rockets while the others go home; your club eating tacos under a tarp in the rain while the others party; or both clubs at the same taquería. Three to five seconds, any key or tap skips it, then the result card hangs over the scene. Not in the campaign, replays or Maqueta. `game/ui/ending.gd`, `art/pixel/intro.py`, three tunes in `art/pixel/sonidos.py`.
- **Acceptance:** the card always arrives; seen at desktop and both phone shapes, and in the exported Web build.
- **Status:** ✅ shipped 2026-12-29 · [PR #277](https://github.com/danybgoode/aomx/pull/277), `463453f`, host first, Pages `b2361207`, `public-463453f079da` Web #2963615, macOS #2963618 ([record](../docs/release/rts-buildings-endings-2v2-release-2026-12-29.md)).

## Slice 62 — 2 v 2 on the real-street maps
- **Goal:** the match with a computer friend can be played on Insurgentes, the stadium and the castle.
- **Inputs:** owner's request after slice 59 (2026-12-29); 2 v 2 only ran on the large La Roma map.
- **Deliverables:** a second pair of homes per map, as far from everything and with as much open ground as the first (`scripts/team_homes.py`, `game/content/maps/team_homes.json`), a map choice in the 2 v 2 setup, map events that count teams and not players, 1 Varo every 2 seconds at the roundabout in Conquest, and computer players who turn to the rival still standing once theirs is out.
- **Acceptance:** Godot tests pass; matches of two keep their saves and pinned hashes; computer-only matches finish on each map without either team always winning.
- **Status:** ✅ shipped 2026-12-29 · [PR #277](https://github.com/danybgoode/aomx/pull/277), `463453f`, host first, Pages `b2361207`, `public-463453f079da` Web #2963615, macOS #2963618 ([record](../docs/release/rts-buildings-endings-2v2-release-2026-12-29.md)).

## Slice 63 — Each club's own buildings
- **Goal:** you can tell whose street it is from its houses, not only from the colour.
- **Inputs:** owner's request after slice 62 (2026-12-29).
- **Deliverables:** five buildings in four versions, with their own paint, walls, roof and sign, still, moving and falling (`art/pixel/clubes.py`). The pictures of a club load when it plays. Pixel only; Maqueta unchanged.
- **Acceptance:** none of the pictures that were there before change; seen with the four clubs on one street.
- **Status:** ✅ shipped 2026-12-29 · [PR #279](https://github.com/danybgoode/aomx/pull/279), host `fe89450` first, Pages `9a0e7ebc`, `public-f93aa7aa0e57` Web #2965386, macOS #2965387 ([record](../docs/release/rts-club-looks-rain-online-release-2026-12-29.md)).

## Slice 64 — Rain that changes the street
- **Goal:** when it rains the street looks, sounds and behaves like it rains.
- **Inputs:** owner's request after slice 62 (2026-12-29); the rain only drew lines over the board.
- **Deliverables:** puddles that grow and dry, splashes, umbrellas for the crew and passers-by, tarps over the stands, a wet street and its sound (`art/pixel/lluvia.py`, `game/ui/rain.gd`). View only: the rule (one tile less reach) stays. Maqueta keeps its lines.
- **Acceptance:** Godot tests pass; with reduced motion nothing moves; saves and replays do not know about it.
- **Status:** ✅ shipped 2026-12-29 · [PR #279](https://github.com/danybgoode/aomx/pull/279), host `fe89450` first, Pages `9a0e7ebc`, `public-f93aa7aa0e57` Web #2965386, macOS #2965387 ([record](../docs/release/rts-club-looks-rain-online-release-2026-12-29.md)).

## Slice 65 — 2 v 2 online with real people
- **Goal:** up to four friends play two against two on the maps of real streets.
- **Inputs:** owner's request after slice 62 (2026-12-29); rooms were for two.
- **Deliverables:** a room for four with a table where you pick your chair; whoever opened it starts, and the computer plays the free chairs; somebody who loses the connection, or comes late, takes the chair back from the computer; one board seen from four seats, a team shares its eyes and nothing reaches the other; replays that repeat every change of hands. `db/012_team_matches.sql` first, then the host, then the clients.
- **Acceptance:** integration test with three and four real clients; a replay that matches to the last hash; a room of four in production.
- **Status:** ✅ shipped 2026-12-29 · [PR #279](https://github.com/danybgoode/aomx/pull/279), host `fe89450` first, Pages `9a0e7ebc`, `public-f93aa7aa0e57` Web #2965386, macOS #2965387 ([record](../docs/release/rts-club-looks-rain-online-release-2026-12-29.md)).

## Slice 66 — More street, less panel
- **Goal:** the city gets the window; the panels take only what they use.
- **Inputs:** owner's two screenshots (2026-12-29): with the biggest text on a laptop, the panels left 54% of the window and "Idle workers" was cut.
- **Deliverables:** the text size no longer switches a laptop to the phone's bar; a lower top bar and order bar; the bar starts in the corner and ends at the last order in use, and a stand or a lot shows no empty places; the goal and the idle button are as wide as their words; the map keeps its size when text grows. Orders keep their places.
- **Acceptance:** at 1510×917 with a worker selected the city keeps at least 80% with normal text and 75% with the biggest, checked by a test; the idle button never leaves the window.
- **Status:** ✅ shipped 2026-12-29 · [PR #283](https://github.com/danybgoode/aomx/pull/283), client only, Pages `6ac4c7fb`, `public-a0ec9f16b866` Web #2966514, macOS #2966515 ([record](../docs/release/rts-more-street-less-panel-release-2026-12-29.md)).

# RTS on the phone (six stages, owner approved 2026-12-29)

Evaluation, touch prototype and plan: artifacts hub `laroma/2026-12-29-rts-mobile-evaluation`. Order: 1 Hands, 2 Screen, 3 Feel, 4 A match for the phone, 5 A real app, 6 Reasons to come back. The computer keeps its controls. Stage 5 needs the owner's Apple and Google accounts and a final yes.

## Slice 67 — Hands (stage 1)
- **Goal:** one finger does what two mouse buttons do.
- **Inputs:** evaluation of 2026-12-29: 6 touches to send three workers, a swipe could leave the city, nothing saved itself.
- **Deliverables:** a tap gives the useful order to whoever is selected; with nobody selected, a resource calls the closest free worker; hold and draw a circle to select, double tap for everyone of a kind; Workers, Fighters, All and two saved crews on the bottom edge; a camera that stays in the city, glides, and zooms from the fingers; the little map follows; solo matches save every 10 seconds and when the game goes to the background; touch wording in English and Spanish. Client only: no rules, saves or rooms change.
- **Acceptance:** `touch_hands_test` holds, at 844×390 and 390×844: every worker gathering after two touches, every fighter attacking after two, no swipe leaves the city. Played by touch on the exported Web build. Owed: five new players giving their first order without help, on real phones.
- **Status:** ✅ shipped 2026-12-29 · [PR #285](https://github.com/danybgoode/aomx/pull/285), client only, Pages `e9691dc0`, `public-4182b9562d0e` Web #2969825, macOS #2969828 ([record](../docs/release/rts-mobile-hands-release-2026-12-29.md)). The check with five new players is owed.

## Slice 68 — Screen (stage 2)
- **Goal:** the city gets the phone; the panels show only what helps.
- **Inputs:** owner's go-ahead after stage 1 (2026-12-29), and their report that holding a saved crew seemed to do nothing.
- **Deliverables:** one thin top line; only the orders a tap on the street can't give, packed low; messages at the edge that step off your people and let touches through; an arrow to trouble off the screen; people 23% bigger sideways and 9% upright (more pushes the first bricks off the screen), thicker health bars; rest a finger to place something and see it magnified beside the finger; the last club, map and difficulty ready, and the opening only once on a phone. Holding a crew fills its button, acts under the finger and says what to do when there is nobody new. Client only.
- **Acceptance:** `touch_screen_test` holds: with an army selected the city keeps 80% at 844×390 and 390×844, no message covers a selected person, no buttons overlap at four phone sizes in both languages, and a real held touch changes a crew. The computer's screen keeps its numbers.
- **Status:** ✅ shipped 2026-12-29 · PR #287 · `public-59da40ba78b5` ([release record](../docs/release/rts-mobile-screen-release-2026-12-29.md))

## Slice 69 — Feel (stage 3)
- **Goal:** a fight on a phone runs smoothly, and every order and blow is seen, heard and felt.
- **Inputs:** owner's go-ahead after stage 2 (2026-12-29); a 77-person fight ran at about 7 frames a second on an emulated slow phone, and blows were nearly silent.
- **Deliverables:** the ground and the crowd each draw from one sheet, cheaper searches in the match step with the same results; eight new sounds (three blows, paper, stamp, wall, somebody down, attack order); sparks on a blow, dust under people who take an order, a short shake when a building falls; vibration for orders, blows you take and losses, with a switch that shows only where the browser can vibrate; own loading page in both languages; Pocket's files out of the RTS download; a full-screen button on phones, instructions on iPhone, and a manifest to keep it on the home screen. "Fewer effects" and "Less movement" turn off sparks, dust and shake.
- **Acceptance:** `feel_test` holds: blows are seen and heard, only your own are felt, nothing changes the match, a jump in time or a Metro ride makes no noise, and the crowd shares one sheet. Old and new rules give the same match. Owed: a real mid-price Android and an older iPhone.
- **Status:** ✅ shipped 2026-12-29 · PR #289 · host `e8df139`, `public-e8df13958748` ([release record](../docs/release/rts-mobile-feel-release-2026-12-29.md)). A steady 60 in the biggest fight is not met on the emulated slow phone.

## Slice 70 — A short match (stage 4)
- **Goal:** a whole match fits in a coffee break, and it's the first thing a phone offers.
- **Inputs:** owner's go-ahead after stage 3 (2026-12-29); the long match lasts up to 15 minutes and most of its first five are building.
- **Deliverables:** La Romita, a 28×28 board with both homes close to a plaza; each side starts in the second age with a Cantina, a Bodega, housing, five workers and three fighters; the plaza opens at 2:30 and 75 seconds there win; at 7:00 whoever has the plaza wins, or whoever has more people standing. "Short or long?" at the top of the home, short on a phone, long on a computer. The rules lie over the common ones (`scripts/romita_map.py` → `game/content/maps/romita.json`); maps, rules and saves of the long match do not change. An Android phone is now recognized before the first touch (it says it is Linux too).
- **Acceptance:** `npm run quick:balance` holds: at least 80% of computer matches end by themselves inside 7 minutes and every club wins 30% to 70%. `quick_match_test` holds. The long match plays the same as before, hash by hash.
- **Status:** ✅ shipped 2026-12-29 · [PR #291](https://github.com/danybgoode/aomx/pull/291) · host `6191766` first, `public-61917667363c` ([release record](../docs/release/rts-mobile-match-release-2026-12-29.md)).

## Slice 71 — What do we need? (stage 4)
- **Goal:** one place to say what you need more of, without looking for people one by one.
- **Deliverables:** a tap on the numbers of the top line opens the four resources with how many people are on each; one tap sends one more: somebody free first, else from where there are most, never who is building. It says what it did and leaves your selection alone. Works in every mode, also online; ordinary orders, no rules change.
- **Acceptance:** `quick_match_test` holds at 390×844, 844×390 and 360×640 with presses through the interface.
- **Status:** ✅ shipped 2026-12-29 · [PR #291](https://github.com/danybgoode/aomx/pull/291) · host `6191766` first, `public-61917667363c` ([release record](../docs/release/rts-mobile-match-release-2026-12-29.md)).

## Slice 72 — The first match teaches (stage 4)
- **Goal:** a new player learns by playing and finishes their first match.
- **Deliverables:** seven lessons on top of the first short match, one at a time, each done by doing it, with an arrow over what it talks about, "Show me" and "I know this". A phone that has never played starts against the slow rival. HOW TO PLAY → PRACTICE NOW opens them again; the campaign's first act stays in the campaign.
- **Acceptance:** `quick_match_test` obeys the lessons, no more, and wins in the three sizes. Owed: five new players on real phones finishing their first match.
- **Status:** ✅ shipped 2026-12-29 · [PR #291](https://github.com/danybgoode/aomx/pull/291) · host `6191766` first, `public-61917667363c` ([release record](../docs/release/rts-mobile-match-release-2026-12-29.md)).

## Slice 73 — Friends stay in the match
- **Goal:** a slow connection makes an online match late, never lost, and the browser keeps up.
- **Inputs:** the owner's match with a friend on 2026-12-29: the friend was thrown out with "match not playing" without losing their internet, the owner followed when a release restarted the host, and the browser was choppy.
- **Deliverables:** an order refused for arriving late no longer sends the player into an endless loop of rejoining (fixed on the host, so builds already installed heal too); ten seconds instead of three before an order is too late; the client keeps trying while the host is busy and says in words when a match is over; updates travel packed; a board from the host is rebuilt in a third of the time and the minimap ground is painted once per match; the deploy script stops when a match or a duel is live.
- **Acceptance:** `multiplayer.test.mjs`, `multiplayer-http.test.mjs` and `multiplayer_rejoin_test` hold. The web build stays in the room after an order that takes 3.5 seconds. Owed: the same two friends finish a match.
- **Status:** ✅ shipped 2026-12-29 · [PR #293](https://github.com/danybgoode/aomx/pull/293) · host `ba7f761` first, `public-ba7f761cb705` ([release record](../docs/release/online-match-drops-release-2026-12-29.md)).

## Slice 74 — A crowded match stays playable
- **Goal:** a solo match in the browser does not get heavier and heavier as the street fills up.
- **Inputs:** the owner's friend on 2026-12-29: solo in Chrome "starts more or less ok but starts decaying slowly until its very hard to play". Two ten-minute matches measured in Chrome: nothing piles up with time; the cost follows how many people are on the board.
- **Deliverables:** between two steps of the match nobody is looked at again (the match steps ten times a second, the screen up to sixty); the pointer only checks who is near it; panels take turns with the match step and fog follows every second step, as on phones; a street cry is no longer started over in every frame; a computer that falls behind plays a little slower instead of rushing to make up the lost time; saving works out the match's fingerprint once instead of three times.
- **Acceptance:** `late_match_test` holds. Exported Web build in Chrome with the processor slowed four times: 60 people 26 → 40 frames a second, 90 people 15 → 24. Rules unchanged: 15 seeds end the same before and after. Owed: the friend plays a long match on their own computer; Opera.
- **Status:** ✅ shipped 2026-12-30 · [PR #297](https://github.com/danybgoode/aomx/pull/297) · `public-63aa0596f1cf`, client only ([release record](../docs/release/crowded-match-release-2026-12-30.md)).

## Slice 75 — A first match you can win
- **Goal:** whoever does what the first match's lessons ask wins it.
- **Inputs:** found while testing slice 74: obeying the lessons and nothing more lost 5 of 15 openings, all with the same city surprises. The owner asked for an easier tutorial match on 2026-12-30.
- **Deliverables:** the city's surprises (march, downpour, roadworks, blackout) stay out of the first match with lessons, also from HOW TO PLAY → PRACTICE NOW. They come back in the next match. No rules change.
- **Acceptance:** `quick_match_test` plays an opening that used to lose and wins it in the three sizes; the 15 openings go from 10 won to 15. Owed: five new players on real phones finishing their first match.
- **Status:** ✅ shipped 2026-12-30 · [PR #299](https://github.com/danybgoode/aomx/pull/299) · `public-2435b4fa8566`, client only ([release record](../docs/release/easier-first-match-release-2026-12-30.md)).

## Slice 76 — The RTS as an Android app (stage 5)
- **Goal:** the game is an app on an Android phone: its icon, the whole screen, no browser and no internet needed.
- **Inputs:** owner's go-ahead on 2026-12-30: Android first, and on iPhone the best a web app can be.
- **Deliverables:** `npm run android:export` makes a signed APK and the AAB for Google Play from the same tree; layered icon; buttons stay off the notch, the round corners and the home bar, upright and on its side; Back closes the last thing that opened and never drops a match; saves go through the phone's own files; the size follows the screen.
- **Acceptance:** `phone_edges_test` holds on four phones with a notch. On an emulated Pixel 8 with Android 16: opens, plays, turns, comes back after being killed, and opens in airplane mode. Owed: a real phone; Google Play needs the owner's account.
- **Status:** ✅ shipped 2026-12-30 · [PR #303](https://github.com/danybgoode/aomx/pull/303), [PR #304](https://github.com/danybgoode/aomx/pull/304) · `public-e91f2d751991`, `android-e91f2d751991`, client only ([release record](../docs/release/rts-app-release-2026-12-30.md)).

## Slice 77 — On the iPhone's home screen (stage 5)
- **Goal:** on an iPhone, kept on the home screen, it feels like an app.
- **Deliverables:** a whole build kept on the phone, so it opens without internet; a newer one comes before the game starts, so friends always meet with the same; a card that explains how to keep it, in both languages, from the last station of the menu and once after the first finished match; an icon that reaches the edges; its own opening picture; buttons off the Dynamic Island and the home bar. The pause menu is no longer covered by a lesson.
- **Acceptance:** `site:verify` checks the kept build. On a simulated iPhone 16 Pro (iOS 18.5): added from Safari, opened with the server off, played upright and on its side. In Chromium: opens without a server and moves to a newer build. Owed: a real iPhone.
- **Status:** ✅ shipped 2026-12-30 · [PR #303](https://github.com/danybgoode/aomx/pull/303), [PR #304](https://github.com/danybgoode/aomx/pull/304) · `public-e91f2d751991`, `android-e91f2d751991`, client only ([release record](../docs/release/rts-app-release-2026-12-30.md)).

## Slice 78 — The website shows the game as it is now
- **Goal:** whoever arrives at the website can take the game the way their device allows.
- **Inputs:** the owner asked on 2026-12-30 whether the site had the APK. It didn't, and it still called two playable maps "coming soon".
- **Deliverables:** Android, iPhone and macOS buttons on the RTS card and the poster; a dialog with the iPhone steps; the RTS first on phones; pictures taken from the game; the six playable places, 2 v 2 online and answers about phones; what the leaderboard sends, in the privacy answer.
- **Acceptance:** `landing:check` holds in both languages; no sideways scrolling on a computer or a phone.
- **Status:** ✅ shipped 2026-12-30 · [PR #306](https://github.com/danybgoode/aomx/pull/306) · published with slice 79 ([release record](../docs/release/rts-tabla-release-2026-12-30.md)).

## Slice 79 — The RTS on La Tabla and the fight of the day
- **Goal:** a solo match is worth coming back for: it earns points, and once a day everybody has the same fight.
- **Inputs:** owner's go-ahead on 2026-12-30 for steps 1 and 2 of the leaderboard answer (artifacts hub `laroma/2026-12-30-rts-app-and-tabla`).
- **Deliverables:** a finished solo match is sent (5 to 10 KB) and the host plays it again before giving points; the fight of the day (club, rival and streets from the day's seed); a trophy station in the menu with today's board and the week's, for this game or all; points, another go and a challenge link on the result card; one name for the RTS and Pocket on our site, and a code to take it to another device; matches finished offline wait on the device. Long replays run at the lowest CPU priority. No rules or database change; flag `pocket.rts_enabled`.
- **Acceptance:** `rts-tabla:integration` holds: the real client plays the fight of the day against a real host, a tampered match is refused, a resumed one counts. Owed: a challenge between two people on real phones.
- **Not doing:** a private table for a group of friends (owner's decision, 2026-12-30). The world ranking keeps its place further down until about 30 people play each week, and Meteoro waits until its server decides its races.
- **Status:** ✅ shipped 2026-12-30 · [PR #307](https://github.com/danybgoode/aomx/pull/307) · host `7d3a95c`, `public-7d3a95c36dd8`, `android-7d3a95c36dd8`, `pocket-7d3a95c36dd8` ([release record](../docs/release/rts-tabla-release-2026-12-30.md)).

## Slice 80 — A link worth tapping
- **Goal:** sharing any of our links in a chat or a network makes people want to open it, and search engines and assistants understand what the game is.
- **Inputs:** owner's request on 2026-12-30: polish search, metadata and the share preview, and an English address to share.
- **Deliverables:** a share picture per language and one per game, drawn from the game's own art; `/en` shares in English; titles and descriptions that say what the game is; the game's name in the page's main heading; three new answers; all four clubs in the page's HTML; structured data, `sitemap.xml`, `robots.txt`, `llms.txt`; wrong addresses answer 404.
- **Acceptance:** `tests/landing.test.mjs` and `site:verify` hold: one picture per page, under 300 KB.
- **Status:** ✅ shipped 2026-12-30 · [PR #309](https://github.com/danybgoode/aomx/pull/309) · website only, `public-d604abfac35b`, `pocket-d604abfac35b` ([release record](../docs/release/share-links-release-2026-12-30.md)).

## Slice 81 — The website is the street
- **Goal:** the first thing a visitor sees is the game, with its humor and its noise, and one button that plays it.
- **Inputs:** owner's request on 2026-12-31 for a full redesign, and their yes to the prototype the same day (artifacts hub `laroma/2026-12-31-landing-la-calle`).
- **Deliverables:** the page rebuilt in both languages around a live pixel street; the campaign pictures, characters with their moves, club buildings, street sounds and six films from the game; the real logo, El Ángel as the icon everywhere and a new share picture for Battle for La Roma Pocket; all the November art retired; what is advertised and not built is labelled so, redrawn in pixel and kept in the roadmap as five ideas; the voice guide turned up.
- **Acceptance:** `tests/landing.test.mjs` and `site:verify` hold; no sideways scroll at 360 px; install steps, language switch, search data and measurement still work.
- **Not doing:** changes to the games.
- **Status:** ✅ shipped 2026-12-31 · [PR #325](https://github.com/danybgoode/aomx/pull/325) · website only, `public-32859d9c10fa`, `pocket-32859d9c10fa` ([release record](../docs/release/landing-la-calle-release-2026-12-31.md)).

## Slice 82 — The Alebrije Catapult and the Battle Cook
- **Goal:** the Oaxaqueños and the Poblanos each field somebody nobody else has, as the website promised.
- **Inputs:** owner's yes on 2026-12-31; seed [club-signature-units](00-ideas/seeds/club-signature-units.md).
- **Deliverables:** both drawn from every side in pixel art and in Maqueta, each with a name, a card, their own lines in both languages and their own moves; the alebrije's tail throws a molcajete and its Render is a community mural; the website shows them among the fighters and no longer as coming soon.
- **Acceptance:** `pixel_art_test`, `ending_test`, `maqueta_art_test` and `validate-art-manifest` hold; the simulation hash doesn't change; the campaign's Developer keeps looking like himself.
- **Not doing:** new numbers, more Food from the cook, recorded voices for their lines.
- **Status:** ✅ shipped 2026-12-31 · [PR #327](https://github.com/danybgoode/aomx/pull/327) · client only, `public-8a02a998295f`, `android-8a02a998295f` ([release record](../docs/release/club-units-release-2026-12-31.md)).

## Slice 83 — Battle for La Roma Pocket opens on your block
- **Goal:** Pocket's menu looks like Pocket, not like the first drafts.
- **Inputs:** owner's yes on 2026-12-31.
- **Deliverables:** the old painting is gone; the menu opens with the player's own building, which grows from the rooftop room to the rooftop bar as their place does, traffic going by and the real logo.
- **Acceptance:** `pocket_client_test` and `pocket_layout_test` hold; "Less motion" keeps the street still.
- **Status:** ✅ shipped 2026-12-31 · [PR #327](https://github.com/danybgoode/aomx/pull/327) · `pocket-8a02a998295f` ([release record](../docs/release/club-units-release-2026-12-31.md)).

## Slice 84 — Voices that sound Mexican
- **Goal:** characters sound like people from here.
- **Inputs:** owner's picks by ear on 2026-12-31 (artifacts hub `laroma/2026-12-31-mexican-voices-edge`): the cook as "la mandona", the alebrije as "carved wood", the Taquero keeps his old voice.
- **Deliverables:** every line of the Battle Cook and the Alebrije Catapult recorded in Spanish and spoken in the RTS; Godín, Contadora, Mirrey and Influencer recorded again in Pocket. `scripts/voice-mexico.py` records them.
- **Acceptance:** `tests/pocket-audio.test.mjs` and `pixel_art_test` hold; every clip checked with a speech recogniser.
- **Worth knowing:** the voices come from Microsoft Edge, which publishes no licence for reusing its audio. The owner knows and decided to use them; the rights files say so, and changing the engine is one function.
- **Not doing:** English recordings for the club fighters; in English they speak in bubbles.
- **Status:** ✅ shipped 2026-12-31 · [PR #329](https://github.com/danybgoode/aomx/pull/329) · `public-a503c50707f3`, `pocket-a503c50707f3` ([release record](../docs/release/xochimilco-release-2026-12-31.md)).

## Slice 85 — The Assault Trajinera
- **Goal:** the Veracruzanos field somebody nobody else has, as the website promised.
- **Inputs:** owner's yes on 2026-12-31; seed [xochimilco-assault-trajinera](00-ideas/seeds/xochimilco-assault-trajinera.md).
- **Deliverables:** a painted canal boat with a live trio and three speakers takes the place of the Veracruzanos' Broker. She has the same numbers, wheels on land, her own lines in both languages, a Mexican voice in Spanish, and a block party for a Render. Drawn from every side in pixel art and in Maqueta.
- **Acceptance:** `pixel_art_test`, `ending_test` and `validate-art-manifest` hold; the other maps keep their pinned state hashes.
- **Not doing:** boats for the other clubs; carrying people.
- **Status:** ✅ shipped 2026-12-31 · [PR #330](https://github.com/danybgoode/aomx/pull/330) · host `a503c50`, `public-a503c50707f3` ([release record](../docs/release/xochimilco-release-2026-12-31.md)).

## Slice 86 — Xochimilco
- **Goal:** a map fought around water.
- **Inputs:** the same yes. The canals follow the ones around the Nativitas docks (OpenStreetMap), straightened so both clubs walk the same.
- **Deliverables:** the ninth map, solo, 2 v 2 and in private rooms. Everybody crosses on nine bridges; only the trajinera takes the canals, and anybody can reach her from the bank. Water, bridges, flower beds, willows and lilies on the board and the minimap.
- **Acceptance:** `xochimilco_map_test`; both homes at the same distance from everything; every club between 30% and 70% in `npm run club:balance -- --maps xochimilco`.
- **Worth knowing:** computer against computer the Veracruzanos win 33% to 42% here, so the canal gives them no unfair edge; turning the boat's sailing off gave the same result. Computers seldom build her, so how a person uses the shortcut is still unmeasured.
- **Status:** ✅ shipped 2026-12-31 · [PR #330](https://github.com/danybgoode/aomx/pull/330) · host `a503c50`, `public-a503c50707f3` ([release record](../docs/release/xochimilco-release-2026-12-31.md)).

## Slice 87 — A page for journalists
- **Goal:** a journalist can play, check a fact, take a picture and write to somebody, all from one page.
- **Inputs:** owner's yes on 2026-12-31 ("build the press page next").
- **Deliverables:** `/prensa/` and `/en/press/`: what the game is, the facts, what the joke is on, how it was made, six pictures, a 20-second film, a GIF for emails, the logo, one ZIP with everything and a contact address. Linked from the footer, the sitemap and `llms.txt`.
- **Acceptance:** `tests/landing.test.mjs` holds; no sideways scroll at 390 px; the contact address receives mail before the page goes live.
- **Not doing:** a biography or a name until the owner writes it.
- **Status:** ✅ shipped 2026-12-31 · [PR #333](https://github.com/danybgoode/aomx/pull/333), [PR #334](https://github.com/danybgoode/aomx/pull/334) · website only, `public-363096a1a80c` ([release record](../docs/release/press-page-release-2026-12-31.md)).

## Slice 88 — Count visits and started matches
- **Goal:** the owner sees how many people open each game and how many start a match.
- **Inputs:** owner's yes on 2026-12-31 ("add Tally's counter and the "Started a match" goal to the three Battle for La Roma games").
- **Deliverables:** the website's counter on the three games, and a `match_start` event with the game and the mode.
- **Acceptance:** one event per match started, none on coming back to a match; a page without the counter plays the same.
- **Status:** ✅ shipped 2026-12-31 · [PR #336](https://github.com/danybgoode/aomx/pull/336) · `public-9a31fbf0e3de`, `pocket-9a31fbf0e3de`, Meteoro `306534b32c93` ([release record](../docs/release/count-matches-release-2026-12-31.md)).

## Slice 89 — One tagline, and our icon in search and in the browser tab
- **Goal:** whoever finds or shares the game reads the same line and sees El Ángel.
- **Inputs:** owner's request on 2027-01-01.
- **Deliverables:** "Del cuarto de azotea al rooftop con reservación" (and its English) in the RTS link of each language, its share picture and the page's closing poster; a `favicon.ico` beside the SVG; El Ángel in Pocket's browser tab, which showed Godot's robot.
- **Acceptance:** `tests/landing.test.mjs` and `site:verify` hold; the old share pictures redirect.
- **Worth knowing:** Google Search changes its icon when it next reads the home page, which can take days or weeks; its icon service already has ours.
- **Status:** ✅ shipped 2027-01-01 · [PR #339](https://github.com/danybgoode/aomx/pull/339) · website only, `public-dab079d3fbd5`, `pocket-dab079d3fbd5` ([release record](../docs/release/one-tagline-release-2027-01-01.md)).

## Slice 90 — A leaderboard that looks like one
- **Goal:** whoever opens the leaderboard sees a leaderboard, even when nobody is on it.
- **Inputs:** the owner couldn't find it (2027-01-01); their yes to three changes the same day.
- **Deliverables:** the page is titled "Leaderboard" / "La tabla"; the week comes first and today's fight second (beside it on a wide screen, below it on a phone); free places show their number; the two buttons for another device live in Settings.
- **Acceptance:** `rts-tabla:integration`, the menu and phone layout tests hold.
- **Not doing:** changes to points or rules; a leaderboard on the website.
- **Status:** ✅ shipped 2027-01-01 · [PR #341](https://github.com/danybgoode/aomx/pull/341) · client only, `public-ba001e34cd8d`, `pocket-ba001e34cd8d` ([release record](../docs/release/leaderboard-page-release-2027-01-01.md)).

## Slice 91 — Matches left halfway count a little, and we see where people leave
- **Goal:** the leaderboard has life even though most people leave before the end, and we learn when they leave.
- **Inputs:** since 2026-12-13, 18 solo matches started and 6 finished; the owner's yes of 2027-01-01.
- **Deliverables:** a solo match left for the menu, restarted or closed with the tab is sent and replayed like any other, and earns 5 to 25 points, always less than losing it; under a minute or under five orders earns nothing. The board says "Not finished". The same match left again or finished replaces what it had. Solo matches mark minutes 1, 2, 3, 5, 8 and 12 in the funnel.
- **Not counted:** days played, the colonias' fight, challenges and every North Star reading still need a finished match.
- **Acceptance:** `npm test`, `rts_score_test`, `outbox_test`, `rts-tabla:integration` (left from the menu, resumed and finished, closed tab).
- **Order:** the host and the ingest go first; an older ingest refuses the minute marks.
- **Status:** ✅ shipped 2027-01-01 · [PR #343](https://github.com/danybgoode/aomx/pull/343) · host `7d88e8a`, `public-7d88e8a7b2c3`, `pocket-7d88e8a7b2c3`, `android-7d88e8a7b2c3` ([release record](../docs/release/unfinished-matches-release-2027-01-01.md)).

## Slice 92 — The giant axolotl: se nos ajolotizó la ciudad
- **Goal:** somebody who stays three minutes sees something they will tell the group chat about.
- **Inputs:** [the idea](00-ideas/seeds/giant-axolotl.md); the owner chose it first and approved the sketch on 2027-01-01.
- **Deliverables:** a giant axolotl crosses the board and leaves a strip of wet purple paint two tiles wide. Nobody steps onto wet paint, of either club; they wait at the edge and go on by themselves when it dries. Whoever it caught inside walks on. It hurts nobody, cannot be hit and pays nothing. Chalk footprints show the way before it comes; the seed picks the direction. On La Romita (the short match) it is announced at 1:55, sets off at 2:10 and reaches the plaza as the plaza opens, and comes back at 6:10. On Xochimilco it comes at 6:10 and 10:10. Our own drawing, icon and sound, both looks, Spanish and English.
- **Not in:** the first match with lessons, the campaign, and matches with surprises off.
- **Changes the rules:** the host goes first; saved matches on those two maps stop loading.
- **Acceptance:** `map_events_test`, `map_events_view_test`, hash fixtures, online rooms and replay integrations; every club between 30% and 70% on both maps.
- **Status:** ✅ shipped 2027-01-01 · [PR #346](https://github.com/danybgoode/aomx/pull/346) · host `0f9d78c`, `public-0f9d78c8b5c3`, `pocket-0f9d78c8b5c3`, `android-0f9d78c8b5c3` ([release record](../docs/release/giant-axolotl-release-2027-01-01.md)).

## Slice 93 — A link for every mission
- **Goal:** somebody taps a picture of a giant axolotl and is in front of it within half a minute (owner, 2027-01-01: "being able to share them individually and having people landing on them directly would be great").
- **Deliverables:** `/ajolote/` and `/emos-contra-punks/`, and `/en/axolotl/` and `/en/emos-vs-punks/`, each with its own title and picture for chats. They open the game on a match of that mission, with no opening and no menu. The map's clock starts late, so the moment comes at 0:30 and the center and the match's end come with it; both sides have fighters by then, the center is in sight, and the player's people are already picked. Somebody new gets the easiest rival, on its own slower clock, and one hint instead of the lessons. The result card offers "Share this mission". Whoever left a match halfway keeps it and is told. tally counts who arrives, starts and finishes each one.
- **Not in:** missions against a friend (seed `mission-with-a-friend`), match day and the school visit.
- **Changes the rules:** the host goes first, so these matches can be checked for the leaderboard.
- **Acceptance:** `mission_links_test`, `tests/landing.test.mjs`, the hash fixtures unchanged for ordinary matches, `moment_report.gd` for how long they last and who wins, site check.
- **Status:** ✅ shipped 2027-01-01 · [PR #349](https://github.com/danybgoode/aomx/pull/349) · host `25a91d6`, `public-25a91d62590c`, `pocket-25a91d62590c`, `android-25a91d62590c` ([release record](../docs/release/mission-links-release-2027-01-01.md)).
