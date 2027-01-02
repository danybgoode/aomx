extends RefCounted
## La Tabla: La Roma Pocket's leaderboard. Every finished match in every mode earns points; your
## week is your 2 best matches per mode per day. This screen is a plain leaderboard: this week or
## today, all games or one, the top players and you in the middle.

const Kit = preload("res://pocket/kit.gd")
const Neighborhood = preload("res://pocket/neighborhood.gd")
const Neighbors = preload("res://neighbors.gd")

const MODES := [["all", "All games"], ["pleito", "Pleito"], ["hora_pico", "Hora Pico"], ["bronca", "Bronca"], ["turnos", "30 Turnos"], ["mudanza", "La Mudanza"], ["rts", "Battle for La Roma"]]
const RTS := "https://battleforlaroma.com/play/rts/"

## Opens the leaderboard on top of `host`. `mode` picks the starting filter ("all" or a mode id).
static func show(host: Control, hub: Control, mode: String = "all") -> void:
	var body := Kit.sheet(host, true, true)
	body.name = "Tabla"
	body.add_child(Kit.label("Leaderboard", 26, Kit.GOLD, true))
	var state := {"window": "week", "mode": mode}
	var windows := Kit.row(6)
	body.add_child(windows)
	var modes := HFlowContainer.new()
	modes.add_theme_constant_override("h_separation", 6)
	modes.add_theme_constant_override("v_separation", 6)
	body.add_child(modes)
	var list := Kit.column(5)
	list.name = "TablaList"
	body.add_child(list)
	var pills := {}
	var paint := func() -> void:
		for key in pills:
			var on: bool = key == state.window or key == "m:" + str(state.mode)
			for look in ["normal", "hover"]:
				pills[key].add_theme_stylebox_override(look, Kit.box(Kit.CREAM if on else Kit.RAISED, Color.TRANSPARENT, 10, 0, 6))
			for look in ["font_color", "font_hover_color"]:
				pills[key].add_theme_color_override(look, Kit.NIGHT if on else Kit.MUTED)
	var reload := func() -> void:
		paint.call()
		_fill(list, hub, state.window, state.mode)
	for entry in [["week", "This week"], ["today", "Today"]]:
		var pick := Kit.button(entry[1], "plain", 14)
		pick.name = "Window_" + entry[0]
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void:
			state.window = entry[0]
			reload.call())
		pills[entry[0]] = pick
		windows.add_child(pick)
	for entry in MODES:
		var pick := Kit.button(entry[1], "plain", 13)
		pick.name = "Mode_" + entry[0]
		pick.custom_minimum_size = Vector2(0, 40)
		pick.pressed.connect(func() -> void:
			state.mode = entry[0]
			reload.call())
		pills["m:" + entry[0]] = pick
		modes.add_child(pick)
	reload.call()
	var play := Kit.button("Play to climb", "go", 18)
	play.name = "PlayToClimb"
	play.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		# From the hub, a game filter opens that game; from inside a game, you're already there.
		if state.mode == "rts":
			OS.shell_open(RTS)
		elif state.mode != "all" and host == hub:
			hub.open_mode(state.mode))
	body.add_child(play)
	var foot := Kit.row(6)
	var where := Kit.paragraph(TranslationServer.translate("Playing for %s") % Neighborhood.colonia_name(Neighborhood.colonia(hub)), 13, Kit.MUTED)
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(where)
	var change := Kit.button("Change", "plain", 13)
	change.pressed.connect(func() -> void:
		Neighborhood.pick_colonia(host, hub, func() -> void:
			where.text = TranslationServer.translate("Playing for %s") % Neighborhood.colonia_name(Neighborhood.colonia(hub))))
	foot.add_child(change)
	body.add_child(foot)
	var how := Kit.button("How points work", "plain", 14)
	how.name = "HowPoints"
	how.pressed.connect(func() -> void: how_points(host))
	body.add_child(how)

