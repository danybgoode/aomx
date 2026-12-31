extends SceneTree

# The phone shell end to end: hub, a whole run played with taps, profile and record.
const Profile = preload("res://pocket/profile.gd")
const Outbox = preload("res://funnel_outbox.gd")
const Run = preload("res://pocket/pleito/run.gd")
const Bot = preload("res://pocket/pleito/bot.gd")
var failed := false
var hub: Control

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(390, 844)
	var stamp := Time.get_ticks_usec()
	hub = load("res://pocket/pocket.tscn").instantiate()
	hub.profile = Profile.new("user://pocket-test-%d.json" % stamp)
	hub.room_nudges = false
	hub.outbox = Outbox.new("user://pocket-outbox-test-%d.json" % stamp)
	root.add_child(hub)
	await process_frame
	await process_frame
	# Tests play offline: without a colonia, Pleito starts at once instead of asking a host.
	hub.profile.data.extra.erase("colonia")
	GameText.apply("en")
	check(hub.find_children("Mode_*", "Button", true, false).size() == 5, "the hub lists five modes")
	check(hub.find_children("Mode_*", "Button", true, false).all(func(tile: Button) -> bool: return not tile.disabled), "every mode can be opened")
	check(hub.find_child("Depa", true, false) != null, "the hub shows your place")
	_check_targets("hub")
	check(load("res://pocket/kit.gd").display().has_char("»".unicode_at(0)), "the help strip's arrow has a glyph")
	for glyph in "★♥☝✓":
		check(ThemeDB.fallback_font.fallbacks.any(func(font: Font) -> bool: return font.has_char(glyph.unicode_at(0))), "the bundled fonts draw " + glyph)
	hub.find_child("Mode_pleito", true, false).pressed.emit()
	await process_frame
	var view: Control = hub.screen
	var help: Button = view.find_child("HelpDone", true, false)
	check(help != null, "the first run explains itself")
	help.pressed.emit()
	await process_frame
	check(hub.profile.data.modes.pleito.seen_help and hub.profile.data.modes.pleito.started == 1, "starting a run is remembered")
	_check_targets("market")
	view.start(77)
	await process_frame
	var cost: int = int(Canon.archetype(view.run.shop[0]).cost)
	view.find_child("Shop0", true, false).pressed.emit()
	check(view.run.varos == 6 - cost + _event_varos(view.run) and view.run.bench[0] != null, "one tap hires")
	await process_frame
	view.find_child("Bench0", true, false).pressed.emit()
	check(view.selected == "b0", "a tap picks someone up")
	var cell: Vector2 = view.arena.cell_size()
	_tap(view.arena, Vector2(3.5 * cell.x, view.arena.HEADROOM + 3.5 * cell.y))
	check(not view.run.at("3,3").is_empty() and view.selected.is_empty(), "a second tap places them")
	_tap(view.arena, Vector2(3.5 * cell.x, view.arena.HEADROOM + 3.5 * cell.y))
	_tap(view.arena, Vector2(3.5 * cell.x, view.arena.HEADROOM + 1.5 * cell.y))
	check(not view.run.at("3,3").is_empty() and view.hint.text.contains("blue half"), "nobody can be placed on the rival's side")
	view.selected = ""
	view.arena.cell_held.emit("3,3")
	await process_frame
	check(view.find_children("Card", "PanelContainer", true, false).size() == 1, "holding someone opens their card")
	view.get_child(-1).queue_free()
	await process_frame
	while view.run.phase != "over":
		Bot.shop_round(view.run, 2)
		view.refresh()
		view._fight()
		var guard := 0
		while not view.ending and guard < 3000:
			view._process(0.04)
			guard += 1
		check(view.ending and view.fight.winner == (0 if view.run.report.won else view.fight.winner) and (view.fight.winner == 0) == bool(view.run.report.won), "what you watch is what counted in round %d" % view.run.round)
		view._after_fight()
		await process_frame
		if view.run.phase == "report":
			view.find_child("Next", true, false).pressed.emit()
			await process_frame
			for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
				shade.free()
	check(hub.profile.data.modes.pleito.finished == 1 and hub.profile.data.runs.size() == 1, "a finished run is remembered")
	check(Run.verify(JSON.parse_string(JSON.stringify(hub.profile.data.runs[0].recording))).ok, "the saved recording proves the result")
	var types: Array = hub.outbox.state.events.map(func(item: Dictionary) -> String: return "%s/%s" % [item.event.type, item.event.mode])
	check("match_started/pleito" in types and "match_completed/pleito" in types and hub.outbox.state.events.all(func(item: Dictionary) -> bool: return item.event.test_account), "the run reports with its mode, test-tagged: " + str(types))
	check(view.find_child("Reward", true, false) != null and int(hub.depa.state.xp) >= 10, "the result screen shows what the run did for your place")
	check(view.run.locked == hub.depa.locked() and not view.run.locked.is_empty(), "a newcomer's market only has people they've met")
	view.find_child("Again", true, false).pressed.emit()
	check(view.run.round == 1 and view.run.actions.is_empty(), "another run starts at once")
	_profile_rules()
	await _hora_pico_flow()
	await _depa_screens()
	hub.show_collection()
	await process_frame
	var tile: Node = hub.find_child("Bicho_tlacuache", true, false)
	var stranger: Node = hub.find_child("Bicho_ajolote", true, false)
	check(tile != null and stranger != null and tile.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == tr("Tlacuache")) and stranger.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "???"), "the Collection shows the tlacuache you befriended and a silhouette for the Ajolote")
	await _turnos_flow()
	await _mudanza_flow()
	await _board_flow()
	for locale in ["es", "en"]:
		GameText.apply(locale)
		hub.show_home()
		await process_frame
	root.size = Vector2i(1280, 800)
	await process_frame
	check(hub.content.size.x < 700.0 and hub.content.position.x > 0.0, "a wide window keeps a phone-sized column")
	if not failed:
		print("Pocket client checks passed")
	quit(1 if failed else 0)

