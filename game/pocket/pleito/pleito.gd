extends Control
## Pleito de Vecindad on screen: market, bench, street and the fight you watch.

const Kit = preload("res://pocket/kit.gd")
const HowTo = preload("res://pocket/howto.gd")
const Tips = preload("res://pocket/tips.gd")
const Meter = preload("res://pocket/meter.gd")
const SoundButton = preload("res://pocket/sound_button.gd")
const Pips = preload("res://pocket/pips.gd")
const Run = preload("res://pocket/pleito/run.gd")
const Battle = preload("res://pocket/pleito/battle.gd")
const Arena = preload("res://pocket/pleito/arena.gd")
const Neighbors = preload("res://pocket/neighbors.gd")
const Neighborhood = preload("res://pocket/neighborhood.gd")
const MODE := "pleito"

var hub: Control
var run: Run
var match_id := ""
var run_seed := 0
var selected := ""
var fight: RefCounted
var fight_clock := 0.0
var turn := 0
var reported := false
var ending := false

var age_label: Label
var lives_label: Label
var deposit: Meter
var fight_start_lives := 0
var varos_label: Label
var event_icon: TextureRect
var event_name: Label
var event_rule: Label
var rival_label: Label
var arena: Arena
var trait_row: HBoxContainer
var bench_row: HBoxContainer
var shop_row: HBoxContainer
var sell_button: Button
var reroll_button: Button
var fight_button: Button
var hint: Label
var hold_timer := -1.0
var hold_action := Callable()
var neighbors: Neighbors
## Set when the run came from the pocket service: {"daily", "day"}. Empty offline.
var online: Dictionary = {}
## Set by the hub when you came from the apartment's "Today's chamba".
var wants_daily := false

func _ready() -> void:
	_build()
	neighbors = Neighbors.new()
	add_child(neighbors)
	if wants_daily and neighbors.available():
		begin(true)
	elif run_seed > 0 or colonia().is_empty() or not neighbors.available():
		start(run_seed if run_seed > 0 else random_seed())
	else:
		begin(false)
	if not hub.profile.data.modes[MODE].seen_help:
		show_help()

static func random_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 2147483645) + 1

static func colonias() -> Array:
	return Neighborhood.colonias()

static func colonia_name(id: String) -> String:
	return Neighborhood.colonia_name(id)

func colonia() -> String:
	return Neighborhood.colonia(hub)

## Asks the neighbourhood for a run: real neighbours' boards, or today's chamba when
## `daily`. Until it answers, a sheet covers the street; offline, the regulars play.
func begin(daily: bool) -> void:
	if colonia().is_empty():
		pick_colonia(func() -> void: begin(daily))
		return
	if run == null:
		run = Run.new(random_seed())
		arena.run = run
		refresh()
	var wait := Kit.sheet(self, false, true)
	wait.add_child(Kit.label("Today's chamba" if daily else "Looking for neighbors", 24, Kit.GOLD, true))
	wait.add_child(Kit.paragraph("Everyone gets the same stalls and the same neighbors today. Your best score counts." if daily else "You'll face streets other people really built.", 15, Kit.MUTED))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/start", {"mode": MODE, "install_id": hub.profile.data.install_id, "colonia": colonia(), "daily": daily})
	Kit.close_sheet(wait)
	if answer.get("ok") == true and (answer.get("seed") is float or answer.get("seed") is int) and answer.get("ghosts") is Dictionary:
		start(int(answer.seed), answer.ghosts, {"daily": daily, "day": str(answer.get("day", ""))})
		if daily:
			say(tr("Today's chamba. Same stalls for everyone."))
		return
	start(random_seed())
	say(tr("Offline: you'll face the regulars."))
	if daily:
		_notice("The neighborhood didn't answer", "Today's chamba needs a connection. Try again in a bit.")

