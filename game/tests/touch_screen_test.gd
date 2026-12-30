extends "res://tests/touch_hands_test.gd"
## Screen: the phone's own layout. The city gets the glass, and nothing sits on the people you lead.

func _run() -> void:
	for size: Vector2i in [Vector2i(844, 390), Vector2i(390, 844), Vector2i(667, 375), Vector2i(360, 740)]:
		root.size = size
		await _look(size)
	root.size = Vector2i(390, 844)
	await _hold_a_crew()
	await _taps_do_it_all()
	await _aim()
	await _next_fight()
	if not failed:
		print("Touch screen checks passed")
	quit(1 if failed else 0)

func _army() -> Array[int]:
	var sim = client.sim
	var ids: Array[int] = []
	for spot in _free_spots(sim.entities[sim._find(Skirmish.HUMAN, "command_post")].pos + Vector2i(4, 4), 12):
		ids.append(sim._add_entity(Skirmish.HUMAN, "melee", spot))
	sim._refresh_visibility()
	return ids

func _look(size: Vector2i) -> void:
	var at := " (%d×%d)" % [size.x, size.y]
	await _open()
	client._set_hands(true)
	var ui = client.hud_ui
	var army := _army()
	for locale in ["en", "es"]:
		client._set_locale(locale)
		client._set_selection(army.duplicate())
		client._update_hud()
		await process_frame
		if size in [Vector2i(844, 390), Vector2i(390, 844)]:
			check(ui.battlefield_share() >= 0.8, "with an army selected the city keeps four fifths, not %.3f" % ui.battlefield_share() + at)
		for who in ["workers", "all", "clear"]:
			client._pick_crew(who)
			await process_frame
			_fits(size, who + at)
		client.selected_id = client.sim._find(Skirmish.HUMAN, "command_post")
		client.selected_ids.assign([client.selected_id])
		client._update_hud()
		await process_frame
		_fits(size, "Vecindad" + at)
	# Rent and payday arrive later and must fit too.
	ui.set_city("24 · 0:45", true, "12 · 1:20", false)
	await process_frame
	_fits(size, "rent and payday" + at)

	# Wherever the army stands, no message covers it, and only a crowd everywhere silences one.
	client._set_selection(army.duplicate())
	client._update_hud()
	var shown := 0
	for step in 24:
		client._navigate_minimap(client.sim.entities[army[0]].pos + Vector2i(step % 6 - 3, step / 6 * 2 - 3))
		ui.last_notification = ""
		ui.notification_tile = Vector2i(-1, -1)
		ui.show_notice("Rent came up short: recruiting and research at half speed.", true)
		client._step_screen()
		if ui.notification_panel.visible:
			shown += 1
			var box: Rect2 = ui.notification_panel.get_global_rect()
			check(not client._selected_rects().any(func(who: Rect2) -> bool: return who.intersects(box)), "no message covers a selected person" + at)
			check(Rect2(Vector2.ZERO, size).encloses(box) and not ui.touch_areas().any(func(c: Control) -> bool: return c.get_global_rect().intersects(box)), "a message covers no button" + at)
			check(not client._touch_hits_ui(box.get_center()), "a message lets the finger through" + at)
	check(shown >= (8 if size.y < 380 else 12), "messages usually find a place, %d of 24" % shown + at)

	# Also over two rows of orders.
	# With a crowd everywhere a message waits instead of running out unseen.
	var everywhere: Array[Rect2] = [Rect2(Vector2.ZERO, size)]
	ui.last_notification = ""
	ui.show_notice("Under attack", true)
	ui.dodge(everywhere)
	var age: float = ui.notification_age
	ui._process(1.0)
	check(not ui.notification_panel.visible and ui.notification_age == age, "a message without a place waits" + at)
	client._pick_crew("workers")
	await process_frame
	client._navigate_minimap(client.sim.entities[army[0]].pos)
	ui.last_notification = ""
	ui.show_notice("Under attack", true, Vector2i(client.sim.map_width - 2, client.sim.map_height - 2))
	client._step_screen()
	_fits(size, "the arrow" + at)
	client._set_selection(army.duplicate())
	client._update_hud()
	await process_frame

	# Trouble off the screen gets an arrow that goes there.
	client._navigate_minimap(client.sim.entities[army[0]].pos)
	ui.last_notification = ""
	var far := Vector2i(client.sim.map_width - 2, client.sim.map_height - 2)
	ui.show_notice("Under attack", true, far)
	client._step_screen()
	check(ui.edge_arrow.visible and Rect2(Vector2.ZERO, size).encloses(ui.edge_arrow.get_global_rect()), "an arrow points at what happens off the screen" + at)
	ui.edge_arrow.pressed.emit()
	check(ui.minimap.camera_tile == far, "the arrow takes you there" + at)
	client._step_screen()
	check(not ui.edge_arrow.visible, "once there, no arrow" + at)
	await _close()