## The neighborhood board: the podium, the five around you, the week and the fountain.
func _board_flow() -> void:
	const Neighborhood = preload("res://pocket/neighborhood.gd")
	var fake: Node = load("res://tests/fixtures/fake_neighbors.gd").new()
	hub.add_child(fake)
	hub.profile.data.extra.colonia = "roma_sur"
	var row := func(rank: int, alias: String, colonia: String, score: int, me: bool = false) -> Dictionary:
		return {"rank": rank, "alias": alias, "colonia": colonia, "score": score, "won": false, "me": me}
	var top: Array = [row.call(1, "Lethal Tlacoyo", "doctores", 900), row.call(2, "Masta Pesero", "condesa", 800), row.call(3, "Ol' Dirty Bolillo", "juarez", 700)]
	fake.answers["/v1/match/pocket/board"] = {"ok": true, "players": 40, "top": top, "podium": top,
		"around": [row.call(12, "Funky Elote", "narvarte", 420), row.call(13, "Sifu Garnacha", "roma_norte", 410), row.call(14, "Ghostface Xolo", "roma_sur", 400, true), row.call(15, "Pambazo Monk", "condesa", 390), row.call(16, "Sacred Ajolote", "doctores", 380)],
		"colonias": [{"colonia": "doctores", "score": 2000, "players": 9}, {"colonia": "roma_sur", "score": 1100, "players": 5}],
		"mine": {"rank": 14, "score": 400}, "mine_colonia": {"colonia": "roma_sur", "rank": 2, "counts": true}}
	fake.answers["/v1/match/pocket/week"] = {"ok": true, "colonias": [{"rank": 1, "colonia": "doctores", "score": 640, "days": 6}, {"rank": 2, "colonia": "roma_sur", "score": 610, "days": 5}],
		"last_week": {"colonia": "condesa", "score": 700}, "mine": {"days": [true, true, false, true, true, true, false], "played": 5, "goal": 5}}
	Neighborhood.show_board(hub, hub, fake, "pleito", "Today's chamba · %d players. Only checked runs count.", "Nobody yet.")
	await process_frame
	var sheet: Node = hub.find_child("BoardSheet", true, false)
	var texts := func() -> Array: return sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(sheet != null and texts.call().has("Ghostface Xolo · Roma Sur".insert(0, tr("You") + " · ")) and texts.call().has("Lethal Tlacoyo · Doctores"), "the board shows the podium and you")
	check(texts.call().has("· · ·") and texts.call().has("16"), "a gap, then the five around you")
	check(fake.calls[-1][1].get("day") == Depa_day(0), "Today asks for today's Mexico City day")
	sheet.find_child("Tab_yesterday", true, false).pressed.emit()
	await process_frame
	check(fake.calls[-1][1].get("day") == Depa_day(86400), "Yesterday asks for yesterday")
	check(fake.calls.map(func(call: Array) -> String: return str(call[1].get("seen", ""))) == ["today", "yesterday"], "each board tab tells the host it was seen (board_viewed)")
	check(not hub.depa.owns("decor_cibeles"), "no fountain before the week is read")
	sheet.find_child("Tab_week", true, false).pressed.emit()
	await process_frame
	check(fake.calls[-1][0] == "/v1/match/pocket/week" and sheet.find_child("DayStrip", true, false) != null, "the week shows the fight for Cibeles and your days")
	check(fake.calls[-1][1].get("seen") == "week", "the week tab counts as a look")
	sheet.find_child("Tab_today", true, false).pressed.emit()
	await process_frame
	var looks: Array = hub.outbox.state.events.filter(func(item: Dictionary) -> bool: return item.event.type == "board_viewed").map(func(item: Dictionary) -> String: return "%s:%s" % [item.event.mode, item.event.surface])
	check(looks == ["pleito:today", "pleito:yesterday", "pleito:week"], "board_viewed goes to the funnel once per tab and day (%s)" % [looks])
	check(hub.depa.owns("decor_cibeles"), "five days in a week put the Cibeles fountain in your flat")
	check(hub.art.texture(hub.depa.item("decor_cibeles").art) != null, "the fountain has art")
	Kit_close(sheet)
	var status := Label.new()
	var holder := VBoxContainer.new()
	hub.add_child(holder)
	holder.add_child(status)
	Neighborhood.result_lines(status, {"moved": 6, "board": fake.answers["/v1/match/pocket/board"]})
	var lines: Array = holder.get_children().map(func(n: Node) -> String: return n.text)
	check(lines.size() == 4 and lines[1] == tr("▲ You passed %d neighbors") % 6, "the result card says how many neighbours you passed and what it did for your colonia")
	holder.queue_free()
	fake.queue_free()
	await process_frame
	# La Tabla: a leaderboard tile on the hub, and a plain board behind it.
	hub.show_home()
	var street: Control = hub.find_child("HomeStreet", true, false)
	check(street != null and street.stage == hub.depa.stage() and street.find_child("HomeLogo", true, false) != null, "the hub opens on your own block, under the logo")
	var calm: bool = hub.Kit.calm
	hub.Kit.calm = true
	var parked: float = street.clock
	street._process(1.0)
	check(street.clock == parked, "with less motion the traffic stays put")
	hub.Kit.calm = calm
	await process_frame
	check(hub.find_child("TablaTile", true, false) != null, "the hub has a leaderboard tile")
	hub.find_child("TablaTile", true, false).pressed.emit()
	await process_frame
	var tabla: Node = hub.find_child("Tabla", true, false)
	check(tabla != null and tabla.find_child("PlayToClimb", true, false) != null and tabla.find_child("Window_today", true, false) != null and tabla.find_child("Mode_mudanza", true, false) != null, "the leaderboard has week/today, every game and a play button")
	tabla.find_child("HowPoints", true, false).pressed.emit()
	await process_frame
	check(hub.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == tr("How points work")), "how points work is one tap away")
	var after := VBoxContainer.new()
	hub.add_child(after)
	hub.submit_answer = {"ok": true, "status": "verified", "points": {"earned": 214, "rank": 7, "total": 900, "players": 30, "ahead": {"alias": "Lethal Tlacoyo", "gap": 12}, "counted": [214]}}
	hub.reward_lines(after)
	await process_frame
	var points: Label = after.find_child("Points", true, false)
	check(points != null and points.text == tr("+%d points · #%d this week") % [214, 7], "after a match: the points and your rank (%s)" % [points.text if points else ""])
	after.queue_free()
	hub.show_home()
	await process_frame

