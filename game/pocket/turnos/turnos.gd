extends Control
## La Roma en 30 Turnos on screen: pick your people, then take the neighborhood one
## turn at a time against computer rivals, passing one phone, or online with friends
## in a room where the match host checks every turn.

const Kit = preload("res://pocket/kit.gd")
const SoundButton = preload("res://pocket/sound_button.gd")
const HowTo = preload("res://pocket/howto.gd")
const Tips = preload("res://pocket/tips.gd")
const Game = preload("res://pocket/turnos/game.gd")
const Board = preload("res://pocket/turnos/board.gd")
const Ai = preload("res://pocket/turnos/ai.gd")
const Neighbors = preload("res://pocket/neighbors.gd")
const Neighborhood = preload("res://pocket/neighborhood.gd")
const MODE := "turnos"

var hub: Control
var game: Game
var match_id := ""
var reported := false
## solo (computer rivals), pass (one phone) or online (a room on the match host).
var kind := "solo"
## The room when online: {"code", "me", "version", "sent"} where `sent` counts the moves the host has.
var room: Dictionary = {}
var neighbors: Neighbors

var turn_label: Label
var age_label: Label
var stock_labels: Dictionary = {}
var event_label: Label
var board: Board
var hint: Label
var age_button: Button
var end_button: Button
var score_row: HBoxContainer
var coach := false # the guided first game: the advisor speaks every turn, with a lesson
var coached_turn := -1
var lessons: Array = [] # lessons already given this game

func _ready() -> void:
	_build()
	neighbors = Neighbors.new()
	add_child(neighbors)
	show_setup()
	if not hub.profile.data.modes[MODE].seen_help:
		show_help()

static func random_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 2147483645) + 1

func start(seed: int, setup: Array, how: String = "solo") -> void:
	coach = false
	game = Game.new(seed, setup)
	game.log.clear()
	kind = how
	if kind != "online":
		room = {}
	board.game = game
	board.select(-1)
	reported = false
	match_id = hub.report_start(MODE)
	say(tr("Tap one of your people to move them, or your colonia to grow it or hire."))
	refresh()
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if game != null and game.turn <= 1:
			Tips.once(self, hub, "tt_first", tr("Start with your capital ★: grow it or hire someone. Every colonia you hold is points at the end.")))
	if kind == "pass":
		_pass_to(game.seat)

## The guided first game: you as the Oaxaqueños against one Learner, the advisor on.
func start_guided() -> void:
	start(random_seed(), Game.make_seats("oaxaquenos", 1, 0))
	coach = true
	lessons.clear()
	coached_turn = -1
	hub.profile.data.extra.turnos_guided = true
	hub.profile.save()
	refresh()

## Whose eyes the screen is: you, whoever holds the phone, or your seat in the room.
func me() -> int:
	if game == null:
		return 0
	if kind == "pass":
		return game.seat
	if kind == "online":
		return int(room.get("me", 0))
	return 0

## Whether the person looking at the screen can move right now.
func my_turn() -> bool:
	return game != null and game.phase != "over" and game.seat == me()

## Moves made on this phone that the room hasn't got yet.
func pending() -> bool:
	return kind == "online" and game != null and game.actions.size() > int(room.get("sent", 0))

func setup_choice() -> Dictionary:
	var saved: Variant = hub.profile.data.extra.get("turnos_setup", {})
	var out := {"faction": "oaxaquenos", "rivals": 2, "level": 0, "people": 2}
	if saved is Dictionary:
		if saved.get("faction") is String and not Game.faction_of(saved.faction).is_empty():
			out.faction = saved.faction
		if saved.get("rivals") is float or saved.get("rivals") is int:
			out.rivals = clampi(int(saved.rivals), 1, 3)
		if saved.get("level") is float or saved.get("level") is int:
			out.level = clampi(int(saved.level), 0, 2)
		if saved.get("people") is float or saved.get("people") is int:
			out.people = clampi(int(saved.people), 2, 4)
	return out

