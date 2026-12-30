extends RefCounted
## What every online pocket mode shares: the player's colonia, picked from a preset
## list, and today's neighborhood board.

const Kit = preload("res://pocket/kit.gd")
const Depa = preload("res://pocket/depa.gd")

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
			hub.keep_name()
			Kit.close_sheet(body)
			done.call())
		grid.add_child(pick)
	body.add_child(grid)
	body.add_child(Kit.paragraph("Online runs send your moves, your colonia and a random id for this device. No name, no account.", 12, Kit.MUTED))

static func colonia_color(id: String) -> Color:
	for entry in colonias():
		if entry.id == id:
			return Color(entry.color)
	return Kit.MUTED

const DAYS := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

## The board for `mode`: Today, Yesterday and the week's fight for Cibeles. `count_line`
## takes the number of players; `empty_line` shows when nobody has played yet.
static func show_board(host: Control, hub: Control, neighbors: Node, mode: String, count_line: String, empty_line: String, tab: String = "today") -> void:
	if colonia(hub).is_empty():
		pick_colonia(host, hub, func() -> void: show_board(host, hub, neighbors, mode, count_line, empty_line, tab))
		return
	var body := Kit.sheet(host, true, true)
	body.name = "BoardSheet"
	body.add_child(Kit.label("Neighborhood board", 26, Kit.GOLD, true))
	var tabs := Kit.row(6)
	body.add_child(tabs)
	var content := Kit.column(6)
	content.name = "BoardContent"
	body.add_child(content)
	var buttons := {}
	var choose := func(which: String) -> void:
		for key in buttons:
			for look in ["normal", "hover"]:
				buttons[key].add_theme_stylebox_override(look, Kit.box(Kit.CREAM if key == which else Kit.RAISED, Color.TRANSPARENT, 10, 0, 6))
			for look in ["font_color", "font_hover_color"]:
				buttons[key].add_theme_color_override(look, Kit.NIGHT if key == which else Kit.MUTED)
		Kit.clear(content)
		# board_viewed in the funnel (D5); the host keeps its own count too.
		if hub.get("outbox") != null:
			hub.outbox.queue("board_viewed", "", "", false, mode, "", "la_roma", -1, "", which)
		if which == "week":
			_fill_week(content, hub, neighbors)
		else:
			_fill_day(content, hub, neighbors, mode, which == "yesterday",
				count_line if which == "today" else "Yesterday · %d players. Only checked runs count.", empty_line)
	for key in ["today", "yesterday", "week"]:
		var pick := Kit.button({"today": "Today", "yesterday": "Yesterday", "week": "This week"}[key], "plain", 14)
		pick.name = "Tab_" + key
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void: choose.call(key))
		buttons[key] = pick
		tabs.add_child(pick)
	choose.call(tab)
	var change := Kit.button("Change colonia", "plain", 14)
	change.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		pick_colonia(host, hub, func() -> void: show_board(host, hub, neighbors, mode, count_line, empty_line, tab)))
	body.add_child(change)

## One line on the board: rank, the colonia's color, alias and colonia, score.
static func board_row(entry: Dictionary) -> Control:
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
	dot.color = colonia_color(str(entry.colonia))
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(dot)
	var who := Kit.label("%s · %s" % [(TranslationServer.translate("You") + " · " if me else "") + str(entry.alias), colonia_name(str(entry.colonia))], 14, Kit.GREEN if me else Kit.CREAM)
	who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(who)
	line.add_child(Kit.label(str(int(entry.score)), 15, Kit.GREEN if me else Kit.CREAM, true))
	return holder

static func _fill_day(content: Control, hub: Control, neighbors: Node, mode: String, yesterday: bool, count_line: String, empty_line: String) -> void:
	var note := Kit.paragraph("Asking the neighborhood…", 14, Kit.MUTED)
	content.add_child(note)
	var day := Depa.cdmx_day(hub.now() - (86400 if yesterday else 0))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/board", {"mode": mode, "install_id": hub.profile.data.install_id, "day": day, "seen": "yesterday" if yesterday else "today"})
	if not is_instance_valid(note):
		return
	if answer.get("ok") != true:
		note.text = TranslationServer.translate("Couldn't reach the neighborhood. Try again in a bit.")
		return
	note.text = TranslationServer.translate(count_line) % int(answer.players)
	var top: Array = answer.get("top", [])
	if top.is_empty():
		content.add_child(Kit.paragraph(empty_line if not yesterday else "Nobody played that day.", 15))
	var shown := {}
	# The podium, then the five around you; without a run of yours, the top eight.
	var around: Array = answer.get("around", [])
	var first: Array = top.slice(0, 3 if not around.is_empty() else 8)
	for entry in first:
		shown[int(entry.rank)] = true
		content.add_child(board_row(entry))
	var rest: Array = around.filter(func(entry: Dictionary) -> bool: return not shown.has(int(entry.rank)))
	if not rest.is_empty() and int(rest[0].rank) > first.size() + 1:
		var gap := Kit.label("· · ·", 13, Kit.MUTED)
		gap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(gap)
	for entry in rest:
		content.add_child(board_row(entry))
	if answer.get("mine") is Dictionary and answer.get("mine_colonia") is Dictionary:
		var mine: Dictionary = answer.mine_colonia
		content.add_child(Kit.paragraph(TranslationServer.translate("Your run counts for %s: it's in their three best.") % colonia_name(str(mine.colonia))
			if mine.get("counts") == true else TranslationServer.translate("%s's three best are ahead of you, so this one doesn't count for them.") % colonia_name(str(mine.colonia)), 13, Kit.MUTED))
	var places: Array = answer.get("colonias", [])
	if not places.is_empty():
		content.add_child(Kit.label("Colonias (their three best)", 17, Kit.GOLD, true))
		for entry in places.slice(0, 5):
			content.add_child(colonia_bar(entry, int(places[0].score), entry.colonia == colonia(hub)))
	content.add_child(Kit.paragraph("Resets at midnight in Mexico City. Only checked runs rank.", 12, Kit.MUTED))

