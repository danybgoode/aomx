extends Control
## Hora Pico on screen: pick a street, hold the corners, watch the wave, take a card.

const Kit = preload("res://pocket/kit.gd")
const HowTo = preload("res://pocket/howto.gd")
const Tips = preload("res://pocket/tips.gd")
const Run = preload("res://pocket/hora_pico/run.gd")
const Field = preload("res://pocket/hora_pico/field.gd")
const Wave = preload("res://pocket/hora_pico/wave.gd")
const Meter = preload("res://pocket/meter.gd")
const SoundButton = preload("res://pocket/sound_button.gd")
const Neighbors = preload("res://pocket/neighbors.gd")
const Neighborhood = preload("res://pocket/neighborhood.gd")
const Band = preload("res://pocket/band.gd")
const MODE := "hora_pico"
## The match screen is fixed strips around the board (slice 23): the header, the status row
## and the dock never change height, whatever they show, so the board keeps one size and one
## place for the whole run. Slice 24 made the strips slim so the board gets most of the
## phone: the event is a chip beside patience and hiring lives in a bar that's always there.
const STATUS_H := 32.0
const TICKER_H := 60.0
const CARD_H := 72.0
const BUTTON_H := 60.0
const DOCK_H := TICKER_H + 6.0 + CARD_H + 6.0 + BUTTON_H
const BUILD_HINT := "Pick a neighbor below, then tap a glowing corner."
const TICK := 0.1

var hub: Control
var run: Run
var match_id := ""
var wave: RefCounted
var wave_clock := 0.0
var reported := false
var ending := false

var wave_label: Label
var street_label: Label
var lives_label: Label
var patience: Meter
var varos_shown := 0 # Varos on screen while a wave plays
var wave_start_lives := 0
var wave_start_varos := 0
var varos_label: Label
var event_icon: TextureRect
var event_name: Label
var event_rule_text := ""
var event_chip: PanelContainer
var status_row: Band
var field: Field
var go_button: Button
var early_button: Button
var bottom_row: Control
var dock: Band
## The ticker over the hire bar: one thing at a time, tap to read more.
var ticker: PanelContainer
var ticker_icon: TextureRect
var ticker_title: Label
var hint: Label # the ticker's text
var ticker_more := ""
var message := "" # the last thing said, shown when there's no pick or visitor
## Slice 19: a visitor's offer (tamales, a honk), now a button on the ticker.
var visitor_deal: Button
## Slice 24: the hire bar, always in view. `pick` is the neighbor chosen in it.
var hire_bar: HBoxContainer
var pick := ""
var pick_warning := ""
## Slice 25: neighbors hired while the wave is on, {"tick", "slot", "id"}; the wave is
## settled with them when it ends, and the rules replay each one at its tick.
var live_hires: Array = []
var live_spent := 0
var wave_early := false
var neighbors: Neighbors
## Set when the run is today's rush hour from the pocket service: {"daily", "day"}.
var online: Dictionary = {}

func _ready() -> void:
	# Ilustrado CDMX (slice 28): Hora Pico's own look, switched in Settings; only while Hora Pico is open.
	hub.art.ilustrado = bool(hub.profile.data.settings.get("ilustrado", false))
	hub.art.aliases.clear()
	_build()
	neighbors = Neighbors.new()
	add_child(neighbors)
	pick_street()
	if not hub.profile.data.modes[MODE].seen_help:
		show_help()

func _exit_tree() -> void:
	hub.art.ilustrado = false

static func random_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 2147483645) + 1

func start(seed: int, map_id: String, meta: Dictionary = {}) -> void:
	# Today's rush hour is always Normal, so everyone on the board played the same street.
	clear_pick()
	run = Run.new(seed, map_id, 1 if meta.get("daily", false) else chosen_level())
	online = meta
	field.set_run(run)
	field.finish()
	patience.reset(run.lives)
	wave = null
	reported = false
	ending = false
	match_id = hub.report_start(MODE)
	say(tr(BUILD_HINT))
	refresh()
	_pick_trique()

## Before the first wave: one of two things you brought from the last move.
func _pick_trique() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("What did you bring?", 25, Kit.GOLD, true))
	body.add_child(Kit.paragraph("Pick one trique, odds and ends from your last move. A run is all ten waves on this street, and what you pick stays with you until the end.", 14, Kit.MUTED))
	for i in run.kit.size():
		var entry := Run.card(run.kit[i])
		var pick := _card_button(entry, "Kit%d" % i)
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			_do({"a": "pick", "i": i}, "objective"))
		body.add_child(pick)

func _card_button(entry: Dictionary, name: String) -> Button:
	var pick := Button.new()
	pick.name = name
	pick.custom_minimum_size.y = 96
	pick.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		pick.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if state == "pressed" else Kit.PANEL, Kit.GOLD, 12, 2, 0))
	var line := Kit.row(10)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 10
	line.offset_right = -10
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pick.add_child(line)
	line.add_child(_card_face(entry))
	var text := Kit.column(1)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(text)
	var lasts := duration(entry)
	var badge := Kit.label(tr(lasts[0]), 11, lasts[1], true)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(badge)
	text.add_child(Kit.label(entry.name, 18, Kit.GOLD, true))
	for effect in entry.effects:
		var chip := Kit.label(effect_line(effect), 14, Kit.CREAM, false)
		chip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		text.add_child(chip)
	var plain := Kit.label(entry.plain, 12, Kit.MUTED)
	plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(plain)
	for node in text.get_children():
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A button doesn't size to what's inside it; grow with the wrapped text instead.
	text.minimum_size_changed.connect(func() -> void:
		pick.custom_minimum_size.y = maxf(96.0, text.get_combined_minimum_size().y + 16.0))
	return pick

## How long a card or trique works: [label, color].
static func duration(entry: Dictionary) -> Array:
	var kinds: Array = entry.effects.map(func(effect: Dictionary) -> String: return str(effect.kind))
	if "event" in kinds:
		return ["NEXT WAVE ONLY", Kit.SKY]
	if kinds.all(func(kind: String) -> bool: return kind in ["varos", "lives"]):
		return ["RIGHT NOW", Kit.GREEN]
	return ["WHOLE RUN · ALL 10 WAVES", Kit.GOLD]