func seat_name(s: int) -> String:
	var side := tr(Canon.trait_of(game.faction(s)).name)
	if kind == "pass":
		return side
	return tr("You") if s == me() else side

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
	var advice := Kit.button("Tip", "gold", 15)
	advice.name = "Advice"
	advice.custom_minimum_size = Vector2(52, 46)
	advice.tooltip_text = "What would a good player do now?"
	advice.pressed.connect(func() -> void: advise(true))
	top.add_child(advice)
	top.add_child(SoundButton.new(hub))
	var help := Kit.button("?", "plain", 20)
	help.custom_minimum_size = Vector2(46, 46)
	help.pressed.connect(show_help)
	top.add_child(help)
	# Who's winning, always in sight: tap it for where the points come from.
	var scores := Button.new()
	scores.name = "Scores"
	scores.focus_mode = Control.FOCUS_NONE
	scores.custom_minimum_size.y = 44
	for state in ["normal", "hover", "pressed"]:
		scores.add_theme_stylebox_override(state, Kit.box(Kit.PANEL, Kit.LINE, 10, 1, 0))
	scores.pressed.connect(show_score)
	page.add_child(scores)
	score_row = Kit.row(6)
	score_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scores.add_child(score_row)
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

func _refresh_scores() -> void:
	Kit.clear(score_row)
	for s in game.players.size():
		if not bool(game.players[s].alive):
			continue
		var icon := Kit.picture(hub.art.texture(Canon.trait_of(game.faction(s)).art.icon), Vector2(20, 20), false, true)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		score_row.add_child(icon)
		var mine := s == me()
		var value := Kit.label(("%s %d" % [tr("You"), game.score(s)]) if mine else str(game.score(s)), 15, Kit.GOLD if mine else Kit.CREAM, true)
		value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		score_row.add_child(value)

## Where everyone's points come from, and the other way to win.
func show_score() -> void:
	if game == null:
		return
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("How you win", 24, Kit.GOLD, true))
	body.add_child(Kit.paragraph(tr("After %d turns the most points win. Or take every capital and win right away.") % int(Game.content().turns), 14, Kit.MUTED))
	var points: Dictionary = Game.content().score
	for s in game.players.size():
		var cities: Array = game.owned(s)
		var sizes := 0
		var capitals := 0
		for i in cities:
			sizes += int(game.cities[i].size)
			capitals += 1 if int(game.cities[i].capital) >= 0 else 0
		var stock := 0
		for key in game.players[s].stock:
			stock += int(game.players[s].stock[key])
		var line := tr("%s · %d points") % [seat_name(s), game.score(s)]
		body.add_child(Kit.label(line, 16, Kit.GOLD if s == me() else Kit.CREAM, true))
		var parts := tr("colonias %d×%d · size %d×%d · capitals %d×%d · age %d×%d · people %d×%d · stock %d") % [cities.size(), int(points.city), sizes, int(points.size), capitals, int(points.capital), int(game.players[s].age), int(points.age), game.army(s).size(), int(points.unit), stock / int(points.stock_per_point)]
		var detail := Kit.paragraph(parts, 12, Kit.MUTED)
		detail.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		body.add_child(detail)
	var ok := Kit.button("Got it", "go", 18)
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

## The advisor: what the Challenger would do in your place, and why, glowing on the map.
func advise(asked: bool) -> void:
	if game == null or game.phase != "play" or not my_turn():
		return
	var move: Dictionary = Ai.next(game, me(), 2)
	var why := ""
	var at := Vector2i(-1, -1)
	var lesson := ""
	match str(move.get("a", "end")):
		"attack":
			var i: int = game.unit_by_uid(int(move.u))
			at = Vector2i(int(move.to[0]), int(move.to[1]))
			why = tr("Hit with %s. Knock a colonia down to zero and walk in: it's yours.") % tr(Canon.archetype(str(game.units[i].id)).name)
			board.select(int(move.u))
			lesson = "attack"
		"move":
			var i: int = game.unit_by_uid(int(move.u))
			at = Vector2i(int(move.to[0]), int(move.to[1]))
			why = tr("Walk %s to the glowing hex: free colonias go to whoever gets there first.") % tr(Canon.archetype(str(game.units[i].id)).name)
			board.select(int(move.u))
			lesson = "move"
		"recruit":
			at = game.cities[int(move.city)].at
			why = tr("Hire %s in %s. People take colonias, guard yours and are points.") % [tr(Canon.archetype(str(move.id)).name), colonia_name(int(move.city))]
			lesson = "recruit"
		"grow":
			at = game.cities[int(move.city)].at
			why = tr("Grow %s: a bigger colonia makes more every turn and is worth more points.") % colonia_name(int(move.city))
			lesson = "grow"
		"buy":
			at = game.cities[int(move.city)].at
			why = tr("Buy %s with Varos: a colonia without a fight.") % colonia_name(int(move.city))
			lesson = "grow"
		"age":
			why = tr("Age up: 25 points, new people to hire and a card.")
			lesson = "age"
		"trade":
			why = tr("Trade what you have plenty of for what the next age needs.")
			lesson = "trade"
		_:
			why = tr("Nothing more worth doing: end your turn and let the colonias produce.")
			lesson = "end"
	board.hint_at = at
	board.queue_redraw()
	say(why)
	if asked:
		hub.cue("tip")
	if coach and lesson not in lessons:
		lessons.append(lesson)
		_lesson(lesson)

