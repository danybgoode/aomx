extends "res://tests/touch_hands_test.gd"
## A phone with a notch and a home bar: the city goes under them, nothing to press does. And Android's Back.

const Glass = preload("res://ui/glass.gd")

func _run() -> void:
	# An iPhone upright and on its side, an Android with a hole on the side, and a small one with a bar.
	for phone in [[Vector2i(390, 844), Vector4(0, 47, 0, 34)], [Vector2i(844, 390), Vector4(47, 0, 47, 21)],
		[Vector2i(915, 412), Vector4(40, 0, 0, 0)], [Vector2i(360, 740), Vector4(0, 32, 0, 24)]]:
		root.size = phone[0]
		Glass.pretend = phone[1]
		await _open()
		client._set_hands(true)
		await process_frame
		await _look(phone[0])
	# An iPhone says it a moment after opening.
	root.size = Vector2i(390, 844)
	Glass.pretend = Vector4.ZERO
	await _open()
	client._set_hands(true)
	Glass.pretend = Vector4(0, 0, 0, 34)
	client._watch_edges(0.5)
	check(client.hud_ui.size.y == 810.0 and client.home.size.y == 810.0, "late news of the home bar moves the buttons up")
	Glass.pretend = Vector4.ZERO
	check(Glass._kept(Vector4(0, 141, 0, 102), Vector2(1170, 2532), Vector2(390, 844)).is_equal_approx(Vector4(0, 47, 0, 34)), "the screen's units become the game's")
	check(Glass._kept(Vector4(0, 9000, 0, 0), Vector2(1170, 2532), Vector2(390, 844)).y < 150.0, "a strange answer never eats the game")
	root.size = Vector2i(390, 844)
	await _back()
	if not failed:
		print("Phone edges checks passed")
	quit(1 if failed else 0)

func _look(size: Vector2i) -> void:
	var at := " (%d×%d)" % [size.x, size.y]
	var free := Glass.inside(Vector2(size)).grow(0.5)
	var ui = client.hud_ui
	for who in ["workers", "all", "clear"]:
		client._pick_crew(who)
		client._update_hud()
		for area: Control in ui.touch_areas():
			check(free.encloses(area.get_global_rect()), "%s stays off the notch with %s%s: %s" % [area.name, who, at, area.get_global_rect()])
	# The fingers still land on what they see.
	client._pick_crew("clear")
	var tile: Vector2i = client._screen_to_tile(client._playfield_screen_rect().get_center())
	check(client._board_to_tile(client._screen_to_board(client._board_to_screen(client._tile_to_screen(tile)))) == tile, "a tap lands where it looks" + at)
	check(free.has_point(client._playfield_screen_rect().get_center()), "the middle of the street is on the glass" + at)
	ui.restart_scrim.show()
	check(ui.restart_scrim.get_global_rect().is_equal_approx(Rect2(Vector2.ZERO, size)) and free.encloses(ui.restart_dialog.get_global_rect()), "a question darkens the whole glass" + at)
	ui.restart_scrim.hide()
	client._show_setup()
	client._layout_setup()
	for frame in 3:
		await process_frame
	check(client.home.background.get_global_rect().is_equal_approx(Rect2(Vector2.ZERO, size)), "the home picture reaches the edges" + at)
	var sheet: Rect2 = client.home.get_meta("place")
	sheet.position += client.home.position
	check(free.encloses(sheet) and free.encloses(client.home.logo.get_global_rect()), "the home sheet stays off the notch" + at)
	for station: Control in client.home.rail.stations.values():
		check(free.encloses(station.get_global_rect()), "%s stays off the notch%s" % [station.words, at])
	client._setup_navigation_action("settings")
	check(free.encloses(client.hud_ui.diagnostics.get_global_rect()), "settings stay off the notch" + at)
	client.hud_ui.diagnostics.hide()

func _back() -> void:
	await _open()
	var ui = client.hud_ui
	client._open_worker_call()
	check(ui.worker_call.visible and client.go_back() and not ui.worker_call.visible, "Back closes the panel of workers")
	check(client.go_back() and ui.diagnostics.visible and client.paused, "then opens the menu and the match waits")
	check(ui.diagnostics.get_index() > ui.lesson.get_index(), "and no lesson covers it")
	check(client.go_back() and not ui.diagnostics.visible and not client.paused, "and again goes on")
	client.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	client.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(ui.diagnostics.visible, "one press that Android says twice counts once")
	client.go_back()
	check(not client.choosing_faction, "Back never drops a match")
	client._show_setup()
	client._setup_navigation_action("campaign")
	check(client.go_back() and client.home_section == "quick", "at home it returns to the first section")
	check(not client.go_back(), "and from there it leaves")
