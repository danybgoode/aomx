# Local Godot solo skirmish

The default scene is an original isometric solo RTS match on **Godot 4.7.2.stable.official.ed1daf0bf**. Choose Regios, Poblanos, Oaxaqueños or Veracruzanos, then a 28×28 small board (La Roma, Narvarte or Copilco), 56×56 La Roma Medium, or 96×96 La Roma Large, and a computer opponent. The faction bonuses are fictional play doctrines, not claims about regional people. Regios workers carry five at a fighter surcharge; Poblanos have stronger buildings. Oaxaqueños gather faster and can research construction support, but have lighter buildings. Veracruzanos move faster and can research trade income, but have lighter buildings and a fighter surcharge. Scout the fog and recruit melee, ranged, armored and siege units. Solo players can choose La Roma (post or 75-second center hold) or Conquest (post only), or 2 v 2 with one human and an AI ally against two AIs on the Large Conquest map. In 2 v 2, each side has its own economy and both opposing command posts must fall. Wonder is available on all five solo maps in the public build, and on served preview builds: reach Godín age, pay 32 comida, 40 materiales, 40 varos and 24 terrenos, build one project and defend it for 90 seconds. Destroying the enemy post still wins, and post loss takes precedence over a simultaneous Wonder finish. A destroyed Wonder loses its timer and must be rebuilt at full cost. Unresolved matches draw at 15 minutes. Each side opens with three workers, a bicitaxi scout, 10 comida, 16 materiales, 16 varos and room for six; the center hold opens at minute 6 (4:30 on Challenger) and only fighters count. An early raid brings the first fight before minute 4, and idle fighters answer threats they can see. `tests/newcomer_opening_test.gd` plays a scripted newcomer against these promises. The earlier worker prototype remains in `main.tscn`.

La Roma's setup identifies Roma Norte and Cibeles and calls the battlefield stylized. `content/geography/cdmx.v1.json` records the 16 INEGI alcaldía codes/names, focused place references, a fictional territory ID and view-only map semantics. `map_geography.gd` validates those references and supplies setup copy. The registry imports no external geometry or coordinates. Small maps now space each side's four starter resources by at least four tiles. Medium and Large start each side with a fast, far-sighted, noncombat bicitaxi scout, separated starter and expansion sources, and eight neutral sites whose positions vary by the recorded match seed. Movement, economy, map and team rules use game version `godot-4.7.2-skirmish-13` and world content `la-roma-world-7`, which explicitly reject earlier saves and replays while leaving files on disk. See the [source and rights record](../docs/world/cdmx-geography-source-review.md).

Choose **Learner**, **Standard**, or **Challenger** before choosing a faction. Learner reacts every 40 ticks, scouts later, and caps its army at four. Standard reacts every 20 ticks, scouts earlier, counters visible roles, and caps at six. Challenger reacts every 10 ticks, presses objectives earlier, remembers sightings longer, and caps at eight. All three use the same costs, damage, sight, population, resources and win rules. Faction, opponent, map and difficulty stay fixed in schema-6 saves and replays; older saves return an explicit version error and remain on disk. The [world QA record](../docs/world-expansion-qa-2026-10-19.md) covers this wave.

Set `GODOT_BIN` to a Godot 4.7.2 executable. On the development Mac it is `/Applications/Godot.app/Contents/MacOS/Godot`. From the repository root:

```sh
"$GODOT_BIN" --headless --path game --import
"$GODOT_BIN" --headless --path game --script res://tests/simulation_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/outbox_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/faction_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/district_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_client_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/objective_mode_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/wonder_mode_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/wonder_ai_match_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/wonder_cross_platform_hash_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/wonder_flag_cache_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/large_map_client_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/large_map_layout_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/presentation_cues_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/rules_content_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_persistence_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_replay_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/world_expansion_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/geography_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/cross_platform_hash_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_save_client_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_scale_benchmark.gd
"$GODOT_BIN" --headless --path game --script res://tests/skirmish_benchmark.gd
"$GODOT_BIN" --headless --path game --script res://tests/warfare_test.gd
"$GODOT_BIN" --headless --path game --script res://tests/strategic_opponent_test.gd
OPPONENT_REPORT_PATH=/absolute/path/opponent-report.json "$GODOT_BIN" --headless --path game --script res://tests/opponent_scenario_report.gd
"$GODOT_BIN" --headless --path game --script res://warfare_performance_probe.gd
"$GODOT_BIN" --headless --path game --script res://large_map_performance_probe.gd
GODOT_BIN="$GODOT_BIN" npm run skirmish:contract
"$GODOT_BIN" --path game
```