func start(seed: int, ghosts: Dictionary = {}, meta: Dictionary = {}) -> void:
	# Today's chamba always has everyone, so the board stays fair.
	run = Run.new(seed, ghosts, [] if meta.get("daily", false) else hub.depa.locked())
	online = meta
	arena.run = run
	arena.finish()
	deposit.reset(run.lives)
	fight = null
	selected = ""
	reported = false
	ending = false
	match_id = hub.report_start(MODE)
	say(tr("Hire two or three people, then tap a spot on the street."))
	refresh()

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
	top.add_child(where)
	age_label = Kit.label("", 17, Kit.GOLD, true)
	age_label.clip_text = true
	age_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.add_child(age_label)
	rival_label = Kit.label("", 13, Kit.MUTED)
	rival_label.clip_text = true
	rival_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.add_child(rival_label)
	varos_label = _counter(top, "$", Kit.GOLD, "Varos to spend")
	top.add_child(SoundButton.new(hub))
	var help := Kit.button("?", "plain", 20)
	help.name = "Help"
	help.custom_minimum_size = Vector2(Kit.TAP, 46)
	help.pressed.connect(show_help)
	top.add_child(help)
	deposit = Meter.new("♥", Kit.CHILI)
	deposit.name = "Deposit"
	deposit.tooltip_text = "Deposit: lose it all and the run ends"
	deposit.calm = bool(hub.profile.data.settings.get("reduced_motion", false))
	page.add_child(deposit)
	lives_label = Label.new() # kept for older captures; the meter is what shows
	var event_panel := Kit.panel(Kit.PANEL, Color(Kit.GOLD, 0.5), 12, 6)
	page.add_child(event_panel)
	var event_line := Kit.row(8)
	event_panel.add_child(event_line)
	event_icon = Kit.picture(null, Vector2(38, 38))
	event_line.add_child(event_icon)
	var event_text := Kit.column(-2)
	event_line.add_child(event_text)
	event_name = Kit.label("", 15, Kit.GOLD, true)
	event_text.add_child(event_name)
	event_rule = Kit.paragraph("", 13)
	event_text.add_child(event_rule)
	event_panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_show_event())
	arena = Arena.new()
	arena.hub = hub
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.custom_minimum_size.y = 270
	arena.cell_tapped.connect(_tap_place)
	arena.cell_held.connect(_hold_place)
	page.add_child(arena)
	var trait_scroll := ScrollContainer.new()
	trait_scroll.custom_minimum_size.y = 46
	trait_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	trait_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(trait_scroll)
	trait_row = Kit.row(6)
	trait_scroll.add_child(trait_row)
	bench_row = Kit.row(5)
	page.add_child(bench_row)
	hint = Kit.label("", 14, Kit.CREAM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.y = 22
	page.add_child(hint)
	shop_row = Kit.row(5)
	page.add_child(shop_row)
	var actions := Kit.row(6)
	page.add_child(actions)
	sell_button = Kit.button("Sell", "plain", 15)
	sell_button.custom_minimum_size = Vector2(92, 54)
	sell_button.clip_text = true
	sell_button.pressed.connect(func() -> void: _do({"a": "sell", "at": selected}, "economy"))
	actions.add_child(sell_button)
	reroll_button = Kit.button("New stalls", "plain", 14)
	reroll_button.custom_minimum_size = Vector2(124, 54)
	reroll_button.clip_text = true
	reroll_button.pressed.connect(func() -> void: _do({"a": "reroll"}, "order-confirm"))
	actions.add_child(reroll_button)
	fight_button = Kit.button("FIGHT!", "go", 24)
	fight_button.custom_minimum_size.y = 54
	fight_button.clip_text = true
	fight_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fight_button.pressed.connect(_fight)
	actions.add_child(fight_button)

func _counter(parent: Control, mark: String, color: Color, tip: String) -> Label:
	var badge := Kit.panel(Kit.PANEL, Kit.LINE, 12, 6)
	badge.tooltip_text = tip
	badge.custom_minimum_size = Vector2(62, 44)
	var line := Kit.row(5)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	badge.add_child(line)
	line.add_child(Kit.label(mark, 19, color, mark == "$"))
	var value := Kit.label("0", 20, Kit.CREAM, true)
	line.add_child(value)
	parent.add_child(badge)
	return value

func say(text: String) -> void:
	hint.text = text

func refresh() -> void:
	var watching := fight != null
	age_label.text = tr("%s · %d of %d") % [tr(run.age().name), run.round, Run.ROUNDS]
	rival_label.text = (tr("Boss: %s") if not str(run.rival.boss).is_empty() else tr("Neighbor: %s") if run.rival.ghost else tr("Rival: %s")) % tr(run.rival.name)
	lives_label.text = str(run.lives)
	varos_label.text = str(run.varos)
	if not watching:
		deposit.move_to(run.lives)
		_shop_tips()
	var event := Canon.event(run.event_id)
	event_icon.texture = hub.art.texture(event.art.icon)
	event_name.text = event.name
	event_rule.text = event.plain
	arena.selected = selected
	_refresh_traits()
	Kit.clear(bench_row)
	for slot in Run.BENCH:
		bench_row.add_child(_bench_slot(slot))
	Kit.clear(shop_row)
	for i in Run.SHOP:
		shop_row.add_child(_shop_card(i))
	var chosen: Dictionary = run.at(selected) if not selected.is_empty() else {}
	sell_button.disabled = chosen.is_empty() or watching
	sell_button.text = tr("Sell +%d") % Run.sell_value(chosen) if not chosen.is_empty() else tr("Sell")
	reroll_button.text = tr("New stalls · %s") % (tr("free") if run.reroll_cost() == 0 else "$1")
	reroll_button.disabled = watching or run.varos < run.reroll_cost()
	fight_button.disabled = watching and ending
	fight_button.add_theme_font_size_override("font_size", 19 if watching else 24)
	fight_button.text = tr("SPEED x%d") % int(hub.profile.data.settings.speed) if watching else tr("FIGHT!")

func _refresh_traits() -> void:
	Kit.clear(trait_row)
	var counts: Dictionary = run.traits()
	if counts.is_empty():
		trait_row.add_child(Kit.label(tr("Street: %d of %d people") % [run.street.size(), run.street_cap()], 14, Kit.MUTED))
		return
	var groups: Array = counts.keys()
	groups.sort_custom(func(a: String, b: String) -> bool: return counts[a] > counts[b] if counts[a] != counts[b] else a < b)
	trait_row.add_child(Kit.label("%d/%d" % [run.street.size(), run.street_cap()], 16, Kit.MUTED, true))
	for group in groups:
		var entry := Canon.trait_of(group)
		var on: bool = int(counts[group]) >= int(entry.needs)
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 44)
		chip.icon = hub.art.texture(entry.art.icon)
		chip.add_theme_constant_override("icon_max_width", 26)
		chip.text = "%s %d/%d" % [tr(entry.name), mini(int(counts[group]), int(entry.needs)), int(entry.needs)]
		chip.add_theme_font_size_override("font_size", 14)
		for state in ["normal", "hover", "pressed"]:
			chip.add_theme_stylebox_override(state, Kit.box(Color("4a3f22") if on else Kit.PANEL, Kit.GOLD if on else Kit.LINE, 22, 2 if on else 1, 8))
		chip.add_theme_color_override("font_color", Kit.CREAM if on else Kit.MUTED)
		chip.pressed.connect(_show_trait.bind(group))
		trait_row.add_child(chip)

