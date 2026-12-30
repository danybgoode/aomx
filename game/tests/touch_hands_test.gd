extends SceneTree
## Hands: what one or two fingers can do on the street, at both ways of holding a phone.

const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
var failed := false
var client: Node
var touches := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for size: Vector2i in [Vector2i(844, 390), Vector2i(390, 844)]:
		root.size = size
		await _hold_a_phone(size)
	root.size = Vector2i(1280, 800)
	await _with_a_mouse()
	await _keeps_itself()
	if not failed:
		print("Touch hands checks passed")
	quit(1 if failed else 0)

func _open() -> void:
	client = Scene.instantiate()
	client.outbox = Outbox.new("user://touch-hands-%d.json" % Time.get_ticks_usec())
	client.autosave_path = "user://touch-hands-auto-%d.json" % Time.get_ticks_usec()
	client.save_path = "user://touch-hands-save-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	client._choose_faction(Skirmish.REGIOS)
	client.sim.ai_enabled = false
	client.set_process(false)
	await process_frame

func _close() -> void:
	client.queue_free()
	await process_frame

func _hold_a_phone(size: Vector2i) -> void:
	var at := " (%d×%d)" % [size.x, size.y]
	await _open()
	client.hud_ui.set_hands(true)
	var sim = client.sim
	var home: Vector2i = sim.entities[sim._find(Skirmish.HUMAN, "command_post")].pos
	client._update_hud()

	# Done when: three workers are gathering after two touches.
	touches = 0
	_press_crew("workers")
	var bricks: Vector2i = sim.resource_sources[Skirmish.HUMAN].materiales.pos
	_look_at(bricks)
	_tap(_source_point(bricks))
	var workers: Array[int] = client._crew("workers")
	check(touches == 2 and workers.size() >= 3 and workers.all(func(id: int) -> bool: return sim.entities[id].job == "gather"),
		"every worker is gathering after two touches" + at)
	check(client.selected_ids.size() == workers.size(), "whoever got the order stays selected" + at)
	_press_crew("clear")
	check(client.selected_id == -1, "Clear lets everybody go" + at)

	# Nobody selected: the closest free worker goes.
	for id in workers:
		client._send_game_order("stop", id, sim.entities[id].pos)
	_look_at(bricks)
	_tap(_source_point(bricks))
	check(workers.filter(func(id: int) -> bool: return sim.entities[id].job == "gather").size() == 1, "a resource calls one free worker" + at)

	# Fighters: attack in two touches, workers stay out of it.
	var spots := _free_spots(home + Vector2i(3, 3), 7)
	var fighters: Array[int] = []
	for i in 4:
		fighters.append(sim._add_entity(Skirmish.HUMAN, "melee", spots[i]))
	var rival: int = sim._add_entity(Skirmish.COMPUTER, "melee", spots[6])
	sim._refresh_visibility()
	client._update_hud()
	touches = 0
	_press_crew("fighters")
	check(fighters.all(func(id: int) -> bool: return id in client.selected_ids) and workers.all(func(id: int) -> bool: return id not in client.selected_ids), "Fighters picks every fighter and no worker" + at)
	_look_at(spots[6])
	_tap(_actor_point(rival))
	check(touches == 2 and fighters.all(func(id: int) -> bool: return sim.entities[id].job == "attack"), "everybody attacks after two touches" + at)
	_press_crew("all")
	_look_at(spots[6])
	_tap(_actor_point(rival))
	check(workers.all(func(id: int) -> bool: return sim.entities[id].job != "attack"), "with a mixed crew only the fighters attack" + at)

	# A tap on your own person selects; a second one takes everyone of the kind.
	_look_at(spots[0])
	_tap(_actor_point(fighters[0]))
	check(client.selected_ids == [fighters[0]] or client.selected_ids.size() == 1 and client.selected_id in fighters, "a tap on one of yours selects, never orders" + at)
	_tap(_actor_point(fighters[0]))
	check(client.selected_ids.size() >= 3 and client.selected_ids.all(func(id: int) -> bool: return id in fighters), "a double tap takes everyone of a kind" + at)

	# Rest and draw.
	client._pick_crew("clear")
	client.last_tap_id = -1
	var pan: Vector2 = client.board_pan
	var middle := _actor_point(fighters[0])
	_finger(0, middle, true)
	client._step_touch(0.3)
	for i in 13:
		_slide(0, middle + Vector2(130, 0).rotated(TAU * i / 12.0))
	_finger(0, middle + Vector2(130, 0), false)
	check(client.selected_ids.size() >= 2 and fighters[0] in client.selected_ids and client.selected_ids.all(func(id: int) -> bool: return id not in workers) and client.board_pan == pan,
		"holding and drawing a circle selects the fighters inside without moving the street" + at)

	# Crews.
	var saved: Array = client.selected_ids.duplicate()
	client._pick_crew("one")
	client._pick_crew("clear")
	client._pick_crew("one")
	check(client.selected_ids.size() == saved.size() and saved.all(func(id: int) -> bool: return id in client.selected_ids), "a saved crew comes back" + at)
	sim.entities.erase(saved[0])
	check(saved[0] not in client._crew("one"), "a crew forgets whoever is gone" + at)

	# No swipe leaves the city, and the little map follows.
	for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1)]:
		for i in 25:
			_finger(0, Vector2(size) * 0.5, true)
			_slide(0, Vector2(size) * 0.5 + way * 60.0)
			_slide(0, Vector2(size) * 0.5 + way * 200.0)
			_finger(0, Vector2(size) * 0.5 + way * 200.0, false)
			for step in 20:
				client._step_touch(0.05)
		var tile: Vector2i = client._screen_to_tile(client._playfield_screen_rect().get_center())
		check(Rect2i(-1, -1, sim.map_width + 2, sim.map_height + 2).has_point(tile), "no swipe leaves the city %s" % way + at)
		check((client.hud_ui.minimap.camera_tile - tile).length() <= 1.5, "the little map follows the finger" + at)

	# The street under two fingers stays under them.
	client.paused = true
	_finger(0, Vector2(size) * 0.5, true)
	client._step_touch(0.1)
	check(client.touch_points.is_empty(), "a finger from before a pause is forgotten" + at)
	client.paused = false
	if size.x > size.y:
		client.hud_ui.show_notice("Under attack", true, home)
		check(not client.hud_ui.notification_panel.get_global_rect().intersects(client.hud_ui.objective_panel.get_global_rect()) and not client.hud_ui.notification_panel.get_global_rect().has_point(client._playfield_screen_rect().get_center()), "a message stays off the middle of the street" + at)
	client._navigate_minimap(Vector2i(sim.map_width / 2, sim.map_height / 2))
	var center: Vector2 = client._playfield_screen_rect().get_center()
	var under: Vector2 = client._screen_to_board(center + Vector2(40, 20))
	var zoom: float = client.board_zoom
	_finger(0, center + Vector2(0, 20), true)
	_finger(1, center + Vector2(80, 20), true)
	_slide(0, center + Vector2(-20, 20))
	_slide(1, center + Vector2(100, 20))
	check(client.board_zoom > zoom and under.distance_to(client._screen_to_board(center + Vector2(40, 20))) < 1.0, "a pinch grows from the fingers" + at)
	_finger(0, center, false)
	var count: int = sim.command_log.size()
	_finger(1, center + Vector2(100, 20), false)
	check(sim.command_log.size() == count, "letting go of a pinch orders nothing" + at)

	var ui = client.hud_ui
	client._pick_crew("all")
	await process_frame
	var row: Rect2 = ui.crew_row.get_global_rect()
	check(ui.crew_row.visible and row.position.x >= 0 and row.end.x <= size.x and row.end.y <= size.y and ui.bottom.get_global_rect().end.y <= row.position.y + 0.5, "crew buttons fit under the bar" + at)
	client._pick_crew("clear")
	await process_frame
	check(ui.crew_row.get_global_rect() == row, "crew buttons stay put when nobody is selected" + at)
	client._pick_crew("workers")
	for b in ui.crew_buttons.values():
		check(not b.visible or b.size.x >= 44.0 and b.size.y >= 44.0, "crew buttons are big enough for a thumb" + at)
	client.target_mode = "move"
	client._update_hud()
	check(not ui.command_help.text.to_lower().contains("click") and not ui.command_help.text.contains("Esc"), "a finger is told to tap" + at)
	await _close()

