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
	if mode == "settings":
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
	root.get_texture().get_image().save_png(OS.get_environment("POCKET_CAPTURE_PATH"))
	print("POCKET_CAPTURE ", mode, " ", root.get_texture().get_size())
	quit()
