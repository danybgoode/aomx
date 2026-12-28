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
		hub.profile.data.extra.erase("colonia") # tests play offline
		await process_frame
		await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(hub.get_viewport().get_visible_rect().size))
		for tile in hub.find_children("Mode_*", "Button", true, false):
			var line: Control = tile.get_child(0)
			check(tile.size.y + 0.5 >= line.get_combined_minimum_size().y + 16.0, "%d: %s is tall enough for its text" % [width, tile.name])
		for mode in ["pleito", "hora_pico", "bronca", "turnos", "mudanza"]:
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
	# The installed iPhone PWA (430 × 873 under the status bar, home bar inset) down to the
	# shortest screen Pocket lays out for, in both languages: the board holds still.
	for locale in ["en", "es"]:
		GameText.apply(locale)
		for phone in [Vector2i(430, 873), Vector2i(390, 844), Vector2i(390, 760), Vector2i(375, 667)]:
			root.size = phone
			var hub = load("res://pocket/pocket.tscn").instantiate()
			hub.profile = Profile.new("user://pocket-layout-still-%d-%d.json" % [phone.y, Time.get_ticks_usec()])
			hub.room_nudges = false
			root.add_child(hub)
			hub.profile.data.extra.erase("colonia") # tests play offline
			await process_frame
			await process_frame
			GameText.apply(locale) # the hub picks its own language when it starts
			check(TranslationServer.get_locale() == locale, "%s is the language on screen" % locale)
			await _check_board_holds_still(hub, "%s %dx%d" % [locale, phone.x, phone.y])
			await _check_apartment(hub, "%s %dx%d" % [locale, phone.x, phone.y])
			hub.queue_free()
			await process_frame
	GameText.apply("en")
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
	check(view.find_child("Deal", true, false).is_visible_in_tree(), "%d: the visitor's offer shows on the ticker" % width)
	_check_page(view, screen, "%d: hora pico with a visitor and their offer" % width)
	view.run.actor = ""
	view.refresh()
	view._tap_slot(0)
	await process_frame
	await process_frame
	_check_page(view, screen, "%d: hora pico corner picked" % width)
	view.find_child("Hire_bicitaxista", true, false).pressed.emit()
	await process_frame
	_check_page(view, screen, "%d: hora pico corner with a pick" % width)
	check(view.find_child("HireBar", true, false).get_global_rect().position.y >= view.field.get_global_rect().end.y - 0.5, "%d: the hire bar sits under the board, not over it" % width)
	view.find_child("Hire_bicitaxista", true, false).pressed.emit()
	await process_frame
	view._go()
	await process_frame
	await process_frame
	_check_page(view, screen, "%d: hora pico during a wave" % width)
	hub.show_home()
	await process_frame