## The face of a card: who it touches, so nobody has to read the rule to know.
func _card_face(entry: Dictionary) -> Control:
	var effect: Dictionary = entry.effects[0]
	var texture: Texture2D = null
	var mark := ""
	match str(effect.kind):
		"event": texture = hub.art.texture(Canon.event(str(effect.event)).art.icon)
		"slow": texture = hub.art.texture(Canon.archetype("asambleista").art.portrait)
		"buff": texture = hub.art.texture(Canon.archetype("barista").art.portrait)
		"varos", "bounty": mark = "$"
		"lives": mark = "♥"
		_:
			var target := str(effect.get("target", "all"))
			texture = hub.art.texture(Canon.archetype(target.trim_prefix("id:")).art.portrait if target.begins_with("id:") else "card_influencer")
	if texture != null:
		var face := Kit.picture(texture, Vector2(62, 78), true)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return face
	var holder := Kit.panel(Kit.NIGHT, Kit.LINE, 10, 0)
	holder.custom_minimum_size = Vector2(62, 78)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var big := Kit.label(mark, 38, Kit.GOLD if mark == "$" else Kit.CHILI, mark == "$")
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(big)
	return holder

## One effect as a stat line that names who it touches: "+30% damage · Taquero". Plain + and −:
## the Web build's fonts have no ▲ or ▼ (they showed as boxes).
func effect_line(effect: Dictionary) -> String:
	match str(effect.kind):
		"scale":
			var change := int(effect.percent) - 100
			return "%s%d%% %s · %s" % ["+" if change > 0 else "−", absi(change), _stat(str(effect.stat)), who(str(effect.get("target", "all")), str(effect.stat))]
		"add":
			return tr("+%d block of %s · %s") % [int(effect.amount), _stat(str(effect.stat)), who(str(effect.get("target", "all")), str(effect.stat))]
		"slow":
			return tr("+%d%% more slowing · Asambleísta marches") % int(effect.percent)
		"buff":
			return tr("+%d points of boost · Barista") % int(effect.percent)
		"varos":
			return tr("+%d Varos") % int(effect.amount)
		"lives":
			return tr("+%d patience for your flat") % int(effect.amount)
		"bounty":
			return tr("+%d Varo for every gentrifier sent home") % int(effect.amount)
		"event":
			var event := Canon.event(str(effect.event))
			return "%s: %s" % [tr(event.name), tr(event.plain)]
	return ""

func _stat(stat: String) -> String:
	match stat:
		"damage": return tr("damage")
		"attack_speed": return tr("attack speed")
		"move": return tr("walking speed")
		"health": return tr("health")
		"range": return tr("reach")
	return stat

## Whom a target means, by name.
func who(target: String, stat: String) -> String:
	if target.begins_with("id:"):
		return tr(Canon.archetype(target.trim_prefix("id:")).name)
	if target.begins_with("class:"):
		return tr(target.trim_prefix("class:").capitalize())
	return tr("Gentrifiers") if stat in ["move", "health", "armor"] else tr("All your neighbors")

## Today's rush hour: the same street, seed and triques for everyone, ranked by colonia.
func begin_daily() -> void:
	if Neighborhood.colonia(hub).is_empty():
		Neighborhood.pick_colonia(self, hub, begin_daily)
		return
	var wait := Kit.sheet(self, false, true)
	wait.add_child(Kit.label("Today's rush hour", 24, Kit.GOLD, true))
	wait.add_child(Kit.paragraph("Everyone gets the same street and the same waves today. Your best score counts.", 15, Kit.MUTED))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/start", {"mode": MODE, "install_id": hub.profile.data.install_id, "colonia": Neighborhood.colonia(hub), "daily": true})
	Kit.close_sheet(wait)
	if answer.get("ok") == true and (answer.get("seed") is float or answer.get("seed") is int) and answer.get("map") is String and not Run.map_of(answer.map).is_empty():
		start(int(answer.seed), answer.map, {"daily": true, "day": str(answer.get("day", ""))})
		return
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("The neighborhood didn't answer", 24, Kit.CREAM, true))
	body.add_child(Kit.paragraph("Today's rush hour needs a connection. Try again in a bit.", 15, Kit.MUTED))
	var ok := Kit.button("OK", "go", 18)
	ok.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		pick_street())
	body.add_child(ok)

func show_board() -> void:
	Neighborhood.show_board(self, hub, neighbors, MODE, "Today's rush hour · %d players. Only checked runs count.", "Nobody has played today's rush hour yet. You could be first.")

## Difficulty: Tranqui and Normal are open; win Normal to open Chilango, win Chilango
## to open Pesadilla de Renta. The choice is remembered.
func levels_won() -> Array:
	var value: Variant = hub.profile.data.extra.get("hora_pico_levels_won", [])
	return value if value is Array else []

func level_open(index: int) -> bool:
	return index <= 1 or (index - 1) in levels_won().map(func(v: Variant) -> int: return int(v))

func chosen_level() -> int:
	var value := int(hub.profile.data.extra.get("hora_pico_level", 1))
	return value if level_open(value) else 1

func _level_row() -> Control:
	var column := Kit.column(4)
	var line := Kit.row(4)
	column.add_child(line)
	var about := Kit.paragraph(Run.level_of(chosen_level()).plain, 12, Kit.MUTED)
	for i in Run.content().levels.size():
		var entry: Dictionary = Run.level_of(i)
		var chip := Kit.button(entry.name, "gold" if i == chosen_level() else "plain", 13)
		chip.name = "Level_" + str(entry.id)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size.y = 44
		chip.disabled = not level_open(i)
		chip.tooltip_text = entry.plain if level_open(i) else tr("Win the level before it to open %s") % tr(entry.name)
		chip.pressed.connect(func() -> void:
			hub.profile.data.extra.hora_pico_level = i
			hub.profile.save()
			for other in line.get_children():
				var mine: bool = other == chip
				other.add_theme_stylebox_override("normal", Kit.box(Kit.GOLD if mine else Kit.RAISED, Color(1, 1, 1, 0.12)))
				for state in ["font_color", "font_hover_color", "font_pressed_color"]:
					other.add_theme_color_override(state, Kit.NIGHT if mine else Kit.CREAM)
			about.text = tr(entry.plain))
		line.add_child(chip)
	column.add_child(about)
	return column