## A colonia's name over a bar as long as its score, in its own color.
static func colonia_bar(entry: Dictionary, best: int, mine: bool) -> Control:
	var out := Kit.column(2)
	var line := Kit.row()
	var where := Kit.paragraph(colonia_name(str(entry.colonia)) + (TranslationServer.translate(" · yours") if mine else ""), 14, Kit.GREEN if mine else Kit.CREAM)
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(where)
	line.add_child(Kit.label(str(int(entry.score)), 14, Kit.CREAM, true))
	out.add_child(line)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	bar.max_value = maxi(1, best)
	bar.value = int(entry.score)
	bar.add_theme_stylebox_override("background", Kit.box(Kit.RAISED, Color.TRANSPARENT, 5, 0, 0))
	bar.add_theme_stylebox_override("fill", Kit.box(colonia_color(str(entry.colonia)), Color.TRANSPARENT, 5, 0, 0))
	out.add_child(bar)
	return out

## The fight for Cibeles: the week's colonias, and the days you showed up for yours.
static func _fill_week(content: Control, hub: Control, neighbors: Node) -> void:
	var note := Kit.paragraph("Asking the neighborhood…", 14, Kit.MUTED)
	content.add_child(note)
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/week", {"install_id": hub.profile.data.install_id, "seen": "week"})
	if not is_instance_valid(note):
		return
	if answer.get("ok") != true:
		note.text = TranslationServer.translate("Couldn't reach the neighborhood. Try again in a bit.")
		return
	note.text = TranslationServer.translate("The fight for Cibeles · every mode · ends Sunday at midnight")
	var places: Array = answer.get("colonias", [])
	if places.is_empty():
		content.add_child(Kit.paragraph("No colonia has scored this week yet. Today's runs start it.", 15))
	for entry in places.slice(0, 6):
		content.add_child(colonia_bar(entry, int(places[0].score), entry.colonia == colonia(hub)))
	if answer.get("last_week") is Dictionary:
		content.add_child(Kit.label(TranslationServer.translate("Last week %s took Cibeles") % colonia_name(str(answer.last_week.colonia)), 14, Kit.GOLD))
	if answer.get("mine") is Dictionary:
		content.add_child(day_strip(answer.mine))
		var played := int(answer.mine.played)
		var goal := int(answer.mine.goal)
		if hub.depa.earn_cibeles(played, goal) or hub.depa.owns("decor_cibeles"):
			content.add_child(Kit.paragraph("The Cibeles fountain is in your flat. Hang it on the wall.", 14, Kit.GREEN))
		else:
			content.add_child(Kit.paragraph(TranslationServer.translate("%d of %d days. %d more and the Cibeles fountain goes in your flat.") % [played, goal, goal - played], 14, Kit.CREAM))
	content.add_child(Kit.paragraph("Each day, every mode's winner counts 100 and the rest in proportion. A colonia adds its three best, so showing up every day beats one big night.", 12, Kit.MUTED))

## Monday to Sunday: gold for the days you finished a checked run.
static func day_strip(mine: Dictionary) -> Control:
	var strip := Kit.row(4)
	strip.name = "DayStrip"
	var days: Array = mine.get("days", [])
	for i in DAYS.size():
		var on: bool = i < days.size() and days[i] == true
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", Kit.box(Kit.GOLD if on else Kit.RAISED, Color.TRANSPARENT, 8, 0, 4))
		var letter := Kit.label(DAYS[i], 12, Kit.NIGHT if on else Kit.MUTED, true)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(letter)
		strip.add_child(cell)
	return strip

## Under a checked daily run: places climbed and what it did for your colonia.
static func result_lines(status: Label, answer: Dictionary) -> void:
	var board: Dictionary = answer.get("board", {})
	var at := status.get_index() + 1
	var lines: Array[Label] = []
	var moved := int(answer.get("moved", 0))
	if moved > 0:
		lines.append(Kit.label(TranslationServer.translate("▲ You passed %d neighbors") % moved if moved != 1 else TranslationServer.translate("▲ You passed a neighbor"), 18, Kit.GREEN, true))
	if board.get("mine_colonia") is Dictionary:
		var mine: Dictionary = board.mine_colonia
		var where := colonia_name(str(mine.colonia))
		if mine.get("counts") == true:
			lines.append(Kit.paragraph(TranslationServer.translate("It counts for %s: you're in their three best.") % where, 14, Kit.CREAM))
		if mine.get("rank") != null:
			lines.append(Kit.paragraph(TranslationServer.translate("%s is #%d of the colonias today.") % [where, int(mine.rank)], 14, Kit.MUTED))
	for line in lines:
		line.name = "Result_%d" % at
		status.get_parent().add_child(line)
		status.get_parent().move_child(line, at)
		at += 1