## Owner's iPhone report (2026-12-10): the board zoomed whenever the shelf opened, a pick
## showed its stats, an event ran to two lines or a visitor came, and the shelf's cards fell
## off the bottom. Every state of a run must leave the board exactly where it was, keep each
## strip's content inside its strip, and keep everything above the phone's bottom edge.
func _check_board_holds_still(hub: Node, label: String) -> void:
	const Run = preload("res://pocket/hora_pico/run.gd")
	hub.open_mode("hora_pico")
	await process_frame
	var view: Control = hub.screen
	var shades := func() -> void:
		for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect or node is PanelContainer and node.name == "Card"):
			shade.free()
	shades.call()
	view.start(77, "doctores")
	view.run.act({"a": "pick", "i": 0})
	shades.call()
	view.refresh()
	await process_frame
	await process_frame
	var board: Rect2 = view.field.get_global_rect()
	var bottom: float = hub.content.get_global_rect().end.y
	check(board.size.y >= 300.0, "%s: the board gets real room (%.0f tall)" % [label, board.size.y])
	# Slice 26: the street itself spans the phone's width, not a narrow column in the middle.
	var drawn: float = view.field.tile() * float(view.Run.content().cols)
	check(drawn >= hub.content.size.x * 0.8, "%s: the street spans the screen's width (%.0f of %.0f)" % [label, drawn, hub.content.size.x])
	# Slice 24: the board gets most of the phone, not what's left after the controls.
	check(board.size.y >= (bottom - hub.content.get_global_rect().position.y) * 0.55, "%s: the board is over half the screen (%.0f of %.0f)" % [label, board.size.y, bottom - hub.content.get_global_rect().position.y])
	var states: Array = []
	states.append(["build", func() -> void: pass])
	for twist in Run.content().twists:
		states.append(["twist " + str(twist.id), func() -> void: view.run.twist = str(twist.id)])
	for actor in Run.content().actors:
		states.append(["visitor " + str(actor.id), func() -> void:
			view.run.actor = str(actor.id)
			view.run.deal = false])
		states.append(["visitor %s with its deal" % actor.id, func() -> void:
			view.run.actor = str(actor.id)
			view.run.deal = true])
	states.append(["corner picked", func() -> void:
		view.run.actor = ""
		view._tap_slot(_empty_slot(view))])
	for entry in Run.content().defenders:
		states.append(["corner and pick " + str(entry.id), func() -> void: view._card_tap(str(entry.id))])
		states.append(["pick warning " + str(entry.id), func() -> void:
			view.pick_warning = tr("You need $%d more for this one.") % 99
			view.refresh()])
	states.append(["pick cleared", func() -> void: view.clear_pick()])
	for entry in Run.content().defenders:
		states.append(["card first " + str(entry.id), func() -> void: view._card_tap(str(entry.id))])
	states.append(["a message", func() -> void:
		view.clear_pick()
		view.say(tr("You need $%d more for this one.") % 99)])
	states.append(["wave", func() -> void:
		view.run.twist = ""
		view._go()])
	for state in states:
		state[1].call()
		if view.pick.is_empty():
			view.refresh()
		await process_frame
		await process_frame
		var name := "%s, %s" % [label, state[0]]
		var now: Rect2 = view.field.get_global_rect()
		check(now.is_equal_approx(board), "%s: the board keeps its place and size (%s, was %s)" % [name, now, board])
		for band in [view.status_row, view.dock]:
			check(band.overflow() <= 0.5, "%s: %s fits its strip (%.0f too tall)" % [name, band.name, band.overflow()])
		var page: Control = view.find_child("Page", false, false)
		check(page.get_global_rect().end.y <= bottom + 0.5, "%s: the screen ends above the phone's bottom edge" % name)
	hub.show_home()
	await process_frame

## "Your place" ran off the right edge in Spanish because one long button stretched the page.
## A new player's flat, every later stage and a full collection must all fit the phone.
func _check_apartment(hub: Node, label: String) -> void:
	hub.profile.data.extra.colonia = "narvarte" # online, so today's chamba shows
	var state: Dictionary = hub.depa.state
	for at in hub.depa.STAGES.size():
		state.xp = int(hub.depa.STAGES[at].xp)
		state.best_stage = at
		if at > 0:
			state.varos = 99999
			state.moves = 12
			for id in state.rooms:
				state.rooms[id] = 1 if at == 1 else hub.depa.MAX_LEVEL - 1 if at == 2 else hub.depa.MAX_LEVEL
			for entry in hub.depa.all_items():
				if not hub.depa.owns(entry.id):
					state.owned.append(entry.id)
			var friends := {}
			for critter in load("res://pocket/hora_pico/run.gd").content().critters:
				friends[critter.id] = 6
			hub.profile.data.extra.bichos = friends
		hub.show_depa()
		await process_frame
		await process_frame
		_check_scroll_page(hub, "%s: your place, stage %d" % [label, at + 1])
		hub.show_collection()
		await process_frame
		await process_frame
		_check_scroll_page(hub, "%s: collection, stage %d" % [label, at + 1])
	hub.show_home()
	await process_frame
	await process_frame
	_check_scroll_page(hub, "%s: hub" % label)
	hub.profile.data.extra.erase("colonia")

func _check_scroll_page(hub: Node, label: String) -> void:
	var scroll: ScrollContainer = hub.screen.get_child(0)
	var right: float = hub.content.get_global_rect().end.x # a wide page stretches the scroll too
	for node in scroll.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree() and control.get_child_count() == 0:
			check(control.get_global_rect().end.x <= right + 0.5, "%s: %s \"%s\" stays inside the screen (ends at %.0f of %.0f, needs %.0f)" % [label, control.name, str(control.get("text")).left(50), control.get_global_rect().end.x, right, control.get_combined_minimum_size().x])

static func _empty_slot(view: Control) -> int:
	for i in view.run.street().slots.size():
		if not view.run.towers.has(i):
			return i
	return 0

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
