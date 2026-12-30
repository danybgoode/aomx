extends SceneTree
# The short match: its rules, its lessons and the worker panel, played with a finger in both positions.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const RulesContent = preload("res://rules_content.gd")
const Persistence = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
const SEED := 25  # with the city's surprises on, obeying the lessons lost this one
var failed := false
var client

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check_rules()
	_check_last_call()
	_check_save()
	client = Scene.instantiate()
	client.outbox = Outbox.new("user://quick-match-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = "user://quick-match-ui-%d.json" % Time.get_ticks_usec()
	root.size = Vector2i(390, 844)
	root.add_child(client)
	client._set_locale("en")
	client._set_hands(true)
	await process_frame
	for view: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(360, 640)]:
		await _play_lessons(view)
	await _check_home()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(client.ui_settings_path))
	if not failed:
		print("Quick match checks passed")
	quit(1 if failed else 0)

func _check_rules() -> void:
	check(RulesContent.QUICK_MAP not in RulesContent.MAP_IDS, "the short board is not one more map of the long match")
	var loaded := RulesContent.load_map("romita")
	check(loaded.ok, "the short match's rules are valid: %s" % str(loaded.get("reason", "")))
	check(not RulesContent.load_map("la_roma").data.has("quick"), "the long match has nothing of the short one")
	for seat in 2:
		var game := Skirmish.new("poblanos", {}, 5, "standard", "romita", "regios", "", "la_roma", false, true, seat)
		check(game.is_quick() and game.age_index[0] == 1 and game.age_index[1] == 1, "both start in the second age")
		var homes := []
		for side in 2:
			var kinds := {}
			for e in game.entities.values():
				if e.side == side:
					kinds[e.kind] = int(kinds.get(e.kind, 0)) + 1
					if e.kind in game.content.units:
						check(game._walkable(e.pos), "everybody starts on open ground")
			homes.append(kinds)
		check(homes[0] == homes[1] and homes[0].barracks == 1 and homes[0].worker == 5 and homes[0].melee == 2 and homes[0].ranged == 1, "both crews are the same: %s" % str(homes))
	var trained := Skirmish.new("regios", {}, 1, "standard", "romita")
	check(trained.issue(0, "train", trained._find(0, "barracks"), "melee").ok, "the Cantina is ready to recruit")
	# A board that breaks the short match's rules is refused.
	var broken: Dictionary = loaded.data.duplicate(true)
	broken.quick.fighters = ["wonder"]
	check(not RulesContent.validate(broken).ok, "an unknown starting crew is refused")
	broken = loaded.data.duplicate(true)
	broken.quick.buildings.depot[0] = loaded.data.map.command_posts[0]
	check(not RulesContent.validate(broken).ok, "a starting building on top of another is refused")

func _check_last_call() -> void:
	for ending in ["center", "people", "even"]:
		var game := Skirmish.new("regios", {}, 1, "standard", "romita")
		game.ai_enabled = false
		var last := int(game.content.objectives.draw_tick)
		check(last == 4200, "the short match ends at 7 minutes at the latest")
		if ending == "center":
			game._add_entity(1, "melee", Vector2i(13, 13))
		elif ending == "people":
			game._add_entity(0, "melee", Vector2i(3, 9))
		game.tick_number = last - 3
		while game.result == "":
			game.tick()
		check(game.tick_number == last and [game.result, game.result_reason] == {"center": ["loss", "last_call_center"], "people": ["win", "last_call_people"], "even": ["draw", "time_limit"]}[ending], "last call, %s: %s %s" % [ending, game.result, game.result_reason])