## The guided first game's lessons, one per idea, the first time it comes up.
func _lesson(id: String) -> void:
	var text: String = {
		"grow": "Colonias are your economy. Each one makes Comida, Materiales, Varos or Terrenos every turn, more as it grows. Growing early pays all game.",
		"recruit": "People do the work: they walk, take free colonias and defend yours. Your colonia hires; each one gives one order per turn.",
		"move": "The map has free colonias. Walk someone into one to take it. The closer ones are meant for you, so go get them.",
		"attack": "A rival's colonia has health. Hit it until it drops, then walk in. Taking a capital is worth extra, and taking all of them wins.",
		"age": "Ages cost a lot but give points, stronger people and a card that changes your game. Aim for one every seven turns or so.",
		"trade": "Short on one thing? Trade. Every side trades at its own rate; the Veracruzanos get the best deal.",
		"end": "When nothing is worth doing, end the turn. Your colonias produce, and the rivals move.",
	}.get(id, "")
	if text.is_empty():
		return
	var body := Kit.help_sheet(self, tr("Lesson %d of %d") % [lessons.size(), 7])
	body.add_child(Kit.paragraph(text, 16))
	body.add_child(Kit.paragraph("The glowing hex shows the move. Tap Tip any time to ask again.", 13, Kit.MUTED))
	var ok := Kit.button("Show me", "go", 18)
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func refresh() -> void:
	if game == null:
		return
	turn_label.text = tr("Turn %d of %d · %d points") % [game.turn, int(Game.content().turns), game.score(me())]
	_refresh_scores()
	board.hint_at = Vector2i(-1, -1)
	if coach and my_turn() and game.phase == "play" and coached_turn != game.turn:
		coached_turn = game.turn
		advise(false)
	var age := game.age_of(me())
	age_label.text = "%s · %s" % [tr(Canon.trait_of(game.faction(me())).name), tr(age.name)]
	for key in stock_labels:
		stock_labels[key].text = str(int(game.players[me()].stock[key]))
	if game.event_id.is_empty():
		event_label.text = ""
		event_label.visible = false
	else:
		var entry := Canon.event(game.event_id)
		event_label.text = tr("This turn: %s. %s") % [tr(entry.name), tr(entry.plain)]
		event_label.visible = true
	var cost := game.age_cost(me())
	age_button.text = tr("Age up") if not cost.is_empty() else tr("Top age")
	age_button.disabled = cost.is_empty() or game.phase != "play" or not my_turn()
	end_button.text = tr("End turn")
	end_button.disabled = game.phase != "play" or not my_turn()
	if pending():
		end_button.text = tr("Send your turn")
		end_button.disabled = false
	elif kind == "online" and not my_turn() and game.phase != "over":
		end_button.text = tr("Check for moves")
		end_button.disabled = false
	board.viewer = me()
	board.select(board.selected)

# --- Taps ------------------------------------------------------------------------

