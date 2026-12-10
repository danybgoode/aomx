extends SceneTree

# Slice 9: on 390- and 430-wide phones nothing runs off the screen. Every game's help sheet and
# the settings sheet stay inside the window, also after the browser resizes the page, and the
# hub's game tiles are tall enough for their text.
const Profile = preload("res://pocket/profile.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for width in [390, 430]:
		root.size = Vector2i(width, 932)
		var hub = load("res://pocket/pocket.tscn").instantiate()
		hub.profile = Profile.new("user://pocket-layout-%d-%d.json" % [width, Time.get_ticks_usec()])
		hub.room_nudges = false
		root.add_child(hub)
		await process_frame
		await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(hub.get_viewport().get_visible_rect().size))
		for tile in hub.find_children("Mode_*", "Button", true, false):
			var line: Control = tile.get_child(0)
			check(tile.size.y + 0.5 >= line.get_combined_minimum_size().y + 16.0, "%d: %s is tall enough for its text" % [width, tile.name])
		for mode in ["pleito", "hora_pico", "turnos", "mudanza"]:
			hub.open_mode(mode)
			await process_frame
			var view: Control = hub.screen
			for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
				shade.free()
			view.show_help()
			await process_frame
			await process_frame
			_check_sheets(hub, screen, "%d: %s help" % [width, mode])
			# The browser resizes the page after load: the open sheet must follow.
			root.size = Vector2i(width - 20, 900)
			await process_frame
			await process_frame
			_check_sheets(hub, Rect2(Vector2.ZERO, Vector2(hub.get_viewport().get_visible_rect().size)), "%d: %s help after a resize" % [width, mode])
			root.size = Vector2i(width, 932)
			await process_frame
			hub.show_home()
			await process_frame
		hub.show_settings()
		await process_frame
		await process_frame
		_check_sheets(hub, screen, "%d: settings" % width)
		hub.queue_free()
		await process_frame
	print("Pocket layout: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func _check_sheets(hub: Node, screen: Rect2, label: String) -> void:
	var cards := hub.find_children("Card", "", true, false)
	check(not cards.is_empty(), label + " opens a sheet")
	for card in cards:
		var rect: Rect2 = card.get_global_rect()
		check(rect.position.x >= -0.5 and rect.end.x <= screen.size.x + 0.5, "%s stays inside the screen (%.0f..%.0f of %.0f)" % [label, rect.position.x, rect.end.x, screen.size.x])

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
		print("FAIL: ", label)
