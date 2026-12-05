extends Control
## La Roma en 30 Turnos on screen: pick your people, then take the neighborhood one
## turn at a time against computer rivals.

const Kit = preload("res://pocket/kit.gd")
const Game = preload("res://pocket/turnos/game.gd")
const Board = preload("res://pocket/turnos/board.gd")
const MODE := "turnos"

var hub: Control
var game: Game
var match_id := ""
var reported := false

var turn_label: Label
var age_label: Label
var stock_labels: Dictionary = {}
var event_label: Label
var board: Board
var hint: Label
var age_button: Button
var end_button: Button

func _ready() -> void:
	_build()
	show_setup()
	if not hub.profile.data.modes[MODE].seen_help:
		show_help()

static func random_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 2147483645) + 1

func start(seed: int, setup: Array) -> void:
	game = Game.new(seed, setup)
	game.log.clear()
	board.game = game
	board.select(-1)
	reported = false
	match_id = hub.report_start(MODE)
	say(tr("Tap one of your people to move them, or your colonia to grow it or hire."))
	refresh()

func setup_choice() -> Dictionary:
	var saved: Variant = hub.profile.data.extra.get("turnos_setup", {})
	var out := {"faction": "oaxaquenos", "rivals": 2, "level": 0}
	if saved is Dictionary:
		if saved.get("faction") is String and not Game.faction_of(saved.faction).is_empty():
			out.faction = saved.faction
		if saved.get("rivals") is float or saved.get("rivals") is int:
			out.rivals = clampi(int(saved.rivals), 1, 3)
		if saved.get("level") is float or saved.get("level") is int:
			out.level = clampi(int(saved.level), 0, 2)
	return out

func seat_name(s: int) -> String:
	if game.is_human(s):
		return tr("You")
	return tr(Canon.trait_of(game.faction(s)).name)

# --- Layout ----------------------------------------------------------------------