Hover a friendly unit or building for a gold outline, then click its sprite or ground tile. Shift-click or drag selects a group; click a group portrait to focus one member. Selected members have one warm sprite outline without ground rings or overhead text; ordinary full-health units do not carry permanent health bars, faction glyphs or role badges. Health appears for selection, hover, damage or combat. Existing project-original unit sprites use a small view-only stride and idle animation; Settings can reduce that motion. The top HUD names all four stockpiles, age, population and time. The bottom HUD shows selection, health, activity and contextual commands; at enlarged sizes, scroll commands horizontally and open **Options** for context. The collapsible objective widget, event notices and minimap show strategic state. Pause, **Reset** and **MENU** sit at the top right. Reset keeps faction, map and opponent; Menu can end the current match and return to the new-battle screen, and also has save, resume, audio mute/volume, interface size, reduced motion, invite, sync and support controls. Interface size is also available on setup. The new 100% baseline is the former readable 200% presentation; saved v1 settings migrate to `user://ui-settings.v2.json`. A terminal result names its cause and offers a new match. The two sides use blue and red art, with text labels and outlines alongside color.

Choose Move, Gather, Build or Attack, then click a board target; **Esc** or Cancel leaves targeting. Unavailable orders show their blocking reason. Right-click issues a direct order. A group move assigns distinct nearby destinations; a single move onto a stationary friendly unit settles at a free nearby tile. Moving the desktop pointer to any battlefield edge pans the camera; the minimap and zoom remain available. Select a worker and press **B**, then click a clear 2×2 site outside the central district to build a recruitment post. Select the command post and press **1** to queue a worker. Select a completed recruitment post and press **2** or **3** to queue melee or ranged, or use cards for armored and siege after the required age. **+**/**-** or the mouse wheel changes zoom; **0** fits the window. **G** toggles fullscreen, **R** returns to setup and **F** retries local event sync. The computer gathers, builds, scouts with current sight and remembered positions, recruits, contests the center and attacks the post. Desktop, mobile landscape and portrait layouts expose the same commands; touch uses Godot mouse emulation.

Open **Menu → Save current match** during play. On the faction screen or in Menu, **Resume saved match** restores the same match ID and logical state. One local slot lives at `user://solo-skirmish-save.v1.json`; saving again replaces it. An unsupported or damaged save stays on disk and displays a reason, without silently resetting the match. A completed match ID cannot be resumed into a second result. The save is local to the current Godot profile, so moving between machines requires copying that file and a compatible build/content version. The [simulation contract](../docs/architecture-decisions/003-simulation-contract.md) defines format and replay semantics.

The native match pairs short original sounds with visible order, economy, construction, threat, objective and result cues. Menu keeps cue mute/volume and adds **Reduce effects** beside reduced unit motion; both preferences persist. A muted match still shows reasons, notices, health, objective and result state. The [cue contract](../docs/audio/cue-contract.md), [source/hash manifest](assets/audio/cues.manifest.json) and [QA task sheet](../docs/audio/qa.md) separate local builder checks from downloaded-build and human acceptance. Regenerate the WAVs with `node scripts/generate-game-audio.mjs` and validate them with `node --test tests/game-audio.test.mjs`.

The [current interface spec](../docs/art/ui-component-spec.md) and [local review captures](../docs/interface-review/qa.md) compare the playable interface with the approved concept. To build a local Web export, install the Godot 4.7.2 Web template and run `"$GODOT_BIN" --headless --path game --export-release Web /absolute/path/game.html`; serve the generated HTML, JavaScript, WASM and PCK from one directory. The Web export is a compatibility check, separate from the signed macOS Restricted preview.

The cross-platform pilot uses `node scripts/platform-export.mjs web|macos|windows|linux|android` from the repo root. It copies the game into a temporary build tree, sets `test_account=true` and the `preview` channel, isolates its `user://` directory, and writes an artifact manifest with source/build/file hashes in ignored `dist/platform/`. Set `AOMX_PLATFORM_INGEST_URL` to an HTTPS `/v1/events` URL and `AOMX_PLATFORM_MATCH_URL` to its HTTPS match origin for a Restricted served test; the defaults are local loopback. The native Windows/Linux presets require matching Godot 4.7.2 templates; Android additionally requires the Google Android SDK configured in Godot. A successful export is not a support claim; follow the [#22 device ledger](../docs/platform/prove-cross-platform-qa.md).

## Consolidated public export

`AOMX_PUBLIC_MATCH_URL=https://your-match-origin GODOT_BIN=/path/to/Godot npm run public:export` creates one Web ZIP and one ad hoc signed macOS ZIP from the same source commit, plus a SHA-256 manifest under ignored `dist/public/`. The public channel includes five solo maps, Campaign, Wonder on each map, solo 2 v 2, and player-created private online rooms. One player creates a room and shares its code with one friend. The current host caps rooms and active simulations; an interrupted host ends active rooms without a result. Browser clients must match one of the host's exact HTTPS origins in `AOMX_MATCH_WEB_ORIGINS` (comma-separated); public rooms require `AOMX_PUBLIC_ROOMS_ENABLED=1` on the host. It uses the existing `BattleForLaRomaPublic` profile so local files remain in place. Version-7 saves and replays are not accepted by version 12; the client leaves those files intact and explains the version mismatch. Players should finish an older match before updating or keep an exported copy when available. The public export sends no play events. This source integration is not itself an itch.io upload.

In an active solo match, use Settings → Export solo save to download or choose a JSON file. On the faction screen, Import saved solo match validates and resumes that same-version state. A damaged or older-version file leaves the existing save intact. Browser `user://` data may be cleared, so keep an exported copy for transfer. Native and Web share the same save schema; private-match tokens and the event outbox are outside it. Touch players use the visible GROUP + command to add or remove units, then select a normal order; a drag pans and a two-finger gesture zooms without issuing an order.

For the owned-art pipeline and actual-scale comparison, see [the production notes](../docs/art/owned-art-pipeline.md). Run `scripts/export-owned-art.sh`, `node scripts/validate-art-manifest.mjs`, then `"$GODOT_BIN" --path game res://art_pilot.tscn`. The boar and raised tiles are pilot candidates; the selected flower tile is decorative in the match.

La Roma's [CDMX art pack](../docs/art/cdmx-art-source.md) loads separately from the older v0.1 manifest. Regenerate its 31 traced RGBA exports with `node scripts/export-cdmx-art.mjs`, regenerate the two bicitaxi exports with `node scripts/export-bicitaxi-art.mjs`, validate both manifests with `node scripts/validate-art-manifest.mjs`, and run `"$GODOT_BIN" --headless --path game --script res://tests/art_pipeline_test.gd`. The four resource-site sprites appear on every current map. The [rendered QA set](../docs/screenshots/cdmx-art/README.md) records 100%, 125%, fit, dense-center, place and faction-role fixtures. Owner visual and downloaded-match QA for this pack are open.

For controlled local smoke, set `SKIRMISH_SMOKE_SCENARIO=win`, `loss`, `draw`, `district_hold`, or `district_contest` before launching a debug Godot build. The first three set a terminal state immediately or at the 15-minute boundary. `district_hold` places a friendly fighter at center; `district_contest` places both sides at center with a low-health defender so you can attack it and watch the timer restart. The AI is disabled only in these two debug fixtures. The environment hook does not run in release exports.

The client writes test-tagged first-open, later-day open, match-start and match-completed events to `user://funnel-outbox.json` before reporting them saved. Match events include the selected faction and `la-roma-world-7` content version; an open before choice uses neutral. The ingest allowlist accepts this version alongside earlier supported versions. Pending events retry in order every five seconds against local loopback ingest at `127.0.0.1:8787` in development. Run `npm ci && npm run funnel:serve` separately to exercise sync. The local audit excludes every game event from public cohorts because `test_account` is true; no Golden Frijoles key is bundled.

Godot flushes a temporary JSON file and renames it into place. Its API does not expose directory fsync, so sudden power loss at that boundary remains unproven. This debug match is a complete local play loop and a contract exercise, not an eligible launch cohort.

## Localization

The game reads in Spanish (es-MX) and English. The first launch follows the device or browser language: Spanish speakers get Spanish, everyone else English. The Language / Idioma picker on the setup screen and in in-match Settings switches live and saves the choice in `user://ui-settings.v2.json`. For QA, `AOMX_LOCALE=es` or `AOMX_LOCALE=en` forces a language for one launch.

How text gets translated:

- **Plain text** assigned to a Control (`label.text = "Choose a faction"`) is translated by Godot's auto-translate, and re-translates by itself when the language changes. Write these as plain literals; no `tr()` is needed.
- **Text built at runtime** must translate its pieces: `tr("Gathering %s.") % GameText.name(resource_id)`, never `"Gathering " + id.capitalize()`. Keep placeholders in the same order in every language, because Godot fills them positionally.
- **Ids shown to players** (resources, factions, ages, buildings, units, techs, states) go through `GameText.name(id)` for composed text, or `GameText.source(id)` for direct Control assignment. Both read the table in `i18n/game_text.gd`.
- Text drawn with `draw_string()` is never auto-translated, so wrap it in `tr()`.
- Run `npm run skirmish:pin-hash` after changing `skirmish.gd` or `rules_content.gd`. Leave `skirmish.gd`, `rules_content.gd` and `content/skirmish.v1.json` alone for wording changes: they define the simulation hash that online rooms match on. Their messages are translated where they are displayed.

Catalogs live in `i18n/`: `messages.pot` (generated), `es.po` and `en.po`. After changing player-facing text, run `npm run i18n:extract`, translate any new empty entries in both `.po` files (PO editors such as Poedit work), then `npm run i18n:check`. `i18n/ignore.txt` lists literals the extractor finds that players never see. `npm test` fails when the catalog is stale, a string is untranslated, or a placeholder differs; `tests/localization_test.gd` fails when English leaks into the Spanish setup screen, HUD or settings. Spanish wording follows the [voice and style guide](../docs/brand/voice.md).

## Campaign chapter

The **Campaign chapter** choice in setup starts three authored missions in
order: Arrival in Copilco, Foothold in Narvarte, then a full La Roma Large
battle. The first two are guided lessons and do not enter the match funnel.
A verified win unlocks the next mission in `user://campaign-progress.v1.json`;
the match save remains separate. A damaged progress file stays on disk and
blocks new unlocks with a recovery message.

Development builds expose the chapter for local testing. Preview and
production default off until the invite-bound backend serves
`campaign.chapter_enabled` for the same pseudonymous ID used by the outbox.
The client stores the last versioned decision in
`user://campaign-flag.v1.json` for offline play. A served off version blocks
new starts after the next online check. No provider or growth key is included
in a game export. Run `campaign_missions_test.gd`, `campaign_progress_test.gd`,
`campaign_flag_cache_test.gd` and `campaign_client_test.gd` with the same
headless Godot command used above. See the [native render checks](../docs/screenshots/campaign/README.md).

## Private alpha export

The source tree is test-tagged and points to loopback. `npm run alpha:export`
copies it to a disposable directory, inserts a pinned HTTPS endpoint and build
channel, runs the Node/Godot contract checks, then writes a versioned macOS ZIP
and SHA-256 manifest in ignored `dist/alpha/`. It requires the matching Godot
4.7.2 macOS export template. For a staging export:

```sh
GODOT_BIN=/path/to/Godot AOMX_BUILD_CHANNEL=preview \
  AOMX_INGEST_URL=https://alpha-api.example.test/v1/events npm run alpha:export
```

For a separate owner-only pilot, set `AOMX_USER_DIR=BattleForLaRomaLargePilot` during export. The manifest records that directory. It keeps the pilot's save, event outbox and invite state separate from the standard alpha app; production exports always use `BattleForLaRomaAlpha`.

Preview builds set `test_account=true`. Production builds set it false; release
eligibility still depends on the served Golden Frijoles flag and server policy.
Alpha builds ask for an individual invite code and save it in the app's
`user://` directory so offline events can sync after restart. An invalid or
missing code leaves events in the outbox. Do not bundle any database, Butler,
OCI, or Golden Frijoles credential into the export.

The export uses Godot's built-in ad hoc code signing. The export command
extracts its own ZIP and verifies the app signature before writing the
manifest. Follow the [downloaded-build QA walkthrough](../docs/alpha-local-qa.md)
for macOS Gatekeeper and gameplay checks. A Developer ID signature and Apple
notarization are not configured for this private preview.

Rules use a fixed 0.1-second tick, integer tile positions, validated versioned commands/content, stable IDs and a versioned canonical save. Frame delta schedules ticks but does not decide outcomes. The test suite checks costs, production, range, damage, destruction, terminal states, save/resume and replay hashes. The [foundation benchmark](../docs/simulation-benchmark-2026-10-16.md) records 20×20, 32×32 and 48×48 debug cases with 15–163 entities; each met its declared route and tick p95 budget on the Apple M2 Max. The [large-map QA record](../docs/world/large-la-roma-qa-2026-10-23.md) records the 96×96 and 128×128 performance comparison, rendered checks and remaining owner acceptance.