func _fits(size: Vector2i, what: String) -> void:
	var areas: Array[Control] = client.hud_ui.touch_areas()
	for i in areas.size():
		var one := areas[i].get_global_rect()
		check(Rect2(Vector2.ZERO, size).grow(0.5).encloses(one), "%s: %s stays on the screen %s" % [what, areas[i].name, one])
		for j in range(i + 1, areas.size()):
			var both := one.intersection(areas[j].get_global_rect())
			# On its side the goal lives inside the top line.
			check(both.get_area() < 1.0 or areas[i] == client.hud_ui.top and areas[j] == client.hud_ui.objective_panel, "%s: %s and %s overlap" % [what, one, areas[j].get_global_rect()])
	var row: HBoxContainer = client.hud_ui.top_row_node()
	check(row.get_combined_minimum_size().x <= size.x - 9.0, "%s: the top line fits, %d of %d" % [what, row.get_combined_minimum_size().x, size.x - 10])

## A finger on the glass, through the same door as a real one.
func _press(control: Control, seconds: float) -> void:
	var where := control.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = where
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await create_timer(seconds if down else 0.05).timeout

func _hold_a_crew() -> void:
	await _open()
	client._set_hands(true)
	var army := _army()
	var ui = client.hud_ui
	client._pick_crew("workers")
	client._pick_crew("one")
	var workers: Array = client.crews[0].duplicate()
	await process_frame
	await _press(ui.crew_buttons.one, 0.9)
	client._step_screen()
	await process_frame
	check(ui.notification_label.get_line_count() == ui.notification_label.get_visible_line_count(), "every line of the instruction shows, %d of %d" % [ui.notification_label.get_visible_line_count(), ui.notification_label.get_line_count()])
	check(client.crews[0] == workers and ui.notification_label.text.contains(tr("To change crew %d: select the people you want, then hold this button.") % 1), "holding a crew with the same people says what to do")
	await _press(ui.crew_buttons.clear, 0.05)
	check(client.selected_id == -1, "Clear answers a real touch")
	ui.last_notification = ""
	ui.notification_label.text = ""
	await _press(ui.crew_buttons.one, 0.9)
	check(client.selected_id == -1 and ui.notification_label.text.contains(tr("To change crew %d: select the people you want, then hold this button.") % 1), "holding a crew with nobody selected says what to do")
	client._set_selection(army.duplicate())
	client._update_hud()
	await process_frame
	await _press(ui.crew_buttons.one, 0.9)
	check(client.crews[0].size() == army.size() and army.all(func(id: int) -> bool: return id in client.crews[0]), "holding a crew changes who is in it")
	check(client.selected_ids.size() == army.size(), "and keeps them selected")
	await _press(ui.crew_buttons.clear, 0.05)
	await _press(ui.crew_buttons.one, 0.05)
	check(client.selected_ids.size() == army.size(), "a tap calls the new crew")
	await _close()

