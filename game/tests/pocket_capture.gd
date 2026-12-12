extends SceneTree

# POCKET_ACTOR (with hp_wave) sends a surprise down the street (POCKET_DEAL=honk|tamales with it);
# POCKET_ACTOR_AT is the frame it's announced. POCKET_CRITTER puts that critter on the street.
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
	hub.room_nudges = OS.has_environment("AOMX_POCKET_ENDPOINT")
	hub.outbox = load("res://funnel_outbox.gd").new("user://capture-outbox-%d.json" % Time.get_ticks_usec())
	hub.profile.data.modes.pleito.seen_help = mode != "help"
	# POCKET_ILUSTRADO=1 turns on Hora Pico's Ilustrado art (slice 28); POCKET_ILUSTRADO=0 shows Maqueta.
	hub.profile.data.settings.ilustrado = OS.get_environment("POCKET_ILUSTRADO") == "1"
	# Tips belong to a first visit; captures show the game unless POCKET_TIPS asks for them.
	if not OS.has_environment("POCKET_TIPS"):
		hub.profile.data.extra.tips_seen = ["hp_leak", "hp_boss", "hp_upgrade", "pl_pair", "pl_group", "tt_first"]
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
	elif mode.begins_with("tt_"):
		await _turnos(hub, mode)
	elif mode.begins_with("md_"):
		await _mudanza(hub, mode)
	elif mode == "settings":
		hub.show_settings()
	elif mode == "depa":
		hub.show_depa()
	elif mode == "collection":
		# POCKET_BICHOS=tlacuache:3,xolo:6 befriends critters first.
		if OS.has_environment("POCKET_BICHOS"):
			var friends := {}
			for pair in OS.get_environment("POCKET_BICHOS").split(","):
				friends[pair.get_slice(":", 0)] = int(pair.get_slice(":", 1))
			hub.profile.data.extra.bichos = friends
		hub.show_collection()
		if OS.has_environment("POCKET_SCROLL_END"):
			await process_frame
			await process_frame
			for scroll in hub.find_children("*", "ScrollContainer", true, false):
				scroll.scroll_vertical = 100000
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

## md_help | md_levels | md_week | md_play | md_drag | md_end | md_lost | md_block | md_landlord.
## POCKET_LEVEL picks the level (14 has a plant), POCKET_MOVES how many boxes the packer
## places first, POCKET_BUILT how many renovations are done.
func _mudanza(hub: Control, mode: String) -> void:
	const Packer = preload("res://pocket/mudanza/bot.gd")
	const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
	const Block = preload("res://pocket/mudanza/block.gd")
	hub.profile.data.modes.mudanza.seen_help = mode != "md_help"
	var level := int(OS.get_environment("POCKET_LEVEL")) if OS.has_environment("POCKET_LEVEL") else 1
	var state := Block.state(hub)
	for n in range(1, level):
		state.stars[str(n)] = 1 + n % 3
	var built := int(OS.get_environment("POCKET_BUILT")) if OS.has_environment("POCKET_BUILT") else 0
	for i in built:
		state.built.append(Block.steps()[i].id)
	hub.open_mode("mudanza")
	var view: Control = hub.screen
	await process_frame
	if mode in ["md_help", "md_levels"]:
		return
	if mode == "md_week":
		view.show_week()
		return
	if mode in ["md_block", "md_landlord"]:
		state.stars["1"] = 99
		view.show_block()
		if mode == "md_landlord":
			view.find_child("Build", true, false).pressed.emit()
		return
	view.play(level)
	await process_frame
	var moves := int(OS.get_environment("POCKET_MOVES")) if OS.has_environment("POCKET_MOVES") else 6
	if mode == "md_lost":
		while view.game.phase == "play":
			var slot: int = view.game.tray.find(view.game.tray.filter(func(id: String) -> bool: return not id.is_empty())[0])
			var placed := false
			for y in Puzzle.SIZE:
				for x in Puzzle.SIZE:
					if not placed and view.game.fits(view.game.tray[slot], x, y):
						view._drop(slot, x, y)
						placed = true
		for i in 4:
			await process_frame
		return
	var played := 0
	while view.game.phase == "play" and (mode == "md_end" or played < moves):
		var step: Array = Packer.next(view.game)
		view._drop(step[0], step[1], step[2])
		played += 1
	if mode == "md_drag":
		var truck: Control = view.truck
		var step: Array = Packer.next(view.game)
		var ext: Vector2i = Puzzle.extent(view.game.tray[step[0]])
		truck.dragging = step[0]
		truck.moved = true
		truck.drag_at = truck.origin() + (Vector2(step[1], step[2]) + Vector2(ext) * 0.5) * truck.cell() + Vector2(0, truck.lift())
		truck.queue_redraw()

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
	view.start(int(OS.get_environment("POCKET_HP_SEED")) if OS.has_environment("POCKET_HP_SEED") else 77, OS.get_environment("POCKET_MAP") if OS.has_environment("POCKET_MAP") else "roma")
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
	if OS.has_environment("POCKET_CRITTER"):
		view.run.critter = OS.get_environment("POCKET_CRITTER")
	if OS.has_environment("POCKET_VISITOR"):
		view.run.actor = OS.get_environment("POCKET_VISITOR")
	# POCKET_LIVES and POCKET_CLEAN set patience and the clean streak, to show La cuadra cambia (slice 30).
	if OS.has_environment("POCKET_LIVES"):
		view.run.lives = int(OS.get_environment("POCKET_LIVES"))
	if OS.has_environment("POCKET_CLEAN"):
		view.run.clean = int(OS.get_environment("POCKET_CLEAN"))
	view.field.cuadra = -1.0
	view.refresh()
	match mode:
		"hp_hire":
			# POCKET_PICK=<id> taps that card once: the preview on the corner, before hiring.
			var free_slot := 0
			while view.run.towers.has(free_slot):
				free_slot += 1
			view._tap_slot(int(OS.get_environment("POCKET_SLOT")) if OS.has_environment("POCKET_SLOT") else free_slot)
			if OS.has_environment("POCKET_PICK"):
				view._card_tap(OS.get_environment("POCKET_PICK"))
		"hp_wave":
			view._go()
			var surprise_at := (int(OS.get_environment("POCKET_ACTOR_AT")) if OS.has_environment("POCKET_ACTOR_AT") else int(OS.get_environment("POCKET_FRAMES")) - 20) if OS.has_environment("POCKET_ACTOR") and OS.has_environment("POCKET_FRAMES") else -1
			for i in (int(OS.get_environment("POCKET_FRAMES")) if OS.has_environment("POCKET_FRAMES") else 60):
				# POCKET_ACTOR=gas|tamalero|perro|micro sends that surprise down the street.
				if i == surprise_at:
					view.field.stage_actor(OS.get_environment("POCKET_ACTOR"), OS.get_environment("POCKET_DEAL") if OS.has_environment("POCKET_DEAL") else "", 15.0)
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