func _bench_slot(slot: int) -> Control:
	var place := "b%d" % slot
	var unit: Variant = run.bench[slot]
	var out := Button.new()
	out.name = "Bench%d" % slot
	out.focus_mode = Control.FOCUS_NONE
	out.custom_minimum_size = Vector2(44, 60)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var glow: bool = place == selected or not selected.is_empty() and unit == null
	for state in ["normal", "hover", "pressed"]:
		out.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if place == selected else Kit.PANEL, Kit.GOLD if glow else Kit.LINE, 12, 2 if glow else 1, 0))
	out.pressed.connect(_tap_place.bind(place))
	if unit != null:
		_hold(out, _show_person.bind(unit.id, int(unit.star)))
		var face := Kit.picture(hub.art.frame("%s_blue" % Canon.archetype(unit.id).art.sprite, "idle"), Vector2.ZERO, false, true)
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.offset_bottom = -4
		out.add_child(face)
		if unit.star > 1:
			var stars := Kit.label("★".repeat(unit.star), 13, Kit.GOLD)
			stars.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			stars.offset_top = -19
			stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			out.add_child(stars)
	return out

func _shop_card(index: int) -> Control:
	var id := str(run.shop[index])
	var out := Button.new()
	out.name = "Shop%d" % index
	out.focus_mode = Control.FOCUS_NONE
	out.custom_minimum_size = Vector2(44, 112)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if id.is_empty():
		out.disabled = true
		out.add_theme_stylebox_override("disabled", Kit.box(Color(Kit.PANEL, 0.4), Color(Kit.LINE, 0.4), 12, 1, 0))
		return out
	var who := Canon.archetype(id)
	var cost := int(who.cost)
	var afford: bool = run.varos >= cost
	var pair: int = run._places_with(id, 1).size()
	for state in ["normal", "hover", "pressed"]:
		out.add_theme_stylebox_override(state, Kit.box(Kit.PANEL if state != "pressed" else Kit.RAISED, Kit.GOLD if pair >= 2 else Kit.COST[cost], 12, 3 if pair >= 1 else 2, 0))
	out.pressed.connect(func() -> void: _do({"a": "buy", "i": index}, "economy"))
	_hold(out, _show_person.bind(id, 1))
	out.clip_contents = true
	var face := Kit.picture(hub.art.texture(who.art.portrait), Vector2.ZERO, true)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 3
	face.offset_top = 3
	face.offset_right = -3
	face.offset_bottom = -32
	face.modulate = Color.WHITE if afford else Color(0.5, 0.5, 0.56)
	out.add_child(face)
	var price := Kit.label("$%d" % cost, 16, Kit.CREAM if afford else Color("ff8f86"), true)
	price.position = Vector2(6, 2)
	price.add_theme_constant_override("outline_size", 7)
	price.add_theme_color_override("font_outline_color", Kit.NIGHT)
	out.add_child(price)
	# How many of this person you already have: three of a kind join into one stronger person.
	if pair >= 1:
		var pips := Pips.new(mini(pair, 2))
		pips.name = "Pips"
		pips.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		pips.offset_left = -36
		pips.offset_right = -3
		pips.offset_top = 6
		pips.offset_bottom = 18
		out.add_child(pips)
	if pair >= 2:
		var join := Kit.panel(Kit.GOLD, Color.TRANSPARENT, 6, 1)
		join.name = "JoinHint"
		join.mouse_filter = Control.MOUSE_FILTER_IGNORE
		join.set_anchors_preset(Control.PRESET_TOP_WIDE)
		join.offset_left = 4
		join.offset_right = -4
		join.offset_top = 24
		join.offset_bottom = 42
		var words := Kit.label("+1 → ★★", 12, Kit.NIGHT, true)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		join.add_child(words)
		out.add_child(join)
		var pulse := out.create_tween().set_loops()
		pulse.tween_property(out, "self_modulate", Color(1.35, 1.25, 0.9), 0.45)
		pulse.tween_property(out, "self_modulate", Color.WHITE, 0.45)
	var groups := HBoxContainer.new()
	groups.add_theme_constant_override("separation", 1)
	groups.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	groups.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	groups.offset_right = -4
	groups.offset_top = -58
	groups.offset_bottom = -35
	groups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for group in [who["class"], who.faction]:
		groups.add_child(Kit.picture(hub.art.texture(Canon.trait_of(group).art.icon), Vector2(22, 22)))
	out.add_child(groups)
	var name_label := Kit.label(who.name, Kit.fit_words(tr(who.name), 62.0, 12), Kit.CREAM)
	name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name_label.offset_top = -31
	name_label.offset_left = 2
	name_label.offset_right = -2
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 2
	name_label.add_theme_constant_override("line_spacing", -5)
	out.add_child(name_label)
	return out

