extends SceneTree

# POCKET_CAPTURE=home|help|shop|person|fight|report|age|end|settings|colonia|board|depa|collection with POCKET_CAPTURE_PATH.
# POCKET_XP sets the apartment's city experience first (and opens the chest and wall at it).
# POCKET_COLONIA picks a colonia after the mode opens; POCKET_DAY=YYYY-MM-DD makes the run a daily one
# (the end screen then submits it to the local match host).
const Bot = preload("res://pocket/pleito/bot.gd")

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var mode := OS.get_environment("POCKET_CAPTURE")
	var hub: Control = load("res://pocket/pocket.tscn").instantiate()
	hub.profile = load("res://pocket/profile.gd").new("user://capture-profile-%d.json" % Time.get_ticks_usec())
	hub.outbox = load("res://funnel_outbox.gd").new("user://capture-outbox-%d.json" % Time.get_ticks_usec())
	hub.profile.data.modes.pleito.seen_help = mode != "help"
	root.add_child(hub)
	await process_frame
	if OS.has_environment("POCKET_XP"):
		for i in int(OS.get_environment("POCKET_XP")) / 20:
			hub.depa.finished(true)
		for id in ["decor_medallon", "decor_carrito"]:
			hub.depa.toggle_wall(id)
		hub.depa.equip("skin_banqueta")
		hub.depa.equip("frame_jacaranda")
		hub.show_home()
		await process_frame
	if mode.begins_with("hp_"):
		await _hora_pico(hub, mode)
	elif mode == "settings":
		hub.show_settings()
	elif mode == "depa":
		hub.show_depa()
	elif mode == "collection":
		hub.show_collection()
	elif mode != "home":
		hub.open_mode("pleito")
		var view: Control = hub.screen
		view.start(int(OS.get_environment("POCKET_SEED")) if OS.has_environment("POCKET_SEED") else 77)
		var target := int(OS.get_environment("POCKET_ROUND")) if OS.has_environment("POCKET_ROUND") else 1
		while view.run.round < target and view.run.phase != "over":
			Bot.shop_round(view.run, 2)
			view.run.act({"a": "fight"})
			view.run.act({"a": "next"})
		if mode != "shop" and mode != "help":
			Bot.shop_round(view.run, 2)
		view.refresh()
		if OS.has_environment("POCKET_COLONIA"):
			hub.profile.data.extra.colonia = OS.get_environment("POCKET_COLONIA")
		if OS.has_environment("POCKET_DAY"):
			view.online = {"daily": true, "day": OS.get_environment("POCKET_DAY")}
		match mode:
			"colonia": view.pick_colonia(func() -> void: pass)
			"board":
				view.show_board()
				for i in 120:
					await process_frame
			"person": view._show_person("barista", 2)
			"trait": view._show_trait("hipster")
			"age": view._show_age()
			"fight", "report", "end":
				view._fight()
				for i in (int(OS.get_environment("POCKET_FRAMES")) if OS.has_environment("POCKET_FRAMES") else 90 if mode == "fight" else 4000):
					view._process(0.033)
					view.arena._process(0.033)
					if view.ending:
						break
				if mode != "fight":
					view._after_fight()
					if mode == "end" and not view.online.is_empty():
						for i in 240:
							await process_frame
	for i in 12:
		await process_frame
	_save(mode)

func _save(mode: String) -> void:
	root.get_texture().get_image().save_png(OS.get_environment("POCKET_CAPTURE_PATH"))
	print("POCKET_CAPTURE ", mode, " ", root.get_texture().get_size())
	quit()

## hp_pick | hp_build | hp_hire | hp_wave | hp_cards | hp_end, on POCKET_MAP (roma by default).
func _hora_pico(hub: Control, mode: String) -> void:
	const HPBot = preload("res://pocket/hora_pico/bot.gd")
	hub.profile.data.modes.hora_pico.seen_help = mode != "hp_help"
	hub.open_mode("hora_pico")
	var view: Control = hub.screen
	await process_frame
	if mode in ["hp_pick", "hp_help"]:
		if OS.has_environment("POCKET_HELD"):
			hub.profile.data.extra.hora_pico_held = Array(OS.get_environment("POCKET_HELD").split(","))
			for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
				shade.free()
			view.pick_street()
		return
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	view.start(77, OS.get_environment("POCKET_MAP") if OS.has_environment("POCKET_MAP") else "roma")
	if mode == "hp_kit":
		return
	view.run.act({"a": "pick", "i": 0})
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	var target := int(OS.get_environment("POCKET_ROUND")) if OS.has_environment("POCKET_ROUND") else 1
	while view.run.wave < target and view.run.phase != "over":
		if view.run.phase == "card":
			view.run.act({"a": "card", "i": 0})
			continue
		HPBot.spend(view.run, 1)
		view.run.act({"a": "wave"})
	if mode != "hp_hire":
		HPBot.spend(view.run, 1)
	view.refresh()
	match mode:
		"hp_hire": view._tap_slot(0)
		"hp_wave":
			view._go()
			for i in (int(OS.get_environment("POCKET_FRAMES")) if OS.has_environment("POCKET_FRAMES") else 60):
				view._process(0.05)
				view.field._process(0.05)
		"hp_cards":
			view.run.act({"a": "wave"})
			view._show_cards()
		"hp_end":
			while view.run.phase != "over":
				if view.run.phase == "card":
					view.run.act({"a": "card", "i": 0})
					continue
				HPBot.spend(view.run, 1)
				view.run.act({"a": "wave"})
			view.refresh()
			view._show_end()