## Streets you have held, which open the next tier.
func held() -> Array:
	var value: Variant = hub.profile.data.extra.get("hora_pico_held", [])
	return value if value is Array else []

func tier_open(tier: int) -> bool:
	return tier <= 1 or held().any(func(id: Variant) -> bool: return int(Run.map_of(str(id)).get("tier", 1)) == tier - 1)

func _build() -> void:
	var page := Kit.column(6)
	page.name = "Page"
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_top = 8
	page.offset_bottom = -8
	add_child(page)
	# The board runs edge to edge (slice 26); the rows around it keep an 8 pt margin.
	var top := Kit.row(8)
	page.add_child(_inset(top))
	var back := Kit.button("‹", "plain", 24)
	back.custom_minimum_size = Vector2(46, 46)
	back.pressed.connect(_leave)
	top.add_child(back)
	var where := Kit.column(-3)
	where.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(where)
	wave_label = Kit.label("", 17, Kit.GOLD, true)
	wave_label.clip_text = true
	wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.add_child(wave_label)
	street_label = Kit.label("", 13, Kit.MUTED)
	street_label.clip_text = true
	street_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	street_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	street_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.add_child(street_label)
	varos_label = _counter(top, "$", Kit.GOLD)
	top.add_child(SoundButton.new(hub))
	var help := Kit.button("?", "plain", 20)
	help.name = "Help"
	help.custom_minimum_size = Vector2(Kit.TAP, 46)
	help.pressed.connect(show_help)
	top.add_child(help)
	# Patience and today's event share one slim row: the event is a chip, tap it for the rule.
	status_row = Band.new(STATUS_H)
	status_row.name = "Status"
	page.add_child(_inset(status_row))
	var status := Kit.row(6)
	status_row.add_child(status)
	patience = Meter.new("♥", Kit.CHILI)
	patience.name = "Patience"
	patience.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	patience.calm = bool(hub.profile.data.settings.get("reduced_motion", false))
	status.add_child(patience)
	lives_label = Label.new() # kept for older captures; the meter is what shows
	event_chip = Kit.panel(Kit.PANEL, Color(Kit.GOLD, 0.6), 10, 4)
	event_chip.name = "Event"
	event_chip.custom_minimum_size.x = 120
	event_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_chip.size_flags_stretch_ratio = 0.9
	event_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	event_chip.gui_input.connect(_tapped.bind(_show_event))
	status.add_child(event_chip)
	var chip_line := Kit.row(5)
	chip_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_chip.add_child(chip_line)
	event_icon = Kit.picture(null, Vector2(22, 22))
	event_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_line.add_child(event_icon)
	event_name = Kit.label("", 13, Kit.GOLD, true)
	event_name.clip_text = true
	event_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	event_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chip_line.add_child(event_name)
	# A drawn "i" badge: the Web build's fonts have no ⓘ glyph (it showed as a box).
	var more := Kit.panel(Color(Kit.MUTED, 0.0), Kit.MUTED, 9, 0)
	more.custom_minimum_size = Vector2(18, 18)
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var letter := Kit.label("i", 12, Kit.MUTED, true)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.add_child(letter)
	chip_line.add_child(more)
	field = Field.new()
	field.name = "Field"
	field.hub = hub
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 300
	field.slot_tapped.connect(_tap_slot)
	field.coin_landed.connect(_bump_varos)
	field.critter_tapped.connect(_befriend)
	page.add_child(field)
	dock = Band.new(DOCK_H)
	dock.name = "Dock"
	page.add_child(_inset(dock))
	var column := Kit.column(6)
	column.name = "DockColumn"
	dock.add_child(column)
	_build_ticker(column)
	_build_hire_bar(column)
	var buttons := Kit.row(8)
	buttons.name = "Buttons"
	bottom_row = buttons
	column.add_child(buttons)
	# Both buttons cut their own text rather than widen the page: a row wider than the phone
	# pushes every row above it off the right edge (owner's report, 2026-12-09).
	go_button = Kit.button("", "go", 21)
	go_button.clip_text = true
	go_button.custom_minimum_size = Vector2(0, BUTTON_H)
	go_button.name = "Go"
	go_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_button.size_flags_stretch_ratio = 1.6
	go_button.pressed.connect(_go)
	go_button.resized.connect(_fit_buttons)
	buttons.add_child(go_button)
	early_button = Kit.button("", "gold", 14)
	early_button.name = "Early"
	early_button.custom_minimum_size = Vector2(0, BUTTON_H)
	early_button.clip_text = true
	early_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	early_button.pressed.connect(func() -> void: _go(true))
	buttons.add_child(early_button)