func _build() -> void:
	var page := Kit.column(6)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 8
	page.offset_right = -8
	page.offset_top = 8
	page.offset_bottom = -10
	add_child(page)
	var top := Kit.row(8)
	page.add_child(top)
	var back := Kit.button("‹", "plain", 24)
	back.custom_minimum_size = Vector2(46, 46)
	back.pressed.connect(_leave)
	top.add_child(back)
	var where := Kit.column(-3)
	where.alignment = BoxContainer.ALIGNMENT_CENTER
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(where)
	turn_label = Kit.label("", 17, Kit.GOLD, true)
	turn_label.clip_text = true
	where.add_child(turn_label)
	age_label = Kit.label("", 13, Kit.MUTED)
	age_label.clip_text = true
	age_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	age_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	where.add_child(age_label)
	var help := Kit.button("?", "plain", 20)
	help.custom_minimum_size = Vector2(46, 46)
	help.pressed.connect(show_help)
	top.add_child(help)
	var stock := Kit.button("", "plain", 14)
	stock.name = "Stock"
	stock.custom_minimum_size.y = 44
	stock.pressed.connect(show_trade)
	page.add_child(stock)
	var line := Kit.row(4)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stock.add_child(line)
	for entry in Game.content().resources:
		var icon := Kit.picture(hub.art.texture(entry.icon), Vector2(24, 24), false, true)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var value := Kit.label("0", 16, Kit.CREAM, true)
		value.custom_minimum_size.x = 38
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(value)
		stock_labels[entry.id] = value
	event_label = Kit.label("", 13, Kit.GOLD)
	event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	page.add_child(event_label)
	board = Board.new()
	board.name = "Board"
	board.hub = hub
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.custom_minimum_size.y = 380
	board.hex_tapped.connect(_tap)
	page.add_child(board)
	hint = Kit.label("", 14, Kit.CREAM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.y = 40
	hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	page.add_child(hint)
	var bottom := Kit.row(8)
	page.add_child(bottom)
	age_button = Kit.button("", "gold", 15)
	age_button.name = "AgeUp"
	age_button.custom_minimum_size.y = 54
	age_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	age_button.pressed.connect(show_age_up)
	bottom.add_child(age_button)
	end_button = Kit.button("End turn", "go", 19)
	end_button.name = "EndTurn"
	end_button.custom_minimum_size.y = 54
	end_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end_button.pressed.connect(_end_turn)
	bottom.add_child(end_button)

func say(text: String) -> void:
	hint.text = text

func refresh() -> void:
	if game == null:
		return
	turn_label.text = tr("Turn %d of %d · %d points") % [game.turn, int(Game.content().turns), game.score(0)]
	var age := game.age_of(0)
	age_label.text = "%s · %s" % [tr(Canon.trait_of(game.faction(0)).name), tr(age.name)]
	for key in stock_labels:
		stock_labels[key].text = str(int(game.players[0].stock[key]))
	if game.event_id.is_empty():
		event_label.text = ""
		event_label.visible = false
	else:
		var entry := Canon.event(game.event_id)
		event_label.text = tr("This turn: %s. %s") % [tr(entry.name), tr(entry.plain)]
		event_label.visible = true
	var cost := game.age_cost(0)
	age_button.text = tr("Age up") if not cost.is_empty() else tr("Top age")
	age_button.disabled = cost.is_empty() or game.phase != "play"
	end_button.disabled = game.phase != "play"
	board.select(board.selected)

# --- Taps ------------------------------------------------------------------------

func _tap(at: Vector2i) -> void:
	if game == null or game.phase != "play":
		return
	board.picked = Vector2i(-1, -1)
	if board.selected >= 0:
		var i := game.unit_by_uid(board.selected)
		if i >= 0 and board.hits.has(at):
			_do({"a": "attack", "u": board.selected, "to": [at.x, at.y]}, "threat")
			return
		if i >= 0 and board.walk.has(at):
			var uid := board.selected
			_do({"a": "move", "u": uid, "to": [at.x, at.y]}, "order-confirm")
			if game.unit_by_uid(uid) >= 0 and not game.targets(game.unit_by_uid(uid)).is_empty():
				board.select(uid)
				say(tr("Someone's in reach. Tap a red hex to hit them."))
			return
	var u := game.unit_at(at)
	var c := game.city_at(at)
	if u >= 0 and int(game.units[u].owner) == 0 and int(game.units[u].uid) != board.selected:
		var who: Dictionary = game.units[u]
		board.select(int(who.uid))
		hub.cue("order-confirm")
		var state := tr("Done for this turn.") if bool(who.moved) and bool(who.acted) else tr(Game.person(who.id).plain)
		say("%s · %d/%d · %s" % [tr(Canon.archetype(who.id).name), int(who.hp), int(who.max), state])
		return
	board.select(-1)
	if c >= 0 and int(game.cities[c].owner) == 0:
		show_city(c)
		return
	if c >= 0 and int(game.cities[c].owner) == -1 and game.faction(0) == "regios":
		show_buy(c)
		return
	board.picked = at
	board.queue_redraw()
	if u >= 0:
		var who: Dictionary = game.units[u]
		say(tr("%s's %s · %d/%d") % [seat_name(int(who.owner)), tr(Canon.archetype(who.id).name), int(who.hp), int(who.max)])
	elif c >= 0:
		var city: Dictionary = game.cities[c]
		var holder := tr("Free colonia") if int(city.owner) < 0 else tr("Held by %s") % seat_name(int(city.owner))
		say("%s · %s · %d/%d" % [colonia_name(c), holder, int(city.hp), game.city_max(c)])
	else:
		var kind := Game.terrain_of(game.terrain_at(at))
		say(tr(kind.name) + ("" if kind.yield.is_empty() else " · " + cost_text(kind.yield)) + (" · " + tr("Nobody gets through") if kind.get("blocked", false) else ""))

func colonia_name(c: int) -> String:
	var Neighborhood = load("res://pocket/neighborhood.gd")
	return tr(Neighborhood.colonia_name(str(game.cities[c].name)))

func cost_text(cost: Dictionary) -> String:
	var parts: Array = []
	for entry in Game.content().resources:
		if int(cost.get(entry.id, 0)) > 0:
			parts.append("%d %s" % [int(cost[entry.id]), tr(entry.name)])
	return ", ".join(parts)

func _do(action: Dictionary, cue: String) -> bool:
	var problem := game.act(action)
	if problem.is_empty():
		hub.cue(cue)
		say("")
	else:
		hub.cue("order-reject")
		say(tr(problem))
	board.select(-1 if problem.is_empty() else board.selected)
	refresh()
	if game.phase == "over":
		_show_end()
	return problem.is_empty()

# --- Sheets ----------------------------------------------------------------------

func _cost_row(cost: Dictionary, have: Dictionary, ink: Color = Kit.CREAM) -> HBoxContainer:
	var line := Kit.row(3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in Game.content().resources:
		var amount := int(cost.get(entry.id, 0))
		if amount <= 0:
			continue
		var icon := Kit.picture(hub.art.texture(entry.icon), Vector2(18, 18), false, true)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var short := int(have.get(entry.id, 0)) < amount
		var value := Kit.label(str(amount), 14, Kit.CHILI if short else ink, true)
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(value)
	return line

func show_city(c: int) -> void:
	var city: Dictionary = game.cities[c]
	var stock: Dictionary = game.players[0].stock
	var body := Kit.sheet(self)
	var name_label := Kit.label(colonia_name(c), 24, Kit.CREAM, true)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(name_label)
	var facts := tr("Size %d · health %d/%d · makes %s a turn") % [int(city.size), int(city.hp), game.city_max(c), cost_text(game.city_yield(c))]
	var fact_label := Kit.paragraph(facts, 13, Kit.MUTED)
	fact_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(fact_label)
	if bool(city.busy):
		body.add_child(Kit.paragraph("This colonia already did something this turn.", 14, Kit.GOLD))
	var grow := Kit.button("", "gold", 16)
	grow.name = "Grow"
	grow.custom_minimum_size.y = 52
	grow.disabled = bool(city.busy) or int(city.size) >= int(Game.content().city.max_size) or not game.affordable(0, game.grow_cost(c))
	var grow_line := Kit.row(10)
	grow_line.set_anchors_preset(Control.PRESET_FULL_RECT)
	grow_line.offset_left = 14
	grow_line.offset_right = -14
	grow_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow.add_child(grow_line)
	var grow_text := Kit.label(tr("Grow to size %d") % (int(city.size) + 1) if int(city.size) < int(Game.content().city.max_size) else tr("As big as it gets"), 16, Kit.NIGHT, true)
	grow_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	grow_line.add_child(grow_text)
	grow_line.add_child(_cost_row(game.grow_cost(c), stock, Kit.NIGHT))
	grow.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		_do({"a": "grow", "city": c}, "construction"))
	body.add_child(grow)
	body.add_child(Kit.label(tr("Hire · %d of %d people") % [game.army(0).size(), game.unit_cap(0)], 16, Kit.GOLD, true))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(360.0, size.y * 0.45)
	var list := Kit.column(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	body.add_child(scroll)
	var ids: Array = Canon.ids("archetypes")
	ids.sort_custom(func(a: String, b: String) -> bool: return int(Canon.archetype(a).cost) < int(Canon.archetype(b).cost) if Canon.archetype(a).cost != Canon.archetype(b).cost else ids.find(a) < ids.find(b))
	for id in ids:
		var problem := game.can_recruit(c, id)
		var locked := problem.begins_with("They don't come")
		var who := Canon.archetype(id)
		var pick := Button.new()
		pick.name = "Hire_" + id
		pick.custom_minimum_size.y = 76
		pick.focus_mode = Control.FOCUS_NONE
		pick.disabled = not problem.is_empty()
		for state in ["normal", "hover", "pressed", "disabled"]:
			pick.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if state == "pressed" else Kit.PANEL, Kit.LINE if state != "disabled" else Color(Kit.LINE, 0.4), 12, 1, 0))
		var line := Kit.row(10)
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 6
		line.offset_right = -10
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(line)
		var face := Kit.picture(hub.art.texture(who.art.portrait), Vector2(46, 0), true)
		face.modulate = Color.WHITE if problem.is_empty() else Color(0.45, 0.5, 0.58)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(face)
		var text := Kit.column(0)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(text)
		var home := str(who.faction) == game.faction(0)
		var head := Kit.row(6)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(head)
		var title := Kit.label(tr(who.name) + (" ★" if home else ""), 15, Kit.CREAM, true)
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		head.add_child(title)
		if not locked:
			head.add_child(_cost_row(game.recruit_cost(id, 0), stock))
		var plain := Kit.label(tr("Comes with a later age.") if locked else tr(Game.person(id).plain), 12, Kit.MUTED)
		plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plain.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(plain)
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			_do({"a": "recruit", "city": c, "id": id}, "construction"))
		list.add_child(pick)
	body.add_child(Kit.paragraph("★ People from your own state get 20% more health.", 12, Kit.MUTED))