## First-time tips in the market: a pair waiting for a third, a group one person away.
func _shop_tips() -> void:
	if run.phase != "shop":
		return
	for id in run.shop:
		if not str(id).is_empty() and run._places_with(str(id), 1).size() >= 2:
			Tips.once(self, hub, "pl_pair", tr("You have two of %s. Hire one more and the three join into one stronger ★★.") % tr(Canon.archetype(str(id)).name), shop_row)
			return
	var counts: Dictionary = run.traits()
	for group in counts:
		var entry := Canon.trait_of(group)
		if int(entry.needs) > 1 and int(counts[group]) == int(entry.needs) - 1:
			Tips.once(self, hub, "pl_group", tr("One more of the %s on the street switches on their group bonus.") % tr(entry.name), trait_row)
			return

## Three of a kind just joined: their face jumps up with the new stars.
func _celebrate(id: String, star: int) -> void:
	var pop := Kit.column(0)
	pop.name = "Merged"
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pop.z_index = 40
	pop.alignment = BoxContainer.ALIGNMENT_CENTER
	var face := Kit.picture(hub.art.texture(Canon.archetype(id).art.portrait), Vector2(96, 120), true)
	pop.add_child(face)
	var stars := Kit.label("★".repeat(star), 34, Kit.GOLD, true)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.add_theme_constant_override("outline_size", 10)
	stars.add_theme_color_override("font_outline_color", Kit.NIGHT)
	pop.add_child(stars)
	var said := Canon.fresh(Canon.archetype(id), "merge")
	hub.say_line(said)
	var quote := Kit.paragraph("«%s»" % said, 15, Kit.CREAM)
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.add_theme_constant_override("outline_size", 8)
	quote.add_theme_color_override("font_outline_color", Kit.NIGHT)
	quote.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pop.add_child(quote)
	add_child(pop)
	pop.size = Vector2(220, 230)
	pop.position = arena.global_position - global_position + arena.size * 0.5 - pop.size * 0.5
	pop.pivot_offset = pop.size * 0.5
	pop.scale = Vector2(0.3, 0.3)
	var calm := bool(hub.profile.data.settings.get("reduced_motion", false))
	var tween := pop.create_tween()
	tween.tween_property(pop, "scale", Vector2.ONE, 0.01 if calm else 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.4)
	tween.tween_property(pop, "modulate:a", 0.0, 0.3)
	tween.tween_callback(pop.queue_free)