func _check_save() -> void:
	var game := Skirmish.new("oaxaquenos", {}, 9, "standard", "romita", "regios", "", "la_roma", false, true)
	for i in 700:
		game.tick()
	var path := "user://quick-save-%d.json" % Time.get_ticks_usec()
	var wrote: Dictionary = Persistence.write(game, "solo_0123456789abcdef0123456789abcdef", false, path)
	check(wrote.ok, "a short match is saved: %s" % str(wrote))
	var back: Dictionary = Persistence.read(path)
	check(back.ok, "and opened again: %s" % str(back.get("reason", "")))
	if back.ok:
		for i in 200:
			game.tick()
			back.game.tick()
		check(back.game.state_hash() == game.state_hash(), "and goes on just the same")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _play_lessons(view: Vector2i) -> void:
	root.size = view
	await process_frame
	client._show_setup()
	client.learned = false
	client._choose_length(0)
	client.next_map_seed = SEED
	client._start_match("regios", "learner")
	# A battle this close turns on the seed and on which step each order lands on: always the same seed,
	# and the match only moves when the test moves it, however fast this computer is.
	client.accumulator = -1.0e9
	var hud = client.hud_ui
	var lesson = hud.lesson
	var where := "at %dx%d " % [view.x, view.y]
	await _settle()
	check(client.sim.is_quick() and lesson.teaching() and lesson.now() == "pick", where + "the first match starts with its first lesson")
	check(client.city_events and not client.sim.events_on, where + "and the city leaves it alone")
	check(hud.timer_label.text.begins_with("07:00") or hud.timer_label.text.begins_with("06:5"), where + "the clock counts down: " + hud.timer_label.text)
	_check_inside(where, view, lesson)
	var worker: int = client._idle_workers()[0]
	await _tap(client._board_to_screen(client._actor_ground(client.sim.entities[worker]) + Vector2(0, -14)))
	check(worker in client.selected_ids, where + "a tap on a worker picks that worker, crowd or no crowd")
	await _next("gather")
	var food: Vector2i = client._closest_source("comida", client.sim.entities[worker].pos)
	client._navigate_minimap(food)
	# Somebody of ours stands right in front of the food.
	var crowd: int = client._idle_workers().filter(func(id: int) -> bool: return id != worker)[0]
	client.sim.entities[crowd].pos = food + Vector2i(0, 1)
	client._refresh_hover()
	await _tap(client._board_to_screen(client._tile_to_screen(food) + Vector2(0, 4)))
	await _next("call")
	check(hud.pointing_up, where + "the numbers glow while the lesson talks about them")
	var number: Control = hud.resource_labels.varos.get_parent()
	await _press(number.get_global_rect().get_center())
	check(hud.worker_call.visible, where + "a tap on the numbers opens the panel")
	await _settle()
	_check_inside(where, view, hud.worker_call)
	check(not lesson.get_global_rect().intersects(hud.worker_call.get_global_rect()), where + "the lesson makes room for the panel")
	var before: Dictionary = client._hands_on()
	var chosen: Array = client.selected_ids.duplicate()
	await _press(hud.worker_call.cells.varos.get_global_rect().get_center())
	check(client._hands_on().varos == before.varos + 1, where + "one tap sends one more person")
	check(client.selected_ids == chosen, where + "and whoever was selected still is")
	check(hud.worker_call.cells.varos.hands == before.varos + 1, where + "the panel shows it right away")
	check(hud.notification_label.text.contains("One more on"), where + "and says it: " + hud.notification_label.text)
	# With nobody free it borrows from where there are most.
	for i in 6:
		client._call_worker("comida")
	check(client._hands_on().comida == 5 and client._hands_on().varos == 0, where + "with nobody free it borrows: %s" % str(client._hands_on()))
	client._call_worker("comida")
	check(hud.notification_label.text.contains("Nobody is free"), where + "and says when there is nobody left")
	await _press(hud.worker_call.close.get_global_rect().get_center())
	check(not hud.worker_call.visible, where + "the panel closes")
	await _next("recruit")
	client._step_lessons(0.1)
	client._step_lessons(1.0)
	check(lesson.now() == "recruit", where + "and it waits until somebody is recruited")
	check(client.sim.issue(0, "train", client.sim._find(0, "barracks"), "melee").ok, where + "the Cantina recruits")
	await _next("march")
	client._pick_crew("fighters")
	client._issue_order("move", client._center_tile(), client._center_tile())
	await _next("more")
	# What the lessons ask for, no more: food and cash keep coming, everybody new goes to the plaza.
	for i in 900:
		if client.sim.tick_number % 20 == 0:
			client.sim.issue(0, "train", client.sim._find(0, "barracks"), "melee")
			for id in client._crew("fighters"):
				if client.sim.entities[id].job == "idle" and not client.sim._in_district(client.sim.entities[id].pos):
					client.sim.issue(0, "move", id, client._center_tile())
		client.sim.tick()
	await _next("hold")
	check(lesson.words.text.contains("75"), where + "the last lesson says how long")
	# Left alone, whoever obeys the lessons wins or loses, but the match ends.
	var ticks := 0
	while client.sim.result == "" and ticks < 4300:
		client.sim.tick()
		ticks += 1
	client.accumulator = 0.0
	client._process(0.1)
	check(client.sim.result == "win", where + "obeying the lessons wins against the slow rival: %s %s at %d" % [client.sim.result, client.sim.result_reason, client.sim.tick_number])
	check(client.learned and not lesson.teaching(), where + "and the lessons don't come back")
	client._start_match("regios", "learner")
	check(not lesson.visible, where + "the second match has none")
	check(client.sim.is_quick() and client.sim.events_on, where + "and the city wakes up for it")

func _check_home() -> void:
	root.size = Vector2i(390, 844)
	client._show_setup()
	client._choose_length(0)
	await _settle()
	check(client.home.blocks.length.is_visible_in_tree() and not client.home.blocks.board.is_visible_in_tree(), "the short match doesn't ask for a map")
	client._choose_length(1)
	client._choose_map(1)
	check(client.home.blocks.board.is_visible_in_tree(), "the long one does")
	client._start_match("regios")
	check(client.sim.map_id == "narvarte" and not client.sim.is_quick(), "and the long match is the one that was chosen")
	client._restart_match()
	check(client.sim.map_id == "narvarte", "again, too")
	client._show_setup()
	client._choose_length(0)
	client._start_match("regios")
	client._restart_match()
	check(client.sim.is_quick() and client.selected_map == "narvarte", "the short match starts again as a short match and keeps the long one's map")

func _next(name: String) -> void:
	client._step_lessons(0.1)
	client._step_lessons(1.0)
	client._step_lessons(0.1)
	check(client.hud_ui.lesson.now() == name, "the next lesson is %s: %s" % [name, client.hud_ui.lesson.now()])
	await _settle()

func _check_inside(where: String, view: Vector2i, panel: Control) -> void:
	check(Rect2(Vector2.ZERO, view).encloses(panel.get_global_rect()), where + "it fits: %s" % str(panel.get_global_rect()))
	check(not panel.get_global_rect().intersects(client.hud_ui.minimap.get_global_rect()) or panel == client.hud_ui.worker_call, where + "it leaves the map alone")
	for b in client.hud_ui.crew_buttons.values():
		check(not b.is_visible_in_tree() or not panel.get_global_rect().intersects(b.get_global_rect()), where + "it leaves the crew buttons alone")

func _settle() -> void:
	for i in 3:
		await process_frame

func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = down
		client._unhandled_input(event)
	client._process(0.05)
	await process_frame

## A press that goes through the interface, as the browser sends it.
func _press(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		root.push_input(event)
		await process_frame

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failed = true