func Depa_day(back: int) -> String:
	return preload("res://pocket/depa.gd").cdmx_day(hub.now() - back)

func Kit_close(sheet: Node) -> void:
	preload("res://pocket/kit.gd").close_sheet(sheet)

## Hora Pico played with taps: pick a street, hire on a corner, watch a wave, take a card.
func _hora_pico_flow() -> void:
	hub.show_home()
	await process_frame
	check(not hub.find_child("Mode_hora_pico", true, false).disabled, "Hora Pico is open from the hub")
	hub.find_child("Mode_hora_pico", true, false).pressed.emit()
	await process_frame
	var view: Control = hub.screen
	view.find_child("HelpDone", true, false).pressed.emit()
	await process_frame
	_check_targets("hora pico streets")
	view.find_child("Street_roma", true, false).pressed.emit()
	await process_frame
	check(view.run != null and view.run.map_id == "roma" and hub.profile.data.modes.hora_pico.started == 1 and view.run.phase == "pick", "picking a street starts a run with a trique to choose")
	view.find_child("Kit0", true, false).pressed.emit()
	await process_frame
	check(view.run.phase == "build" and view.run.trique == view.run.kit[0], "a tap picks the trique")
	_check_curve(view.field)
	_check_cuadra(view.field)
	# Slices 19 and 20: a visitor's offer before the wave, and a critter you can befriend.
	# (The run is put back afterwards so its recording still checks out.)
	var real_actor: String = view.run.actor
	var real_critter: String = view.run.critter
	view.run.actor = "tamalero"
	view.refresh()
	await process_frame
	var deal: Button = view.find_child("Deal", true, false)
	check(view.ticker_title.text.begins_with(tr("Coming this wave: %s").get_slice("%", 0)), "the tamalero is announced on the ticker before the wave")
	check(deal.is_visible_in_tree() and not deal.disabled, "the tamalero's offer is a button on the ticker")
	var before: int = view.run.varos
	deal.pressed.emit()
	await process_frame
	check(view.run.deal and view.run.varos == before - 3 and deal.disabled, "buying tamales takes three Varos, once")
	view.run.critter = "tlacuache"
	view.field.critter_tapped.emit("tlacuache")
	check(int(hub.profile.data.extra.get("bichos", {}).get("tlacuache", 0)) == 1, "tapping the tlacuache makes it a friend")
	view.run.actions.pop_back()
	view.run.varos = before
	view.run.deal = false
	view.run.actor = real_actor
	view.run.critter = real_critter
	view.refresh()
	view.find_child("Go", true, false).pressed.emit()
	check(view.wave == null and view.run.wave == 1, "a wave won't start with nobody on the corners")
	view.field.slot_tapped.emit(0)
	await process_frame
	_check_targets("hora pico hire")
	check(view.field.selected == 0 and view.find_child("HireBar", true, false).is_visible_in_tree() and view.find_child("Go", true, false).is_visible_in_tree(), "a free corner is chosen; the hire bar and the go button stay in view")
	view.find_child("Hire_taquero", true, false).pressed.emit()
	await process_frame
	check(not view.run.towers.has(0) and view.field.preview.get("id", "") == "taquero" and float(view.field.preview.reach) >= 1.5, "corner first: a tap on a card shows the Taquero and their reach on the corner")
	view.find_child("Hire_taquero", true, false).pressed.emit()
	await process_frame
	check(view.run.towers.has(0) and view.run.towers[0].id == "taquero" and view.pick.is_empty() and view.field.preview.is_empty(), "a second tap hires them")
	# Card first, like a seed packet: pick, then tap a corner, and they're hired.
	var godin_price := int(view.Run.defender("godin").price)
	view.run.varos += godin_price
	view.find_child("Hire_godin", true, false).pressed.emit()
	view.field.slot_tapped.emit(1)
	await process_frame
	check(view.run.towers.has(1) and view.run.towers[1].id == "godin" and view.pick.is_empty(), "card then corner hires in two taps")
	view.run.actions.pop_back()
	view.run.towers.erase(1)
	view.find_child("Go", true, false).pressed.emit()
	check(view.wave != null, "the wave starts")
	var hired_mid := -1
	var guard := 0
	# Slice 18: the field plays every hit as a move; drive it too and count what lands.
	var coins := [0]
	view.field.coin_landed.connect(func() -> void: coins[0] += 1)
	var numbers := 0
	var thrown := 0
	while not view.ending and guard < 5000:
		view._process(0.1)
		view.field._process(0.1)
		numbers += view.field.floats.filter(func(item: Dictionary) -> bool: return item.get("hit", false) and float(item.left) > 0.55).size()
		thrown += view.field.shots.filter(func(shot: Dictionary) -> bool: return float(shot.age) <= 0.1).size()
		guard += 1
		# Slice 25: hire a Bicitaxista on a free corner while the wave is on.
		if hired_mid == -1 and view.wave.tick >= 20 and view.funds() >= int(view.Run.defender("bicitaxista").price):
			for slot in view.run.street().slots.size():
				if not view.run.towers.has(slot):
					hired_mid = slot
					break
			view.find_child("Hire_bicitaxista", true, false).pressed.emit()
			check(view.field.inviting, "with a neighbor picked during a wave, free corners invite a hire")
			view.field.slot_tapped.emit(hired_mid)
			check(view.live_hires.size() == 1 and int(view.live_hires[0].tick) == int(view.wave.tick) and view.wave.towers.any(func(t: Dictionary) -> bool: return int(t.slot) == hired_mid), "a hire during the wave joins it at this tick")
	for i in 20:
		view.field._process(0.1)
	check(thrown > 0 and numbers > 0, "attacks are thrown and their hits show numbers (%d thrown, %d numbers)" % [thrown, numbers])
	var stolen := 1 if view.field.critter_acted >= 0.0 and str(load("res://pocket/hora_pico/run.gd").critter_of(view.run.critter).get("does", "")) == "varos" else 0
	check(coins[0] == int(view.wave.evicted) + stolen, "every eviction (and the Ardilla's Varo) sends a coin to the counter (%d of %d)" % [coins[0], int(view.wave.evicted) + stolen])
	check(view.field.dying.is_empty() and view.field.leaving.is_empty() and view.field.hitstop == 0.0, "nobody is left waiting for a hit or halfway off the street")
	var watched: RefCounted = view.wave
	view._after_wave()
	await process_frame
	check(watched.leaked == view.run.report.leaked and watched.evicted == view.run.report.evicted and int(watched.tick) == int(view.run.report.ticks), "what you watch is what counted")
	if hired_mid >= 0:
		check(view.run.towers.has(hired_mid) and view.run.actions.any(func(a: Dictionary) -> bool: return a.get("hires", []).size() == 1), "the mid-wave hire is settled into the run and its recording")
	else:
		print("note: no Varos for a mid-wave hire in this run; the rules test covers it")
	if view.run.phase == "card":
		view.find_child("Card0", true, false).pressed.emit()
		await process_frame
		check(view.run.wave == 2 and view.run.phase == "build", "a card leads to the next wave")
	const HPBot = preload("res://pocket/hora_pico/bot.gd")
	while view.run.phase != "over":
		if view.run.phase == "card":
			view.run.act({"a": "card", "i": 0})
			continue
		HPBot.spend(view.run, 1)
		view.run.act({"a": "wave"})
	view._show_end()
	await process_frame
	check(view.find_child("Checked", true, false) == null, "a practice run isn't sent anywhere")
	await process_frame
	check(hub.profile.data.modes.hora_pico.finished == 1 and hub.profile.data.runs[0].mode == "hora_pico", "a finished Hora Pico run is remembered")
	check(load("res://pocket/hora_pico/run.gd").verify(JSON.parse_string(JSON.stringify(hub.profile.data.runs[0].recording))).ok, "the saved Hora Pico recording proves the result")
	var types: Array = hub.outbox.state.events.map(func(item: Dictionary) -> String: return "%s/%s" % [item.event.type, item.event.mode])
	check("match_started/hora_pico" in types and "match_completed/hora_pico" in types, "Hora Pico reports with its mode")
	check(view.find_child("Reward", true, false) != null, "Hora Pico feeds your place")
	if view.run.won:
		check("roma" in view.held() and view.tier_open(2) and not view.tier_open(3), "holding a tier I street opens tier II")
	view.pick_street()
	await process_frame
	var locked: Button = view.find_child("Street_santa_fe", true, false)
	check(locked != null and locked.disabled, "tier III stays closed until a tier II street is held")
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()

