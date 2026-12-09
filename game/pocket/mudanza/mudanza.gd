extends Control
## La Mudanza: the packing puzzle with a renovation meta. Pick a level, load the truck,
## spend the stars on your block, and watch the rent climb.

const Kit = preload("res://pocket/kit.gd")
const HowTo = preload("res://pocket/howto.gd")
const Tips = preload("res://pocket/tips.gd")
const SoundButton = preload("res://pocket/sound_button.gd")
const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
const Truck = preload("res://pocket/mudanza/truck.gd")
const Block = preload("res://pocket/mudanza/block.gd")
const MODE := "mudanza"
const COLUMNS := 5
const PAGE := 40 # levels per page of the list

var hub: Control
var game: Puzzle
var match_id := ""
var reported := false
var page: Control
var truck: Truck
var level_label: Label
var lines_label: Label
var plants_label: Label
var boxes_label: Label
var hint: Label
## The week this level belongs to when it's part of the week's move, else -1.
var event_week := -1
var page_index := -1
var booster_buttons: Dictionary = {}
var give_up: Button
var goals_row: Control # tips point here, so they never cover the tray or the boosters

func _ready() -> void:
	show_levels()
	if not hub.profile.data.modes[MODE].seen_help:
		show_help()

func _page() -> VBoxContainer:
	# A new page closes whatever was over the old one: sheets, tips.
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var column := Kit.column(8)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 10
	column.offset_right = -10
	column.offset_top = 8
	column.offset_bottom = -10
	add_child(column)
	page = column
	return column