func _with_a_mouse() -> void:
	await _open()
	check(not client.hud_ui.crew_row.visible, "a computer keeps its screen as it was")
	client._input(InputEventScreenTouch.new())
	check(client.hud_ui.crew_row.visible, "touching the screen brings the crew buttons")
	client._input(InputEventMouseMotion.new())
	check(not client.hud_ui.crew_row.visible, "going back to the mouse brings the computer's screen back")
	await _close()

func _keeps_itself() -> void:
	await _open()
	client.autosave_on = true
	for i in 50:
		client.sim.tick()
	var id: String = client.match_id
	client._step_autosave(client.AUTOSAVE_SECONDS + 1.0)
	check(FileAccess.file_exists(client.autosave_path), "a match saves itself")
	for i in 30:
		client.sim.tick()
	var left: int = client.sim.tick_number
	client.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	client._show_setup()
	check(not client.setup_resume.disabled, "the menu offers the match you left")
	client._resume_match()
	check(client.match_id == id and client.sim.tick_number == left, "it goes on from the very same moment")
	client.sim.result = "loss"
	client._step_autosave(0.1)
	check(not FileAccess.file_exists(client.autosave_path), "a finished match leaves nothing to go on with")
	await _close()

func _press_crew(which: String) -> void:
	touches += 1
	check(client.hud_ui.crew_buttons[which].is_visible_in_tree() and not client.hud_ui.crew_buttons[which].disabled, "%s can be pressed" % which)
	client.hud_ui.crew_requested.emit(which, false)

func _look_at(tile: Vector2i) -> void:
	client._navigate_minimap(tile)

func _source_point(tile: Vector2i) -> Vector2:
	return client._board_to_screen(client._tile_to_screen(tile) + Vector2(0, -8))

func _actor_point(id: int) -> Vector2:
	return client._board_to_screen(client._actor_ground(client.sim.entities[id]) + Vector2(0, -12))

func _free_spots(near: Vector2i, many: int) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for ring in 9:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var t := near + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and (x + y) % 2 == 0 and spots.size() < many and client.sim._walkable(t) and client.sim._unit_at(t) == -1:
					spots.append(t)
	return spots

func _tap(at: Vector2) -> void:
	touches += 1
	_finger(0, at, true)
	_finger(0, at, false)

func _finger(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	client._handle_board_touch(event)

func _slide(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	client._handle_board_touch(event)

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failed = true