## Press and hold anything with a face to read who it is.
func _hold(target: Button, action: Callable) -> void:
	target.button_down.connect(func() -> void:
		hold_timer = 0.45
		hold_action = action)
	target.button_up.connect(func() -> void: hold_timer = -1.0)

func _do(action: Dictionary, cue: String) -> void:
	if hold_timer == -2.0:
		hold_timer = -1.0
		return
	var problem: String = run.act(action)
	if not problem.is_empty():
		hub.cue("order-reject")
		say(tr(problem))
		return
	hub.cue(cue)
	say("")
	if not run.last_events.is_empty():
		var merged: Dictionary = run.last_events[-1]
		run.last_events.clear()
		hub.cue("merge")
		say(tr("%s is now %s") % [tr(Canon.archetype(merged.id).name), "★".repeat(merged.star)])
		_celebrate(merged.id, int(merged.star))
	elif action.a == "buy":
		var bought: Array = run.bench.filter(func(unit: Variant) -> bool: return unit != null)
		if not bought.is_empty():
			turn += 1
			var line := Canon.fresh(Canon.archetype(bought[-1].id), "select")
			say("«%s»" % line)
			hub.say_line(line)
	if action.a != "buy" or not selected.is_empty() and run.at(selected).is_empty():
		selected = ""
	refresh()

func _tap_place(place: String) -> void:
	if fight != null or hold_timer == -2.0:
		hold_timer = -1.0
		return
	if selected.is_empty():
		if Run.is_place(place) and not run.at(place).is_empty():
			selected = place
			var who := Canon.archetype(run.at(place).id)
			say("%s: %s" % [tr(who.name), tr(who.plain)])
		elif place.contains(",") and not Run.is_place(place):
			_hold_place(place)
		refresh()
	elif place == selected:
		selected = ""
		say("")
		refresh()
	elif Run.is_place(place):
		_do({"a": "move", "from": selected, "to": place}, "order-confirm")
	else:
		say(tr("Your people stay on the blue half."))

func _hold_place(place: String) -> void:
	if Run.is_place(place) and not run.at(place).is_empty():
		_show_person(run.at(place).id, int(run.at(place).star))
		return
	for unit in run.rival.board:
		if "%d,%d" % [unit.col, unit.row] == place:
			_show_person(unit.id, int(unit.star), str(unit.get("boss", "")))

func _process(delta: float) -> void:
	if hold_timer > 0.0:
		hold_timer -= delta
		if hold_timer <= 0.0:
			hold_timer = -2.0
			hold_action.call()
	if fight == null or ending:
		return
	fight_clock += delta * float(hub.profile.data.settings.speed) * 1.25
	while fight_clock >= 0.05 and fight.winner == -1:
		fight_clock -= 0.05
		arena.remember()
		fight.step()
		turn += 1
		arena.show_events(turn)
		if fight.events.any(func(event: Dictionary) -> bool: return event.kind == "fall"):
			hub.cue("destruction")
	arena.blend = clampf(fight_clock / 0.05, 0.0, 1.0)
	if fight.winner != -1:
		ending = true
		refresh()
		# The rivals still standing take their cut of your deposit one at a time.
		var lost := fight_start_lives - run.lives
		for i in lost:
			get_tree().create_timer(0.45 + 0.35 * i).timeout.connect(func() -> void:
				deposit.move_to(fight_start_lives - i - 1)
				hub.cue("order-reject"))
		get_tree().create_timer(0.9 + 0.35 * lost).timeout.connect(_after_fight)

func _fight() -> void:
	if fight != null:
		hub.profile.set_setting("speed", 2 if int(hub.profile.data.settings.speed) == 1 else 1)
		refresh()
		return
	# The result is settled by the rules; the screen replays the same fight.
	var replay := run.make_battle()
	var before := int(run.lives)
	var problem: String = run.act({"a": "fight"})
	if not problem.is_empty():
		hub.cue("order-reject")
		say(tr(problem))
		return
	selected = ""
	fight_start_lives = before
	fight = replay
	fight_clock = 0.0
	ending = false
	arena.begin(fight)
	arena.show_events(0)
	hub.cue("threat")
	say(tr("Here we go. You just watch."))
	refresh()

