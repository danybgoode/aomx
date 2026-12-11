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
## The match screen is fixed strips around the board: the header, the event strip and the
## dock at the bottom never change height, whatever they show, so the board keeps one size
## and one place for the whole run (owner's iPhone report, 2026-12-10: the board zoomed
## every time the shelf opened or an event's text ran longer, and the shelf fell off the
## bottom). The dock holds the build controls or the hire shelf, one at a time.
const INFO_H := 86.0
const DOCK_H := 204.0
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
var event_rule: Label
var field: Field
var hint: Label
var go_button: Button
var early_button: Button
var bottom_row: Control
var info_band: Band
var dock: Band
var play_dock: VBoxContainer
## Slice 19: who's coming down the street this wave, and their offer (tamales, a honk).
var visitor: PanelContainer
var visitor_icon: TextureRect
var visitor_name: Label
var visitor_rule: Label
var visitor_deal: Button
## The hire shelf (slice 16): sticker cards under the board. The first tap shows that
## neighbor on the corner with their reach; a second tap on the same card hires them.
var shelf: PanelContainer
var shelf_slot := -1
var shelf_pick := ""
var shelf_title: Label
var shelf_about: Label
var shelf_chips: HFlowContainer
var shelf_cards: HBoxContainer
var neighbors: Neighbors
## Set when the run is today's rush hour from the pocket service: {"daily", "day"}.
var online: Dictionary = {}

func _ready() -> void:
	_build()
	neighbors = Neighbors.new()
	add_child(neighbors)
	pick_street()
	if not hub.profile.data.modes[MODE].seen_help:
		show_help()

static func random_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 2147483645) + 1

func start(seed: int, map_id: String, meta: Dictionary = {}) -> void:
	# Today's rush hour is always Normal, so everyone on the board played the same street.
	close_shelf()
	run = Run.new(seed, map_id, 1 if meta.get("daily", false) else chosen_level())
	online = meta
	field.set_run(run)
	field.finish()
	patience.reset(run.lives)
	wave = null
	reported = false
	ending = false
	match_id = hub.report_start(MODE)
	say(tr("Tap a glowing corner to put a neighbor there."))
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