func _tap(at: Vector2i) -> void:
	if game == null or game.phase != "play" or not my_turn():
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
	if u >= 0 and int(game.units[u].owner) == me() and int(game.units[u].uid) != board.selected:
		var who: Dictionary = game.units[u]
		board.select(int(who.uid))
		hub.cue("order-confirm")
		var state := tr("Done for this turn.") if bool(who.moved) and bool(who.acted) else tr(Game.person(who.id).plain)
		say("%s · %d/%d · %s" % [tr(Canon.archetype(who.id).name), int(who.hp), int(who.max), state])
		return
	board.select(-1)
	if c >= 0 and int(game.cities[c].owner) == me():
		show_city(c)
		return
	if c >= 0 and int(game.cities[c].owner) == -1 and game.faction(me()) == "regios":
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
		if pending():
			_send_turn()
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
	var stock: Dictionary = game.players[me()].stock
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
	grow.disabled = bool(city.busy) or int(city.size) >= int(Game.content().city.max_size) or not game.affordable(me(), game.grow_cost(c))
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
	body.add_child(Kit.label(tr("Hire · %d of %d people") % [game.army(me()).size(), game.unit_cap(me())], 16, Kit.GOLD, true))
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
		var home := str(who.faction) == game.faction(me())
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
			head.add_child(_cost_row(game.recruit_cost(id, me()), stock))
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
	var rate := game.trade_rate(me())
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
	var cost := game.age_cost(me())
	if cost.is_empty():
		return
	var next := Canon.age(str(Game.content().ages[int(game.players[me()].age) + 1].id))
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
	go.disabled = not game.affordable(me(), cost)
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
	line.add_child(_cost_row(cost, game.players[me()].stock, Kit.CREAM))
	go.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		if _do({"a": "age"}, "objective"):
			_show_cards())
	body.add_child(go)

func _show_cards() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label(tr("Welcome to the %s") % tr(game.age_of(me()).name), 22, Kit.GOLD, true))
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
	if game == null:
		return
	if pending():
		_send_turn()
		return
	if kind == "online" and not my_turn():
		_reload_room()
		return
	if game.phase != "play":
		return
	game.log.clear()
	if not _do({"a": "end"}, "order-confirm"):
		return
	if game.phase == "over":
		return
	if kind == "online":
		_send_turn()
		return
	if kind == "pass":
		_pass_to(game.seat)
		return
	var lines := _news()
	if not lines.is_empty():
		_show_news(lines)
	else:
		say(tr("Turn %d. Your move.") % game.turn)

## Between people on one phone: a curtain that names who plays next.
func _pass_to(s: int) -> void:
	var side := Canon.trait_of(game.faction(s))
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.picture(hub.art.texture(side.art.icon), Vector2(0, 72), false, true))
	var title := Kit.label(tr("Pass the phone to the %s") % tr(side.name), 24, Kit.GOLD, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(title)
	var line := Kit.paragraph(tr("Turn %d of %d.") % [game.turn, int(Game.content().turns)], 15, Kit.MUTED)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(line)
	var ready := Kit.button(tr("I'm the %s. Go") % tr(side.name), "go", 18)
	ready.name = "PassReady"
	ready.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ready.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		refresh()
		say(tr("Your move, %s.") % tr(side.name)))
	body.add_child(ready)

# --- Rooms -----------------------------------------------------------------------

func _install() -> String:
	return str(hub.profile.data.install_id)

func _create_room(seats: Array) -> void:
	var wait := Kit.sheet(self, false, true)
	wait.add_child(Kit.label("Making a room…", 22, Kit.CREAM, true))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/room/create", {"install_id": _install(), "seats": seats})
	Kit.close_sheet(wait)
	if answer.get("ok") != true or not _load_room(answer):
		_room_problem(answer)
		return
	show_code()

## Rebuilds a room's game from every move the host has, then shows whose turn it is.
func _load_room(view: Dictionary) -> bool:
	if not (view.get("seed") is float or view.get("seed") is int) or not Game.seats_valid(view.get("seats")) or not view.get("actions") is Array or not view.get("code") is String:
		return false
	var fresh := Game.new(int(view.seed), view.seats)
	for entry in view.actions:
		if not entry is Dictionary or not fresh.act(entry).is_empty():
			return false
	var same: bool = room.get("code", "") == view.code
	fresh.log.clear()
	game = fresh
	kind = "online"
	room = {"code": view.code, "me": int(view.get("me", 0)), "version": int(view.get("version", 0)), "sent": view.actions.size(), "joined": view.get("joined", [])}
	board.game = game
	board.select(-1)
	if not same:
		reported = _room_done(view.code)
		match_id = hub.report_start(MODE) if not reported else ""
	refresh()
	if game.phase == "over":
		_show_end()
	elif my_turn():
		say(tr("Your move in room %s.") % view.code)
	else:
		say(_waiting_line())
	return true

func _waiting_line() -> String:
	var joined: Array = room.get("joined", [])
	if game.seat < joined.size() and not bool(joined[game.seat]):
		return tr("Waiting for a friend to join with code %s.") % str(room.code)
	return tr("Waiting for the %s to play turn %d.") % [tr(Canon.trait_of(game.faction(game.seat)).name), game.turn]