## La Roma en 30 Turnos with taps: pick a side, hire in your colonia, walk, end the turn.
func _turnos_flow() -> void:
	const TurnosGame = preload("res://pocket/turnos/game.gd")
	const TurnosAi = preload("res://pocket/turnos/ai.gd")
	hub.show_home()
	await process_frame
	check(not hub.find_child("Mode_turnos", true, false).disabled, "30 Turnos is open from the hub")
	hub.find_child("Mode_turnos", true, false).pressed.emit()
	await process_frame
	var view: Control = hub.screen
	view.find_child("HelpDone", true, false).pressed.emit()
	await process_frame
	_check_targets("turnos play kinds")
	# Passing one phone: a curtain names who plays next.
	view.find_child("Play_pass", true, false).pressed.emit()
	await process_frame
	view.find_child("Faction_poblanos", true, false).pressed.emit()
	view.find_child("People0", true, false).pressed.emit()
	view.find_child("Start", true, false).pressed.emit()
	await process_frame
	check(view.kind == "pass" and view.game.seats.size() == 2 and view.game.seats.all(func(e: Dictionary) -> bool: return int(e.ai) == -1), "passing the phone seats two people")
	check(view.find_child("PassReady", true, false) != null, "a curtain says whose turn it is before anyone sees the board")
	view.find_child("PassReady", true, false).pressed.emit()
	await process_frame
	view.find_child("EndTurn", true, false).pressed.emit()
	await process_frame
	check(view.game.seat == 1 and view.me() == 1 and view.find_child("PassReady", true, false) != null, "ending a turn passes the phone to the next side")
	view.find_child("PassReady", true, false).pressed.emit()
	await process_frame
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	view.show_setup()
	await process_frame
	view.find_child("Play_solo", true, false).pressed.emit()
	await process_frame
	_check_targets("turnos setup")
	view.find_child("Faction_regios", true, false).pressed.emit()
	view.find_child("Rivals0", true, false).pressed.emit()
	view.find_child("Level0", true, false).pressed.emit()
	view.find_child("Start", true, false).pressed.emit()
	await process_frame
	var game: TurnosGame = view.game
	check(game != null and game.seats.size() == 2 and game.faction(0) == "regios" and int(game.seats[1].ai) == 0 and hub.profile.data.modes.turnos.started == 2, "the setup starts a game with the side, rivals and level picked")
	check(hub.profile.data.extra.turnos_setup.faction == "regios", "the setup is remembered for next time")
	var home: Vector2i = game.cities[game.owned(0)[0]].at
	view.board.hex_tapped.emit(home)
	await process_frame
	_check_targets("turnos colonia")
	view.find_child("Hire_foraneo", true, false).pressed.emit()
	await process_frame
	check(game.army(0).size() == 1 and game.army(0)[0].id == "foraneo" and bool(game.cities[game.owned(0)[0]].busy), "two taps hire someone in your colonia")
	view.find_child("EndTurn", true, false).pressed.emit()
	await process_frame
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	check(game.turn == 2 and game.seat == 0 and game.phase == "play", "ending the turn lets the rival play and comes back to you")
	var mover: Dictionary = game.army(0)[0]
	check(not bool(mover.moved), "people hired last turn can move now")
	view.board.hex_tapped.emit(mover.at)
	await process_frame
	check(view.board.selected == int(mover.uid) and not view.board.walk.is_empty(), "a tap selects one of your people and shows where they can go")
	var to: Vector2i = view.board.walk.keys()[0]
	view.board.hex_tapped.emit(to)
	await process_frame
	check(game.unit_by_uid(int(mover.uid)) >= 0 and game.units[game.unit_by_uid(int(mover.uid))].at == to, "a second tap walks them there")
	var guard := 0
	while game.phase != "over" and guard < 3000:
		guard += 1
		if not game.act(TurnosAi.next(game, 0, 1)).is_empty():
			game.act({"a": "end"})
	view._show_end()
	await process_frame
	check(hub.profile.data.modes.turnos.finished == 1 and hub.profile.data.runs[0].mode == "turnos", "a finished game is remembered")
	check(hub.profile.data.modes.turnos.started == 2, "the shared-phone game and the solo game both count as started")
	check(TurnosGame.verify(JSON.parse_string(JSON.stringify(hub.profile.data.runs[0].recording))).ok, "the saved recording proves the result, taps included")
	var types: Array = hub.outbox.state.events.map(func(item: Dictionary) -> String: return "%s/%s" % [item.event.type, item.event.mode])
	check("match_started/turnos" in types and "match_completed/turnos" in types, "30 Turnos reports with its mode")
	check(view.find_child("Reward", true, false) != null, "30 Turnos feeds your place")
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()