func show_buy(c: int) -> void:
	var body := Kit.sheet(self)
	var name_label := Kit.label(colonia_name(c), 24, Kit.CREAM, true)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(name_label)
	body.add_child(Kit.paragraph("A free colonia. Regios don't fight for it: they buy it.", 14, Kit.MUTED))
	var problem := game.can_buy(c)
	if not problem.is_empty():
		body.add_child(Kit.paragraph(problem, 14, Kit.GOLD))
	var buy := Kit.button(tr("Buy it · %d Varos") % game.buy_cost(c), "gold", 17)
	buy.name = "Buy"
	buy.disabled = not problem.is_empty()
	buy.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		_do({"a": "buy", "city": c}, "economy"))
	body.add_child(buy)

func show_trade() -> void:
	if game == null or game.phase != "play":
		return
	var body := Kit.sheet(self)
	body.add_child(Kit.label("Trade at the tianguis", 22, Kit.CREAM, true))
	var rate := game.trade_rate(0)
	body.add_child(Kit.paragraph(tr("Give %d of one thing for 1 of another.") % rate, 14, Kit.MUTED))
	var picked := {"give": "materiales"}
	var gives := Kit.row(6)
	var buttons: Array = []
	for entry in Game.content().resources:
		var b := Kit.button("", "plain", 14)
		b.name = "Give_" + str(entry.id)
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = entry.id == picked.give
		b.add_theme_stylebox_override("pressed", Kit.box(Kit.RAISED, Kit.GOLD, 12, 3, 0))
		b.add_theme_stylebox_override("hover_pressed", Kit.box(Kit.RAISED, Kit.GOLD, 12, 3, 0))
		var icon := Kit.picture(hub.art.texture(entry.icon), Vector2(30, 30), false, true)
		icon.set_anchors_preset(Control.PRESET_CENTER)
		icon.position -= Vector2(15, 15)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		buttons.append(b)
		b.pressed.connect(func() -> void:
			picked.give = str(entry.id)
			for other in buttons:
				other.button_pressed = other == b)
		gives.add_child(b)
	body.add_child(Kit.label("Give", 14, Kit.MUTED))
	body.add_child(gives)
	body.add_child(Kit.label("Get one", 14, Kit.MUTED))
	var gets := Kit.row(6)
	for entry in Game.content().resources:
		var b := Kit.button("", "go", 14)
		b.name = "Get_" + str(entry.id)
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon := Kit.picture(hub.art.texture(entry.icon), Vector2(30, 30), false, true)
		icon.set_anchors_preset(Control.PRESET_CENTER)
		icon.position -= Vector2(15, 15)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		b.pressed.connect(func() -> void:
			if _do({"a": "trade", "give": picked.give, "get": str(entry.id), "n": 1}, "economy"):
				say(tr("Traded %d %s for 1 %s.") % [rate, tr(Game.content().resources[Game.RESOURCES.find(picked.give)].name), tr(entry.name)]))
		gets.add_child(b)
	body.add_child(gets)