func _reload_room() -> void:
	say(tr("Checking room %s…") % str(room.code))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/room/state", {"install_id": _install(), "code": room.code})
	if answer.get("ok") != true or not _load_room(answer):
		say(tr("Couldn't reach the room. Try again in a bit."))

func _send_turn() -> void:
	var moves: Array = game.actions.slice(int(room.sent))
	end_button.disabled = true
	say(tr("Sending your turn…"))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/room/turn", {"install_id": _install(), "code": room.code, "version": int(room.version), "actions": moves})
	if answer.get("ok") == true:
		room.version = int(answer.version)
		room.sent = (answer.actions as Array).size()
		room.joined = answer.get("joined", room.joined)
		say(tr("Turn sent.") + " " + _waiting_line() if game.phase != "over" else tr("Turn sent."))
	elif answer.get("reason") == "stale" and answer.get("actions") is Array and _load_room(answer):
		say(tr("Someone moved first. This is the room as it is now."))
	else:
		say(tr("Couldn't send your turn. Tap to try again."))
	refresh()

func _room_done(code: String) -> bool:
	var done: Variant = hub.profile.data.extra.get("turnos_done", [])
	return done is Array and code in done

func _room_problem(answer: Dictionary) -> void:
	var lines := {"room_unknown": "No room has that code.", "room_full": "That room is full.", "room_over": "That game is already over.",
		"too_many_rooms": "You're in a lot of rooms. Finish one first.", "closed": "Rooms are closed right now."}
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("The room didn't open", 23, Kit.CREAM, true))
	body.add_child(Kit.paragraph(lines.get(str(answer.get("reason", "")), "Couldn't reach the neighborhood. Try again in a bit."), 15, Kit.MUTED))
	var ok := Kit.button("OK", "go", 18)
	ok.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_online())
	body.add_child(ok)

## The code to send your friends, after making a room.
func show_code() -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Your room is ready", 23, Kit.GOLD, true))
	body.add_child(Kit.paragraph("Send this code to your friends. They open 30 Turnos, pick Online with friends and join with it.", 15, Kit.MUTED))
	var code := Kit.label(str(room.code), 44, Kit.CREAM, true)
	code.name = "RoomCode"
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(code)
	var copy := Kit.button("Copy the code", "plain", 16)
	copy.name = "CopyCode"
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(str(room.code))
		copy.text = tr("Copied"))
	body.add_child(copy)
	var play := Kit.button("Play my turn", "go", 18)
	play.name = "PlayTurn"
	play.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(play)

## Make a room, join one with a code, or open one of your games.
func show_online() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("Online with friends", 23, Kit.CREAM, true))
	var line := Kit.row(8)
	var make := Kit.button("Make a room", "go", 16)
	make.name = "MakeRoom"
	make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	make.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_table("online"))
	line.add_child(make)
	var join := Kit.button("Join with a code", "gold", 16)
	join.name = "JoinRoom"
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_join())
	line.add_child(join)
	body.add_child(line)
	body.add_child(Kit.label("Your games", 16, Kit.GOLD, true))
	var list := Kit.column(6)
	list.name = "RoomList"
	body.add_child(list)
	var loading := Kit.label("Looking for your games…", 14, Kit.MUTED)
	list.add_child(loading)
	var back := Kit.button("Back")
	back.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_setup())
	body.add_child(back)
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/room/mine", {"install_id": _install()})
	if not is_instance_valid(list):
		return
	loading.queue_free()
	var rooms: Array = answer.get("rooms", []) if answer.get("ok") == true and answer.get("rooms") is Array else []
	if answer.get("ok") != true:
		list.add_child(Kit.paragraph("Couldn't reach the neighborhood.", 14, Kit.MUTED))
	elif rooms.is_empty():
		list.add_child(Kit.paragraph("No games yet. Make a room or join one.", 14, Kit.MUTED))
	for entry in rooms.slice(0, 6):
		if not entry is Dictionary or not entry.get("code") is String:
			continue
		var status := tr("Your move") if entry.get("your_move") == true else tr("Finished") if entry.get("phase") == "over" else tr("Waiting")
		var pick := Kit.button("%s · %s · %s" % [entry.code, tr("Turn %d") % int(entry.get("turn", 1)), status], "gold" if entry.get("your_move") == true else "plain", 15)
		pick.name = "Room_" + str(entry.code)
		pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var code: String = entry.code
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			_open_room(code))
		list.add_child(pick)