## tt_setup | tt_help | tt_guided | tt_score | tt_board | tt_select | tt_city | tt_age | tt_cards | tt_trade | tt_news | tt_end.
## POCKET_ROUND plays that many turns with the Standard brain first; POCKET_RIVALS and
## POCKET_FACTION set the table.
func _turnos(hub: Control, mode: String) -> void:
	const Game = preload("res://pocket/turnos/game.gd")
	const Ai = preload("res://pocket/turnos/ai.gd")
	hub.profile.data.modes.turnos.seen_help = mode != "tt_help"
	hub.open_mode("turnos")
	var view: Control = hub.screen
	await process_frame
	if mode in ["tt_setup", "tt_help"]:
		return
	if mode in ["tt_table", "tt_pass_table", "tt_online", "tt_join"]:
		for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
			shade.free()
		match mode:
			"tt_table": view.show_table("solo")
			"tt_pass_table": view.show_table("pass")
			"tt_online": view.show_online()
			"tt_join": view.show_join()
		for i in 60:
			await process_frame
		return
	if mode in ["tt_guided", "tt_score"]:
		for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
			shade.free()
		view.start_guided()
		if mode == "tt_score":
			for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
				shade.free()
			view.show_score()
		for i in 30:
			await process_frame
		return
	if mode in ["tt_pass", "tt_code", "tt_wait"]:
		for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
			shade.free()
		if mode == "tt_pass":
			view.start(77, Game.make_table("poblanos", 3), "pass")
		else:
			var table := Game.make_table("regios", 2)
			var view_room := {"ok": true, "code": "K7M2QP", "seed": 77, "seats": table, "me": 0 if mode == "tt_code" else 1, "version": 0, "actions": [], "joined": [true, mode == "tt_wait"]}
			view._load_room(view_room)
			if mode == "tt_code":
				view.show_code()
		return
	for shade in view.get_children().filter(func(node: Node) -> bool: return node is ColorRect):
		shade.free()
	var faction := OS.get_environment("POCKET_FACTION") if OS.has_environment("POCKET_FACTION") else "oaxaquenos"
	var rivals := int(OS.get_environment("POCKET_RIVALS")) if OS.has_environment("POCKET_RIVALS") else 2
	view.start(77, Game.make_seats(faction, rivals, 1))
	var target := int(OS.get_environment("POCKET_ROUND")) if OS.has_environment("POCKET_ROUND") else 1
	var game = view.game
	while game.phase != "over" and (game.turn < target or mode == "tt_end"):
		var action: Dictionary = Ai.next(game, 0, 1)
		if action.a == "end":
			game.log.clear()
		if not game.act(action).is_empty():
			game.act({"a": "end"})
	view.refresh()
	match mode:
		"tt_select":
			var mine: Array = game.army(0)
			if not mine.is_empty():
				game.units[game.unit_by_uid(int(mine[0].uid))].moved = false
				game.units[game.unit_by_uid(int(mine[0].uid))].acted = false
				view._tap(mine[0].at)
		"tt_city": view.show_city(game.owned(0)[0])
		"tt_age":
			for key in game.players[0].stock:
				game.players[0].stock[key] = int(game.players[0].stock[key]) + 40
			view.refresh()
			view.show_age_up()
		"tt_cards":
			for key in game.players[0].stock:
				game.players[0].stock[key] = int(game.players[0].stock[key]) + 40
			game.act({"a": "age"})
			view.refresh()
			view._show_cards()
		"tt_trade": view.show_trade()
		"tt_news":
			view._end_turn()
			if view.get_children().filter(func(node: Node) -> bool: return node is ColorRect).is_empty():
				view._show_news(["The Regios took Condesa.", "The Poblanos reached the University Age.", "You lost one of your people."])
		"tt_end": view._show_end()