static func _fill(list: Control, hub: Control, window: String, mode: String) -> void:
	Kit.clear(list)
	var note := Kit.paragraph("Loading the leaderboard…", 14, Kit.MUTED)
	list.add_child(note)
	var probe: Node = Neighbors.new()
	hub.add_child(probe)
	var answer: Dictionary = await probe.post("/v1/match/pocket/tabla", {"install_id": hub.profile.data.install_id, "window": window, "mode": mode, "seen": window})
	probe.queue_free()
	if not is_instance_valid(note):
		return
	if answer.get("ok") != true:
		note.text = TranslationServer.translate("The leaderboard needs a connection. Matches count when you play online.")
		return
	note.text = TranslationServer.translate("%d players · resets Monday") % int(answer.players) if window == "week" else TranslationServer.translate("%d players today") % int(answer.players)
	var top: Array = answer.get("top", [])
	var around: Array = answer.get("around", [])
	if top.is_empty():
		list.add_child(Kit.paragraph("Nobody's on the board yet. Finish any match to be first.", 15))
		return
	var shown := {}
	for entry in top.slice(0, 3 if not around.is_empty() and int(around[0].rank) > 6 else 10):
		shown[int(entry.rank)] = true
		list.add_child(row(entry))
	var rest: Array = around.filter(func(entry: Dictionary) -> bool: return not shown.has(int(entry.rank)))
	if not rest.is_empty():
		var gap := Kit.label("· · ·", 13, Kit.MUTED)
		gap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(gap)
		for entry in rest:
			list.add_child(row(entry))
	if answer.get("mine") is Dictionary:
		var mine: Dictionary = answer.mine
		var line := TranslationServer.translate("You: #%d with %d points") % [int(mine.rank), int(mine.points)]
		if answer.get("ahead") is Dictionary:
			line += " · " + TranslationServer.translate("%d behind %s") % [int(answer.ahead.gap), str(answer.ahead.alias)]
		list.add_child(Kit.label(line, 15, Kit.GREEN))
	else:
		list.add_child(Kit.paragraph("You're not on it yet. Finish any match to get on the board.", 14, Kit.CREAM))

## One line: rank, the colonia's color, alias and colonia, points.
static func row(entry: Dictionary) -> Control:
	var me: bool = entry.get("me") == true
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", Kit.box(Color("2f4a35") if me else Kit.RAISED, Kit.GREEN if me else Color.TRANSPARENT, 10, 2 if me else 0, 6))
	var line := Kit.row(8)
	holder.add_child(line)
	var rank := Kit.label("%d" % int(entry.rank), 15, Kit.GREEN if me else Kit.MUTED, true)
	rank.custom_minimum_size.x = 30
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(rank)
	var dot := ColorRect.new()
	dot.color = Neighborhood.colonia_color(str(entry.colonia))
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(dot)
	var who := Kit.label("%s · %s" % [(TranslationServer.translate("You") + " · " if me else "") + str(entry.alias), Neighborhood.colonia_name(str(entry.colonia))], 14, Kit.GREEN if me else Kit.CREAM)
	who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(who)
	if entry.get("unfinished") == true:
		line.add_child(Kit.label("Not finished", 13, Kit.MUTED))
	line.add_child(Kit.label(str(int(entry.points)), 15, Kit.GREEN if me else Kit.CREAM, true))
	return holder

## The formula, in plain words.
static func how_points(host: Control) -> void:
	var body := Kit.sheet(host, true, true)
	body.add_child(Kit.label("How points work", 24, Kit.GOLD, true))
	for line in [
		"Every match you finish, in every game, earns points.",
		"A good match at normal difficulty is worth about 200.",
		"Harder settings are worth more, up to twice: Hora Pico's levels and streets, 30 Turnos' computer level and rivals, later Mudanza trucks, Bronca's computer level and ranked matches.",
		"Playing with fewer people unlocked adds a little; boosters take some away.",
		"Your week is your 2 best matches per game per day, so a few matches every day beat one long night.",
		"In Battle for La Roma, the big game, your matches against the computer count too. Leaving one halfway earns 5 to 25 points until you finish it.",
		"Only matches the server can replay count. The week resets on Monday, Mexico City time."]:
		body.add_child(Kit.paragraph(line, 15))
	var ok := Kit.button("Got it", "go", 18)
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)