## La Mudanza with a thumb: drag a box in, tap-tap another, load the truck, renovate.
func _mudanza_flow() -> void:
	const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
	const Packer = preload("res://pocket/mudanza/bot.gd")
	const Block = preload("res://pocket/mudanza/block.gd")
	hub.show_home()
	await process_frame
	check(not hub.find_child("Mode_mudanza", true, false).disabled, "La Mudanza is open from the hub")
	hub.find_child("Mode_mudanza", true, false).pressed.emit()
	await process_frame
	var view: Control = hub.screen
	var help: Button = view.find_child("HelpDone", true, false)
	check(help != null and view.find_child("HowTo", true, false) != null, "the first visit explains itself in pictures")
	help.pressed.emit()
	await process_frame
	check(hub.profile.data.modes.mudanza.seen_help, "the help is remembered")
	_check_targets("mudanza levels")
	check(not view.find_child("Level_1", true, false).disabled and view.find_child("Level_2", true, false).disabled, "only the first level is open at first")
	view.find_child("Level_1", true, false).pressed.emit()
	await process_frame
	await process_frame
	_check_targets("mudanza play")
	var truck: Control = view.truck
	var game: Puzzle = view.game
	check(hub.profile.data.modes.mudanza.started == 1 and truck.cell() >= 36.0, "a level starts with a truck big enough for a thumb (%d pt cells)" % truck.cell())
	# A drag: the box floats above the thumb and lands under the ghost.
	var move: Array = Packer.next(game)
	var ext: Vector2i = Puzzle.extent(game.tray[move[0]])
	var lands: Vector2 = truck.origin() + (Vector2(move[1], move[2]) + Vector2(ext) * 0.5) * truck.cell() + Vector2(0, truck.lift())
	_press(truck, truck.slot_rect(move[0]).get_center(), true)
	var motion := InputEventMouseMotion.new()
	motion.position = lands
	truck._gui_input(motion)
	_press(truck, lands, false)
	check(game.actions.size() == 1 and game.actions[0] == [move[0], move[1], move[2]], "a drag drops a box where its ghost was")
	# A tap picks a box up; a tap on the truck puts it down, centered on the tapped cell.
	move = Packer.next(game)
	ext = Puzzle.extent(game.tray[move[0]])
	_tap(truck, truck.slot_rect(move[0]).get_center())
	check(truck.selected == move[0], "a tap picks a box up")
	_tap(truck, truck.origin() + (Vector2(move[1] + (ext.x - 1) / 2, move[2] + (ext.y - 1) / 2) + Vector2(0.5, 0.5)) * truck.cell())
	check(game.actions.size() == 2, "a second tap on the truck puts it down")
	var empty_slot := game.tray.find("")
	view._drop(maxi(0, game.tray.find(game.tray.filter(func(id: String) -> bool: return not id.is_empty())[0])), -3, -3)
	check(game.actions.size() == 2 and not view.hint.text.is_empty(), "a box that doesn't fit says why and costs nothing")
	var guard := 0
	while game.phase == "play" and guard < 200:
		guard += 1
		var step: Array = Packer.next(game)
		view._drop(step[0], step[1], step[2])
	await process_frame
	check(game.phase == "won" and view.find_child("Stars", true, false) != null, "loading the truck shows the stars")
	check(hub.profile.data.modes.mudanza.finished == 1 and hub.profile.data.runs[0].mode == "mudanza", "a finished level is remembered")
	check(Puzzle.verify(JSON.parse_string(JSON.stringify(hub.profile.data.runs[0].recording))).ok, "the saved recording proves the result, drags included")
	var types: Array = hub.outbox.state.events.map(func(item: Dictionary) -> String: return "%s/%s" % [item.event.type, item.event.mode])
	check("match_started/mudanza" in types and "match_completed/mudanza" in types, "La Mudanza reports with its mode")
	check(view.find_child("Reward", true, false) != null, "La Mudanza feeds your place")
	check(Block.stars_of(hub, 1) == game.stars() and game.stars() >= 1, "the stars are kept for the block")
	view.find_child("Levels", true, false).pressed.emit()
	await process_frame
	check(not view.find_child("Level_2", true, false).disabled, "loading a truck opens the next level")
	# Renovating: stars buy a job, the landlord writes, the rent climbs.
	hub.profile.data.extra.mudanza.stars["2"] = 3
	var rent_before := Block.rent(hub)
	view.show_block()
	await process_frame
	_check_targets("mudanza block")
	check(not view.find_child("Build", true, false).disabled, "enough stars open the next job")
	view.find_child("Build", true, false).pressed.emit()
	await process_frame
	check("paint" in Block.state(hub).built and Block.rent(hub) > rent_before and view.find_child("Landlord", true, false) != null, "a job raises the rent and the landlord writes")
	# Boosters: earned, shown with their counts, spent by tapping.
	check(Block.boosters(hub, "box") == 2 and Block.boosters(hub, "undo") == 1, "everyone starts with one of each, and loading level 1 earned a small box")
	view.play(2)
	await process_frame
	await process_frame
	_check_targets("mudanza boosters")
	game = view.game
	check(view.find_child("Boost_undo", true, false).disabled, "undo waits for a first box")
	move = Packer.next(game)
	view._drop(move[0], move[1], move[2])
	var before_undo: Array = game.tray.duplicate()
	view.find_child("Boost_undo", true, false).pressed.emit()
	check(game.actions.is_empty() and Block.boosters(hub, "undo") == 0 and game.tray != before_undo, "undo takes the box back and costs one undo")
	view.find_child("Boost_box", true, false).pressed.emit()
	check(view.truck.armed == "box", "the small box waits for a tap on the truck")
	_tap(view.truck, view.truck.origin() + Vector2(0.5, 0.5) * view.truck.cell())
	check(game.grid[0] == Puzzle.BOX and Block.boosters(hub, "box") == 1 and view.truck.armed.is_empty(), "a tap drops the small box there")
	view.find_child("Boost_hammer", true, false).pressed.emit()
	_tap(view.truck, view.truck.origin() + Vector2(0.5, 0.5) * view.truck.cell())
	check(game.grid[0] == Puzzle.EMPTY and Block.boosters(hub, "hammer") == 0, "the hammer knocks it back out")
	# Stuck with a booster left: the player chooses; giving up ends it.
	for at in Puzzle.SIZE * Puzzle.SIZE:
		game.grid[at] = Puzzle.CLUTTER if (at % Puzzle.SIZE + at / Puzzle.SIZE) % 2 == 0 else Puzzle.EMPTY
	game.tray = ["o2", "o2", "o2"]
	game._after()
	view._changed()
	check(game.phase == "stuck" and view.find_child("GiveUp", true, false).visible, "a stuck truck offers boosters or giving up")
	view.find_child("GiveUp", true, false).pressed.emit()
	await process_frame
	check(game.phase == "lost" and view.find_child("End", true, false) != null, "giving up ends the level")
	# The week's move: five trucks, the same all week; all five pay one of each booster.
	hub.clock_override = 1765152000 # Monday 2025-12-08
	var w := Block.week(hub.now())
	check(Block.week(hub.now() + 6 * 86400) == w and Block.week(hub.now() + 7 * 86400) == w + 1, "a week runs Monday to Sunday")
	var weekly: Array = Block.week_levels(w)
	var level_count: int = Puzzle.levels().size()
	check(weekly.size() == 5 and weekly.all(func(n: int) -> bool: return n > 60 and n <= level_count) and Block.week_levels(w + 1) != weekly, "the week's move is five endless trucks, new each week")
	view.show_levels()
	await process_frame
	check(view.find_child("WeekCard", true, false) != null and view.find_child("PageNext", true, false) != null, "the level list shows the week's move and turns pages")
	view.find_child("WeekCard", true, false).pressed.emit()
	await process_frame
	_check_targets("mudanza week")
	var boxes_before := Block.boosters(hub, "box")
	for i in 5:
		view.find_child("Week_%d" % (i + 1), true, false).pressed.emit()
		await process_frame
		check(view.event_week == w and view.game.number == weekly[i], "weekly truck %d opens its level" % (i + 1))
		Packer.play(view.game)
		view._end()
		await process_frame
		view.find_child("Week", true, false).pressed.emit()
		await process_frame
	check(Block.week_done(hub, w).size() == 5 and Block.boosters(hub, "box") >= boxes_before + 1, "loading all five pays one of each booster")
	var paid := Block.boosters(hub, "undo")
	Block.week_mark(hub, w, weekly[0])
	check(Block.boosters(hub, "undo") == paid, "the week pays once")
	hub.clock_override = 0
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()