func show_age_up() -> void:
	var cost := game.age_cost(0)
	if cost.is_empty():
		return
	var next := Canon.age(str(Game.content().ages[int(game.players[0].age) + 1].id))
	var body := Kit.sheet(self)
	var top := Kit.row(12)
	top.add_child(Kit.picture(hub.art.texture(next.art.stage), Vector2(72, 72), false, true))
	var text := Kit.column(2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(text)
	text.add_child(Kit.label(next.name, 22, Kit.GOLD, true))
	text.add_child(Kit.paragraph(next.joke, 13, Kit.MUTED))
	body.add_child(top)
	var rent_line := tr("No rent yet.")
	if int(next.rent) == 1:
		rent_line = tr("Rent: 1 Varo per colonia each turn.")
	elif int(next.rent) > 1:
		rent_line = tr("Rent: %d Varos per colonia each turn.") % int(next.rent)
	var more := Kit.paragraph(tr("New people to hire, one age-up card, and 25 points. %s") % rent_line, 14)
	more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(more)
	var go := Kit.button("", "go", 17)
	go.name = "AgeConfirm"
	go.custom_minimum_size.y = 54
	go.disabled = not game.affordable(0, cost)
	var line := Kit.row(10)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 14
	line.offset_right = -14
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	go.add_child(line)
	var go_text := Kit.label("Age up", 17, Kit.NIGHT, true)
	go_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(go_text)
	line.add_child(_cost_row(cost, game.players[0].stock, Kit.CREAM))
	go.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		if _do({"a": "age"}, "objective"):
			_show_cards())
	body.add_child(go)