func _after_fight() -> void:
	if fight == null:
		return
	fight = null
	arena.finish()
	if run.phase == "over":
		_show_end()
	else:
		_show_report()
	refresh()

func _show_report() -> void:
	var body := Kit.sheet(self, false, true)
	var won: bool = run.report.won
	hub.cue("result-win" if won else "result-loss")
	body.add_child(Kit.label("The block is yours!" if won else "They ran you off the block", 28, Kit.GREEN if won else Kit.CHILI, true))
	body.add_child(Kit.paragraph(tr("Nobody on their side is still standing.") if won else tr("You lose %d from your deposit: 1, plus 1 for each rival still standing.") % run.report.lost, 15, Kit.MUTED))
	for row in run.report.rows:
		var line := Kit.row()
		line.add_child(Kit.paragraph(row[0], 16))
		line.add_child(Kit.label("%+d" % int(row[1]), 18, Kit.GREEN if int(row[1]) > 0 else Color("ff8f86"), true))
		body.add_child(line)
	var sum := Kit.row()
	sum.add_child(Kit.paragraph("Varos for next round", 17, Kit.GOLD))
	sum.add_child(Kit.label("%+d" % int(run.report.total), 22, Kit.GOLD, true))
	body.add_child(sum)
	var next := Kit.button("Next round", "go", 22)
	next.name = "Next"
	next.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		var before: String = run.age().id
		run.act({"a": "next"})
		hub.cue("objective")
		say("")
		refresh()
		if run.age().id != before:
			_show_age()
		elif not str(run.rival.boss).is_empty():
			_show_person(run.rival.board[0].id, 1, run.rival.boss))
	body.add_child(next)

func _show_age() -> void:
	var age: Dictionary = run.age()
	var body := Kit.sheet(self, true, true)
	var view := Kit.picture(hub.art.texture(age.art.stage), Vector2(0, 170), true, true)
	body.add_child(view)
	body.add_child(Kit.label(age.name, 28, Kit.GOLD, true))
	body.add_child(Kit.paragraph(age.joke, 17))
	body.add_child(Kit.paragraph(age.plain, 15, Kit.MUTED))
	var go := Kit.button("Let's go", "go", 20)
	go.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		if not str(run.rival.boss).is_empty():
			_show_person(run.rival.board[0].id, 1, run.rival.boss))
	body.add_child(go)

func _show_end() -> void:
	var best := false
	if not reported:
		reported = true
		best = hub.report_finish(MODE, match_id, run.won, run.score(), run.recording(), online.get("daily", false))
	hub.cue("result-win" if run.won else "result-loss")
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.picture(hub.art.texture("prop_cdmx_cibeles" if run.won else Canon.data().ages[0].art.stage), Vector2(0, 96)))
	body.add_child(Kit.label("Cibeles is yours!" if run.won else "There goes the deposit", 30, Kit.GOLD if run.won else Kit.CHILI, true))
	body.add_child(Kit.paragraph("You beat the Developer. The building stays a building." if run.won else "Classic. Nobody has ever gotten one back." if run.lives <= 0 else "You made it to the Developer. He still has the permits.", 16, Kit.MUTED))
	body.add_child(Kit.label(tr("Score %d · rounds won %d of %d") % [run.score(), run.wins, Run.ROUNDS], 17, Kit.CREAM))
	if best:
		body.add_child(Kit.label("New best on this device", 15, Kit.GREEN))
	hub.reward_lines(body)
	if not online.is_empty():
		var status := Kit.paragraph("Checking your run with the neighborhood…", 14, Kit.MUTED)
		status.name = "Checked"
		body.add_child(status)
		_submit(status)
	var again := Kit.button("Another round of neighbors", "go", 20)
	again.name = "Again"
	again.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		if colonia().is_empty() or not neighbors.available():
			start(random_seed())
		else:
			begin(false))
	body.add_child(again)
	if neighbors.available():
		var links := Kit.row()
		var daily := Kit.button("Today's chamba", "plain", 15)
		daily.name = "Daily"
		daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		daily.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			begin(true))
		links.add_child(daily)
		var board := Kit.button("Neighborhood board", "plain", 15)
		board.name = "Board"
		board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		board.pressed.connect(show_board)
		links.add_child(board)
		body.add_child(links)
	var home := Kit.button("Back to the hub")
	home.pressed.connect(hub.show_home)
	body.add_child(home)

