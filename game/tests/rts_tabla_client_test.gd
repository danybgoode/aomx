extends SceneTree
## La Tabla as a player meets it: the fight of the day, the points under the result, the challenge, one name on
## two devices, and a match finished without a connection. scripts/rts-tabla-integration.mjs runs it with a real host.
## Outside headless, SHOTS=<folder> keeps pictures.

const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const Bot = preload("res://tests/rts_bot.gd")
const PlayerName = preload("res://player_name.gd")
const Glass = preload("res://ui/glass.gd")
var failed := false
var client: Node
var shots := OS.get_environment("SHOTS")
var made := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("ok   " if ok else "FAIL ") + label)
	failed = failed or not ok

func _open(keep: String = "") -> void:
	made += 1
	var own := "%d-%d" % [Time.get_ticks_usec(), made] if keep.is_empty() else keep
	client = Scene.instantiate()
	client.outbox = Outbox.new("user://tabla-outbox-%s.json" % own)
	client.autosave_path = "user://tabla-auto-%s.json" % own
	client.save_path = "user://tabla-save-%s.json" % own
	client.ui_settings_path = "user://tabla-settings-%s.json" % own
	client.tabla_path = "user://tabla-%s.json" % own
	client.player_name_path = "user://player-%s.json" % own
	root.add_child(client)
	await process_frame

func _size(size: Vector2i) -> void:
	root.size = size
	if client != null and is_instance_valid(client):
		client._apply_display_scale(true)
		client._layout_setup()
	for frame in 4:
		await process_frame

func _until(done: Callable, seconds: float = 40.0) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not done.call() and Time.get_ticks_msec() < end:
		await process_frame

func _shot(name_: String) -> void:
	if shots.is_empty():
		return
	for locale in ["es", "en"]:
		GameText.apply(locale)
		client._refresh_home()
		client._update_hud()
		for frame in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s-%s.png" % [shots, name_, locale])

