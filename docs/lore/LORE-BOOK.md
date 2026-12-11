# The La Roma lore book

One universe, many games. This book is the brief for anyone (person or agent) making a new game set in the world of Battle for La Roma: the RTS, La Roma Pocket (Pleito, Hora Pico, 30 Turnos, La Mudanza), and the minigames that come next, starting with **Meteoro** (toy-car racing, [danybgoode/meteoro](https://github.com/danybgoode/meteoro)).

**Sources of truth, in order.** When this book and a source disagree, the source wins; fix the book.

| What | Where |
|---|---|
| Cast, traits, city events, ages, rivals, bosses (rules, jokes, plain lines, barks) | [`game/content/canon.v1.json`](../../game/content/canon.v1.json) |
| Voice, Spanish rules, joke budget, glossary | [`docs/brand/voice.md`](../brand/voice.md) |
| World premise and tone | [`docs/design-prework/world/01-world-lore.md`](../design-prework/world/01-world-lore.md) |
| Gentrifiers, street actors, critters, parody streets | [`game/content/hora_pico.v1.json`](../../game/content/hora_pico.v1.json) |
| Colonias players pick from | [`game/content/colonias.v1.json`](../../game/content/colonias.v1.json) |
| Ages, factions as told to the public | [`landing/i18n/en.json`](../../landing/i18n/en.json), `es.json` |

Don't copy those files into a new game and let the copy go stale. Read them, or vendor a dated snapshot and record its `canon_id` (today `la-roma-canon-1`).

---

## 1. The premise in one paragraph

An alternate, present-day Mexico City where everyday life is fought like a medieval war. People arrive from out of town, form crews, and climb from a rooftop room to a rooftop bar, reservations only. Student groups become guilds, offices become regiments, and real-estate developers field siege crews. The prize is **La Roma** (Roma Norte and Roma Sur), and at its heart the **Cibeles roundabout**. Nobody in the world questions any of it. The rent goes up on its own, and you have to earn it.

**The trick that makes it funny:** play the situation completely straight. The comedy comes from ordinary Mexican institutions (the building WhatsApp group, the quincena, the tianguis, the gas truck) behaving like feudal powers.

## 2. The rules no game may break

1. **Clear first, funny second.** Every screen says plainly what the player does, then adds the joke. A player who misses every reference still knows how to play. Canon enforces this: every entry has a `joke` *and* a `plain` line with the actual number.
2. **Satire targets roles and situations, never origins.** An archetype is something anyone can be on a Tuesday: new in town, on a delivery app, stuck in a meeting. Laugh at rent, landlords, traffic, coffee that comes with a biography, corporate jargon and our own past selves. Never laugh at an accent, a body, a job someone needs, or where someone was born.
3. **Factions are clubs, not portraits.** Regios, Poblanos, Oaxaqueños and Veracruzanos borrow a region's name with affection, like football clubs. They are play styles with a crest, colour, pattern and mascot. No regional costumes, and no copy that describes the people from there.
4. **Understandable without Mexico.** A reference that needs a footnote gets cut or rewritten so the sentence carries it ("the gas truck, singing its own name down the street"). Regional stereotypes are never gameplay facts.
5. **The self-inclusive move.** The best joke includes the player: *"It's a small-batch mezcal with notes of nostalgia." — You. You said that. Out loud.*
6. **Violence is toy-like.** Stylized, non-graphic and game-like: cartoon collapse, flattened by a giant mallet, knocked off the table. Nobody bleeds.
7. **No real people or businesses as targets.** Use invented or generic places ("a tasting-menu place in Polanco"). No third-party logos, songs or game assets. A parody name is fine if it is obviously a joke (*Álvaro Hipstersson*).

## 3. The voice: *el cronista de la colonia*

The neighbourhood chronicler: a chilango who has lived through every rent increase and narrates the war for La Roma like the building WhatsApp group crossed with a football commentator. Affectionate with a bite. Snark is welcome, and so is a little tackiness when the moment earns it (a bad pun, a mock-solemn disclaimer).

| Surface | How much voice | Example |
|---|---|---|
| Buttons, HUD, settings, errors | None. Plain imperative | "Create room", "Join with code" |
| Tooltips, loading tips, barks, end-of-match lines | One line | "Insurgentes is a parking lot with ambition." |
| Store page, briefings, lore | Full chronicler | "Four ages. One zip code you can't afford." |

**Rhythm:** short sentences, groups of three, and a dry aside that deflates the line before it. *"It's a curated urban experience." (Sure.)*

**Spanish (es-MX):** *tú*, *ustedes*, never *vosotros*; *celular*, *computadora*; *solo* without an accent; accents survive uppercase (CAMPAÑA); « » for quoted dialogue; Mexican spellings where the RAE allows two (*coctel*, *video*, *chofer*). Slang (*chido, neta, no manches, qué oso*) at most once per screen. No profanity on public surfaces.

**English:** transcreate, don't translate. A local friend showing you around: dry, wry and a little proud. Keep Spanish proper nouns (La Roma, Varos, Godín Age) and explain them through context the first time. No mock-Spanish ("no problemo") and no accent jokes.

**Joke budget.** Every motif lands once per surface, maybe twice. Repetition turns a joke into wallpaper.

| Motif | Budget per game surface |
|---|---|
| Rooftop room (*cuarto de azotea*) | 2 |
| *Aguas locas* | 1 |
| Rent going up | 2 |
| Mirrey | 2 |
| Brunch, caguama, getting the deposit back | 1 each |
| Real businesses by name | 0 |

## 4. The map: where things happen

**La Roma** is the prize; **the Cibeles roundabout** is its centre. The other colonias are map *themes*, not a mandatory chronology:

- **CU / Copilco:** arrival, student economies, humble infrastructure, volcanic rock.
- **Doctores:** the first rooftop room ("It's cozy, but it gets lots of natural light").
- **Narvarte:** residential and commercial expansion.
- **Condesa:** parks, dog walkers, dense high-tier commerce (Ámsterdam's oval).
- **Juárez, Santa María la Ribera, Tepito, Polanco, Santa Fe:** used by Pocket streets.
- **Roma Norte / Sur:** the final contest.

**Parody streets** (Hora Pico): *Roma Norte · Álvaro Hipstersson*, *Doctores · Dr. Lavista*, *Narvarte · Petén*, *Condesa · Ámsterdam*, *Tepito · Tenochtitianguis*, *Polanco · Masarych*, *Santa María la Ribera · Dr. Atl*, *Santa Fe · Vasca de Quiroga*. Real landmarks, parody names, and the pun has to be readable. For players' home colonia, use the preset list in `colonias.v1.json`. Never free text.

**City textures that read without footnotes:** Insurgentes traffic, changing Metro lines at Centro Médico, the 5-gallon water jug (*garrafón*), the gas truck singing «¡El gaaas!», the tamalero's recording, the pesero driver yelling «¡Súbale, súbale, hay lugar!», the five o'clock rain, the rooftop water tank (*tinaco*) and laundry sink (*lavadero*), eternal roadworks, the earthquake drill.

## 5. The four ages: the spine of every progression

The climb from out-of-towner to the problem. Use it for leagues, trophy roads, unlock tiers and difficulty, anything with four steps.

| # | Age (EN / es-MX) | Joke | Feels like |
|---|---|---|---|
| I | Out-of-Towner Age / Edad Foránea | "Rooftop room, shared bathroom, infinite plans." | Two suitcases and a speaker |
| II | University Age / Edad Universitaria | "Four roommates, one set of keys." | Essay due 11:59, party tonight |
| III | Godín Age / Edad Godín | "You have a badge now. It opens a turnstile." | Excel, basket tacos, Teams set to *busy* |
| IV | Gentrification Age / Edad de la Gentrificación | "You complained about the new café. You were sitting in it." | Linen, a lease with clauses in English |

Epilogue line (spend it once): *From campus jungle juice to signature cocktails in Polanco. None of it gets your rooftop-room deposit back.*

## 6. The four clubs (factions)

| Club | Play style | Quote | Signature |
|---|---|---|---|
| **Regios** | Aggressive money: carry more, pay more | «What do you mean you don't take dollars?» | Mirrey, the card swipe |
| **Poblanos** | Stubborn defence: nothing moves them off their block | «The mole is not up for negotiation.» | Battle Cook, blue-and-white tiles |
| **Oaxaqueños** | Fast economy, many hands | «Relax, this is already organized. For three generations now.» | Alebrije catapult |
| **Veracruzanos** | Speed and trade, always first to arrive | «Turn it up, they can't hear it all the way to Cibeles!» | Trajinera, the speakers |

Mandatory disclaimer tone: *Fictional factions with game strategies, not portraits of real people.*

## 7. The cast: twelve archetypes

Reuse these before inventing new people. Each has barks in canon (select, order, ability, defeat), so a new game gets voice lines for free.

| Archetype | Club | Joke (canon) | What the joke is about |
|---|---|---|---|
| Foráneo | Oaxaqueños | One suitcase and a phone full of listings that were already taken. | Rent listings and distances |
| Bicitaxista | Veracruzanos | Knows a street that doesn't exist on any app. | Knowing the city better than the app |
| Ciclista de Reforma | Poblanos | Will tell you about the bike lane. You didn't ask. | Bike-lane evangelism |
| Repartidor | Veracruzanos | Four apps, one motorcycle, zero benefits. | The apps, never the rider |
| Godín de Excel | Poblanos | final_v7_FINAL_ok.pptx is a weapon. Ask anyone. | Meetings, versions, the hard stop at six |
| Asambleísta de CU | Oaxaqueños | The assembly began in March. There is still no quorum. | Quorum |
| Barista | Veracruzanos | The beans have a biography. The barista has three jobs. | Coffee with a biography, wages without one |
| Taquero | Poblanos | Open when you leave the party. That's a public service. | Public service at 3 a.m. |
| Contadora | Oaxaqueños | Knows what you spent on brunch. Has a folder. | Receipts |
| Mirrey | Regios | Asked for valet parking. For his tank. | Money as a personality |
| Influencer | Regios | The ring light has its own room. The room is yours. | The ring light |
| Broker | Regios | Already has a mixed-use render of your kitchen. | Renders of other people's kitchens |

**Traits** (groups that matter when two or more show up): Foráneos, Godínez, Activistas, Hipsters, Mirreyes, plus one per club. Jokes like *"This could have been an email."* (Godínez) and *"Nobody carries it alone. That's the whole system."* (Oaxaqueños).

## 8. The opposition

**Bosses.** *The Landlord (El Casero)*: «The leak is part of the charm.» *The Developer (El Desarrollador)*, the final boss: «We're going to honor the neighborhood's essence.» The essence is now a lobby.

**Gentrifiers** (Hora Pico enemies, charcoal-and-gold suits): Airbnb host ("Self check-in, self check-out, self everything."), Valet parking ("He parked your car somewhere in Tlalpan."), Mirrey, Broker. Named villains: *La Superhost*, *Valet King*, *El Coach de Coworking*, *La del Brunch*, *El Fondo de Inversión*, *La Inmobiliaria Fantasma*, *El Plan Maestro*, *La Torre*.

**Rivals** (26 crews in canon, used as opponent names): *The roommates across the hall*, *The building WhatsApp*, *Línea 1 at 8 a.m.*, *Doña Lupe and nephews*, *Thesis students, year nine*, *Remote workers on mute*, *The laundromat at midnight*, and more. Prefer these to generic "Player 2".

## 9. The street: events, actors and critters

**City events** (14 in canon, each a modifier with a joke and a plain rule): Rush hour (*Insurgentes is a parking lot with ambition*), Payday/quincena (*It arrived. It's already gone.*), Power's out, March on Reforma, Five o'clock rain (*Punctual. Unlike everyone it soaks.*), Aguas locas, The rent went up, Market day, Eternal roadworks (*Estimated completion: yes.*), Earthquake drill, Smog alert, Match day, No water, Long weekend. **A new game should pick 3 to 5 that change its own rules**, not invent new ones: canon events already carry per-mode effects.

**Street actors:** the gas truck «¡El gaaas!», the tamalero «Ricos tamales oaxaqueños…», a street dog (*He does not like valets.*), the pesero «¡Súbale, súbale, hay lugar!».

**Critters (bichos):** palomas (*They have a seat at every march.*), tlacuache (*Plays dead whenever the rent is due.*), ardilla (*Has never once paid for a torta.*), xolo (rare: *Older than the city, and acts like it.*), ajolote (legendary, only in the rain, in a puddle: *Can regrow anything. Even your hopes.*). The four club mascots come from the critter set too: wolf, boar, stag, badger.

**Money:** *Varos*. Resources in the RTS are Food, Materials, Varos, Land (Comida, Materiales, Varos, Terrenos), capitalized.

## 10. The look

- **Maqueta** for the world and characters: a toy-board diorama, as if the neighbourhood were a hand-built scale model on a table. This makes La Roma a natural home for toys, miniatures and tabletop games.
- **Rótulo** for the UI and cards: CDMX hand-painted sign lettering, die-cut sticker outlines, saturated flat colour.
- Clubs read by crest, colour, pattern and mascot. Gentrifiers wear charcoal and gold.
- Fonts and audio may come from OFL/CC0 libraries, each logged with its licence.

## 11. Adapting a new game: the kit

Answer these before writing code, and put the answers in the new game's README.

1. **Why is this happening in La Roma?** One sentence, played straight. *(Meteoro: the neighbourhood settles its disputes with toy-car races across its tables: the depa breakfast table, the cantina's pool table, the CU lab, the vecindad patio.)*
2. **What do the four ages become?** Leagues, tiers, chapters, difficulty.
3. **Which archetypes, rivals and actors appear, and as what?** Racers, opponents, pickups, hazards.
4. **Which 3 to 5 city events can bend this game's rules?**
5. **What is the plain line for every joke?** Write the rule first.
6. **Names in both languages.** Proper nouns stay in Spanish; everything else is transcreated.
7. **Guardrail check:** no origin jokes, no real businesses, no third-party IP, toy-like violence, understandable without Mexico.
8. **Record the canon version** you read (`canon_id`) so the next lore pass knows what to sync.

### Worked example: Meteoro

| Generic | In La Roma |
|---|---|
| Tiny tabletop racer | **Meteoro: Carreritas de La Roma**, toy cars racing across the neighbourhood's tables |
| Breakfast table | *The Depa Breakfast Table*: cereal-box towers, a toaster with opinions, cutlery left by roommate #3 |
| Pool table | *The Corner Cantina Pool Table* |
| Science lab (also the Quick Match warm-up) | *The CU Chemistry Lab*: the assembly booked it at 9; no quorum yet (University Age) |
| Backyard pond | *The Vecindad Patio*: fountain lily pads and a grill lit before the plan existed |
| Cardboard → Gold leagues | The four ages: Out-of-Towner → University → Godín → Gentrification League |
| Cars (ids unchanged) | Quincena GT, Fórmula Periférico, Compacto de la Tía, Camioneta del Mirrey, Copilco Buggy, Aplanadora de la Obra, Trajinera Hover, Lancha de Chapultepec, El Tanque del Valet |
| Cups | Copa Desayuno, Copa Cantina, Copa La Roma |
| AI racers | From the cast and rivals: *La Superhost*, *Valet King*, *Bici Beto*, *Doña Lupe*, *El Godín*, *La Contadora* |
| Quick chat | «Nice one!», «¡Aguas! Watch out!», «I'm five minutes away», «¡Súbale, súbale!» |
| Horns | ¡El gaaas!, camotero whistle, pesero claxon, water truck, tamalero jingle, organillero, mariachi brass |
| Hazards | Hot toaster, corner pocket, Bunsen flame, carne asada grill, off the table |

Each name maps to a role or situation from canon (the quincena, the valet tank, eternal roadworks, CU's quorum), never to where anyone is from. Meteoro uses the 3D models it shipped with; only names and copy changed. Re-modelled cars (a vocho, a trajinera, a pesero) are the next art step.

Like every La Roma game, Meteoro is played from the first-party site, at `/play/meteoro/` next to `/play/rts/` and `/play/pocket/`; itch is only a mirror.

Title note: *Meteoro* is the Mexican name of a famous racing anime. We borrow only the word ("meteor"). No characters, car designs, liveries or music from it.

## 12. Changing the lore

New lore that more than one game will use goes into `canon.v1.json` (with joke, plain line and both languages), not only into one game. Bump `canon_id` when you change existing entries. Owner read-through (D3) is still the gate for calling the roster and barks approved.