## A row of the match screen with the 8 pt side margin the edge-to-edge board doesn't have.
static func _inset(row: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(row)
	return margin

## One line over the hire bar says what matters now: the neighbor you picked, what went
## wrong, who's coming this wave (with their offer), or what to do next. Tap it to read more.
func _build_ticker(parent: Control) -> void:
	ticker = Kit.panel(Kit.PANEL, Kit.LINE, 12, 5)
	ticker.name = "Ticker"
	ticker.custom_minimum_size.y = TICKER_H
	ticker.mouse_filter = Control.MOUSE_FILTER_STOP
	ticker.gui_input.connect(_tapped.bind(_show_ticker))
	parent.add_child(ticker)
	var line := Kit.row(8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticker.add_child(line)
	ticker_icon = Kit.picture(null, Vector2(30, 30))
	ticker_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticker_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(ticker_icon)
	var words := Kit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	ticker_title = Kit.label("", 14, Kit.GOLD, true)
	ticker_title.clip_text = true
	ticker_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ticker_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(ticker_title)
	hint = _clamped(Kit.paragraph("", 12, Kit.CREAM), 2)
	hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(hint)
	visitor_deal = Kit.button("", "gold", 12)
	visitor_deal.name = "Deal"
	visitor_deal.clip_text = true
	visitor_deal.custom_minimum_size = Vector2(112, Kit.TAP)
	visitor_deal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visitor_deal.pressed.connect(func() -> void: _do({"a": "deal"}, "economy"))
	line.add_child(visitor_deal)

## The neighbors you can hire, always in view like seed packets: pick one, then a corner.
func _build_hire_bar(parent: Control) -> void:
	hire_bar = Kit.row(6)
	hire_bar.name = "HireBar"
	hire_bar.custom_minimum_size.y = CARD_H
	parent.add_child(hire_bar)
	for entry in Run.content().defenders:
		var id := str(entry.id)
		var who := Canon.archetype(id)
		var card := Button.new()
		card.name = "Hire_" + id
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(0, CARD_H)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.set_meta("id", id)
		var inner := Kit.column(1)
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		for side in ["left", "top", "right", "bottom"]:
			inner.set("offset_" + side, 3.0 if side in ["left", "top"] else -3.0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(inner)
		var face := Kit.framed_picture(hub.art.texture(who.art.portrait), Vector2(0, 40), 9)
		face.name = "Face"
		face.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inner.add_child(face)
		var name_label := Kit.label("", 11, Kit.CREAM, true)
		name_label.name = "Name"
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.set_meta("short", tr(who.name).get_slice(" de ", 0))
		inner.add_child(name_label)
		# The price as a little sticker on the card's corner.
		var tag := Kit.panel(Kit.GOLD, Color(0, 0, 0, 0.25), 9, 0)
		tag.name = "Tag"
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		tag.offset_left = -34
		tag.offset_right = -2
		tag.offset_top = 2
		tag.offset_bottom = 20
		var amount := Kit.label("$%d" % int(entry.price), 12, Kit.NIGHT, true)
		amount.name = "Amount"
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(amount)
		card.add_child(tag)
		card.pressed.connect(func() -> void: _card_tap(id))
		hire_bar.add_child(card)

## A wrapped label that stops at `lines` lines with an ellipsis, so it can't grow its strip.
static func _clamped(words: Label, lines: int) -> Label:
	words.max_lines_visible = lines
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return words

## A tap (mouse or finger, on release) on a panel that acts like a button.
func _tapped(event: InputEvent, then: Callable) -> void:
	var up: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)
	if up:
		accept_event()
		then.call()

func _show_event() -> void:
	if run == null or event_name.text.is_empty():
		return
	_read_more(event_icon.texture, event_name.text, event_rule_text)

func _show_ticker() -> void:
	if ticker_title.text.is_empty() and hint.text.is_empty():
		return
	_read_more(ticker_icon.texture, ticker_title.text, ticker_more if not ticker_more.is_empty() else hint.text)

func _read_more(icon: Texture2D, title: String, text: String) -> void:
	var body := Kit.sheet(self)
	var line := Kit.row(10)
	if icon != null:
		line.add_child(Kit.picture(icon, Vector2(48, 48)))
	var heading := Kit.label(title, 22, Kit.GOLD, true)
	heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(heading)
	body.add_child(line)
	var rule := Kit.paragraph(text, 16)
	rule.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(rule)

## Tapped a critter on the street: they're your friend now, and in your Collection.
func _befriend(id: String) -> void:
	var friends: Dictionary = hub.profile.data.extra.get("bichos", {})
	var first := not friends.has(id)
	friends[id] = int(friends.get(id, 0)) + 1
	hub.profile.data.extra.bichos = friends
	hub.profile.save()
	hub.cue("objective" if first else "coin")
	var name := tr(Run.critter_of(id).name)
	field.cheer(tr("New friend: %s!") % name if first else tr("%s ×%d") % [name, int(friends[id])])

## A coin from an eviction reached the counter: it bumps.
func _bump_varos() -> void:
	if bool(hub.profile.data.settings.get("reduced_motion", false)):
		return
	var badge: Control = varos_label.get_parent().get_parent()
	badge.pivot_offset = badge.size * 0.5
	var bump := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	badge.scale = Vector2(1.14, 1.14)
	bump.tween_property(badge, "scale", Vector2.ONE, 0.2)

func _counter(parent: Control, mark: String, color: Color) -> Label:
	var badge := Kit.panel(Kit.PANEL, Kit.LINE, 12, 6)
	badge.custom_minimum_size = Vector2(62, 44)
	var line := Kit.row(5)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	badge.add_child(line)
	line.add_child(Kit.label(mark, 19, color, mark == "$"))
	var value := Kit.label("0", 20, Kit.CREAM, true)
	line.add_child(value)
	parent.add_child(badge)
	return value

## What the ticker says when nothing more pressing is on (a pick, a visitor).
func say(text: String) -> void:
	message = text
	_show_ticker_line()

func refresh() -> void:
	if run == null:
		return
	wave_label.text = tr("Wave %d of %d") % [run.wave, run.waves()]
	street_label.text = "%s · %s" % [tr(run.street().name), tr(Field.daytime_name(field.daytime()))]
	lives_label.text = str(run.lives)
	if wave == null:
		varos_label.text = str(run.varos)
		patience.move_to(run.lives)
	if not run.twist.is_empty():
		var twist := Run.twist_of(run.twist)
		event_icon.texture = hub.art.texture(twist.icon)
		event_name.text = tr(twist.name)
		event_rule_text = tr(twist.plain)
	elif run.event_id.is_empty():
		event_icon.texture = hub.art.texture("event_hora_pico")
		event_name.text = tr("A normal afternoon")
		event_rule_text = tr("Nothing special. Just the usual gentrifiers.")
	else:
		var entry := Canon.event(run.event_id)
		event_icon.texture = hub.art.texture(entry.art.icon)
		event_name.text = tr(entry.name)
		event_rule_text = tr(entry.plain)
	if wave != null:
		go_button.text = tr("Speed ×%d") % int(hub.profile.data.settings.speed)
	elif run.phase == "build":
		go_button.text = tr("Here they come: wave %d") % run.wave
		_build_tips()
	go_button.disabled = wave == null and run.phase != "build"
	early_button.visible = wave == null and run.phase == "build" and run.can_call_early()
	early_button.text = tr("Two waves!\n+$%d · +%d%% score") % [int(Run.content().early.varos), int(Run.content().early.streak_percent)]
	_style_cards()
	_show_ticker_line()
	_fit_buttons.call_deferred()
	field.queue_redraw()

## Fills the ticker: the pick first, then a visitor before their wave, then the last message.
func _show_ticker_line() -> void:
	if ticker == null or run == null:
		return
	_fill_ticker()
	ticker_icon.visible = ticker_icon.texture != null
	# A title leaves room for one line of text; without one the text gets two.
	ticker_title.visible = not ticker_title.text.is_empty()
	hint.max_lines_visible = 1 if ticker_title.visible else 2

func _fill_ticker() -> void:
	visitor_deal.visible = false
	ticker_more = ""
	ticker.add_theme_stylebox_override("panel", Kit.box(Kit.PANEL, Kit.LINE, 12, 1, 5))
	if not pick.is_empty():
		var who := Canon.archetype(pick)
		var entry := Run.defender(pick)
		var stats: Dictionary = who.stats
		var role: String = {"splash": tr("Splash"), "slow": tr("Slows"), "intercept": tr("Quick"), "ranged": tr("Long reach"), "buff": tr("Helper")}.get(Wave._verb(pick), "")
		ticker_icon.texture = hub.art.texture(who.art.portrait)
		ticker_title.text = "%s · $%d" % [tr(who.name), int(entry.price)]
		hint.text = pick_warning if not pick_warning.is_empty() else " · ".join([role, tr("Reach %s") % _rank(clampi(int(stats.range), 1, 3)), tr("Hit %s") % _rank(1 if int(stats.damage) < 30 else 2 if int(stats.damage) < 50 else 3), tr("Speed %s") % _rank(3 if int(stats.attack_ms) <= 800 else 2 if int(stats.attack_ms) <= 1000 else 1)])
		ticker_more = tr(entry.plain) + "\n\n" + hint.text
		ticker.add_theme_stylebox_override("panel", Kit.box(Kit.RAISED, Kit.GOLD, 12, 2, 5))
		return
	if wave == null and run.phase == "build" and not run.actor.is_empty() and (message.is_empty() or message == tr(BUILD_HINT)):
		var who := Run.actor_of(run.actor)
		var offer: Dictionary = who.get("offer", {})
		var art_id := "actor_" + ("pesero" if run.actor == "micro" else run.actor)
		ticker_icon.texture = hub.art.texture(art_id) if hub.art.is_maqueta(art_id) else hub.art.texture("event_hora_pico")
		ticker_title.text = tr("Coming this wave: %s") % tr(who.name)
		hint.text = tr(offer.plain) if run.deal and not offer.is_empty() else tr(who.plain)
		ticker.add_theme_stylebox_override("panel", Kit.box(Kit.PANEL, Color(Kit.SKY, 0.6), 12, 1, 5))
		if not offer.is_empty():
			var cost := int(offer.cost)
			visitor_deal.visible = true
			visitor_deal.text = tr("Done ✓") if run.deal else (tr(offer.label) + (" · $%d" % cost if cost > 0 else ""))
			_fit(visitor_deal, 12)
			visitor_deal.disabled = run.deal or run.varos < cost
			ticker_more = hint.text + "\n\n" + tr(offer.plain)
		return
	ticker_icon.texture = null
	ticker_title.text = ""
	hint.text = message if not message.is_empty() else (tr(BUILD_HINT) if _can_hire() else "")

## Long button text gets a smaller font instead of being cut off (or widening the screen).
func _fit_buttons() -> void:
	if go_button == null or early_button == null:
		return # still building the screen
	_fit(go_button, 21)
	if early_button.visible:
		_fit(early_button, 14) # two lines at 14 fit the button row on every phone

static func _fit(button: Button, largest: int) -> void:
	var font: Font = button.get_theme_font("font")
	var box: StyleBox = button.get_theme_stylebox("normal")
	var room := button.size.x - (box.get_minimum_size().x if box != null else 20.0) - 6.0
	if font == null or room <= 0.0:
		return
	var size := largest
	while size > 11 and font.get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	button.add_theme_font_size_override("font_size", size)

## First-time tips between waves: a boss coming, an upgrade you can afford.
func _build_tips() -> void:
	if run.spawns().any(func(e: Dictionary) -> bool: return e.get("boss", false)):
		Tips.once(self, hub, "hp_boss", tr("A boss comes this wave, with lots of health. Slow them down and hit hard."), go_button)
	elif run.towers.keys().any(func(slot: int) -> bool: return int(run.towers[slot].star) == 1 and run.varos >= run.upgrade_cost(slot)):
		Tips.once(self, hub, "hp_upgrade", tr("You can afford an upgrade. Tap one of your neighbors: ★★ hits much harder."), field)

## Slice 24: hiring is two taps, like planting a seed packet. Pick a neighbor in the bar,
## then tap a glowing corner: they're hired. Or tap the corner first: the pick then shows
## on that corner with its reach, and a second tap (on the card or the corner) hires.
func _can_hire() -> bool:
	return run != null and run.phase == "build" and not ending

## Varos you can spend right now: during a wave, what you started with plus what it has paid.
func funds() -> int:
	return wave_start_varos + int(wave.earned) - live_spent if wave != null else run.varos

func _tap_slot(slot: int) -> void:
	if not _can_hire():
		return
	if run.towers.has(slot) and wave != null:
		say(tr("Upgrades and send-homes wait until the wave ends."))
		return
	if field.boards_now().has(slot):
		hub.cue("order-reject")
		say(tr("A FOR SALE board took this corner. Send that Broker home, or wait a moment."))
		return
	if run.towers.has(slot):
		clear_pick()
		hub.cue("order-confirm")
		field.selected = slot
		_show_post(slot)
		return
	if not pick.is_empty() and (field.selected == -1 or field.selected == slot):
		_hire(slot)
		return
	hub.cue("order-confirm")
	field.selected = slot
	_preview()
	if pick.is_empty():
		say(tr("Who holds this corner? Pick a neighbor below."))
	refresh()

func _card_tap(id: String) -> void:
	if not _can_hire():
		hub.cue("order-reject")
		say(tr("Hire between waves."))
		return
	if pick == id:
		if field.selected >= 0 and not run.towers.has(field.selected):
			_hire(field.selected)
		else:
			clear_pick() # a second tap with no corner puts the card back
		return
	pick = id
	pick_warning = ""
	hub.cue("order-confirm")
	_preview()
	if field.selected < 0:
		message = tr(BUILD_HINT)
	refresh()

func _hire(slot: int) -> void:
	if field.boards_now().has(slot):
		hub.cue("order-reject")
		say(tr("A FOR SALE board took this corner. Send that Broker home, or wait a moment."))
		return
	var price := int(Run.defender(pick).price)
	if funds() < price:
		hub.cue("order-reject")
		pick_warning = tr("You need $%d more for this one.") % (price - funds())
		refresh()
		return
	var id := pick
	clear_pick()
	if wave == null:
		_do({"a": "build", "slot": slot, "id": id}, "construction")
		return
	# During a wave: they join before the next tick, here and when the rules replay it.
	live_hires.append({"tick": int(wave.tick), "slot": slot, "id": id})
	live_spent += price
	var at: Array = run.street().slots[slot]
	wave.hire({"slot": slot, "col": int(at[0]), "row": int(at[1]), "id": id, "star": 1})
	run.towers[slot] = {"id": id, "star": 1, "spent": price} # on the board until the wave settles
	varos_label.text = str(funds())
	hub.cue("construction")
	refresh()

## The pick, standing on the chosen corner with its reach, before it's hired.
func _preview() -> void:
	field.inviting = not pick.is_empty() and wave != null
	field.preview = {} if pick.is_empty() or field.selected < 0 else {"id": pick, "reach": reach_of(pick), "boost": float(Wave.BARISTA_REACH) / 1000.0 if pick == "barista" else 0.0}

func clear_pick() -> void:
	pick = ""
	pick_warning = ""
	if field != null:
		field.selected = -1
		field.preview = {}
		field.inviting = false
	if run != null:
		refresh()

## Cards dim when you can't pay or it isn't time to hire; the pick is outlined in gold and
## says what a second tap does, right under the thumb.
func _style_cards() -> void:
	for card in hire_bar.get_children():
		var id := str(card.get_meta("id"))
		var price := int(Run.defender(id).price)
		var mine := id == pick
		var afford := funds() >= price
		var open := _can_hire()
		var name_label: Label = card.find_child("Name", true, false)
		name_label.text = (tr("Hire!") if afford else tr("Need $%d more") % (price - funds())) if mine and field.selected >= 0 else str(name_label.get_meta("short"))
		name_label.add_theme_color_override("font_color", (Kit.GOLD if afford else Kit.CHILI) if mine else Kit.CREAM)
		card.find_child("Face", true, false).modulate = Color.WHITE if afford and open else Color(0.5, 0.52, 0.6)
		var tag: PanelContainer = card.find_child("Tag", true, false)
		tag.add_theme_stylebox_override("panel", Kit.box(Kit.GOLD if afford else Kit.RAISED, Color(0, 0, 0, 0.25), 9, 1, 0))
		(card.find_child("Amount", true, false) as Label).add_theme_color_override("font_color", Kit.NIGHT if afford else Kit.MUTED)
		for state in ["normal", "hover", "pressed", "disabled"]:
			card.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if mine or state == "pressed" else Kit.PANEL, Kit.GOLD if mine else Kit.LINE, 12, 3 if mine else 1, 0))