## One effect as a stat line that names who it touches: "▲ 30% damage · Taquero".
func effect_line(effect: Dictionary) -> String:
	match str(effect.kind):
		"scale":
			var change := int(effect.percent) - 100
			return "%s %d%% %s · %s" % ["▲" if change > 0 else "▼", absi(change), _stat(str(effect.stat)), who(str(effect.get("target", "all")), str(effect.stat))]
		"add":
			return tr("+%d block of %s · %s") % [int(effect.amount), _stat(str(effect.stat)), who(str(effect.get("target", "all")), str(effect.stat))]
		"slow":
			return tr("▲ %d%% more slowing · Asambleísta marches") % int(effect.percent)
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
	patience = Meter.new("♥", Kit.CHILI)
	patience.name = "Patience"
	patience.calm = bool(hub.profile.data.settings.get("reduced_motion", false))
	page.add_child(patience)
	lives_label = Label.new() # kept for older captures; the meter is what shows
	info_band = Band.new(INFO_H)
	info_band.name = "Info"
	page.add_child(info_band)
	var event_panel := Kit.panel(Kit.PANEL, Color(Kit.GOLD, 0.5), 12, 6)
	event_panel.name = "Event"
	event_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	event_panel.gui_input.connect(_event_input)
	info_band.add_child(event_panel)
	var event_line := Kit.row(8)
	event_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_panel.add_child(event_line)
	event_icon = Kit.picture(null, Vector2(38, 38))
	event_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	event_line.add_child(event_icon)
	var event_text := Kit.column(-2)
	event_text.alignment = BoxContainer.ALIGNMENT_CENTER
	event_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_line.add_child(event_text)
	event_name = Kit.label("", 15, Kit.GOLD, true)
	event_name.clip_text = true
	event_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	event_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_text.add_child(event_name)
	event_rule = _clamped(Kit.paragraph("", 13), 2)
	event_text.add_child(event_rule)
	field = Field.new()
	field.name = "Field"
	field.hub = hub
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 260
	field.slot_tapped.connect(_tap_slot)
	field.coin_landed.connect(_bump_varos)
	field.critter_tapped.connect(_befriend)
	page.add_child(field)
	dock = Band.new(DOCK_H)
	dock.name = "Dock"
	page.add_child(dock)
	play_dock = Kit.column(6)
	play_dock.name = "PlayDock"
	play_dock.alignment = BoxContainer.ALIGNMENT_END
	dock.add_child(play_dock)
	visitor = Kit.panel(Kit.PANEL, Color(Kit.SKY, 0.5), 12, 6)
	visitor.name = "Visitor"
	visitor.visible = false
	play_dock.add_child(visitor)
	var visitor_line := Kit.row(8)
	visitor.add_child(visitor_line)
	visitor_icon = Kit.picture(null, Vector2(38, 38))
	visitor_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visitor_line.add_child(visitor_icon)
	var visitor_text := Kit.column(-2)
	visitor_text.alignment = BoxContainer.ALIGNMENT_CENTER
	visitor_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visitor_line.add_child(visitor_text)
	visitor_name = Kit.label("", 14, Kit.SKY, true)
	visitor_name.clip_text = true
	visitor_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	visitor_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	visitor_text.add_child(visitor_name)
	visitor_rule = _clamped(Kit.paragraph("", 12, Kit.MUTED), 2)
	visitor_rule.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	visitor_text.add_child(visitor_rule)
	visitor_deal = Kit.button("", "gold", 13)
	visitor_deal.name = "Deal"
	visitor_deal.clip_text = true
	visitor_deal.custom_minimum_size = Vector2(112, 48)
	visitor_deal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visitor_deal.pressed.connect(func() -> void: _do({"a": "deal"}, "economy"))
	visitor_line.add_child(visitor_deal)
	hint = _clamped(Kit.label("", 14, Kit.CREAM), 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_dock.add_child(hint)
	var buttons := Kit.row(8)
	buttons.name = "Buttons"
	bottom_row = buttons
	play_dock.add_child(buttons)
	# Both buttons cut their own text rather than widen the page: a row wider than the phone
	# pushes every row above it off the right edge (owner's report, 2026-12-09).
	go_button = Kit.button("", "go", 22)
	go_button.clip_text = true
	go_button.custom_minimum_size.x = 0
	go_button.name = "Go"
	go_button.custom_minimum_size.y = 56
	go_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_button.size_flags_stretch_ratio = 1.6
	go_button.pressed.connect(_go)
	go_button.resized.connect(_fit_buttons)
	buttons.add_child(go_button)
	early_button = Kit.button("", "gold", 15)
	early_button.name = "Early"
	early_button.custom_minimum_size = Vector2(0, 56)
	early_button.clip_text = true
	early_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	early_button.pressed.connect(func() -> void: _go(true))
	buttons.add_child(early_button)
	_build_shelf(dock)

## A wrapped label that stops at `lines` lines with an ellipsis, so it can't grow its strip.
static func _clamped(words: Label, lines: int) -> Label:
	words.max_lines_visible = lines
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return words

## The event strip shows two lines; a tap on it reads the whole rule.
func _event_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)
	if not tapped or event_name.text.is_empty():
		return
	accept_event()
	var body := Kit.sheet(self)
	var line := Kit.row(10)
	line.add_child(Kit.picture(event_icon.texture, Vector2(48, 48)))
	var title := Kit.label(event_name.text, 22, Kit.GOLD, true)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_child(title)
	body.add_child(line)
	var rule := Kit.paragraph(event_rule.text, 16)
	rule.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(rule)

