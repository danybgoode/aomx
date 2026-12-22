extends SceneTree
# El rótulo, sprint 1: the brand kit is in the game and the button rule holds.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const CommandButton = preload("res://ui/command_button.gd")
var client
var failed := false
var buttons_seen := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 800)
	client = Scene.instantiate()
	client.ui_settings_path = "user://el-rotulo-ui-%d.json" % Time.get_ticks_usec()
	client.outbox = Outbox.new("user://el-rotulo-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	await process_frame
	var skin = client.HudSkin
	check(client.setup_logo.texture == skin.LOGO and skin.LOGO.get_width() >= 1400, "home wears the real logo")
	check(ProjectSettings.get_setting("application/config/icon") == "res://assets/brand/app-icon.svg", "the app icon is the Ángel")
	for action in client.command_buttons:
		check(client.command_buttons[action]._glyph_icon() is Texture2D, action + " has an icon")
	for faction in Skirmish.FACTION_IDS:
		check(client.setup_factions[faction].get_node("Row/Face").texture == skin.CRESTS[faction], faction + " shows its crest")
	for maqueta in [true, false]:
		client._set_art_style(maqueta)
		for locale in ["es", "en"]:
			client._set_locale(locale)
			var where := "%s/%s" % ["maqueta" if maqueta else "classic", locale]
			root.size = Vector2i(1280, 800)
			client._show_setup()
			for section in ["quick", "campaign", "multiplayer", "settings"]:
				client.setup_nav_buttons[section].pressed.emit()
				await process_frame
				_check_rule(where + " " + section)
			client.setup_nav_buttons["quick"].pressed.emit()
			client._choose_faction(Skirmish.OAXAQUENOS)
			client.sim.ai_enabled = false
			for step in 3:
				await process_frame
			client._update_hud()
			await process_frame
			_check_rule(where + " match")
			check(client.hud_ui.faction_icon.texture == skin.CRESTS[Skirmish.OAXAQUENOS], where + ": the HUD shows the crest")
			var menu: Rect2 = client.hud_ui.menu_button.get_global_rect()
			check(menu.end.x <= root.get_visible_rect().size.x, "%s: MENU stays on screen, ends at %d" % [where, menu.end.x])
			client.hud_ui.restart_scrim.show()
			check(client.hud_ui.restart_confirm.get_meta("kind") == "danger", where + ": resetting is red")
			client.hud_ui.restart_scrim.hide()
			root.size = Vector2i(390, 844)
			await process_frame
			client.hud_ui.diagnostics.show()
			for step in 3:
				await process_frame
			var close: Rect2 = client.hud_ui.close_diagnostics.get_global_rect()
			check(close.end.x <= root.get_visible_rect().size.x, "%s: a phone can close settings, button ends at %d" % [where, close.end.x])
			client.hud_ui.diagnostics.hide()
	check(buttons_seen > 200, "the rule was checked on real buttons, got %d" % buttons_seen)
	print("el_rotulo_test: %s (%d buttons)" % ["FAILED" if failed else "ok", buttons_seen])
	client.queue_free()
	await process_frame
	quit(1 if failed else 0)

## Every visible button has a lip; no board does.
func _check_rule(where: String) -> void:
	for node in client.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree():
			continue
		if node is Button and not node is CheckButton:
			buttons_seen += 1
			var box := node.get_theme_stylebox("normal") as StyleBoxFlat
			check(box != null and box.border_width_bottom == client.HudSkin.LIP, "%s: %s '%s' looks pressable" % [where, node.name, node.text])
			var flat := node.get_theme_stylebox("disabled") as StyleBoxFlat
			check(flat != null and flat.border_width_bottom == 0, "%s: %s goes flat when it can't be pressed" % [where, node.name])
		elif node is Panel or node is PanelContainer:
			var board := node.get_theme_stylebox("panel") as StyleBoxFlat
			check(board == null or board.border_width_bottom == 0, "%s: %s is a board, not a button" % [where, node.name])

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