func _show_cards() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label(tr("Welcome to the %s") % tr(game.age_of(0).name), 22, Kit.GOLD, true))
	body.add_child(Kit.paragraph("Pick one age-up card. It lasts the whole game.", 14, Kit.MUTED))
	for k in game.offer.size():
		var entry: Dictionary = Game.content().cards[int(game.offer[k])]
		var lore := Canon.trait_of(entry.trait)
		var pick := Button.new()
		pick.name = "Card%d" % k
		pick.custom_minimum_size.y = 84
		pick.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			pick.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if state == "pressed" else Kit.PANEL, Kit.GOLD, 12, 2, 0))
		var line := Kit.row(10)
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 10
		line.offset_right = -12
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(line)
		var icon := Kit.picture(hub.art.texture(lore.art.icon), Vector2(48, 48), false, true)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var text := Kit.column(0)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(text)
		var title := Kit.label(lore.name, 17, Kit.GOLD, true)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(title)
		var plain := Kit.label(entry.plain, 13, Kit.CREAM)
		plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(plain)
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			_do({"a": "card", "i": k}, "objective"))
		body.add_child(pick)

func _end_turn() -> void:
	if game == null or game.phase != "play":
		return
	var idle := game.army(0).filter(func(u: Dictionary) -> bool: return not bool(u.moved)).size()
	game.log.clear()
	if not _do({"a": "end"}, "order-confirm"):
		return
	if game.phase == "over":
		return
	var lines := _news()
	if not lines.is_empty():
		_show_news(lines)
	else:
		say(tr("Turn %d. Your move.") % game.turn if idle == 0 else tr("Turn %d. Your move.") % game.turn)