func _show_person(id: String, star: int, boss_id: String = "") -> void:
	var who := Canon.archetype(id)
	var boss: Dictionary = Canon.boss(boss_id) if not boss_id.is_empty() else {}
	var body := Kit.sheet(self)
	var top := Kit.row(14)
	body.add_child(top)
	top.add_child(Kit.picture(hub.art.texture(boss.art.portrait if not boss.is_empty() else who.art.portrait), Vector2(104, 139), true))
	var text := Kit.column(4)
	top.add_child(text)
	text.add_child(Kit.label(boss.name if not boss.is_empty() else who.name, 25, Kit.GOLD if not boss.is_empty() else Kit.CREAM, true))
	if boss.is_empty():
		text.add_child(Kit.label("%s  $%d" % ["★".repeat(star), int(who.cost)], 16, Kit.GOLD))
	text.add_child(Kit.paragraph(boss.plain if not boss.is_empty() else who.plain, 15))
	var health := Battle.star_scale(int(who.stats.health), star)
	var damage := Battle.star_scale(int(who.stats.damage), star)
	if not boss.is_empty():
		health = health * int(boss.health_percent) / 100
		damage = damage * int(boss.damage_percent) / 100
	body.add_child(Kit.label(tr("Health %d · Damage %d · Range %d") % [health, damage, int(who.stats.range)], 15, Kit.SKY))
	body.add_child(Kit.paragraph(boss.joke if not boss.is_empty() else who.joke, 15, Kit.MUTED))
	if boss.is_empty():
		for group in [who["class"], who.faction]:
			body.add_child(_trait_line(group))
	var ok := Kit.button("Got it")
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _trait_line(group: String) -> Control:
	var entry := Canon.trait_of(group)
	var line := Kit.row(10)
	line.add_child(Kit.picture(hub.art.texture(entry.art.icon), Vector2(34, 34)))
	var text := Kit.column(0)
	text.add_child(Kit.label(entry.name, 15, Kit.CREAM, true))
	text.add_child(Kit.paragraph(entry.plain, 13, Kit.MUTED))
	line.add_child(text)
	return line

func _show_trait(group: String) -> void:
	var entry := Canon.trait_of(group)
	var body := Kit.sheet(self)
	var top := Kit.row(12)
	body.add_child(top)
	top.add_child(Kit.picture(hub.art.texture(entry.art.icon), Vector2(54, 54)))
	var text := Kit.column(0)
	top.add_child(text)
	text.add_child(Kit.label(entry.name, 25, Kit.GOLD, true))
	text.add_child(Kit.paragraph(entry.plain, 15))
	body.add_child(Kit.paragraph(entry.joke, 14, Kit.MUTED))
	var faces := Kit.row(8)
	body.add_child(faces)
	for who in Canon.data().archetypes:
		if who["class"] == group or who.faction == group:
			var face := Kit.column(2)
			face.add_child(Kit.picture(hub.art.texture(who.art.portrait), Vector2(0, 100)))
			var name_label := Kit.label(who.name, Kit.fit_words(tr(who.name), 74.0, 12), Kit.CREAM if run.board().any(func(unit: Dictionary) -> bool: return unit.id == who.id) else Kit.MUTED)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			face.add_child(name_label)
			faces.add_child(face)
	var ok := Kit.button("Got it")
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _show_event() -> void:
	var entry := Canon.event(run.event_id)
	var body := Kit.sheet(self)
	body.add_child(Kit.label(entry.name, 25, Kit.GOLD, true))
	body.add_child(Kit.paragraph(entry.plain, 16))
	body.add_child(Kit.paragraph(entry.joke, 14, Kit.MUTED))
	body.add_child(Kit.paragraph("City events change every round and treat both sides the same.", 14, Kit.MUTED))
	var ok := Kit.button("Got it")
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

