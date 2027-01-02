# Pixel art kit (direction study, 2026-12-28)

Native-resolution, palette-indexed art for the RTS. Nothing is resampled: every pixel is one of the slots in `px.py`.

- `px.py` engine and palette · `city.py` façades, foliage, rooftop life · `places.py` buildings · `street.py` Cibeles, props, vehicles · `cast.py` people and animation · `extra.py` animals, trompo, laundry · `portrait.py` 96×96 portraits
- `scene.py out/` bakes the ground, sprite atlas and scene · `glorieta.js` live runtime

- `vida.py` trucks, stands, empty lot, dogs · `hitos.py` landmarks · `sonidos.py` bell and horn (the famous scrap-truck recording is registered, never use it) · `voces.py` Mexican voices: Chatterbox es-MX/LatAm model (Resemble AI, MIT; weights in `~/tts-lab/mx`), speakers invented by `voces_refs.py` from the Ald Mexican Spanish dataset (Unlicense) · `estira.py` stretches the gas call · chosen calls in `audio/` · `mapa.py <overpass.json> datos/roma.png` real streets; query in `datos/consulta-overpass.txt`. Map data © OpenStreetMap contributors, ODbL: keep the credit wherever the map shows.

Run with Python 3.11+, numpy and Pillow: `mkdir -p out && python scene.py out/`. `out/` is generated.

## Characters that turn

- `cuerpo.py` a small body posed once in body space (his right, forward, up) and drawn from five sides; the game mirrors three more. Limbs, tools and smears are projected; heads and torsos are hand-placed pixels per side.
- `taquero.py` the first complete character: twelve performances. `python taquero.py OUT/ walk chop` renders contact sheets.
- `alebrije.py` the Alebrije Catapult: a creature modelled from painted balls and drawn from every side, and the molcajete it throws. `python alebrije.py X.png` renders a contact sheet. The Battle Cook is in `elenco.py` with everybody else.
- `trajinera.py` and `xochimilco.py` the Assault Trajinera with her trio, and what only Xochimilco has: bridges, flower beds, willows, lilies, moored boats and wakes.
- `hoja.py out/` packs him into one indexed sheet plus `taquero.json` (rectangles, origins, milliseconds). Colour ramps `club` and `tela` are the ones a match recolours.
- `hoja.py out/ ../../game` also writes the game's copy: `game/assets/pixel-pack.json` and a coloured sheet per side in `game/assets/render/pixel/`. `game/pixel_actor.gd` picks the drawing, `skirmish_main.gd` decides the action (view only), and `ui/crisp_pixel.gdshader` keeps pixels even at any zoom.
- In the match he is the Poblanos' melee unit (`Canon.CLUB_UNITS`): same numbers, his own name, look and words.
- Rule: no red cap with blue trousers. A moustache makes that somebody else's character.

## The influencers

`ella` and `el` are at the end of `elenco.py` (`STREET`): passers-by with one sheet each and no club colour. `looks()` turns poses into hold, flash, breathe; `AIM` keeps the phone beside the face from every side. `game/ui/street_life.gd` says when they come and what they do while they stop. No ring light: it reads as a sign.

## The campaign's pictures

`campana.py`: one place per act, as it opens (`px_stage_N`) and as it ends (`px_stage_N_end`), six drawings each at 320x120, plus the four rule icons. The same newcomer goes through all of them with their speaker and the yellow dog; act IV looks back at the roof of act I. `python campana.py OUT/ 1 4e` draws only those. `juego.py` writes them with everything else; `menu.py` cuts the four posters of the campaign page from them. `game/ui/story_picture.gd` plays them, always at whole-pixel sizes.

## Big things you can walk into

`relieve.py` draws them from a height for every point of the ground: `relief()` cuts the result into one piece per tile (`pieces` in the pack), so people pass in front, behind and inside. The University Stadium is the first, Chapultepec Castle (`castillo.py`) the second. `python relieve.py X.png` shows the stadium, the library, the rectory and the faculties. `juego.py ../../game` writes them with everything else.

## Match day and the school visit

`fiestas.py`: two faculty teams, a referee, a teacher and four children (the same person with rows taken out, so the head stays big), fans who plug the tunnels, the ball, the school bus and the stadium with every seat taken in four drawings (filling up, sitting, getting up, arms in the air). `python fiestas.py X.png Y` shows them all; the people go out with `hoja.py`, the rest with `juego.py`. Who stands where at each second is `game/ui/map_events.gd`, view only: the rules know the closed tunnels and the truce, not the ball. The rules read `happening` from the map file, written by `estadio_map.py` and `castillo_map.py`. `sonidos.py GOL.wav` makes the whistle and lays the goal call over the crowd.

## Emos against punks

The roundabout's own event, after the real stand-off of March 2008. In `fiestas.py`: two emos, two punks and two singers with a drum and a tambourine (`FLECO` puts the fringe on after the face, `CRESTA` is the mohawk). Nobody hits anybody and no religion is named. `map_events.gd` `roundabout()` moves them: the punks stand where the emos would if the square were folded in half, and everybody takes the Metro home. The tune is `tambores` in `sonidos.py`, our own.

## The opening

`intro.py` draws a street seen from the front, from the Metro to Cibeles, in layers; `python intro.py X.png` puts them together. The people are the ones from the match. `game/ui/intro.gd` plays it: whole the first time, only the ending after that, never with reduced motion or with a room code waiting. `juego.py` draws it last, because which windows are lit at night depends on the order things are drawn in.

The endings use the same street (`game/ui/ending.gd`): `intro.py` also draws everybody sitting on a crate with a taco, in both colours, and the blue tarp.

Buildings move because their drawing functions in `juego.py` read `T` (the beat, 0 to 5) and `BUSY`. With `T=None` they draw the still picture, which is always the first frame. `beats()` draws the rest with the same windows lit; `fall()` is the collapse. `game/ui/building_life.gd` says when each one plays.

## Each club's buildings, and the rain

`clubes.py` paints the five buildings for the four clubs over the drawings in `juego.py`: a paint map, a wall skin, things on the roof and a sign. `python clubes.py X.png` shows them. They are 80 sheets, so the game loads only the clubs in the match (`on_demand` in the pack, `ensure()` in `game/art_catalog.gd`). `lluvia.py` draws puddles, splashes, umbrellas and the tarp over a stand; `game/ui/rain.gd` says where and when. Both go at the end of `juego.py`, so the lit windows of everything else stay as they were.

## A map of real streets

`scripts/real_map.py` is the shared part (streets, half tiles, houses, trees, fairness); `scripts/estadio_map.py` and `scripts/castillo_map.py` use it.

`scripts/insurgentes_map.py` holds street positions in metres and writes `game/content/maps/insurgentes.json`; `--look` prints the board. It stops if a walk from one home is longer than from the other, or if something stands on a street. Its landmarks, houses and half-road tiles are at the end of `juego.py`. After a change: run the script, `node scripts/pin-simulation-hash.mjs` if rules changed, `bake_boards.gd` for the menu picture, and `CLUB_MAPS=insurgentes` with `club_balance_report.gd`.

## The giant axolotl

`ajolote.py`: the same painted balls as the alebrije on a bigger canvas, eight drawings of a walk seen from the front and from behind (the game mirrors the other two), wet and nearly dry paint, and the chalk footprints that announce it. `python ajolote.py X.png` shows it; `juego.py` writes it. The rule is in `skirmish.gd` (`wet_tiles()`), the numbers in `happening` in `romita_map.py` and `xochimilco_map.py`, and its wet steps (`ajolote`) at the end of `sonidos.py`.