func _aim() -> void:
	await _open()
	client._set_hands(true)
	client._pick_crew("workers")
	client.target_mode = "build"
	client.build_kind = "depot"
	client.placing = true
	var middle: Vector2 = client._playfield_screen_rect().get_center()
	var pan: Vector2 = client.board_pan
	var before: int = client.sim.command_log.size()
	_finger(0, middle, true)
	client._step_touch(0.3)
	client._step_screen()
	check(client.loupe.visible and not client.loupe.get_rect().has_point(middle), "the glass shows beside the finger")
	_slide(0, middle + Vector2(60, 30))
	check(client.board_pan == pan and client.sim.command_log.size() == before, "aiming moves the aim, not the street, and orders nothing yet")
	_finger(0, middle + Vector2(60, 30), false)
	client._step_screen()
	check(not client.loupe.visible, "the glass goes with the finger")
	await _close()

func _next_fight() -> void:
	await _open()
	client.remember_fight = true
	client.ui_settings_path = "user://touch-next-settings-%d.json" % Time.get_ticks_usec()
	client.selected_map = "narvarte" if "narvarte" in Skirmish.MAP_IDS else Skirmish.MAP_IDS[1]
	client._show_setup()
	client._choose_difficulty(0)
	var wanted: String = client.selected_map
	client._choose_faction(Skirmish.OAXAQUENOS)
	var path: String = client.ui_settings_path
	await _close()
	client = Scene.instantiate()
	client.ui_settings_path = path
	client.remember_fight = true
	client.outbox = Outbox.new("user://touch-next-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	check(client.selected_faction == Skirmish.OAXAQUENOS and client.selected_map == wanted and client.selected_difficulty == Skirmish.AI_LEVELS[0], "the last club, map and difficulty are ready")
	await _close()

## The phone hides these buttons because a tap already gives the order. Each one has to be true.
func _taps_do_it_all() -> void:
	await _open()
	client._set_hands(true)
	var sim = client.sim
	var home: int = sim._find(Skirmish.HUMAN, "command_post")
	var spots := _free_spots(sim.entities[home].pos + Vector2i(5, 5), 9)
	var rider: int = sim._add_entity(Skirmish.HUMAN, "bicitaxi", spots[0])
	var fighter: int = sim._add_entity(Skirmish.HUMAN, "melee", spots[2])
	var thief_target: int = sim._add_entity(1, "worker", spots[5])
	var worker: int = sim._find(Skirmish.HUMAN, "worker")
	sim._refresh_visibility()
	for hidden in client.hud_ui.TOUCHED:
		check(not client.hud_ui.command_buttons.has(hidden) or not client.hud_ui.command_buttons[hidden].is_visible_in_tree(), "no %s button on a phone" % hidden)
	await _tap_as([rider], thief_target)
	check(sim.entities[rider].job == "steal", "a tap on a rival worker steals, not %s" % sim.entities[rider].job)
	await _tap_as([fighter], thief_target)
	check(sim.entities[fighter].job == "attack", "a tap on a rival attacks, not %s" % sim.entities[fighter].job)
	sim.entities[home].hp -= 20
	await _tap_as([worker], home)
	check(sim.entities[worker].job == "repair", "a tap on a damaged building repairs, not %s" % sim.entities[worker].job)
	sim.age_index[Skirmish.HUMAN] = int(sim.content.city.metro_age)
	var station: Vector2i = sim.metro_stations[0]
	var crew: Array[int] = [fighter, rider]
	client._set_selection(crew)
	client._update_hud()
	_look_at(station)
	await process_frame
	_tap(client._board_to_screen(client._tile_to_screen(station)))
	check(sim.entities[fighter].job == "metro" and sim.entities[rider].job == "metro", "a tap on the station takes the Metro")
	await _close()

func _tap_as(who: Array[int], target: int) -> void:
	client._set_selection(who)
	client._update_hud()
	_look_at(client.sim.entities[target].pos)
	await process_frame
	_tap(_actor_point(target))