static func _rank(n: int) -> String:
	# These screens run without a system-font fallback on Web. Plain digits keep
	# the stat readable across browsers and installed PWAs.
	return "%d/3" % n

## How far a neighbor reaches from their corner, in tiles, with this run's cards and trique.
func reach_of(id: String) -> float:
	var reach := int(Canon.archetype(id).stats.range)
	for effect in run.effects():
		if effect.kind == "add" and effect.stat == "range" and effect.has("target") and Wave.matches(str(effect.target), id):
			reach += int(effect.amount)
	return float(maxi(1, reach)) + 0.5

func _show_post(slot: int) -> void:
	var tower: Dictionary = run.towers[slot]
	var who := Canon.archetype(tower.id)
	var body := Kit.sheet(self)
	body.get_meta("sheet").tree_exited.connect(func() -> void: field.selected = -1)
	var top := Kit.row(12)
	top.add_child(Kit.picture(hub.art.texture(who.art.portrait), Vector2(84, 112), true))
	var text := Kit.column(2)
	top.add_child(text)
	text.add_child(Kit.label(tr("%s %s") % [tr(who.name), "★".repeat(int(tower.star))], 22, Kit.CREAM, true))
	text.add_child(Kit.paragraph(Run.defender(tower.id).plain, 14))
	text.add_child(Kit.paragraph(who.joke, 13, Kit.MUTED))
	body.add_child(top)
	var line := Kit.row()
	var up := Kit.button(tr("Upgrade · $%d") % run.upgrade_cost(slot) if int(tower.star) < 3 else "Top level", "gold", 16)
	up.name = "Upgrade"
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up.disabled = int(tower.star) >= 3 or run.varos < run.upgrade_cost(slot)
	up.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		_do({"a": "up", "slot": slot}, "upgrade3" if int(tower.star) == 2 else "upgrade"))
	line.add_child(up)
	var sell := Kit.button(tr("Send home · +$%d") % run.refund(slot), "plain", 15)
	sell.name = "Sell"
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		_do({"a": "sell", "slot": slot}, "economy"))
	line.add_child(sell)
	body.add_child(line)