## Sends a finished online run to be re-simulated on the host; only checked runs rank.
func _submit(status: Label) -> void:
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/submit", {"mode": MODE, "install_id": hub.profile.data.install_id,
		"colonia": colonia(), "daily": online.get("daily", false), "day": online.get("day", ""), "recording": run.recording()})
	if not is_instance_valid(status):
		return
	if answer.get("status") == "verified" and answer.get("board") is Dictionary and answer.board.get("mine") is Dictionary:
		status.text = tr("Checked. #%d of %d in today's chamba.") % [int(answer.board.mine.rank), int(answer.board.players)]
		status.add_theme_color_override("font_color", Kit.GREEN)
		Neighborhood.result_lines(status, answer)
		hub.outbox.queue("board_viewed", "", "", false, MODE, "", "la_roma", -1, "", "result")
	elif answer.get("status") == "verified":
		status.text = tr("Checked. Your street is now someone else's neighbor.")
		status.add_theme_color_override("font_color", Kit.GREEN)
	if answer.get("status") == "verified" and answer.get("run_id") is String:
		_offer_share(status, neighbors.endpoint + "/v1/match/pocket/run/" + answer.run_id)
	elif answer.get("status") == "quarantined":
		status.text = tr("This run couldn't be checked, so it won't rank.")
	elif answer.get("reason") == "daily_mismatch":
		status.text = tr("Today's chamba changed while you played, so this one won't rank.")
	else:
		status.text = tr("Couldn't reach the neighborhood. This run stays on this device.")

## A checked run has a public page, round by round. Sharing it is the player's choice.
func _offer_share(status: Label, link: String) -> void:
	var share := Kit.button("Share this run", "plain", 15)
	share.name = "Share"
	share.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(link)
		if OS.has_feature("web"):
			JavaScriptBridge.eval("navigator.share && navigator.share({url: %s}).catch(function(){})" % JSON.stringify(link), true)
		share.text = tr("Link copied"))
	status.get_parent().add_child(share)
	status.get_parent().move_child(share, status.get_index() + 1)

func _notice(title: String, text: String) -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label(title, 24, Kit.CREAM, true))
	body.add_child(Kit.paragraph(text, 15, Kit.MUTED))
	var ok := Kit.button("OK", "go", 18)
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func pick_colonia(done: Callable) -> void:
	Neighborhood.pick_colonia(self, hub, done)

func show_board() -> void:
	Neighborhood.show_board(self, hub, neighbors, MODE, "Today's chamba · %d players. Only checked runs count.", "Nobody has played today's chamba yet. You could be first.")

func show_help() -> void:
	var body := Kit.help_sheet(self, "How the block works", _help_seen)
	var art: RefCounted = hub.art
	var taquero: Texture2D = art.frame("unit_canon_taquero_blue", "idle")
	body.add_child(HowTo.strip([
		{"pics": [art.texture("card_taquero"), "$"], "title": "Hire at the stalls", "line": "Tap a face at the bottom to hire them. Varos come back every round."},
		{"pics": ["3×", taquero, "→", "★★"], "title": "Three join into one", "line": "Three of the same person become one stronger ★★. Gold dots count how many you have."},
		{"pics": [art.frame("unit_canon_mirrey_blue", "idle"), "↑", art.frame("unit_canon_godin_blue", "idle")], "title": "Place them on the blue half", "line": "Sturdy people in front, ranged people behind."},
		{"pics": [art.texture("trait_activista"), "2", art.texture("trait_godin")], "title": "Groups give bonuses", "line": "Two different people from one group switch on its bonus. Win six rounds."}]))
	body.add_child(Kit.label("Every round, ask yourself", 16, Kit.CREAM, true))
	for question in [["1", "Buy or save? Three of a kind beats three strangers."],
		["2", "Who goes in front? Look at the rival's front row before you place."],
		["3", "Which group? Pick one and stick with it."]]:
		var line := Kit.row(10)
		var mark := Kit.label(question[0], 18, Kit.GOLD, true)
		mark.custom_minimum_size.x = 18
		mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(mark)
		line.add_child(Kit.paragraph(question[1], 14))
		body.add_child(line)
	HowTo.more(body, ["Hire people at the stalls below. Three of the same become one stronger person.",
		"Tap someone, then tap a spot on the blue half. Sturdy people in front, ranged ones behind.",
		"Two different people from the same group switch on that group's bonus.",
		"Win six rounds. Losing costs you part of your deposit.",
		"Press and hold anyone to read who they are."])
	var ok := Kit.button("Open the market", "go", 20)
	ok.name = "HelpDone"
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _help_seen() -> void:
	hub.profile.data.modes[MODE].seen_help = true
	hub.profile.save()

func _leave() -> void:
	if run.phase == "over" or run.actions.is_empty():
		hub.show_home()
		return
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Leave this run?", 25, Kit.CREAM, true))
	body.add_child(Kit.paragraph("The run ends here and won't count as finished.", 15, Kit.MUTED))
	var leave := Kit.button("Leave", "go", 18)
	leave.pressed.connect(hub.show_home)
	body.add_child(leave)
	var stay := Kit.button("Keep playing")
	stay.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(stay)