func _open_room(code: String) -> void:
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/room/state", {"install_id": _install(), "code": code})
	if answer.get("ok") != true or not _load_room(answer):
		_room_problem(answer)

## Type a friend's code to take a seat in their room.
func show_join() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("Join with a code", 23, Kit.CREAM, true))
	body.add_child(Kit.paragraph("Six letters and numbers, from the friend who made the room.", 14, Kit.MUTED))
	var field := LineEdit.new()
	field.name = "CodeField"
	field.max_length = 6
	field.custom_minimum_size.y = 56
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.placeholder_text = "ABC234"
	field.add_theme_font_size_override("font_size", 28)
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	body.add_child(field)
	var go := Kit.button("Join", "go", 18)
	go.name = "JoinGo"
	go.pressed.connect(func() -> void:
		var code := field.text.strip_edges().to_upper()
		Kit.close_sheet(body)
		var answer: Dictionary = await neighbors.post("/v1/match/pocket/room/join", {"install_id": _install(), "code": code})
		if answer.get("ok") != true or not _load_room(answer):
			_room_problem(answer))
	body.add_child(go)
	var back := Kit.button("Back")
	back.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_online())
	body.add_child(back)

## What the rivals did that matters to you, in plain lines.
func _news() -> Array:
	var lines: Array = []
	var fell := 0
	for entry in game.log:
		match str(entry.kind):
			"take":
				var from := int(entry.from)
				if from == me():
					lines.append(tr("%s took your colonia %s.") % [seat_name(int(entry.by)), colonia_name(int(entry.city))])
				else:
					lines.append(tr("%s took %s.") % [seat_name(int(entry.by)), colonia_name(int(entry.city))])
			"out":
				lines.append(tr("%s is out of the game.") % seat_name(int(entry.by)))
			"age":
				lines.append(tr("%s reached the %s.") % [seat_name(int(entry.by)), tr(Canon.age(str(entry.age)).name)])
			"hit":
				if int(entry.seat) == me() and bool(entry.fell):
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
	# On one phone a person won if any person did; online, only your own side counts.
	var won: bool = game.is_human(game.winner) if kind == "pass" else game.winner == me()
	if not reported:
		reported = true
		best = hub.report_finish(MODE, match_id, won, game.score(me()), game.recording(), false, "", kind == "solo")
		if kind == "online":
			var done: Array = hub.profile.data.extra.get("turnos_done", []) if hub.profile.data.extra.get("turnos_done") is Array else []
			hub.profile.data.extra.turnos_done = (done + [room.code]).slice(-40)
			hub.profile.save()
	hub.cue("result-win" if won else "result-loss")
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.picture(hub.art.texture("building_cdmx_roma_command_post" if won else "prop_barricade"), Vector2(0, 110), false, true))
	var title := tr("The neighborhood is yours!") if won else tr("The neighborhood went to someone else")
	if kind == "pass":
		title = tr("The %s take the neighborhood!") % tr(Canon.trait_of(game.faction(game.winner)).name)
	var headline := Kit.label(title, 25, Kit.GOLD if won else Kit.CHILI, true)
	headline.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(headline)
	var how := {"score": "Thirty turns are up. Highest score wins.", "conquest": "Every capital is in one pair of hands.", "out": "You lost your last colonia." if kind == "solo" else "Every person at the table is out."}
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
		var who := Kit.label(seat_name(s), 16, Kit.CREAM, s == me())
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

## How to play: against the computer, passing one phone, or online with friends.
func show_setup() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("How do you want to play?", 23, Kit.CREAM, true))
	var guided := Kit.button("", "gold", 16)
	guided.name = "Play_guided"
	guided.custom_minimum_size.y = 92
	var words := Kit.column(0)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 16
	words.offset_right = -16
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guided.add_child(words)
	words.add_child(Kit.label("First game? Learn as you play", 18, Kit.NIGHT, true))
	var sub := Kit.label("One gentle rival, a tip every turn and a lesson when something new comes up.", 13, Color(Kit.NIGHT, 0.8))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(sub)
	for node in words.get_children():
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guided.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		start_guided())
	body.add_child(guided)
	for option in [["solo", "Against the computer", "One to three rivals, at your pace."],
		["pass", "Pass the phone", "Two to four of you, one phone, taking turns."],
		["online", "Online with friends", "Share a code and play your turns when you can."]]:
		var pick := Kit.button("", "plain", 16)
		pick.name = "Play_" + option[0]
		pick.custom_minimum_size.y = 72
		pick.disabled = option[0] == "online" and not hub.online()
		var text := Kit.column(0)
		text.set_anchors_preset(Control.PRESET_FULL_RECT)
		text.offset_left = 16
		text.offset_right = -16
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(text)
		text.add_child(Kit.label(option[1], 18, Kit.CREAM if not pick.disabled else Kit.MUTED, true))
		var line := Kit.label(option[2] if not pick.disabled else "Needs a connection.", 13, Kit.MUTED)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(line)
		var kind: String = option[0]
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			if kind == "online":
				show_online()
			else:
				show_table(kind))
		body.add_child(pick)
	var home := Kit.button("Back to the hub")
	home.pressed.connect(hub.show_home)
	body.add_child(home)

