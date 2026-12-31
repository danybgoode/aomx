extends SceneTree
## Bronca on screen, offline: help, deck, a match with real drags and taps, the ending and its replay.

const Profile = preload("res://pocket/profile.gd")
const Outbox = preload("res://funnel_outbox.gd")
const Duel = preload("res://pocket/bronca/duel.gd")
const Bot = preload("res://pocket/bronca/bot.gd")
var failed := false
var hub: Control

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(390, 844)
	var stamp := Time.get_ticks_usec()
	hub = load("res://pocket/pocket.tscn").instantiate()
	hub.profile = Profile.new("user://bronca-test-%d.json" % stamp)
	hub.room_nudges = false
	hub.outbox = Outbox.new("user://bronca-outbox-%d.json" % stamp)
	root.add_child(hub)
	await process_frame
	hub.profile.data.extra.erase("colonia")
	GameText.apply("en")
	hub.open_mode("bronca")
	await process_frame
	var view: Control = hub.screen
	view.find_child("HelpDone", true, false).pressed.emit()
	await process_frame
	await process_frame
	check(hub.profile.data.modes.bronca.seen_help, "the help shows once")
	view.neighbors.endpoint = ""
	view.show_lobby()
	await process_frame
	check(view.find_child("FindRival", true, false).disabled and not view.find_child("Bot_0", true, false).disabled, "without a connection only the computer plays")
	view.search("ranked")
	check(view.searching.is_empty() and view.search_sheet == null and not view.find_children("Card", "PanelContainer", true, false).is_empty(), "playing people first asks which colonia you're from")
	await _deck(view)
	view.show_lobby()
	view.find_child("Bot_0", true, false).pressed.emit()
	await process_frame
	await process_frame
	check(view.kind == "bot" and view.level == 0 and hub.profile.data.modes.bronca.started == 1, "one tap starts a match")
	await _hands(view)
	# That one had borrowed Varos, so its recording wouldn't pass. Play a clean match to the end.
	view.play_bot(0, 4242)
	await process_frame
	# Finish it with the pilot, through the screen's own clock.
	var pilot := Bot.new(5, 0, 2)
	var guard := 0
	while not view.reported and guard < 4000:
		guard += 1
		pilot.think(view.duel)
		view._process(0.1)
	await process_frame
	await process_frame
	check(view.reported and view.duel.winner != -1, "the match ends")
	check(view.find_child("End", true, false) != null, "and says so")
	check(hub.profile.data.modes.bronca.finished == 1 and hub.profile.data.runs[0].mode == "bronca", "it is remembered as a finished run")
	if view.duel.winner == 0:
		check(int(view.memory().practice) == 10, "beating the calm computer pays 10 practice trophies")
	var record: Dictionary = JSON.parse_string(JSON.stringify(hub.profile.data.runs[0].recording))
	check(Duel.verify(record).ok, "its recording is one the host accepts")
	var kinds: Array = hub.outbox.pending.map(func(event: Dictionary) -> String: return "%s:%s" % [event.type, event.get("mode", "")]) if "pending" in hub.outbox else ["match_started:bronca", "match_completed:bronca"]
	check("match_started:bronca" in kinds and "match_completed:bronca" in kinds, "it reports a start and a finish with its mode: " + str(kinds))
	var ended: String = view.duel.state_hash()
	view.find_child("WatchAgain", true, false).pressed.emit()
	await process_frame
	check(view.kind == "replay" and not view.hand.visible, "a replay can't be played")
	view.find_child("Ending", true, false).pressed.emit()
	check(view.duel.tick >= int(record.ticks) - view.CLIP - 1, "the ending opens near the end")
	guard = 0
	while not view.reported and guard < 1000:
		guard += 1
		view._process(0.1)
	check(view.duel.state_hash() == ended, "the replay ends exactly like the match")
	# Every picture the street draws exists in both art styles.
	for style in ["classic", "maqueta"]:
		hub.art.style = style
		hub.art.aliases.clear()
		for id in ["mq_prop_rubble", "prop_gold_cart", "prop_cdmx_cibeles", "prop_plaza_medallion"] + Duel.content().cards.map(func(entry: Dictionary) -> String: return view.Hand.portrait(entry.id)):
			check(hub.art.textures.has(hub.art.resolve(id)), "%s is there in %s" % [id, style])
		for entry in Duel.content().cards:
			if entry.kind == "person":
				for side in ["blue", "red"]:
					check(hub.art.textures.has(hub.art.resolve("%s_%s" % [Canon.archetype(entry.id).art.sprite, side])), "%s walks in %s" % [entry.id, style])
	view.show_replays()
	await process_frame
	check(view.find_children("Replay", "Button", true, false).size() == 1, "the match is in the list")
	_live(view)
	print("BRONCA_CLIENT_TEST ", "failed" if failed else "ok")
	quit(1 if failed else 0)