## Before a wave with a visitor: who's coming, what they do, and their offer if they have one.
func _show_visitor() -> void:
	visitor.visible = wave == null and run.phase == "build" and not run.actor.is_empty()
	if not visitor.visible:
		return
	var who := Run.actor_of(run.actor)
	var offer: Dictionary = who.get("offer", {})
	var art_id := "actor_" + ("pesero" if run.actor == "micro" else run.actor)
	visitor_icon.texture = hub.art.texture(art_id) if hub.art.is_maqueta(art_id) else hub.art.texture("event_hora_pico")
	visitor_name.text = tr("Coming this wave: %s") % tr(who.name)
	visitor_rule.text = tr(offer.plain) if run.deal and not offer.is_empty() else tr(who.plain)
	visitor_deal.visible = not offer.is_empty()
	if offer.is_empty():
		return
	var cost := int(offer.cost)
	visitor_deal.text = tr("Done ✓") if run.deal else (tr(offer.label) + ("\n$%d" % cost if cost > 0 else ""))
	visitor_deal.disabled = run.deal or run.varos < cost
	visitor_deal.tooltip_text = tr(offer.plain)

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

func say(text: String) -> void:
	hint.text = text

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
		event_rule.text = tr(twist.plain)
	elif run.event_id.is_empty():
		event_icon.texture = hub.art.texture("event_hora_pico")
		event_name.text = tr("A normal afternoon")
		event_rule.text = tr("Nothing special. Just the usual gentrifiers.")
	else:
		var entry := Canon.event(run.event_id)
		event_icon.texture = hub.art.texture(entry.art.icon)
		event_name.text = tr(entry.name)
		event_rule.text = tr(entry.plain)
	if wave != null:
		go_button.text = tr("Speed ×%d") % int(hub.profile.data.settings.speed)
	elif run.phase == "build":
		go_button.text = tr("Here they come: wave %d") % run.wave
		_build_tips()
	go_button.disabled = wave == null and run.phase != "build"
	early_button.visible = wave == null and run.phase == "build" and run.can_call_early()
	_show_visitor()
	early_button.text = tr("Two waves!\n+$%d · +%d%% score") % [int(Run.content().early.varos), int(Run.content().early.streak_percent)]
	_fit_buttons.call_deferred()
	field.queue_redraw()

## Long button text gets a smaller font instead of being cut off (or widening the screen).
func _fit_buttons() -> void:
	if go_button == null or early_button == null:
		return # still building the screen
	_fit(go_button, 22)
	if early_button.visible:
		_fit(early_button, 15)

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

func _tap_slot(slot: int) -> void:
	if run.phase != "build" or wave != null:
		return
	field.selected = slot
	hub.cue("order-confirm")
	if run.towers.has(slot):
		close_shelf()
		field.selected = slot
		_show_post(slot)
	else:
		_show_hire(slot)

## Who can stand on this corner: the shelf opens under the board, which stays in view.
func _show_hire(slot: int) -> void:
	shelf_slot = slot
	field.selected = slot
	if not shelf.visible:
		shelf_pick = ""
		_fill_shelf()
		play_dock.visible = false
		shelf.visible = true
		if not bool(hub.profile.data.settings.get("reduced_motion", false)):
			# Pop up from the bottom edge. Scale, not position: the page's layout owns position.
			shelf.modulate.a = 0.0
			shelf.scale = Vector2(0.94, 0.94)
			(func() -> void:
				shelf.pivot_offset = Vector2(shelf.size.x * 0.5, shelf.size.y)
				var pop := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				pop.tween_property(shelf, "modulate:a", 1.0, 0.14)
				pop.tween_property(shelf, "scale", Vector2.ONE, 0.24)).call_deferred()
	_shelf_detail()

func close_shelf() -> void:
	if shelf == null or not shelf.visible:
		return
	shelf.visible = false
	play_dock.visible = true
	shelf_slot = -1
	shelf_pick = ""
	field.selected = -1
	field.preview = {}
	refresh()

