extends RefCounted
## What every online pocket mode shares: the player's colonia, picked from a preset
## list, and today's neighborhood board.

const Kit = preload("res://pocket/kit.gd")

static func colonias() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://content/colonias.v1.json")).colonias

static func colonia_name(id: String) -> String:
	for entry in colonias():
		if entry.id == id:
			return TranslationServer.translate(entry.name)
	return ""

static func colonia(hub: Control) -> String:
	var chosen := str(hub.profile.data.extra.get("colonia", ""))
	return chosen if not colonia_name(chosen).is_empty() else ""

## Colonias come from a preset list, so nobody types a name (D4).
static func pick_colonia(host: Control, hub: Control, done: Callable) -> void:
	var body := Kit.sheet(host, true, true)
	body.add_child(Kit.label("Which colonia do you play for?", 24, Kit.GOLD, true))
	body.add_child(Kit.paragraph("Your scores add up for it on the neighborhood board. You can change it later.", 14, Kit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for entry in colonias():
		var pick := Kit.button(entry.name, "plain", 14)
		pick.name = "Colonia_" + entry.id
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.clip_text = true
		pick.add_theme_color_override("font_color", Color(entry.color).lightened(0.35))
		pick.pressed.connect(func() -> void:
			hub.profile.data.extra.colonia = entry.id
			hub.profile.save()
			Kit.close_sheet(body)
			done.call())
		grid.add_child(pick)
	body.add_child(grid)
	body.add_child(Kit.paragraph("Online runs send your moves, your colonia and a random id for this device. No name, no account.", 12, Kit.MUTED))

## Today's board for `mode`: the top players and the colonias. `count_line` takes the
## number of players; `empty_line` shows when nobody has played yet.
static func show_board(host: Control, hub: Control, neighbors: Node, mode: String, count_line: String, empty_line: String) -> void:
	if colonia(hub).is_empty():
		pick_colonia(host, hub, func() -> void: show_board(host, hub, neighbors, mode, count_line, empty_line))
		return
	var body := Kit.sheet(host, true, true)
	body.add_child(Kit.label("Neighborhood board", 26, Kit.GOLD, true))
	var note := Kit.paragraph("Asking the neighborhood…", 14, Kit.MUTED)
	body.add_child(note)
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/board", {"mode": mode, "install_id": hub.profile.data.install_id})
	if not is_instance_valid(body):
		return
	if answer.get("ok") != true:
		note.text = TranslationServer.translate("Couldn't reach the neighborhood. Try again in a bit.")
		return
	note.text = TranslationServer.translate(count_line) % int(answer.players)
	if answer.top.is_empty():
		body.add_child(Kit.paragraph(empty_line, 15))
	for entry in answer.top.slice(0, 8):
		var line := Kit.row()
		line.add_child(Kit.label("%d" % int(entry.rank), 15, Kit.GOLD if entry.me else Kit.MUTED, true))
		var who := Kit.label("%s · %s" % [entry.alias, colonia_name(str(entry.colonia))], 14, Kit.GREEN if entry.me else Kit.CREAM)
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(who)
		line.add_child(Kit.label(str(int(entry.score)), 15, Kit.CREAM, true))
		body.add_child(line)
	if answer.get("mine") is Dictionary:
		body.add_child(Kit.label(TranslationServer.translate("You: #%d with %d") % [int(answer.mine.rank), int(answer.mine.score)], 15, Kit.GREEN))
	if not answer.colonias.is_empty():
		body.add_child(Kit.label("Colonias (their three best)", 17, Kit.GOLD, true))
		for entry in answer.colonias.slice(0, 5):
			var line := Kit.row()
			var where := Kit.paragraph(colonia_name(str(entry.colonia)), 14, Kit.GREEN if entry.colonia == colonia(hub) else Kit.CREAM)
			where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(where)
			line.add_child(Kit.label(str(int(entry.score)), 14, Kit.CREAM, true))
			body.add_child(line)
	var change := Kit.button("Change colonia", "plain", 14)
	change.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		pick_colonia(host, hub, func() -> void: show_board(host, hub, neighbors, mode, count_line, empty_line)))
	body.add_child(change)