func _do(action: Dictionary, cue: String) -> void:
	var problem := run.act(action)
	field.selected = -1
	if problem.is_empty():
		hub.cue(cue)
		say("")
	else:
		hub.cue("order-reject")
		say(tr(problem))
	refresh()

func _go(early: bool = false) -> void:
	clear_pick()
	if wave != null:
		hub.profile.set_setting("speed", 2 if int(hub.profile.data.settings.speed) == 1 else 1)
		refresh()
		return
	if run.towers.is_empty():
		say(tr("Put someone on a corner first."))
		hub.cue("order-reject")
		return
	if early and not run.can_call_early():
		say(tr("Not this wave: a boss is coming."))
		return
	# The screen plays the wave and you can hire while it's on (slice 25). When it ends,
	# the rules settle it with those hires at their ticks, and get the same result.
	var replay := run.make_wave(early)
	wave_start_lives = run.lives
	wave_start_varos = run.wave_funds()
	wave_early = early
	live_hires = []
	live_spent = 0
	wave = replay
	wave_clock = 0.0
	ending = false
	field.begin(wave)
	field.shown_lives = wave_start_lives
	hub.cue("threat")
	say(tr("Rush hour! You can still hire: pick a neighbor, tap a corner."))
	refresh()

func _process(delta: float) -> void:
	if wave == null or ending:
		return
	if field.hitstop > 0.0:
		return # a beat of stillness on the biggest hits
	wave_clock += delta * float(hub.profile.data.settings.speed) * 1.5
	while wave_clock >= TICK and not wave.done:
		wave_clock -= TICK
		field.remember()
		wave.step()
		field.show_events()
		if wave.events.any(func(event: Dictionary) -> bool: return event.kind == "leak"):
			hub.cue("leak")
			patience.move_to(wave_start_lives + int(wave.healed) - int(wave.leaked))
			field.shown_lives = wave_start_lives + int(wave.healed) - int(wave.leaked)
			Tips.once(self, hub, "hp_leak", tr("That one got in: −1 patience. Put someone on a corner close to your flat."), patience)
		if wave.events.any(func(event: Dictionary) -> bool: return event.kind == "critter"):
			# A critter can give patience back (the Ajolote) or a Varo (the Ardilla).
			patience.move_to(wave_start_lives + int(wave.healed) - int(wave.leaked))
			field.shown_lives = wave_start_lives + int(wave.healed) - int(wave.leaked)
			varos_label.text = str(funds())
		if wave.events.any(func(event: Dictionary) -> bool: return event.kind == "evicted"):
			hub.cue("coin")
			varos_label.text = str(funds())
			_style_cards() # a coin can make someone affordable
	field.blend = clampf(wave_clock / TICK, 0.0, 1.0)
	if wave.done:
		ending = true
		get_tree().create_timer(0.7).timeout.connect(_after_wave)

