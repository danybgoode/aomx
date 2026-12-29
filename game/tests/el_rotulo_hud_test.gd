extends SceneTree
# El rótulo, sprint 2: every order keeps its place and key, the line lives on its
# button, the top bar always fits, and age-up says what is missing.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const SIZES := [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(1024, 700), Vector2i(844, 390), Vector2i(390, 844)]
var client
var hud
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 800)
	client = Scene.instantiate()
	client.ui_settings_path = "user://hud-ui-%d.json" % Time.get_ticks_usec()
	client.outbox = Outbox.new("user://hud-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	await process_frame
	hud = client.hud_ui
	for locale in ["es", "en"]:
		client._set_locale(locale)
		client._choose_faction(Skirmish.REGIOS)
		client.sim.ai_enabled = false
		client.sim.age_index[0] = 2
		_money(500)
		for size in SIZES:
			root.size = size
			for scale in [1.0, 1.5]:
				client._set_ui_scale(scale, false)
				await process_frame
				await _check_places("%s %s %d%%" % [locale, size, roundi(scale * 100)])
		client._set_ui_scale(1.0, false)
		root.size = Vector2i(1280, 800)
		await process_frame
		_check_line(locale)
		await _check_needs(locale)
		client._show_setup()
	print("el_rotulo_hud_test: ", "FAILED" if failed else "ok")
	client.queue_free()
	await process_frame
	quit(1 if failed else 0)

func _money(amount: int) -> void:
	client.sim.stockpile[0] = amount
	for id in client.sim.other_stockpiles[0]:
		client.sim.other_stockpiles[0][id] = amount

func _pick(ids: Array) -> void:
	client.selected_id = ids[0]
	client.selected_ids.assign(ids)
	client._update_hud()

func _add(kind: String, at: Vector2i) -> int:
	var id: int = client.sim._add_entity(0, kind, at)
	client.sim.entities[id].complete = true
	return id

func _press_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	client._unhandled_input(event)

func _check_places(where: String) -> void:
	var post: int = client.sim._find(0, "command_post")
	var worker: int = client.sim._find(0, "worker")
	var barracks: int = client.sim._find(0, "barracks")
	if barracks == -1:
		barracks = _add("barracks", Vector2i(12, 12))
		_add("registry", Vector2i(15, 12))
		for step in 3:
			_add("housing", Vector2i(12 + step * 3, 18))
		for kind in ["melee", "support", "bicitaxi"]:
			_add(kind, Vector2i(10 + kind.length(), 15))
	var bar := Rect2()
	var seen := {}
	for ids in [[post], [worker], [barracks], [client.sim._find(0, "registry")], [client.sim._find(0, "melee")], [client.sim._find(0, "bicitaxi")],
		[client.sim._find(0, "melee"), client.sim._find(0, "support")], [worker, client.sim._find(0, "melee")]]:
		_pick(ids)
		await process_frame
		# Its right edge follows the orders on offer; its corner and height never change.
		if bar.has_area():
			check(hud.bottom.get_global_rect().position == bar.position and hud.bottom.get_global_rect().size.y == bar.size.y, "%s: the bar keeps its corner and height" % where)
		bar = hud.bottom.get_global_rect()
		var used := {}
		for action in hud.SLOTS:
			var button: Control = hud.command_buttons[action]
			if not button.visible:
				continue
			check(not used.has(hud.SLOTS[action]), "%s: %s and %s want the same place" % [where, action, used.get(hud.SLOTS[action], "")])
			used[hud.SLOTS[action]] = action
			var rect := button.get_global_rect()
			check(seen.get(action, rect) == rect, "%s: %s never moves" % [where, action])
			seen[action] = rect
			check(bar.encloses(rect) and rect.size.y >= 43.9 and rect.size.x >= 43.9, "%s: %s fits its bar: %s" % [where, action, rect])
		var top: Rect2 = hud.top.get_global_rect()
		for control: Control in [hud.faction_badge, hud.resource_row, hud.people_badge, hud.age_badge, hud.city_badge, hud.timer_label, hud.pause_button, hud.menu_button]:
			check(top.grow(1.0).encloses(control.get_global_rect()), "%s: the top bar holds everything: %s in %s" % [where, control.get_global_rect(), top])
		check(hud.city_badge.get_global_rect().position.x >= hud.age_badge.get_global_rect().end.x, "%s: the city clock covers nothing" % where)

## The queue counts up on its own button; a right-click takes the last one out.
func _check_line(where: String) -> void:
	var post: int = client.sim._find(0, "command_post")
	_pick([post])
	var button: Control = hud.command_buttons.train_worker
	_press_key(KEY_Q)
	_press_key(KEY_Q)
	check(client.sim.entities[post].queue.size() == 2 and button.count == 2, "%s: Q twice puts two in line" % where)
	for step in 10:
		client.sim.tick()
	client._update_hud()
	check(button.progress > 0.0 and button.progress < 1.0, "%s: the button shows how far along they are" % where)
	var before: int = client.sim.balance(0, "comida")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	button.gui_input.emit(click)
	check(client.sim.entities[post].queue.size() == 1 and button.count == 1, "%s: a right-click takes one out" % where)
	check(client.sim.balance(0, "comida") == before + int(client.sim._costs(0, "worker").comida), "%s: the one still waiting is refunded in full" % where)
	# A long press on a phone does the same, once, and does not recruit when it lifts.
	var touch := InputEventMouseButton.new()
	touch.device = InputEvent.DEVICE_ID_EMULATION
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.pressed = true
	button.gui_input.emit(touch)
	hud._process(0.6)
	button.pressed.emit()
	check(client.sim.entities[post].queue.is_empty() and button.count == 0, "%s: a long press takes one out and adds none" % where)
	button.pressed.emit()
	check(client.sim.entities[post].queue.size() == 1, "%s: the next tap recruits again" % where)
	client._activate_command("cancel_queue_0")
	# Letters follow the place, not the name.
	_pick([client.sim._find(0, "worker")])
	_press_key(KEY_A)
	check(client.target_mode == "move" and hud.command_help.text != "" and hud.command_help.get_parent() == hud.notification_panel, "%s: A moves a worker, and the message place says so" % where)
	_press_key(KEY_ESCAPE)
	_press_key(KEY_Q)
	check(client.placing and client.build_kind == "depot", "%s: Q starts a Bodega" % where)
	_press_key(KEY_ESCAPE)
	check(not client.placing, "%s: Esc leaves it" % where)
	_money(0)
	client._update_hud()
	_press_key(KEY_Q)
	check(not client.placing and hud.short_ids.has("materiales"), "%s: being short points at the counter" % where)
	_money(500)

func _check_needs(where: String) -> void:
	var sim = client.sim
	for id in sim.entities.keys():
		if sim.entities[id].side == 0 and sim.entities[id].kind in ["depot", "housing", "registry", "barracks"]:
			sim.entities.erase(id)
	var post: int = sim._find(0, "command_post")
	sim.age_index[0] = 0
	_money(500)
	sim.other_stockpiles[0]["materiales"] = 11
	_pick([post])
	check(not hud.command_buttons.advance.disabled, "%s: age up can be pressed while blocked" % where)
	_press_key(KEY_W)
	check(hud.need_panel.visible and not hud.choice_panel.visible, "%s: it opens what is missing" % where)
	var needs: Dictionary = client._age_needs()
	check(needs.costs.size() == 4 and needs.have.materiales == 11 and needs.things.size() == 2 and not needs.ready, "%s: four bars and two buildings" % where)
	check(needs.things[0].action == "need_build_depot" and needs.things[1].action.is_empty(), "%s: a button only for what you can pay: %s" % [where, needs.things])
	await process_frame
	await process_frame
	await process_frame
	check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(hud.need_panel.get_global_rect()), "%s: the panel fits: %s" % [where, hud.need_panel.get_global_rect()])
	client._activate_command("need_build_depot")
	check(client.placing and client.build_kind == "depot" and sim.entities[client.selected_id].kind == "worker" and not hud.need_panel.visible, "%s: Build it hands the job to a worker" % where)
	client._activate_command("cancel")
	_money(500)
	var depot: int = _add("depot", Vector2i(12, 12))
	sim.entities[depot].complete = false
	_add("housing", Vector2i(15, 12))
	_pick([post])
	client._activate_command("advance")
	needs = client._age_needs()
	check(needs.things[0].status == "Being built" and needs.things[1].ok, "%s: a half-built Bodega says so" % where)
	sim.entities[depot].complete = true
	client._update_hud()
	check(client._age_needs().ready and hud.need_panel.visible, "%s: the open panel follows along" % where)
	client._activate_command("advance")
	check(hud.choice_panel.visible and not hud.need_panel.visible, "%s: with everything ready, the two cards open" % where)
	hud.choice_panel.hide()
	# A full line is the only other way to be stuck here.
	for index in 3:
		client._activate_command("train_worker")
	client._activate_command("advance")
	check(client._age_needs().note != "" and not client._age_needs().ready, "%s: a full line is explained" % where)
	sim.entities[post].queue.clear()
	# Studies: no Notary, then a Notary.
	sim.age_index[0] = 1
	client._update_hud()
	var study: Dictionary = client._age_needs().things[1]
	check(study.action.is_empty() and study.status != "Missing", "%s: a study without a Notary names the Notary: %s" % [where, study.status])
	var registry: int = _add("registry", Vector2i(18, 12))
	check(client._age_needs().things[1].action == "need_research_carry_capacity_i", "%s: with a Notary it can be started" % where)
	client._activate_command("need_research_carry_capacity_i")
	check(sim.entities[registry].queue.size() == 1, "%s: Research it starts the study" % where)
	_pick([post])
	check(client._age_needs().things[1].status == "Being researched", "%s: and then says it is under way" % where)
	sim.entities[registry].queue.clear()
	sim.entities[post].queue.append({"kind": "age", "role": "vales", "remaining": 60})
	check(client._age_needs().note != "" and client._age_needs().costs.is_empty(), "%s: an age on its way needs nothing" % where)
	client._update_hud()
	check(hud.command_buttons.advance.count == 1 and hud.command_buttons.advance.progress > 0.0, "%s: and shows on its button" % where)
	sim.entities[post].queue.clear()
	sim.age_index[0] = 3
	check(client._age_needs().title == "FINAL AGE", "%s: the last age says it is the last" % where)
	client._update_hud()
	hud.hide_needs()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