func _press(target: Control, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	target._gui_input(event)

func _depa_screens() -> void:
	hub.show_home()
	await process_frame
	hub.find_child("Depa", true, false).pressed.emit()
	await process_frame
	check(hub.screen.name == "DepaView" and hub.find_child("Chest", true, false).disabled, "your place opens, and the chest waits for the Narvarte flat")
	hub.clock_override = hub.now() + 9 * 3600
	hub.show_home()
	await process_frame
	check(hub.find_child("Nudge", true, false).text.contains("full") or hub.find_child("Nudge", true, false).text.contains("llen"), "the hub calls you back when the rooms are full")
	hub.show_depa()
	await process_frame
	var collect: Button = hub.find_child("Collect", true, false)
	check(not collect.disabled and hub.find_child("Chamba", true, false) != null, "the check-in offers to collect and today's chamba")
	collect.pressed.emit()
	await process_frame
	check(int(hub.depa.state.varos) == 32 and hub.find_child("Collect", true, false).disabled, "a tap collects what the rooms made")
	hub.find_child("Upgrade_cocina", true, false).pressed.emit()
	await process_frame
	check(int(hub.depa.state.rooms.cocina) == 2, "a tap upgrades the kitchen")
	for shade in hub.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	_check_targets("apartment")
	hub.find_child("Collection", true, false).pressed.emit()
	await process_frame
	check(hub.screen.name == "CollectionView" and hub.find_child("Item_skin_adoquin", true, false).disabled, "the collection shows what isn't yours yet")
	_check_targets("collection")
	hub.find_child("Item_decor_medallon", true, false).pressed.emit()
	await process_frame
	check("decor_medallon" in hub.depa.state.wall, "a tap hangs decor on the wall")
	while hub.depa.stage() < 3:
		hub.report_finish("pleito", "test", true, 0, {})
	hub.show_depa()
	await process_frame
	check(not hub.find_child("Chest", true, false).disabled and hub.find_child("MoveOut", true, false) != null, "the rooftop bar has a chest and a moving day")
	hub.find_child("Chest", true, false).pressed.emit()
	await process_frame
	check(hub.find_child("Chest", true, false).disabled, "the chest opens once a week")
	for shade in hub.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	hub.find_child("MoveOut", true, false).pressed.emit()
	await process_frame
	hub.find_child("ConfirmMove", true, false).pressed.emit()
	await process_frame
	check(hub.depa.stage() == 0 and int(hub.depa.state.moves) == 1, "moving day takes you back to the rooftop room")
	hub.show_collection()
	await process_frame
	hub.find_child("Item_frame_oro", true, false).pressed.emit()
	check(hub.depa.state.frame == "frame_oro", "a tap puts on a ring")

func _event_varos(run: Run) -> int:
	for effect in Canon.event(run.event_id).modes.pleito:
		if effect.kind == "varos":
			return int(effect.amount)
	return 0

func _profile_rules() -> void:
	var text: String = hub.profile.export_text()
	var other := Profile.new("user://pocket-other-%d.json" % Time.get_ticks_usec())
	check(other.import_text(text).is_empty() and other.data.install_id == hub.profile.data.install_id, "progress moves between devices")
	var mine: String = other.data.install_id
	check(not other.import_text("hola").is_empty() and not other.import_text("{}").is_empty() and other.data.install_id == mine, "a bad paste changes nothing")
	var file := FileAccess.open(other.path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	var recovered := Profile.new(other.path)
	check(not recovered.problem.is_empty() and FileAccess.file_exists(other.path + ".unreadable"), "a damaged save is kept aside, never lost")

func _check_targets(where: String) -> void:
	for button in hub.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled:
			check(button.size.x >= 43.5 and button.size.y >= 43.5, "%s target is at least 44 pt: %s %s" % [where, button.name, button.size])

func _tap(target: Control, at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		target._gui_input(event)

## Slice 17: walkers are drawn on a street with rounded turns, but the rules still count on the
## grid. The drawing never strays far from where the rules put someone, never jumps, and matches
## the grid exactly away from the turns.
func _check_curve(field: Control) -> void:
	var total: float = field.grid_dist[-1]
	var worst := 0.0
	var jump := 0.0
	var exact := true
	var d := 0.0
	while d <= total:
		var drawn: Vector2 = field.curve_at(d)
		worst = maxf(worst, drawn.distance_to(field.grid_at(d)))
		jump = maxf(jump, drawn.distance_to(field.curve_at(d + 20.0)))
		if field.bends.all(func(bend: Dictionary) -> bool: return absf(d - float(bend.d)) >= float(bend.r)):
			exact = exact and drawn.is_equal_approx(field.grid_at(d))
		d += 20.0
	check(not field.bends.is_empty() and worst <= field.BEND * 0.36, "walkers on the curve stay within a third of a tile of the grid (%.0f)" % worst)
	check(jump <= 30.0, "walking the curve never jumps (%.1f per 20)" % jump)
	check(exact, "away from the turns the curve is the grid")
	check(field.ribbon.size() > 10 and field.ribbon[0].is_equal_approx(field.grid_points[0]) and field.ribbon[field.ribbon.size() - 1].is_equal_approx(field.grid_points[-1]), "the drawn street runs from where they come in to your flat")

## Slice 30, La cuadra cambia: the block reads patience lost and the clean streak,
## its pieces turn one by one, and its signs stand on free sidewalk.
## Looks only: poking it leaves the run exactly as it was.
func _check_cuadra(field: Control) -> void:
	var run = field.run
	var before: String = run.state_hash()
	var lives: int = run.lives
	var clean: int = run.clean
	# Read the run's own patience, not the number a wave in progress is showing (that made this flaky).
	var shown: int = field.shown_lives
	field.shown_lives = -1
	# Start from no clean streak too: on a fast runner the bot has already cleared waves by now.
	run.clean = 0
	check(field.cuadra_target() == 0.0, "a fresh run's block is still ours")
	# From the starting lives: the trique is random and one of them adds lives (that made this flaky too).
	run.lives = int(field.Run.content().start.lives) - 6
	var hurt: float = field.cuadra_target()
	run.clean = 2
	var healed: float = field.cuadra_target()
	check(hurt > 0.4 and healed < hurt - 0.4, "patience lost gentrifies the block, clean waves give the color back (%.2f, %.2f)" % [hurt, healed])
	field.cuadra = 0.1
	check(field.cuadra_step(0.06) > 0.5 and field.cuadra_step(0.45) == 0.0, "the first FOR RENT sign goes up before the scooters")
	field.cuadra = 1.0
	check(field.cuadra_step(0.7) == 1.0, "a fully gentrified block shows everything")
	var slots := {}
	for at in run.street().slots:
		slots[Vector2i(int(at[0]), int(at[1]))] = true
	check(field.cuadra_spots.size() == 4 and field.cuadra_spots.all(func(tile: Vector2i) -> bool: return not field.path_tiles.has(tile) and not slots.has(tile) and not field.tags.has(tile) and not field._in_landmark(tile)), "the block's signs stand on free sidewalk")
	run.lives = lives
	run.clean = clean
	field.shown_lives = shown
	field.cuadra = -1.0
	check(run.state_hash() == before, "the block's looks never touch the run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