func _after_wave() -> void:
	if wave == null:
		return
	clear_pick()
	for hire in live_hires:
		run.towers.erase(int(hire.slot)) # the rules put them back as they settle the wave
	var action := {"a": "wave"}
	if wave_early:
		action.early = true
	if not live_hires.is_empty():
		action.hires = live_hires.duplicate(true)
	var problem := run.act(action)
	if not problem.is_empty() or int(run.report.get("ticks", -1)) != int(wave.tick):
		push_error("Hora Pico: the settled wave differs from the one on screen: %s" % problem)
	live_hires = []
	live_spent = 0
	ending = false
	wave = null
	field.finish()
	refresh()
	if run.phase == "over":
		_show_end()
	else:
		_show_cards()

## After every wave: how it went, then one card of three.
func _show_cards() -> void:
	var body := Kit.sheet(self, false, true)
	var report: Dictionary = run.report
	body.add_child(Kit.label(tr("Waves %d and %d held") % [int(report.wave), int(report.to)] if report.get("early", false) else tr("Wave %d held") % int(report.wave), 27, Kit.GREEN, true))
	var tally := tr("%d sent home · %d got through · +$%d") % [int(report.evicted), int(report.leaked), int(report.earned)]
	body.add_child(Kit.label(tally, 15, Kit.CREAM))
	body.add_child(Kit.paragraph("Pick one card. Cards stack: each one stays for the rest of the run unless it says otherwise.", 14, Kit.MUTED))
	for i in run.offer.size():
		var entry := Run.card(run.offer[i])
		var pick := _card_button(entry, "Card%d" % i)
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			_do({"a": "card", "i": i}, "objective")
			say(tr("Wave %d is coming. Get ready.") % run.wave))
		body.add_child(pick)

func _show_end() -> void:
	var best := false
	if not reported:
		reported = true
		best = hub.report_finish(MODE, match_id, run.won, run.score(), run.recording(), online.get("daily", false))
	hub.cue("result-win" if run.won else "result-loss")
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.picture(hub.art.texture("building_cdmx_housing" if run.won else "prop_barricade"), Vector2(0, 80)))
	body.add_child(Kit.label("Your flat is still yours!" if run.won else "They got the keys", 30, Kit.GOLD if run.won else Kit.CHILI, true))
	body.add_child(Kit.paragraph("Ten waves, and the building is still a building." if run.won else "Your patience ran out before the gentrifiers did.", 16, Kit.MUTED))
	body.add_child(Kit.label(tr("Score %d · waves held %d of %d") % [run.score(), run.cleared, run.waves()], 17, Kit.CREAM))
	var why := tr("%s ×%s") % [tr(Run.level_of(run.level).name), str(float(Run.level_of(run.level).score) / 100.0)]
	if run.punctual() > 0:
		why += " · " + tr("on time +%d%%") % run.punctual()
	var multiplier := Kit.label(why, 14, Kit.GOLD)
	multiplier.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(multiplier)
	if run.won and run.level not in levels_won().map(func(v: Variant) -> int: return int(v)):
		hub.profile.data.extra.hora_pico_levels_won = levels_won() + [run.level]
		hub.profile.save()
		if run.level + 1 < Run.content().levels.size():
			body.add_child(Kit.label(tr("%s is open") % tr(Run.level_of(run.level + 1).name), 15, Kit.GREEN))
	if best:
		body.add_child(Kit.label("New best on this device", 15, Kit.GREEN))
	if run.won and run.map_id not in held():
		hub.profile.data.extra.hora_pico_held = held() + [run.map_id]
		hub.profile.save()
		var next_tier := int(Run.map_of(run.map_id).get("tier", 1)) + 1
		if next_tier <= 3:
			body.add_child(Kit.label(tr("Tier %s streets are open") % ["I", "II", "III"][next_tier - 1], 15, Kit.GREEN))
	hub.reward_lines(body)
	if online.get("daily", false):
		var status := Kit.paragraph("Checking your run with the neighborhood…", 14, Kit.MUTED)
		status.name = "Checked"
		body.add_child(status)
		_submit(status)
		var board := Kit.button("Neighborhood board", "plain", 15)
		board.name = "Board"
		board.pressed.connect(show_board)
		body.add_child(board)
	var again := Kit.button("Another rush hour", "go", 20)
	again.name = "Again"
	again.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		pick_street())
	body.add_child(again)
	var home := Kit.button("Back to the hub")
	home.pressed.connect(hub.show_home)
	body.add_child(home)