## Pick your side and who else sits at the table.
func show_table(kind: String) -> void:
	var choice := setup_choice()
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("Whose side are you on?" if kind == "solo" else "Which side goes first?", 23, Kit.CREAM, true))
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
	if kind == "solo":
		body.add_child(Kit.label("Rivals", 14, Kit.MUTED))
		body.add_child(_choices(["1", "2", "3"], choice.rivals - 1, "Rivals", func(i: int) -> void: choice.rivals = i + 1))
		body.add_child(Kit.label("How good are they?", 14, Kit.MUTED))
		var levels: Array = Game.content().levels.map(func(entry: Dictionary) -> String: return str(entry.name))
		body.add_child(_choices(levels, choice.level, "Level", func(i: int) -> void: choice.level = i))
	else:
		body.add_child(Kit.label("Players", 14, Kit.MUTED))
		body.add_child(_choices(["2", "3", "4"], choice.people - 2, "People", func(i: int) -> void: choice.people = i + 2))
		body.add_child(Kit.paragraph("The other sides follow in order: Regios, Poblanos, Oaxaqueños, Veracruzanos.", 12, Kit.MUTED))
	var go := Kit.button("Start" if kind != "online" else "Make a room", "go", 20)
	go.name = "Start"
	go.custom_minimum_size.y = 54
	go.pressed.connect(func() -> void:
		hub.profile.data.extra.turnos_setup = choice.duplicate()
		hub.profile.save()
		Kit.close_sheet(body)
		if kind == "solo":
			start(random_seed(), Game.make_seats(choice.faction, choice.rivals, choice.level))
		elif kind == "pass":
			start(random_seed(), Game.make_table(choice.faction, choice.people), "pass")
		else:
			_create_room(Game.make_table(choice.faction, choice.people)))
	body.add_child(go)
	var back := Kit.button("Back")
	back.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_setup())
	body.add_child(back)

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
	var body := Kit.help_sheet(self, "Take the neighborhood", _help_seen)
	var art: RefCounted = hub.art
	body.add_child(HowTo.strip([
		{"pics": [art.texture("prop_cdmx_resource_comida"), art.texture("prop_cdmx_resource_materiales"), art.texture("prop_cdmx_resource_varos")], "title": "Colonias make things", "line": "Every colonia makes Comida, Materiales, Varos and Terrenos each turn. Bigger ones make more."},
		{"pics": [art.frame("unit_canon_bicitaxista_blue", "idle"), "→", "⬢"], "title": "Walk, hit, take", "line": "Tap your people to walk or hit. Knock a colonia down and walk in to take it."},
		{"pics": ["★", "+", art.frame("unit_canon_godin_blue", "idle")], "title": "Grow or hire", "line": "Tap your colonia to grow it or hire someone. One order per colonia per turn."},
		{"pics": [art.texture("stage_2"), "30"], "title": "Score after 30 turns", "line": "Points for colonias, their size, ages and people. Take every capital to win early."}]))
	HowTo.more(body, ["Every colonia makes Comida, Materiales, Varos and Terrenos each turn. Bigger colonias make more.",
		"Tap your people to walk or hit. Tap your colonia to grow it or hire someone. One order per colonia per turn.",
		"Knock a colonia down and walk in to take it. Age up for new people, a card and points.",
		"After 30 turns the highest score wins. Take every capital to win early."])
	var ok := Kit.button("Let's go", "go", 20)
	ok.name = "HelpDone"
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _help_seen() -> void:
	hub.profile.data.modes[MODE].seen_help = true
	hub.profile.save()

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