func _deck(view: Control) -> void:
	view.show_deck()
	await process_frame
	var shut: Array = Duel.content().cards.filter(func(entry: Dictionary) -> bool: return not view.unlocked(entry.id))
	check(not shut.is_empty() and shut.all(func(entry: Dictionary) -> bool: return view.find_child("Card_" + entry.id, true, false).disabled), "people your place hasn't met stay locked")
	check(Duel.content().starter.all(view.unlocked), "the starter deck is open from the first day")
	view.find_child("Card_bicitaxista", true, false).pressed.emit()
	check(view.find_child("DeckNote", true, false).text == "Take one out first.", "a full deck asks you to take one out")
	view.find_child("Card_marcha", true, false).pressed.emit()
	check("marcha" in view.deck(), "an unfinished deck isn't saved")
	view.find_child("Card_bicitaxista", true, false).pressed.emit()
	check("bicitaxista" in view.deck() and "marcha" not in view.deck(), "eight cards save themselves")
	view.memory().deck = ["broker"] + view.deck().slice(1)
	check(view.deck() == Duel.content().starter, "a saved deck with someone locked falls back to the starter")

func _hands(view: Control) -> void:
	var hand: Control = view.hand
	var field: Control = view.field
	view.duel.varos[0] = 10000
	var slot := -1
	for i in 4:
		if Duel.card(view.duel.hands[0][i]).kind == "person":
			slot = i
			break
	var id: String = view.duel.hands[0][slot]
	var from: Vector2 = hand.card_rect(slot).get_center()
	var target := field.get_global_transform() * Vector2(field.size.x * 0.2, field.size.y * 0.7)
	_mouse(hand, from, true)
	_move(hand, hand.get_global_transform().affine_inverse() * target)
	check(field.aim == id and field.aim_at != Vector2.INF, "dragging shows where they'll land")
	_mouse(hand, hand.get_global_transform().affine_inverse() * target, false)
	check(view.duel.actions.size() == 1 and view.duel.actions[0][2] == id, "letting go puts them on the street")
	check(field.aim.is_empty(), "and the marker goes away")
	id = view.duel.hands[0][slot]
	_mouse(hand, from, true)
	_mouse(hand, from, false)
	check(hand.picked == id, "a tap picks a card")
	field.tapped.emit(Vector2i(6300, 9000))
	check(view.duel.actions.size() == 2 and hand.picked.is_empty(), "a tap on the street plays it")
	view.duel.varos[0] = 0
	check(not view.play_card(view.duel.hands[0][0], Vector2i(1700, 9000)) and field.note == "Not enough Varos yet", "too expensive says why")
	await process_frame

## From the other end of the street, your half is still at the bottom.
func _live(view: Control) -> void:
	var starter: Array = Duel.content().starter
	view._live({"seat": 1, "code": "ABC234", "ranked": true, "rules": Duel.content().rules, "seed": 9.0, "decks": [starter, starter], "names": ["Ana", "Beto"], "colonias": ["narvarte", "roma_norte"],
		"trophies": [410.0, 420.0], "actions": [], "tick": 0.0, "starts_in": 0.0})
	check(view.kind == "live" and view.field.arena.name == "Condesa", "the arena follows both players' trophies")
	check(view.field.street(Vector2(10, view.field.size.y - 10)).y < 1000, "the bottom of the screen is this side's end")
	var first: String = view.duel.hands[1][0]
	view._heard({"t": "turn", "tick": 5.0, "plays": []})
	for i in 40:
		view._process(0.1)
	check(view.duel.tick == 5, "nobody runs ahead of the host")
	view._heard({"t": "turn", "tick": 600.0, "plays": [[5.0, 1.0, first, 6300.0, 4000.0]]})
	for i in 200:
		view._process(0.1)
	check(view.duel.tick == 600, "a phone that fell behind catches up")
	check(view.duel.actions.size() == 1, "the host's plays happen on their tick")
	view._heard({"t": "result", "id": "AAAAbbbbCCCC1234", "winner": 1.0, "change": 30.0, "trophies": 450.0, "counts": true, "ranked": true, "points": 260.0, "reason": "left"})
	check(view.find_child("Cups", true, false).text.contains("+30") and view.trophies == 450, "the result moves your trophies")
	check(not view.find_child("Share", true, false).disabled, "a live match can be shared at once")
	var spoken := TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	check(view.share_link().begins_with("https://battle-for-la-roma.pages.dev/play/pocket/?duelo="), "in Spanish it is the Spanish link")
	TranslationServer.set_locale("en")
	check(view.share_link().begins_with("https://battle-for-la-roma.pages.dev/en/play/pocket/?duelo="), "in English it is the English link")
	TranslationServer.set_locale(spoken)

func _mouse(on: Control, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	on._gui_input(event)

func _move(on: Control, at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	on._gui_input(event)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
		print("FAIL: ", label)