func _build_shelf(page: Control) -> void:
	shelf = Kit.panel(Kit.PANEL, Kit.LINE, 16, 6)
	shelf.name = "Shelf"
	shelf.visible = false
	page.add_child(shelf)
	var column := Kit.column(4)
	shelf.add_child(column)
	var top := Kit.row(8)
	column.add_child(top)
	var words := Kit.column(0)
	top.add_child(words)
	shelf_title = Kit.label("", 17, Kit.GOLD, true)
	shelf_title.clip_text = true
	shelf_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	shelf_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(shelf_title)
	shelf_about = _clamped(Kit.paragraph("", 12, Kit.MUTED), 2)
	shelf_about.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(shelf_about)
	shelf_chips = HFlowContainer.new()
	shelf_chips.add_theme_constant_override("h_separation", 4)
	shelf_chips.add_theme_constant_override("v_separation", 4)
	shelf_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(shelf_chips)
	var close := Kit.button("✕", "plain", 17)
	close.name = "ShelfClose"
	close.custom_minimum_size = Vector2(Kit.TAP, Kit.TAP)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(close_shelf)
	top.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.name = "ShelfScroll"
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size.y = 88
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	shelf_cards = Kit.row(6)
	scroll.add_child(shelf_cards)

## One sticker card per neighbor, dimmed when you can't pay for them yet.
func _fill_shelf() -> void:
	for old in shelf_cards.get_children():
		old.free()
	for entry in Run.content().defenders:
		var id := str(entry.id)
		var who := Canon.archetype(id)
		var price := int(entry.price)
		var short := tr(who.name).get_slice(" de ", 0)
		var card := Button.new()
		card.name = "Hire_" + id
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(64, 86)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("id", id)
		var inner := Kit.column(3)
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		for side in ["left", "top", "right", "bottom"]:
			inner.set("offset_" + side, 4.0 if side in ["left", "top"] else -4.0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(inner)
		var face := Kit.framed_picture(hub.art.texture(who.art.portrait), Vector2(0, 52), 9)
		face.size_flags_vertical = Control.SIZE_EXPAND_FILL
		face.modulate = Color.WHITE if run.varos >= price else Color(0.5, 0.52, 0.6)
		inner.add_child(face)
		var name_label := Kit.label(short, 11, Kit.CREAM, true)
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.name = "Name"
		name_label.set_meta("short", short)
		inner.add_child(name_label)
		# The price as a little sticker on the card's corner.
		var tag := Kit.panel(Kit.GOLD if run.varos >= price else Kit.RAISED, Color(0, 0, 0, 0.25), 9, 0)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		tag.offset_left = -36
		tag.offset_right = -2
		tag.offset_top = 2
		tag.offset_bottom = 22
		var amount := Kit.label("$%d" % price, 13, Kit.NIGHT if run.varos >= price else Kit.MUTED, true)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(amount)
		card.add_child(tag)
		card.pressed.connect(func() -> void: _shelf_tap(id))
		shelf_cards.add_child(card)
	_shelf_style()

func _shelf_style() -> void:
	for card in shelf_cards.get_children():
		var mine: bool = str(card.get_meta("id")) == shelf_pick
		# The picked card says what a second tap does, right under the thumb.
		var name_label: Label = card.find_child("Name", true, false)
		var short := str(name_label.get_meta("short"))
		var price := int(Run.defender(str(card.get_meta("id"))).price)
		name_label.text = (tr("Hire!") if run.varos >= price else tr("Need $%d more") % (price - run.varos)) if mine else short
		name_label.add_theme_color_override("font_color", (Kit.GOLD if run.varos >= price else Kit.CHILI) if mine else Kit.CREAM)
		for state in ["normal", "hover", "pressed", "disabled"]:
			card.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if mine or state == "pressed" else Kit.PANEL, Kit.GOLD if mine else Kit.LINE, 12, 3 if mine else 1, 0))

## First tap: preview on the corner. Second tap on the same card: hire.
func _shelf_tap(id: String) -> void:
	if shelf_pick != id:
		shelf_pick = id
		hub.cue("order-confirm")
		_shelf_style()
		_shelf_detail()
		return
	var price := int(Run.defender(id).price)
	if run.varos < price:
		hub.cue("order-reject")
		_shelf_detail(tr("You need $%d more for this one.") % (price - run.varos))
		return
	var slot := shelf_slot
	close_shelf()
	_do({"a": "build", "slot": slot, "id": id}, "construction")