## What the rivals did that matters to you, in plain lines.
func _news() -> Array:
	var lines: Array = []
	var fell := 0
	for entry in game.log:
		match str(entry.kind):
			"take":
				var from := int(entry.from)
				if from == 0:
					lines.append(tr("%s took your colonia %s.") % [seat_name(int(entry.by)), colonia_name(int(entry.city))])
				else:
					lines.append(tr("%s took %s.") % [seat_name(int(entry.by)), colonia_name(int(entry.city))])
			"out":
				lines.append(tr("%s is out of the game.") % seat_name(int(entry.by)))
			"age":
				lines.append(tr("%s reached the %s.") % [seat_name(int(entry.by)), tr(Canon.age(str(entry.age)).name)])
			"hit":
				if int(entry.seat) == 0 and bool(entry.fell):
					fell += 1
	if fell > 0:
		lines.append(tr("You lost %d of your people.") % fell if fell > 1 else tr("You lost one of your people."))
	return lines

func _show_news(lines: Array) -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label(tr("Meanwhile, before turn %d") % game.turn, 22, Kit.GOLD, true))
	for text in lines.slice(0, 6):
		var line := Kit.paragraph(text, 15)
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		body.add_child(line)
	var ok := Kit.button("Your move", "go", 18)
	ok.name = "NewsDone"
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _show_end() -> void:
	var best := false
	if not reported:
		reported = true
		best = hub.report_finish(MODE, match_id, game.won, game.score(0), game.recording())
	hub.cue("result-win" if game.won else "result-loss")
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.picture(hub.art.texture("building_cdmx_roma_command_post" if game.won else "prop_barricade"), Vector2(0, 110), false, true))
	var title := "The neighborhood is yours!" if game.won else "The neighborhood went to someone else"
	var headline := Kit.label(title, 25, Kit.GOLD if game.won else Kit.CHILI, true)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(headline)
	var how := {"score": "Thirty turns are up. Highest score wins.", "conquest": "Every capital is in one pair of hands.", "out": "You lost your last colonia."}
	body.add_child(Kit.paragraph(how.get(game.ended_by, ""), 15, Kit.MUTED))
	var order: Array = range(game.seats.size())
	order.sort_custom(func(a: int, b: int) -> bool: return game.score(a) > game.score(b) if game.score(a) != game.score(b) else a < b)
	for s in order:
		var line := Kit.row(8)
		var dot := ColorRect.new()
		dot.color = Board.seat_color(s)
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(dot)
		var who := Kit.label(seat_name(s), 16, Kit.CREAM, s == 0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(who)
		var count := game.owned(s).size()
		var held := tr("1 colonia") if count == 1 else tr("%d colonias") % count
		var facts := Kit.label(tr("%s · %d points") % [held, game.score(s)], 14, Kit.MUTED)
		facts.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(facts)
		body.add_child(line)
	if best:
		body.add_child(Kit.label("New best on this device", 15, Kit.GREEN))
	hub.reward_lines(body)
	var again := Kit.button("Another game", "go", 20)
	again.name = "Again"
	again.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_setup())
	body.add_child(again)
	var home := Kit.button("Back to the hub")
	home.pressed.connect(hub.show_home)
	body.add_child(home)