func _finish(lazy: bool = false) -> void:
	client.set_process(false)
	while client.sim.result == "":
		client.sim.tick()
		if not lazy:
			Bot.step(client.sim)
	client.set_process(true)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	await _open()
	var tabla: Node = client.tabla
	client._setup_navigation_action("tabla")
	check(client.home_section == "tabla" and client.home.tabla.visible and not client.home.blocks.club.visible, "the leaderboard has its own page")
	check(client.setup_start.disabled, "there is no fight to play until the host says which")
	await _until(func() -> bool: return not tabla.looking)
	check(tabla.today.get("setup") is Dictionary and not client.setup_start.disabled, "the host says today's fight")
	check(client.home.title.text == "LA TABLA" and client.home.tabla.sides.get_child(0).is_ancestor_of(client.home.tabla.week_rows), "it is called the leaderboard and the week comes first")
	check(client.home.tabla.week_rows.get_child_count() >= 5 and client.home.tabla.today_rows.get_child_count() >= 3, "places nobody took still show")
	client.hud_ui.device_name._give()
	await _until(func() -> bool: return client.hud_ui.device_name.given.text != "")
	var code: String = client.hud_ui.device_name.given.text
	await _shot("menu-desktop")
	client._setup_navigation_action("settings")
	check(client.hud_ui.device_name.is_visible_in_tree(), "the name for another device is in Settings")
	await _shot("settings-desktop")
	client._setup_navigation_action("tabla")
	await _until(func() -> bool: return not tabla.looking)
	await _size(Vector2i(390, 844))
	await _shot("menu-phone")
	await _size(Vector2i(844, 390))
	await _shot("menu-side")
	for size: Vector2i in [Vector2i(390, 844), Vector2i(360, 740), Vector2i(844, 390), Vector2i(740, 360), Vector2i(1280, 800)]:
		await _size(size)
		if not shots.is_empty():
			continue
		var last := Rect2()
		for station: Control in client.home.rail.stations.values():
			var box: Rect2 = station.get_global_rect()
			check(Rect2(Vector2.ZERO, size).encloses(box) and not box.intersects(last) and box.size.y >= 40.0 and box.size.x >= 43.9, "%s is whole and easy to press at %s: %s" % [station.words, size, box.size])
			last = box
		check(client.home.tabla.size.x <= client.home.scroll.size.x + 1.0, "nothing goes over the side at %s" % size)
	client.learned = false
	client._press_start()
	var setup: Dictionary = tabla.today.setup
	check(client.sim.factions[0] == setup.club and client.sim.factions[1] == setup.rival and client.sim.initial_seed == int(tabla.today.seed) and client.sim.ai_difficulty == "standard" and client.sim.events_on and client.sim.map_id == "romita", "it is that fight, even for somebody new")
	check(not client.hud_ui.lesson.visible, "without lessons")
	check(not client.hud_ui.device_name.visible, "and the name stays out of the match menu")
	var first: String = client.match_id
	client._restart_match()
	check(client.match_id != first and client.sim.initial_seed == int(tabla.today.seed) and tabla.dailies.has(client.match_id), "starting again is still the fight of the day")
	_finish()
	await _until(func() -> bool: return client.ending == null or client.ending.is_settled, 20.0)
	await _until(func() -> bool: return tabla.results.has(client.match_id), 5.0)
	check(tabla.results.has(client.match_id), "finishing sends it")
	await _until(func() -> bool: return tabla.results.get(client.match_id, {}).get("waiting") != true)
	client._update_hud()
	check(tabla.results.get(client.match_id, {}).get("ranked") == true and client.hud_ui.result_points.visible, "it comes back with its points: %s" % client.hud_ui.result_points.text)
	check(client.hud_ui.result_again.visible and client.hud_ui.result_share.visible, "with another go and a challenge at hand")
	await _shot("result-desktop")
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390)]:
		await _size(size)
		client._update_hud()
		for frame in 3:
			await process_frame
		var card: Rect2 = client.hud_ui.result_panel.get_global_rect()
		for button: Button in [client.hud_ui.result_again, client.hud_ui.result_share, client.hud_ui.result_row.get_child(2)]:
			check(not shots.is_empty() or card.encloses(button.get_global_rect()) and button.size.y >= 32.0, "%s fits in the card at %s" % [button.text, size])
		await _shot("result-%d" % size.x)
	check(tabla.share().begins_with("Challenge copied") and tabla.challenge_link().ends_with("?reto=" + str(tabla.best.run_id)), "the challenge can be sent")
	var spoken := TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	check(tabla.challenge_link().begins_with("https://battleforlaroma.com/play/rts/?reto="), "in Spanish it is the Spanish link")
	TranslationServer.set_locale("en")
	check(tabla.challenge_link().begins_with("https://battleforlaroma.com/en/play/rts/?reto="), "in English it is the English link")
	TranslationServer.set_locale(spoken)
	# A friend opens it.
	var answer: Dictionary = await tabla.talk.post("/v1/match/pocket/challenge", {"id": tabla.best.run_id, "install_id": "f".repeat(32)})
	check(answer.get("ok") == true and int(answer.score) == int(tabla.best.score), "the link says what to beat")
	var name_: String = str(tabla.today.alias)
	var id: String = tabla.player.id
	client._show_setup()
	client.queue_free()
	await process_frame
	root.size = Vector2i(390, 844)
	# Another device: it takes the name, and one match ends without a connection.
	await _open("other")
	tabla = client.tabla
	check(tabla.player.id != id, "another device starts with its own name")
	var found := RegEx.create_from_string("[A-Z2-9]{4} [A-Z2-9]{4}").search(code)
	client._setup_navigation_action("tabla")
	await _until(func() -> bool: return not tabla.looking)
	tabla.challenge = answer
	client.hud_ui.device_name._take()
	client.hud_ui.device_name.code.text = found.get_string()
	client.hud_ui.device_name._take()
	await _until(func() -> bool: return tabla.player.id == id)
	check(tabla.player.id == id and PlayerName.kept(client.player_name_path).linked, "the code brings the name")
	await _until(func() -> bool: return not tabla.looking and tabla.weeks.has("rts"))
	check(int(tabla.weeks.rts.mine.rank) >= 1 and str(tabla.today.alias) == name_, "and its place on the board")
	client._refresh_home()
	await _shot("menu-friend")
	var host: String = tabla.talk.endpoint
	tabla.talk.endpoint = "http://127.0.0.1:9"
	client._setup_navigation_action("quick")
	client.learned = true
	client._choose_length(0)
	client._choose_difficulty(0)
	client._start_match(Skirmish.REGIOS)
	_finish()
	await _until(func() -> bool: return client.tabla.results.get(client.match_id, {}).get("reason") == "offline")
	check(tabla.pending.size() == 1 and tabla.words(client.match_id) == tr("Saved. It counts when you have a connection."), "without a connection the match waits")
	client.queue_free()
	await process_frame
	await _open("other")
	tabla = client.tabla
	await _until(func() -> bool: return tabla.pending.is_empty())
	check(tabla.pending.is_empty() and tabla.results.values()[0].get("status") == "verified", "and counts the next time the game opens")
	client._start_match(Skirmish.REGIOS)
	_finish(true)
	await process_frame
	await process_frame
	check(tabla.pending.is_empty(), "a match nobody played isn't sent")
	# One left halfway, from the menu; then finished.
	client._show_setup()
	client._start_match(Skirmish.REGIOS)
	var halfway: String = client.match_id
	client.set_process(false)
	while client.sim.tick_number < 1900:
		client.sim.tick()
		Bot.step(client.sim)
	client._mark_minute()
	check(client.outbox.state.events.any(func(item: Dictionary) -> bool: return item.event.type == "match_minute_3" and item.event.match_id == halfway), "the minute it reached is marked")
	client.autosave_on = true
	client._autosave()
	client.set_process(true)
	client._show_setup()
	check(tabla.pending.size() == 1 and tabla.pending[0].recording.unfinished == true, "leaving a match sends what was played")
	await _until(func() -> bool: return tabla.pending.is_empty())
	check(tabla.pending.is_empty() and not tabla.results.has(halfway), "the host counts it, and finishing it is still open")
	var sent: int = tabla.left_at[halfway]
	client._count_closed_match()
	check(tabla.pending.is_empty() and tabla.left_at[halfway] == sent, "the same moment isn't sent twice")
	client._resume_match()
	check(client.match_id == halfway, "it can be picked up again")
	_finish()
	await _until(func() -> bool: return tabla.results.get(halfway, {}).get("status") == "verified")
	check(tabla.results.get(halfway, {}).get("status") == "verified" and not tabla.left_at.has(halfway), "and finishing it takes its place")
	# One whose tab was closed: nobody said goodbye.
	client._show_setup()
	client._choose_length(0)
	client._start_match(Skirmish.REGIOS)
	var closed: String = client.match_id
	client.set_process(false)
	while client.sim.tick_number < 1300:
		client.sim.tick()
		Bot.step(client.sim)
	check(client.tabla.Score.score(client.sim) > 0, "enough was played to count")
	client._autosave()
	client.queue_free()
	await process_frame
	await _open("other")
	tabla = client.tabla
	await _until(func() -> bool: return tabla.left_at.has(closed))
	await _until(func() -> bool: return tabla.pending.is_empty())
	check(tabla.left_at.has(closed) and tabla.pending.is_empty(), "a match whose tab was closed counts on the next visit")
	# A new name has only that kind of match on the board.
	tabla.player = {"id": "c".repeat(32), "colonia": "narvarte"}
	tabla.left_at.clear()
	client._count_closed_match()
	await _until(func() -> bool: return tabla.pending.is_empty())
	client._setup_navigation_action("tabla")
	await _until(func() -> bool: return not tabla.looking)
	check(tabla.weeks.rts.top.any(func(entry: Dictionary) -> bool: return entry.get("me") == true and entry.get("unfinished") == true and int(entry.points) >= 5 and int(entry.points) <= 25), "and the board says it is unfinished: %s" % [tabla.weeks.rts.top])
	await _shot("menu-unfinished")
	client.queue_free()
	await process_frame
	check(host.begins_with("http"), "done")
	quit(1 if failed else 0)