func _top(body: Control, title: String, back: Callable) -> HBoxContainer:
	var top := Kit.row(8)
	var back_button := Kit.button("‹", "plain", 24)
	back_button.name = "Back"
	back_button.custom_minimum_size = Vector2(46, 46)
	back_button.pressed.connect(back)
	top.add_child(back_button)
	var name_label := Kit.label(title, 22, Kit.CREAM, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(name_label)
	top.add_child(SoundButton.new(hub))
	var help := Kit.button("?", "plain", 20)
	help.name = "Help"
	help.custom_minimum_size = Vector2(Kit.TAP, 46)
	help.pressed.connect(show_help)
	top.add_child(help)
	body.add_child(top)
	return top

## Every level, three stars each, and your block at the top.
func show_levels() -> void:
	game = null
	var body := _page()
	_top(body, "La Mudanza", hub.show_home)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var list := Kit.column(10)
	scroll.add_child(list)
	list.add_child(_block_card())
	if not Block.week_levels(Block.week(hub.now())).is_empty():
		list.add_child(_week_card())
	var open := Block.open_up_to(hub)
	list.add_child(Kit.paragraph(tr("%d ★ earned · level %d is next") % [Block.earned(hub), open], 14, Kit.MUTED))
	var pages := int(ceil(float(Puzzle.levels().size()) / PAGE))
	if page_index < 0:
		page_index = (open - 1) / PAGE
	page_index = clampi(page_index, 0, pages - 1)
	var first := page_index * PAGE + 1
	var last := mini(Puzzle.levels().size(), first + PAGE - 1)
	if pages > 1:
		var turn := Kit.row(8)
		var back := Kit.button("‹", "plain", 22)
		back.name = "PageBack"
		back.custom_minimum_size.x = 56
		back.disabled = page_index == 0
		back.pressed.connect(func() -> void:
			page_index -= 1
			show_levels())
		turn.add_child(back)
		var label := Kit.label(tr("Levels %d–%d") % [first, last], 16, Kit.CREAM, true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		turn.add_child(label)
		var ahead := Kit.button("›", "plain", 22)
		ahead.name = "PageNext"
		ahead.custom_minimum_size.x = 56
		ahead.disabled = page_index >= pages - 1
		ahead.pressed.connect(func() -> void:
			page_index += 1
			show_levels())
		turn.add_child(ahead)
		list.add_child(turn)
	if first > 60:
		list.add_child(Kit.paragraph("Endless boxes: the hard half of the curve, over and over, never the same truck twice.", 13, Kit.MUTED))
	var grid := GridContainer.new()
	grid.name = "Levels"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in range(first, last + 1):
		grid.add_child(_level_button(n, n <= open))
	list.add_child(grid)

func _level_button(n: int, open: bool) -> Button:
	var stars := Block.stars_of(hub, n)
	var pick := Button.new()
	pick.name = "Level_%d" % n
	pick.custom_minimum_size = Vector2(Kit.TAP, 58)
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.focus_mode = Control.FOCUS_NONE
	pick.disabled = not open
	var edge := Kit.GOLD if stars == 3 else Kit.CHILI if open and stars == 0 else Kit.LINE
	for state in ["normal", "hover", "pressed", "disabled"]:
		pick.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if state == "pressed" else Kit.PANEL, edge if open else Color(Kit.LINE, 0.4), 10, 2 if open else 1, 0))
	var inner := Kit.column(-4)
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pick.add_child(inner)
	var number := Kit.label(str(n), 19, Kit.CREAM if open else Kit.MUTED, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	inner.add_child(number)
	var marks := Kit.label("★".repeat(stars) + "☆".repeat(3 - stars) if open else "", 12, Kit.GOLD)
	marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marks.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	inner.add_child(marks)
	pick.pressed.connect(play.bind(n))
	return pick

## The week's move: five trucks, the same for everyone this week.
func _week_card() -> Control:
	var w := Block.week(hub.now())
	var done := Block.week_done(hub, w).size()
	var card := Kit.button("", "plain", 16)
	card.name = "WeekCard"
	card.custom_minimum_size.y = 76
	for state in ["normal", "hover", "pressed"]:
		card.add_theme_stylebox_override(state, Kit.box(Kit.PANEL if state != "pressed" else Kit.RAISED, Kit.JACARANDA, 14, 2, 0))
	card.pressed.connect(show_week)
	var text := Kit.column(0)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.offset_left = 14
	text.offset_right = -14
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(text)
	text.add_child(Kit.label("This week's move", 19, Kit.CREAM, true))
	var line := tr("%d of %d trucks loaded · one of each booster for all five") % [done, Block.WEEKLY] if done < Block.WEEKLY else tr("All five loaded. New trucks on Monday.")
	var note := Kit.label(line, 13, Kit.JACARANDA if done < Block.WEEKLY else Kit.GREEN)
	note.name = "WeekLine"
	note.clip_text = true
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(note)
	return card

func show_week() -> void:
	game = null
	var body := _page()
	_top(body, "This week's move", show_levels)
	var w := Block.week(hub.now())
	var done := Block.week_done(hub, w)
	body.add_child(Kit.paragraph("Five trucks, the same for everyone this week. Play them in any order; load all five for one of each booster.", 14, Kit.MUTED))
	var list := Kit.column(8)
	list.name = "WeekLevels"
	body.add_child(list)
	var i := 0
	for n in Block.week_levels(w):
		i += 1
		var pick := Kit.button("", "go" if n not in done else "plain", 17)
		pick.name = "Week_%d" % i
		pick.custom_minimum_size.y = 56
		var stars := Block.stars_of(hub, n)
		pick.text = tr("Truck %d · level %d") % [i, n] + ("  " + "★".repeat(stars) + "☆".repeat(3 - stars) if n in done else "")
		pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		pick.pressed.connect(play.bind(n, true))
		list.add_child(pick)
	var days := 7 - int(floor(float(hub.now()) / 86400.0 - 4.0)) % 7
	body.add_child(Kit.paragraph(tr("New trucks in %d days.") % days if days > 1 else tr("New trucks tomorrow."), 13, Kit.MUTED))

func _block_card() -> Control:
	var card := Button.new()
	card.name = "BlockCard"
	card.custom_minimum_size.y = 132
	card.focus_mode = Control.FOCUS_NONE
	card.clip_contents = true
	var ready := Block.can_build(hub)
	for state in ["normal", "hover", "pressed"]:
		card.add_theme_stylebox_override(state, Kit.box(Kit.PANEL if state != "pressed" else Kit.RAISED, Kit.GOLD if ready else Kit.LINE, 14, 2, 0))
	card.pressed.connect(show_block)
	var line := Kit.row(10)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		line.set("offset_" + side, 8 if side in ["left", "top"] else -8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	var view := _block_view(Vector2(150, 0))
	line.add_child(view)
	var text := Kit.column(2)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(text)
	text.add_child(Kit.label("Your block", 19, Kit.CREAM, true))
	text.add_child(Kit.label(tr("Rent %s") % Block.money(Block.rent(hub)), 14, Kit.CHILI))
	var next := Block.next_step(hub)
	var call := "Renovated. Fully. Sorry." if next.is_empty() else tr("Renovate: %d ★") % int(next.cost) if ready else tr("%d of %d ★ for the next job") % [Block.available(hub), int(next.cost)]
	var call_label := Kit.paragraph(call, 13, Kit.GREEN if ready else Kit.MUTED)
	call_label.name = "BlockCall"
	call_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(call_label)
	return card

func _block_view(least: Vector2) -> Block:
	var view := Block.new()
	view.built = Block.state(hub).built.duplicate()
	view.custom_minimum_size = least
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view

## The level itself: what to load, the truck, the tray.
func play(n: int, weekly: bool = false) -> void:
	game = Puzzle.new(n)
	reported = false
	page_index = -1
	event_week = Block.week(hub.now()) if weekly else -1
	var body := _page()
	var top := _top(body, "", _leave)
	level_label = top.get_child(1)
	level_label.text = tr("This week · level %d") % n if weekly else tr("Level %d") % n
	var goals := Kit.row(6)
	goals.name = "Goals"
	lines_label = _chip(goals, "Lines")
	plants_label = _chip(goals, "Plant")
	plants_label.get_parent().get_parent().visible = game.plants_total > 0
	boxes_label = _chip(goals, "Boxes")
	body.add_child(goals)
	goals_row = goals
	truck = Truck.new()
	truck.name = "Truck"
	truck.calm = bool(hub.profile.data.settings.get("reduced_motion", false))
	truck.size_flags_vertical = Control.SIZE_EXPAND_FILL
	truck.drop.connect(_drop)
	truck.boost.connect(_aimed)
	body.add_child(truck)
	truck.set_game(game)
	body.add_child(_booster_row())
	hint = Kit.paragraph("", 14, Kit.CREAM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.y = 40
	body.add_child(hint)
	match_id = hub.report_start(MODE)
	hub.play_music(MODE)
	refresh()
	hint.text = tr("Drag a box into the truck. Load %d full lines.") % game.goal_lines
	_tips.call_deferred()

func _chip(parent: Control, title: String) -> Label:
	var badge := Kit.panel(Kit.PANEL, Kit.LINE, 10, 6)
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Kit.column(-3)
	badge.add_child(column)
	var name_label := Kit.label(title, 12, Kit.MUTED)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var value := Kit.label("", 19, Kit.CREAM, true)
	value.name = title
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(value)
	parent.add_child(badge)
	return value

func refresh() -> void:
	if game == null:
		return
	lines_label.text = "%d/%d" % [mini(game.lines, game.goal_lines), game.goal_lines]
	lines_label.add_theme_color_override("font_color", Kit.GREEN if game.lines >= game.goal_lines else Kit.CREAM)
	plants_label.text = "%d/%d" % [game.plants_loaded, game.plants_total]
	plants_label.add_theme_color_override("font_color", Kit.GREEN if game.plants_loaded >= game.plants_total else Kit.CREAM)
	boxes_label.text = str(game.left())
	boxes_label.add_theme_color_override("font_color", Kit.CHILI if game.left() <= 3 else Kit.CREAM)
	_refresh_boosters()
	truck.queue_redraw()

## The truck asks to place tray slot `slot` at (x, y).
func _drop(slot: int, x: int, y: int) -> void:
	var why := game.act(slot, x, y)
	if not why.is_empty():
		hint.text = _why(why, slot)
		hub.cue("order-reject")
		truck.queue_redraw()
		return
	_changed()

## After anything changes the truck: show what got loaded, then what's next.
func _changed() -> void:
	truck.placed()
	var full: int = game.last.rows.size() + game.last.cols.size()
	if not game.last.blasts.is_empty():
		hub.cue("boss")
		hint.text = tr("The speaker blasted its row and column!")
	elif int(game.last.plants) > 0:
		hub.cue("merge")
		hint.text = tr("The plant is on the truck, safe and sound.")
	elif full > 0:
		hub.cue("upgrade3" if full > 1 else "upgrade")
		hint.text = tr("Loaded %d lines at once!") % full if full > 1 else tr("Loaded! %d to go.") % maxi(0, game.goal_lines - game.lines) if game.lines < game.goal_lines else tr("Lines done.")
		Tips.once(self, hub, "md_line", tr("A full row or column gets loaded and leaves the truck. Two at once score much more."), goals_row)
	else:
		hub.cue("hire")
	refresh()
	if game.phase == "stuck":
		_stuck()
	elif game.phase != "play":
		_end.call_deferred()
	else:
		_tips()

## Undo, a small box and the hammer, each with how many you have; give up when stuck.
func _booster_row() -> Control:
	var line := Kit.row(6)
	line.name = "Boosters"
	booster_buttons = {}
	for kind in Puzzle.BOOSTERS:
		var button := Kit.button("", "plain", 14)
		button.name = "Boost_" + kind
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.x = 0
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(_booster.bind(kind))
		booster_buttons[kind] = button
		line.add_child(button)
	give_up = Kit.button("Give up", "go", 14)
	give_up.name = "GiveUp"
	give_up.visible = false
	give_up.pressed.connect(func() -> void:
		game.act(Puzzle.GIVE_UP, 0, 0)
		refresh()
		_end.call_deferred())
	line.add_child(give_up)
	return line

func _refresh_boosters() -> void:
	if booster_buttons.is_empty() or game == null:
		return
	var live := game.phase == "play" or game.phase == "stuck"
	for kind in booster_buttons:
		var button: Button = booster_buttons[kind]
		var have := Block.boosters(hub, kind)
		button.text = "%s · %d" % [tr(Block.BOOSTER_NAMES[kind]), have]
		button.disabled = not live or have <= 0 or (kind == "undo" and game.actions.is_empty())
		var on: bool = truck != null and truck.armed == kind
		button.add_theme_stylebox_override("normal", Kit.box(Kit.GOLD.darkened(0.55) if on else Kit.RAISED, Kit.GOLD if on else Color(1, 1, 1, 0.12)))
	give_up.visible = game.phase == "stuck"

func _booster(kind: String) -> void:
	if game == null or Block.boosters(hub, kind) <= 0:
		return
	if kind == "undo":
		truck.armed = ""
		if game.undo():
			Block.spend(hub, "undo")
			hub.cue("card")
			truck.set_game(game)
			hint.text = tr("Undone. That box is back in the tray.")
			refresh()
		return
	truck.armed = "" if truck.armed == kind else kind
	truck.selected = -1
	hint.text = "" if truck.armed.is_empty() else tr("Tap a free spot for the small box.") if kind == "box" else tr("Tap a box to knock it out of the truck.")
	refresh()

## The truck says where the armed booster goes.
func _aimed(kind: String, x: int, y: int) -> void:
	var why := game.act(Puzzle.BOX_BOOST if kind == "box" else Puzzle.HAMMER, x, y)
	if not why.is_empty():
		hint.text = tr("Pick a box, not a gap or a plant.") if why == "no_box" else _why("no_room", -1)
		hub.cue("order-reject")
		return
	Block.spend(hub, kind)
	truck.armed = ""
	if kind == "hammer":
		hub.cue("hit")
		hint.text = tr("Out it goes.")
	_changed()

## Nothing in the tray fits. With boosters, the player chooses; without, it's over.
func _stuck() -> void:
	if not Block.any_boosters(hub):
		game.act(Puzzle.GIVE_UP, 0, 0)
		refresh()
		_end.call_deferred()
		return
	hub.cue("order-reject")
	hint.text = tr("Nothing in the tray fits. Use a booster, or give up.")
	Tips.once(self, hub, "md_stuck", tr("Stuck! Undo takes the last box back, the small box fills a gap, the hammer knocks a box out. You earn more by loading trucks."), goals_row)

func _why(reason: String, slot: int) -> String:
	if reason == "no_room" and slot >= 0 and slot < game.tray.size():
		match Puzzle.piece(game.tray[slot]).get("kind", "box"):
			"garrafon":
				return tr("The garrafón is heavy: it goes on the floor or on top of something.")
		return tr("It doesn't fit there. Nothing goes right on top of a plant.") if game.plants_total > game.plants_loaded else tr("It doesn't fit there.")
	return tr("It doesn't fit there.")

## One-time tips the first time a special shows up.
func _tips() -> void:
	if game == null or game.phase != "play" or not is_instance_valid(truck):
		return
	if game.plants_total > game.plants_loaded and Tips.once(self, hub, "md_plant", tr("The plant is fragile: nothing goes right on top of it, so its column can't fill. Load it with its row."), goals_row):
		return
	if "garrafon" in game.tray and Tips.once(self, hub, "md_garrafon", tr("A garrafón! It's heavy, so it sits on the floor or on top of another box."), goals_row):
		return
	if "bocina" in game.tray:
		Tips.once(self, hub, "md_bocina", tr("A speaker! When its line is loaded, it blasts its whole row and column too."), goals_row)

func _end() -> void:
	if reported:
		return
	reported = true
	var won := game.phase == "won"
	var stars := game.stars()
	var first_win := won and Block.stars_of(hub, game.number) == 0
	var fresh := Block.record(hub, game.number, stars) if won else 0
	var prize := Block.prize_for(game.number) if first_win else ""
	if not prize.is_empty():
		Block.give(hub, prize)
	var week_finished := won and event_week >= 0 and Block.week_mark(hub, event_week, game.number)
	var best: bool = hub.report_finish(MODE, match_id, won, game.score, game.recording())
	hub.cue("result-win" if won else "result-loss")
	var body := Kit.sheet(self, false, true)
	body.name = "End"
	if won:
		var marks := Kit.label("★".repeat(stars) + "☆".repeat(3 - stars), 44, Kit.GOLD)
		marks.name = "Stars"
		marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marks.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		body.add_child(marks)
		body.add_child(Kit.label("Truck loaded!", 30, Kit.GOLD, true))
		body.add_child(Kit.paragraph(tr("Score %d · %d boxes to spare") % [game.score, game.left()], 16, Kit.CREAM))
		if stars < 3:
			var bands: Array = game.def.stars
			body.add_child(Kit.paragraph(tr("Finish with %d boxes to spare for ★★★.") % int(bands[1]), 13, Kit.MUTED))
		if fresh > 0:
			body.add_child(Kit.label(tr("+%d ★ for your block") % fresh, 15, Kit.GREEN))
		if not prize.is_empty():
			var got := Kit.label(tr("+1 %s for a tight spot") % tr(Block.BOOSTER_NAMES[prize]), 15, Kit.GREEN)
			got.name = "Prize"
			got.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			body.add_child(got)
		if week_finished:
			var week := Kit.label("This week's move is done: +1 of each booster", 15, Kit.JACARANDA)
			week.name = "WeekDone"
			body.add_child(week)
		elif event_week >= 0:
			var count := Kit.label(tr("%d of %d trucks in this week's move") % [Block.week_done(hub, event_week).size(), Block.WEEKLY], 15, Kit.JACARANDA)
			count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			body.add_child(count)
	else:
		body.add_child(Kit.picture(hub.art.texture("event_subio_la_renta"), Vector2(0, 96)))
		body.add_child(Kit.label("No room in the truck" if game.lost_reason == "room" else "Out of boxes", 30, Kit.CHILI, true))
		body.add_child(Kit.paragraph("Nothing in the tray fits anywhere. Leave gaps a box can use." if game.lost_reason == "room" else "The sidewalk is empty and the truck still isn't loaded.", 15, Kit.MUTED))
	if best:
		body.add_child(Kit.label("New best on this device", 15, Kit.GREEN))
	hub.reward_lines(body)
	var buttons := Kit.column(8)
	body.add_child(buttons)
	if event_week >= 0:
		var week := Kit.button("This week's move", "go" if won else "plain", 18)
		week.name = "Week"
		week.pressed.connect(show_week)
		buttons.add_child(week)
	elif won and game.number < Puzzle.levels().size():
		var next := Kit.button(tr("Level %d") % (game.number + 1), "go", 20)
		next.name = "Next"
		var after := game.number + 1
		next.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			play(after))
		buttons.add_child(next)
	if not won:
		var again := Kit.button("Try again", "go", 20)
		again.name = "Again"
		var same := game.number
		var weekly := event_week >= 0
		again.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			play(same, weekly))
		buttons.add_child(again)
	if Block.can_build(hub):
		var renovate := Kit.button(tr("Renovate your block · %d ★") % Block.available(hub), "gold", 16)
		renovate.name = "Renovate"
		renovate.pressed.connect(show_block)
		buttons.add_child(renovate)
	var levels := Kit.button("All levels")
	levels.name = "Levels"
	levels.pressed.connect(show_levels)
	buttons.add_child(levels)

## The block: what's built, what the next job costs, and the rent.
func show_block() -> void:
	game = null
	var body := _page()
	_top(body, "Your block", show_levels)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var list := Kit.column(10)
	scroll.add_child(list)
	var frame := Kit.panel(Kit.PANEL, Kit.GOLD, 14, 0)
	frame.clip_contents = true
	var view := _block_view(Vector2(0, 210))
	view.name = "BlockView"
	frame.add_child(view)
	list.add_child(frame)
	var rent := Kit.label(tr("Rent %s a month") % Block.money(Block.rent(hub)), 21, Kit.CHILI, true)
	rent.name = "Rent"
	list.add_child(rent)
	list.add_child(Kit.paragraph(tr("%d ★ to spend. Stars come from loading trucks; spare boxes earn more.") % Block.available(hub), 14, Kit.MUTED))
	var next := Block.next_step(hub)
	if next.is_empty():
		list.add_child(Kit.paragraph("Every job is done. The block is beautiful, and nobody you knew lives here anymore.", 15, Kit.GOLD))
	else:
		var card := Kit.panel(Kit.RAISED, Kit.GOLD, 14, 12)
		var column := Kit.column(6)
		card.add_child(column)
		column.add_child(Kit.label("Next job", 13, Kit.GOLD))
		column.add_child(Kit.label(next.name, 20, Kit.CREAM, true))
		var build := Kit.button(tr("Renovate · %d ★") % int(next.cost), "go", 18)
		build.name = "Build"
		build.disabled = not Block.can_build(hub)
		build.pressed.connect(func() -> void:
			var done := Block.build(hub)
			show_block()
			_landlord(done))
		column.add_child(build)
		list.add_child(card)
	var built: Array = Block.state(hub).built
	if not built.is_empty():
		list.add_child(Kit.label("Done so far", 18, Kit.CREAM, true))
		for entry in Block.steps():
			if entry.id in built:
				var line := Kit.column(0)
				line.add_child(Kit.label(entry.name, 15, Kit.CREAM, true))
				line.add_child(Kit.paragraph(tr("Rent +%s. %s") % [Block.money(int(entry.rent)), tr(entry.gone)] if not str(entry.gone).is_empty() else tr("Rent +%s.") % Block.money(int(entry.rent)), 13, Kit.MUTED))
				list.add_child(line)
	var levels := Kit.button("Load more trucks", "plain", 16)
	levels.pressed.connect(show_levels)
	list.add_child(levels)

## The landlord's note after a job: the satire turns on you.
func _landlord(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	hub.cue("coin")
	var body := Kit.sheet(self, true, true)
	body.name = "Landlord"
	body.add_child(Kit.picture(hub.art.texture("card_casero"), Vector2(0, 110)))
	body.add_child(Kit.label("A note from the landlord", 22, Kit.GOLD, true))
	var note := Kit.paragraph("«" + tr(entry.note) + "»", 16, Kit.CREAM)
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(note)
	hub.say_line(tr(entry.note))
	body.add_child(Kit.label(tr("Rent now %s") % Block.money(Block.rent(hub)), 17, Kit.CHILI, true))
	if not str(entry.gone).is_empty():
		body.add_child(Kit.paragraph(entry.gone, 14, Kit.MUTED))
	var ok := Kit.button("Worth it?", "go", 18)
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func show_help() -> void:
	var body := Kit.help_sheet(self, "Pack the truck", _help_seen)
	body.add_child(HowTo.strip([
		{"pics": [Block.icon(Puzzle.BOX), "→", Block.icon(Puzzle.BOX), Block.icon(Puzzle.BOX)], "title": "Drag boxes in", "line": "Drag a box from the tray into the truck. Boxes don't turn."},
		{"pics": [Block.icon(Puzzle.BOX), Block.icon(Puzzle.BOX), Block.icon(Puzzle.BOX), "★"], "title": "Fill a line", "line": "A full row or column gets loaded and leaves the truck."},
		{"pics": [Block.icon(Puzzle.GARRAFON), Block.icon(Puzzle.BOCINA), Block.icon(Puzzle.PLANTA)], "title": "Mind the specials", "line": "Garrafón: on the floor. Speaker: blasts. Plant: nothing on top."},
		{"pics": [hub.art.texture("card_casero"), "★"], "title": "Renovate the block", "line": "Spare boxes earn stars. Stars renovate your block, and the rent goes up."}]))
	HowTo.more(body, ["Each level asks you to load a number of full lines (rows or columns) before the boxes run out.",
		"The tray shows three boxes; when you've placed all three, three more arrive. Boxes don't turn.",
		"Old boxes from the last tenant are already in the truck. They load like any other box.",
		"The garrafón is heavy: it goes on the floor or on top of something.",
		"The speaker: when its line is loaded, it blasts its whole row and column too.",
		"The plant is fragile: nothing goes right on top of it. Load it with its row.",
		"If nothing in the tray fits anywhere, use a booster or give up. Finish with boxes to spare for more stars.",
		"Boosters are earned, never sold: one for each level you load the first time, and one of each for this week's move. Undo takes the last box back, the small box fills any gap, the hammer knocks one box out.",
		"This week's move: five trucks, the same for everyone, new every Monday."])
	var ok := Kit.button("Let's pack", "go", 20)
	ok.name = "HelpDone"
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _help_seen() -> void:
	hub.profile.data.modes[MODE].seen_help = true
	hub.profile.save()

func _leave() -> void:
	if game == null or game.phase != "play" or game.actions.is_empty():
		show_levels()
		return
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Leave this level?", 25, Kit.CREAM, true))
	body.add_child(Kit.paragraph("The truck stays half-packed and the level won't count as finished.", 15, Kit.MUTED))
	var leave := Kit.button("Leave", "go", 18)
	leave.name = "ConfirmLeave"
	leave.pressed.connect(show_levels)
	body.add_child(leave)
	var stay := Kit.button("Keep packing")
	stay.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(stay)
