extends SceneTree
# El rótulo, sprint 3: home is a Metro line, a match starts from pictures and settings is one screen.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const SECTIONS := ["quick", "campaign", "multiplayer", "help", "settings"]
var client
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 800)
	client = Scene.instantiate()
	client.ui_settings_path = "user://rotulo-home-ui-%d.json" % Time.get_ticks_usec()
	client.outbox = Outbox.new("user://rotulo-home-%d.json" % Time.get_ticks_usec())
	client.save_path = "user://rotulo-home-save-%d.json" % Time.get_ticks_usec()
	client.campaign_progress_path = "user://rotulo-home-chapter-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	await process_frame
	for locale in ["es", "en"]:
		client._set_locale(locale)
		for size in [Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(1024, 700), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024)]:
			for scale in [1.0, 1.5]:
				root.size = size
				client._set_ui_scale(scale, false)
				await _check_sections("%s %s at %d%%" % [locale, size, roundi(scale * 100)])
	root.size = Vector2i(1280, 800)
	client._set_ui_scale(1.0, false)
	_check_no_dropdowns("home")
	await _check_match_from_pictures()
	await _check_menu_pauses()
	await _check_practice()
	print("el_rotulo_home_test: %s" % ("FAILED" if failed else "ok"))
	client.queue_free()
	await process_frame
	quit(1 if failed else 0)

func _check_sections(where: String) -> void:
	client._show_setup()
	var view: Vector2 = root.get_visible_rect().size
	var colors := {}
	for section in SECTIONS:
		client.setup_nav_buttons[section].pressed.emit()
		for step in 4:
			await process_frame
		var station: Button = client.setup_nav_buttons[section]
		check(station.lit, "%s: %s lights its station" % [where, section])
		colors[station.color] = true
		var sheet: Control = client.hud_ui.diagnostics if section == "settings" else client.setup_panel
		var box := sheet.get_global_rect()
		check(sheet.is_visible_in_tree() and Rect2(-1, -1, view.x + 2, view.y + 2).encloses(box), "%s: the %s sheet fits, %s in %s" % [where, section, box, view])
		check(sheet.get_theme_stylebox("panel").border_color == station.color, "%s: the %s sheet wears its color" % [where, section])
		check(not client.setup_navigation.get_global_rect().intersects(box), "%s: %s leaves the line free" % [where, section])
		if client.setup_start.is_visible_in_tree():
			check(box.grow(1).encloses(client.setup_start.get_global_rect()), "%s: %s can start" % [where, section])
	check(colors.size() == SECTIONS.size(), "%s: five colors" % where)
	var before := Rect2()
	for id in client.setup_nav_buttons:
		var stop: Rect2 = client.setup_nav_buttons[id].get_global_rect()
		check(stop.position.x >= -1 and stop.end.x <= view.x + 1 and stop.end.y <= view.y + 1, "%s: station %s is on screen, %s" % [where, id, stop])
		check(minf(stop.size.x, stop.size.y) >= 44, "%s: station %s fits a finger" % [where, id])
		check(before.size == Vector2.ZERO or not stop.intersects(before), "%s: station %s doesn't touch its neighbor" % [where, id])
		before = stop

func _check_no_dropdowns(where: String) -> void:
	check((client.home.find_children("*", "OptionButton", true, false) + client.hud_ui.find_children("*", "OptionButton", true, false)).is_empty(), "%s: nothing drops down" % where)

func _press(choice: Control, index: int) -> void:
	check(choice.cards[index].is_visible_in_tree() and not choice.cards[index].disabled, "the picture can be pressed: " + choice.get_item_text(index))
	choice.cards[index].pressed.emit()

func _check_match_from_pictures() -> void:
	client._show_setup()
	client.setup_nav_buttons.quick.pressed.emit()
	await process_frame
	_press(client.home.club, 2)
	_press(client.setup_map, 3)
	_press(client.setup_difficulty, 2)
	client.home.more.pressed.emit()
	await process_frame
	_press(client.setup_objective, 1)
	_press(client.setup_opponent, 2)
	client.setup_start.pressed.emit()
	check(not client.choosing_faction and client.sim.factions[Skirmish.HUMAN] == Skirmish.OAXAQUENOS and client.sim.factions[Skirmish.COMPUTER] == Skirmish.POBLANOS, "the clubs are the ones in the pictures")
	check(client.sim.map_id == "la_roma_medium" and client.sim.ai_difficulty == "challenger" and client.sim.objective_id == "conquest", "map, spice and victory are the ones in the pictures")
	client._show_setup()
	client.setup_nav_buttons.quick.pressed.emit()
	client.home.more.pressed.emit()
	await process_frame
	_press(client.setup_mode, 2)
	check(client.team_mode and client.setup_map.is_item_disabled(0) and not client.home.blocks.goal.visible, "2 v 2 offers the maps with four homes and its own victory")
	_press(client.setup_mode, 0)
	check(not client.team_mode and not client.setup_map.is_item_disabled(0), "back to 1 v 1")

func _check_menu_pauses() -> void:
	client._choose_mode(0)
	client._choose_faction(Skirmish.REGIOS)
	await process_frame
	client._toggle_diagnostics()
	await process_frame
	check(client.paused and client.hud_ui.menu_title.text == "PAUSE" and client.hud_ui.continue_button.is_visible_in_tree(), "the menu stops a solo match")
	check(not client.hud_ui.support_box.visible, "support details stay out of the way")
	var tick: int = client.sim.tick_number
	client._process(0.5)
	check(client.sim.tick_number == tick, "nothing moves behind the menu")
	client.hud_ui.continue_button.pressed.emit()
	check(not client.paused and not client.hud_ui.diagnostics.visible, "Continue goes on")
	client._toggle_pause()
	client._toggle_diagnostics()
	client._toggle_diagnostics()
	check(client.paused, "a match paused by hand stays paused after the menu")
	client._toggle_pause()
	client.online = true
	client._toggle_diagnostics()
	check(not client.paused and client.hud_ui.menu_title.text == "MENU", "a shared match doesn't stop")
	client._toggle_diagnostics()
	client.online = false
	client._toggle_diagnostics()
	client.hud_ui.new_match_requested.emit()
	check(client.choosing_faction and not client.paused and not client.menu_paused, "leaving from the menu doesn't leave a pause behind")

func _check_practice() -> void:
	client._show_setup()
	client.setup_nav_buttons.help.pressed.emit()
	await process_frame
	client.setup_start.pressed.emit()
	check(client.sim.is_quick() and client.hud_ui.lesson.teaching() and client.sim.ai_difficulty == "learner", "practice is the short match with its lessons, against a slow rival")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