## The line above the cards: what to do, or who you're looking at and what they're good at.
func _shelf_detail(warning: String = "") -> void:
	for chip in shelf_chips.get_children():
		chip.free()
	if shelf_pick.is_empty():
		field.preview = {}
		shelf_title.text = tr("Who holds this corner?")
		shelf_about.text = tr("Tap a neighbor to see their reach on the street. Tap again to hire.")
		return
	var who := Canon.archetype(shelf_pick)
	var entry := Run.defender(shelf_pick)
	var price := int(entry.price)
	field.preview = {"id": shelf_pick, "reach": reach_of(shelf_pick), "boost": float(Wave.BARISTA_REACH) / 1000.0 if shelf_pick == "barista" else 0.0}
	shelf_title.text = "%s · $%d" % [tr(who.name), price]
	shelf_about.text = warning if not warning.is_empty() else tr(entry.plain)
	var role: String = {"splash": tr("Splash"), "slow": tr("Slows"), "intercept": tr("Quick"), "ranged": tr("Long reach"), "buff": tr("Helper")}.get(Wave._verb(shelf_pick), "")
	_chip(role, Kit.CHILI, Color.WHITE)
	var stats: Dictionary = who.stats
	_chip(tr("Reach %s") % _rank(clampi(int(stats.range), 1, 3)), Kit.RAISED, Kit.CREAM)
	_chip(tr("Hit %s") % _rank(1 if int(stats.damage) < 30 else 2 if int(stats.damage) < 50 else 3), Kit.RAISED, Kit.CREAM)
	_chip(tr("Speed %s") % _rank(3 if int(stats.attack_ms) <= 800 else 2 if int(stats.attack_ms) <= 1000 else 1), Kit.RAISED, Kit.CREAM)

func _chip(text: String, fill: Color, ink: Color) -> void:
	var chip := Kit.panel(fill, Color.TRANSPARENT, 6, 3)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := Kit.label(text, 10, ink, true)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chip.add_child(words)
	shelf_chips.add_child(chip)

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
	close_shelf()
	if wave != null:
		hub.profile.set_setting("speed", 2 if int(hub.profile.data.settings.speed) == 1 else 1)
		refresh()
		return
	if run.towers.is_empty():
		say(tr("Put someone on a corner first."))
		hub.cue("order-reject")
		return
	# The result is settled by the rules; the screen replays the same wave, and the
	# patience bar and Varos follow the replay hit by hit instead of jumping to the end.
	var replay := run.make_wave(early)
	wave_start_lives = run.lives
	wave_start_varos = run.varos
	for effect in run.effects():
		if effect.kind == "varos":
			wave_start_varos += int(effect.amount)
		elif effect.kind == "rent":
			wave_start_varos = maxi(0, wave_start_varos - int(effect.amount))
	var problem := run.act({"a": "wave", "early": true} if early else {"a": "wave"})
	if not problem.is_empty():
		say(tr(problem))
		return
	wave = replay
	wave_clock = 0.0
	ending = false
	field.begin(wave)
	field.shown_lives = wave_start_lives
	hub.cue("threat")
	say(tr("Rush hour. Hold the corners."))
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
			varos_label.text = str(wave_start_varos + int(wave.earned))
		if wave.events.any(func(event: Dictionary) -> bool: return event.kind == "evicted"):
			hub.cue("coin")
			varos_label.text = str(wave_start_varos + int(wave.earned))
	field.blend = clampf(wave_clock / TICK, 0.0, 1.0)
	if wave.done:
		ending = true
		get_tree().create_timer(0.7).timeout.connect(_after_wave)

func _after_wave() -> void:
	if wave == null:
		return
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
		{"pics": [art.frame("unit_canon_influencer_red", "walk_a"), "→", art.texture("building_cdmx_housing")], "title": "They walk to your flat", "line": "Your neighbors send gentrifiers home. Each one who gets in costs ♥ patience."},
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