## Pick your people, how many rivals and how good they are.
func show_setup() -> void:
	var choice := setup_choice()
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("Whose side are you on?", 23, Kit.CREAM, true))
	var buttons: Array = []
	for entry in Game.content().factions:
		var lore := Canon.trait_of(entry.id)
		var pick := Button.new()
		pick.name = "Faction_" + str(entry.id)
		pick.custom_minimum_size.y = 76
		pick.focus_mode = Control.FOCUS_NONE
		pick.toggle_mode = true
		pick.button_pressed = entry.id == choice.faction
		for state in ["normal", "hover"]:
			pick.add_theme_stylebox_override(state, Kit.box(Kit.PANEL, Kit.LINE, 12, 1, 0))
		pick.add_theme_stylebox_override("pressed", Kit.box(Kit.RAISED, Kit.GOLD, 12, 3, 0))
		pick.add_theme_stylebox_override("hover_pressed", Kit.box(Kit.RAISED, Kit.GOLD, 12, 3, 0))
		var line := Kit.row(10)
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 8
		line.offset_right = -10
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(line)
		var icon := Kit.picture(hub.art.texture(lore.art.icon), Vector2(42, 42), false, true)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var text := Kit.column(0)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(text)
		var title := Kit.label(lore.name, 16, Kit.CREAM, true)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(title)
		var plain := Kit.label(entry.plain, 12, Kit.MUTED)
		plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(plain)
		buttons.append(pick)
		pick.pressed.connect(func() -> void:
			choice.faction = str(entry.id)
			for other in buttons:
				other.button_pressed = other == pick)
		body.add_child(pick)
	body.add_child(Kit.label("Rivals", 14, Kit.MUTED))
	body.add_child(_choices(["1", "2", "3"], choice.rivals - 1, "Rivals", func(i: int) -> void: choice.rivals = i + 1))
	body.add_child(Kit.label("How good are they?", 14, Kit.MUTED))
	var levels: Array = Game.content().levels.map(func(entry: Dictionary) -> String: return str(entry.name))
	body.add_child(_choices(levels, choice.level, "Level", func(i: int) -> void: choice.level = i))
	var go := Kit.button("Start", "go", 20)
	go.name = "Start"
	go.custom_minimum_size.y = 54
	go.pressed.connect(func() -> void:
		hub.profile.data.extra.turnos_setup = choice.duplicate()
		hub.profile.save()
		Kit.close_sheet(body)
		start(random_seed(), Game.make_seats(choice.faction, choice.rivals, choice.level)))
	body.add_child(go)
	var home := Kit.button("Back to the hub")
	home.pressed.connect(hub.show_home)
	body.add_child(home)

func _choices(names: Array, current: int, prefix: String, chosen: Callable) -> HBoxContainer:
	var line := Kit.row(6)
	var buttons: Array = []
	for i in names.size():
		var b := Kit.button(names[i], "plain", 15)
		b.name = "%s%d" % [prefix, i]
		b.toggle_mode = true
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = i == current
		b.add_theme_stylebox_override("pressed", Kit.box(Kit.RAISED, Kit.GOLD, 12, 3, 0))
		b.add_theme_stylebox_override("hover_pressed", Kit.box(Kit.RAISED, Kit.GOLD, 12, 3, 0))
		buttons.append(b)
		b.pressed.connect(func() -> void:
			chosen.call(i)
			for other in buttons:
				other.button_pressed = other == b)
		line.add_child(b)
	return line

func show_help() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("Take the neighborhood", 26, Kit.GOLD, true))
	for step in [["⬢", "Every colonia makes Comida, Materiales, Varos and Terrenos each turn. Bigger colonias make more."],
		["☝", "Tap your people to walk or hit. Tap your colonia to grow it or hire someone. One order per colonia per turn."],
		["⚑", "Knock a colonia down and walk in to take it. Age up for new people, a card and points."],
		["★", "After 30 turns the highest score wins. Take every capital to win early."]]:
		var line := Kit.row(12)
		var mark := Kit.label(step[0], 22, Kit.CHILI)
		mark.custom_minimum_size.x = 26
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(mark)
		line.add_child(Kit.paragraph(step[1], 15))
		body.add_child(line)
	var ok := Kit.button("Let's go", "go", 20)
	ok.name = "HelpDone"
	ok.pressed.connect(func() -> void:
		hub.profile.data.modes[MODE].seen_help = true
		hub.profile.save()
		Kit.close_sheet(body))
	body.add_child(ok)

func _leave() -> void:
	if game == null or game.phase == "over" or game.actions.is_empty():
		hub.show_home()
		return
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Leave this game?", 25, Kit.CREAM, true))
	body.add_child(Kit.paragraph("The game ends here and won't count as finished.", 15, Kit.MUTED))
	var leave := Kit.button("Leave", "go", 18)
	leave.pressed.connect(hub.show_home)
	body.add_child(leave)
	var stay := Kit.button("Keep playing")
	stay.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(stay)
