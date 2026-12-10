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
		await _check_hora_pico(hub, screen, width)
		hub.queue_free()
		await process_frame
	print("Pocket layout: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

## Slices 15 and 16: the match screen fits in every state, the wider "Two waves!" build row
## included (it pushed every row off the right edge), and the hire shelf keeps the board in view.
func _check_hora_pico(hub: Node, screen: Rect2, width: int) -> void:
	hub.open_mode("hora_pico")
	await process_frame
	var view: Control = hub.screen
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	view.start(77, "doctores")
	view.run.act({"a": "pick", "i": 0})
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	view.refresh()
	await process_frame
	await process_frame
	check(view.early_button.visible, "%d: wave 1 offers two waves at once" % width)
	_check_page(view, screen, "%d: hora pico build with two waves offered" % width)
	view.run.actor = "tamalero"
	view.refresh()
	await process_frame
	await process_frame
	check(view.visitor.is_visible_in_tree(), "%d: the visitor banner shows" % width)
	_check_page(view, screen, "%d: hora pico with a visitor and their offer" % width)
	view.run.actor = ""
	view.refresh()
	view._tap_slot(0)
	await process_frame
	await process_frame
	_check_page(view, screen, "%d: hora pico hire shelf" % width)
	var board: Rect2 = view.field.get_global_rect()
	check(board.end.y <= view.shelf.get_global_rect().position.y + 0.5, "%d: the shelf sits under the board, not over it" % width)
	view.find_child("Hire_bicitaxista", true, false).pressed.emit()
	await process_frame
	_check_page(view, screen, "%d: hora pico shelf with a pick" % width)
	view.find_child("Hire_bicitaxista", true, false).pressed.emit()
	await process_frame
	view._go()
	await process_frame
	await process_frame
	_check_page(view, screen, "%d: hora pico during a wave" % width)
	hub.show_home()
	await process_frame

func _check_page(view: Control, screen: Rect2, label: String) -> void:
	var page: Control = view.find_child("Page", false, false)
	check(page.get_combined_minimum_size().x <= screen.size.x - 16.0 + 0.5, "%s: nothing asks for more width than the phone has (%.0f of %.0f)" % [label, page.get_combined_minimum_size().x, screen.size.x - 16.0])
	for node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or control.get_parent() is ScrollContainer or _in_scroll(control):
			continue
		var rect := control.get_global_rect()
		check(rect.end.x <= screen.size.x + 0.5, "%s: %s stays inside the screen (ends at %.0f of %.0f)" % [label, control.name, rect.end.x, screen.size.x])

func _in_scroll(control: Node) -> bool:
	var up := control.get_parent()
	while up != null:
		if up is ScrollContainer:
			return true
		up = up.get_parent()
	return false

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