func _submit(status: Label) -> void:
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/submit", {"mode": MODE, "install_id": hub.profile.data.install_id,
		"colonia": Neighborhood.colonia(hub), "daily": true, "day": online.get("day", ""), "recording": run.recording()})
	if not is_instance_valid(status):
		return
	if answer.get("status") == "verified" and answer.get("board") is Dictionary and answer.board.get("mine") is Dictionary:
		status.text = tr("Checked. #%d of %d in today's rush hour.") % [int(answer.board.mine.rank), int(answer.board.players)]
		status.add_theme_color_override("font_color", Kit.GREEN)
		Neighborhood.result_lines(status, answer)
		hub.outbox.queue("board_viewed", "", "", false, MODE, "", "la_roma", -1, "", "result")
	elif answer.get("status") == "quarantined":
		status.text = tr("This run couldn't be checked, so it won't rank.")
	elif answer.get("reason") == "daily_mismatch":
		status.text = tr("Today's rush hour changed while you played, so this one won't rank.")
	else:
		status.text = tr("Couldn't reach the neighborhood. This run stays on this device.")

## Every street by tier. Holding a street opens the next tier; today's rush hour is open to all.
func pick_street() -> void:
	var body := Kit.sheet(self, false, true)
	body.add_child(Kit.label("Which street do you defend?", 24, Kit.CREAM, true))
	if hub.online():
		var links := Kit.row()
		var daily := Kit.button("Today's rush hour", "go", 16)
		daily.name = "Daily"
		daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		daily.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			begin_daily())
		links.add_child(daily)
		var board := Kit.button("Board", "plain", 15)
		board.name = "Board"
		board.pressed.connect(show_board)
		links.add_child(board)
		body.add_child(links)
	body.add_child(_level_row())
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(380.0, size.y * 0.45)
	var list := Kit.column(8)
	scroll.add_child(list)
	body.add_child(scroll)
	var maps: Array = Run.content().maps
	for i in maps.size():
		var entry: Dictionary = maps[i]
		var tier := int(entry.get("tier", 1))
		var open := tier_open(tier)
		var pick := Kit.button("", "plain", 16)
		pick.name = "Street_" + str(entry.id)
		pick.custom_minimum_size.y = 62
		pick.disabled = not open
		var text := Kit.column(-2)
		text.set_anchors_preset(Control.PRESET_FULL_RECT)
		text.offset_left = 14
		text.offset_right = -14
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(text)
		var name_label := Kit.label(entry.name, 17, Kit.CREAM, true)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(name_label)
		var roman: String = ["I", "II", "III"][tier - 1]
		var note := tr("Tier %s") % roman + (" · " + tr("held") if str(entry.id) in held() else "")
		if not open:
			note = tr("Hold a tier %s street to open it") % ["I", "II", "III"][tier - 2]
		var tag := Kit.label(note, 13, [Kit.GREEN, Kit.GOLD, Kit.CHILI][tier - 1] if open else Kit.MUTED)
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		text.add_child(tag)
		pick.pressed.connect(func() -> void:
			Kit.close_sheet(body)
			start(random_seed(), str(entry.id)))
		list.add_child(pick)
	var home := Kit.button("Back to the hub")
	home.pressed.connect(hub.show_home)
	body.add_child(home)

func show_help() -> void:
	var body := Kit.help_sheet(self, "Defend your flat", _help_seen)
	var art: RefCounted = hub.art
	body.add_child(HowTo.strip([
		{"pics": [art.frame("unit_canon_taquero_blue", "idle"), "+", "★"], "title": "Hold a corner", "line": "Tap a glowing corner and hire a neighbor. Tap them again to upgrade, up to ★★★."},
		{"pics": [art.frame("unit_canon_influencer_red", "walk_a"), "›", art.texture("building_cdmx_housing")], "title": "They walk to your flat", "line": "Your neighbors send gentrifiers home. Each one who gets in costs ♥ patience."},
		{"pics": [art.texture("card_taquero"), "×10"], "title": "One card per wave", "line": "Cards stack and last the whole run: all ten waves on this street."},
		{"pics": [art.texture("card_casero"), art.texture("card_desarrollador")], "title": "Hold ten waves", "line": "Bosses come at waves 5 and 10. Keep some patience for them."}]))
	HowTo.more(body, ["Tap a glowing corner and pick a neighbor to hold it. Tap them again to upgrade.",
		"Gentrifiers walk the street toward your flat. Your neighbors send them home.",
		"Everyone who reaches the flat costs patience. Hold ten waves.",
		"After every wave, pick one card: a boost, Varos or a city event."])
	var ok := Kit.button("Hold the corner", "go", 20)
	ok.name = "HelpDone"
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _help_seen() -> void:
	hub.profile.data.modes[MODE].seen_help = true
	hub.profile.save()

func _leave() -> void:
	if run == null or run.phase == "over" or run.actions.is_empty():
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
