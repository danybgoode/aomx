extends SceneTree

# The promises of epic que-se-lea: buttons hold still, home sections open, the fog has no holes.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
var failed := false
var client
var checked := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1440, 900)
	client = Scene.instantiate()
	client.ui_settings_path = "user://que-se-lea-ui-%d.json" % Time.get_ticks_usec()
	client.outbox = Outbox.new("user://que-se-lea-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	await process_frame
	for locale in ["en", "es"]:
		client._set_locale(locale)
		await _check_home(locale)
	client._set_locale("en")
	for size in [Vector2i(1440, 900), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(900, 700)]:
		for scale in [1.0, 1.25, 1.5]:
			root.size = size
			client._set_ui_scale(scale, false)
			client._show_setup()
			client._choose_faction(Skirmish.REGIOS)
			client.sim.ai_enabled = false
			await _check_buttons("%s at %d%%" % [size, roundi(scale * 100)])
	client._set_ui_scale(1.0, false)
	root.size = Vector2i(1440, 900)
	for map_id in ["la_roma", "la_roma_medium", "la_roma_large"]:
		_check_fog(map_id)
	check(checked == 12, "every size and scale was checked, got %d" % checked)
	print("que_se_lea_test: %s" % ("FAILED" if failed else "ok"))
	client.queue_free()
	await process_frame
	quit(1 if failed else 0)

func _lit() -> Array:
	return client.setup_nav_buttons.keys().filter(func(id: String) -> bool:
		return client.setup_nav_buttons[id].get_theme_stylebox("normal").bg_color.is_equal_approx(client.HudSkin.BUTTONS.chosen[0]))

func _check_home(locale: String) -> void:
	client._show_setup()
	for section in ["campaign", "quick", "multiplayer", "settings", "quick", "settings", "campaign"]:
		client.setup_nav_buttons[section].pressed.emit()
		await process_frame
		check(_lit() == [section], "%s: only %s is lit, got %s" % [locale, section, _lit()])
		check(client.hud_ui.diagnostics.is_visible_in_tree() == (section == "settings"), "%s: settings opens only from its button (%s)" % [locale, section])
		check(client.setup_choice_grid.is_visible_in_tree() == (section != "settings"), "%s: settings replaces the match form" % locale)
		check(client.setup_background.visible, "%s: home stays behind %s" % [locale, section])
		check(client.setup_start.is_visible_in_tree() == (section in ["quick", "campaign"]), "%s: start shows only where a match starts (%s)" % [locale, section])
		check(client.campaign_mode == (section == "campaign") or section == "settings", "%s: %s picks its mode" % [locale, section])
		if section == "multiplayer":
			check(client.setup_online_code.is_visible_in_tree(), "%s: multiplayer shows the room code" % locale)
		if section == "settings":
			var rail: Rect2 = client.setup_navigation.get_global_rect()
			check(not rail.intersects(client.hud_ui.diagnostics.get_global_rect()), "%s: settings leaves the navigation clickable" % locale)
			check(client.hud_ui.art_style_choice.is_visible_in_tree(), "%s: the art switch is reachable from home" % locale)
			check(not client.hud_ui.save_button.visible, "%s: no match actions without a match" % locale)
	client.setup_nav_buttons["settings"].pressed.emit()
	client.hud_ui.close_diagnostics.pressed.emit()
	await process_frame
	check(_lit() == ["campaign"], "%s: closing settings goes back to the open section" % locale)
	for size in [Vector2i(1024, 700), Vector2i(1280, 800), Vector2i(1920, 1080)]:
		root.size = size
		client._set_ui_scale(1.0, false)
		await process_frame
		await process_frame
		for scale in [1.0, 1.25, 1.5]:
			client._set_ui_scale(scale, false)
			await process_frame
			await process_frame
			var rail: Rect2 = client.setup_navigation.get_global_rect()
			check(rail.end.x <= client.setup_panel.position.x and rail.end.y <= size.y, "%s: the navigation fits at %s and %d%%: %s" % [locale, size, roundi(scale * 100), rail])
			var form: Rect2 = client.setup_panel.get_global_rect()
			check(form.end.x <= size.x + 1.0 and form.end.y <= size.y + 1.0, "%s: the match form fits at %s and %d%%: %s" % [locale, size, roundi(scale * 100), form])
	root.size = Vector2i(1440, 900)
	client._set_ui_scale(1.0, false)
	await process_frame
	var small: float = client.setup_nav_buttons["quick"].size.y
	client._set_ui_scale(1.5, false)
	await process_frame
	check(client.setup_nav_buttons["quick"].size.y > small * 1.15, "%s: the interface size reaches the navigation" % locale)
	client._set_ui_scale(1.0, false)

func _places() -> Dictionary:
	var found := {}
	for action in client.command_buttons:
		if action != "cancel" and client.command_buttons[action].is_visible_in_tree():
			found[action] = client.command_buttons[action].get_global_rect()
	return found

func _check_buttons(where: String) -> void:
	var post: int = client.sim._find(Skirmish.HUMAN, "command_post")
	for id in client.sim.other_stockpiles[Skirmish.HUMAN]:
		client.sim.other_stockpiles[Skirmish.HUMAN][id] = 500
	client.sim.stockpile[Skirmish.HUMAN] = 500
	client.selected_id = post
	client.selected_ids.assign([post])
	client._update_hud()
	await process_frame
	var idle := _places()
	check(idle.has("train_worker"), "%s: the Vecindad can recruit" % where)
	for count in [1, 2]:
		client._activate_command("train_worker")
		client._update_hud()
		await process_frame
		check(client.sim.entities[post].queue.size() == count, "%s: click %d queues a person" % [where, count])
		check(_places() == idle, "%s: buttons hold still with %d queued" % [where, count])
		check(client.command_buttons.cancel.visible, "%s: the queue can be canceled" % where)
	client._activate_command("cancel_queue_1")
	client._activate_command("cancel_queue_0")
	client._update_hud()
	await process_frame
	check(client.sim.entities[post].queue.is_empty() and _places() == idle, "%s: buttons hold still when the queue empties" % where)
	var worker: int = client.sim._find(Skirmish.HUMAN, "worker")
	client.selected_id = worker
	client.selected_ids.assign([worker])
	client._update_hud()
	await process_frame
	var ready := _places()
	client._activate_command("move")
	client._update_hud()
	await process_frame
	check(client.target_mode == "move" and _places() == ready, "%s: buttons hold still while aiming" % where)
	client._activate_command("cancel")
	check(client.hud_ui.diagnostics.get_parent() == client.hud_ui, "%s: settings belongs to the match again" % where)
	client._toggle_diagnostics()
	check(client.hud_ui.diagnostics.is_visible_in_tree() and client.hud_ui.save_button.visible, "%s: the match menu opens with its save actions" % where)
	client._toggle_diagnostics()
	checked += 1

func _check_fog(map_id: String) -> void:
	client._show_setup()
	client.selected_map = map_id
	client._choose_faction(Skirmish.REGIOS)
	var sim = client.sim
	check(client.fog_layer.material.shader != null, "the fog is smoothed")
	var hidden := 0
	for y in sim.map_height:
		for x in sim.map_width:
			if not sim.is_explored(Skirmish.HUMAN, Vector2i(x, y)) and not sim._wall(Vector2i(x, y)):
				hidden += 1
	client._update_fog(Rect2i(0, 0, sim.map_width, sim.map_height))
	var dark := 0
	for y in sim.map_height:
		for x in sim.map_width:
			if client.fog_image.get_pixel(x, y).a > 0.6 and not sim._wall(Vector2i(x, y)):
				dark += 1
	check(hidden > 0 and dark == hidden, "%s: open ground nobody visited stays dark (%d of %d)" % [map_id, dark, hidden])
	for y in sim.map_height:
		for x in sim.map_width:
			if not sim._wall(Vector2i(x, y)):
				sim.explored_tiles[Skirmish.HUMAN][Vector2i(x, y)] = true
	client.fog_sim = 0
	client._update_fog(Rect2i(0, 0, sim.map_width, sim.map_height))
	var pits := 0
	for y in sim.map_height:
		for x in sim.map_width:
			if client.fog_image.get_pixel(x, y).a > 0.6:
				pits += 1
	check(pits == 0, "%s: a fully walked map has no black pits, found %d" % [map_id, pits])
	check(client.fog_texture.get_size() == Vector2(sim.map_width, sim.map_height), "the minimap still gets one fog pixel per tile")

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr("FAIL: " + message)
