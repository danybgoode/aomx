extends Control
## The portrait hub. It owns the profile, the art and the play record, and hands the
## screen to one mode at a time.

const Kit = preload("res://pocket/kit.gd")
const Profile = preload("res://pocket/profile.gd")
const Outbox = preload("res://funnel_outbox.gd")
const ArtCatalog = preload("res://art_catalog.gd")
const AlphaConfig = preload("res://alpha_config.gd")
const BASE := Vector2i(390, 760)
const MAX_WIDTH := 520.0
const GAME_VERSION := "godot-4.7.2-pocket-1"
## Modes appear here as they ship. `scene` empty means the tile is a promise, not a button.
const MODES := [
	{"id": "pleito", "name": "Pleito de Vecindad", "line": "Hire neighbors, pair them up, watch the fight.", "time": "6 min", "card": "card_taquero", "scene": "res://pocket/pleito/pleito.gd"},
	{"id": "hora_pico", "name": "Hora Pico", "line": "Defend your flat from the 6 p. m. wave.", "time": "8 min", "card": "card_repartidor", "scene": ""},
	{"id": "bronca", "name": "Bronca en la Glorieta", "line": "Live street duel around Cibeles.", "time": "3 min", "card": "card_mirrey", "scene": ""},
	{"id": "turnos", "name": "La Roma en 30 Turnos", "line": "Take the neighborhood, one turn at a time.", "time": "12 min", "card": "card_broker", "scene": ""},
	{"id": "mudanza", "name": "La Mudanza", "line": "Everything you own has to fit in the truck.", "time": "3 min", "card": "card_foraneo", "scene": ""}
]

var profile: Profile
var outbox: Outbox
var art := ArtCatalog.new()
var content: Control
var screen: Control
var locale_path := "user://ui-settings.v2.json"
var sounds: Dictionary = {}
var voice: AudioStreamPlayer

func _ready() -> void:
	var window := get_window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_size = BASE
	RenderingServer.set_default_clear_color(Kit.NIGHT)
	Kit.prepare_fonts()
	var config := ConfigFile.new()
	GameText.apply(GameText.initial_locale(str(config.get_value("ui", "locale", "")) if config.load("user://pocket-ui.cfg") == OK else ""))
	if profile == null:
		profile = Profile.new()
	if outbox == null:
		outbox = Outbox.new("user://pocket-outbox.json")
	outbox.game_version = GAME_VERSION
	outbox.content_version = str(Canon.data().canon_id)
	# Pocket play stays test-tagged until the owner decides how it counts (D5).
	outbox.test_account = true
	outbox.queue_open_for_launch()
	art.load_manifest()
	voice = AudioStreamPlayer.new()
	add_child(voice)
	content = Control.new()
	content.name = "Content"
	add_child(content)
	resized.connect(_frame)
	_frame()
	show_home()

func _frame() -> void:
	# On a wide screen the phone stays a phone.
	var width := minf(size.x, maxf(BASE.x, minf(MAX_WIDTH, size.y * 0.62)))
	content.position = Vector2((size.x - width) * 0.5, 0)
	content.size = Vector2(width, size.y)

func _open(next: Control) -> void:
	if is_instance_valid(screen):
		content.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(screen)

func mode_enabled(mode: Dictionary) -> bool:
	return not str(mode.scene).is_empty()

func open_mode(id: String) -> void:
	for mode in MODES:
		if mode.id == id and mode_enabled(mode):
			var next: Control = load(mode.scene).new()
			next.hub = self
			_open(next)

## Every mode reports the same way, so modes can be compared.
func report_start(mode: String) -> String:
	var match_id := mode + "_" + Crypto.new().generate_random_bytes(12).hex_encode()
	profile.started(mode)
	outbox.queue("match_started", match_id, "", false, mode)
	return match_id

func report_finish(mode: String, match_id: String, won: bool, score: int, recording: Dictionary) -> bool:
	outbox.queue("match_completed", match_id, "win" if won else "loss", false, mode)
	return profile.finished(mode, won, score, recording)

func cue(kind: String) -> void:
	if not profile.data.settings.sound:
		return
	if not sounds.has(kind):
		sounds[kind] = load("res://assets/audio/%s.wav" % kind)
	voice.stream = sounds[kind]
	voice.volume_db = -9.0
	voice.play()

func show_home() -> void:
	var home := Control.new()
	_open(home)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	home.add_child(scroll)
	var page := Kit.column(0)
	scroll.add_child(page)
	var hero := Control.new()
	hero.custom_minimum_size.y = 214
	hero.clip_contents = true
	page.add_child(hero)
	var street := Kit.picture(load("res://assets/ui/roma-home.jpg"), Vector2.ZERO, true)
	street.set_anchors_preset(Control.PRESET_FULL_RECT)
	street.offset_top = -6
	street.offset_bottom = 20
	hero.add_child(street)
	var fade := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0, Color(Kit.NIGHT, 0.15))
	ramp.gradient.set_color(1, Kit.NIGHT)
	ramp.fill_to = Vector2(0, 1)
	fade.texture = ramp
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero.add_child(fade)
	var title := Kit.column(-6)
	title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_left = 18
	title.offset_right = -18
	title.offset_top = -58
	hero.add_child(title)
	var name_label := Kit.label("LA ROMA POCKET", 38, Kit.CREAM, true)
	name_label.add_theme_constant_override("outline_size", 10)
	name_label.add_theme_color_override("font_outline_color", Kit.NIGHT)
	title.add_child(name_label)
	var body := Kit.column(10)
	var inset := MarginContainer.new()
	for side in ["left", "right"]:
		inset.add_theme_constant_override("margin_" + side, 14)
	inset.add_theme_constant_override("margin_bottom", 24)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_child(body)
	page.add_child(inset)
	body.add_child(Kit.paragraph("The fight for the neighborhood, in the time it takes the bus to arrive.", 15, Kit.MUTED))
	if not profile.problem.is_empty():
		body.add_child(Kit.paragraph(profile.problem, 14, Kit.GOLD))
	for mode in MODES:
		body.add_child(_mode_tile(mode))
	var settings := Kit.button("Settings")
	settings.pressed.connect(show_settings)
	body.add_child(settings)

func _mode_tile(mode: Dictionary) -> Control:
	var open := mode_enabled(mode)
	var tile := Button.new()
	tile.name = "Mode_" + str(mode.id)
	tile.custom_minimum_size.y = 118 if open else 74
	tile.clip_contents = true
	tile.focus_mode = Control.FOCUS_NONE
	tile.disabled = not open
	for state in ["normal", "hover", "pressed", "disabled"]:
		tile.add_theme_stylebox_override(state, Kit.box(Kit.PANEL if state != "pressed" else Kit.RAISED, Kit.CHILI if open else Color(Kit.LINE, 0.5), 14, 2 if open else 1, 0))
	tile.pressed.connect(open_mode.bind(str(mode.id)))
	var line := Kit.row(12)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_top = 8
	line.offset_right = -12
	line.offset_bottom = -8
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(line)
	var face := Kit.picture(art.texture(mode.card), Vector2(76 if open else 44, 0), true)
	face.clip_contents = true
	face.modulate = Color.WHITE if open else Color(0.5, 0.55, 0.65)
	line.add_child(face)
	var text := Kit.column(1)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(text)
	var name_label := Kit.label(mode.name, 21 if open else 17, Kit.CREAM if open else Kit.MUTED, true)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(name_label)
	text.add_child(Kit.paragraph(mode.line, 14 if open else 13, Kit.MUTED))
	if open:
		var record: Dictionary = profile.data.modes[mode.id]
		var stat := tr("%s · best %d") % [mode.time, int(record.best)] if int(record.best) > 0 else str(mode.time)
		text.add_child(Kit.label(stat, 13, Kit.GOLD))
	else:
		line.add_child(Kit.label("Soon", 13, Kit.MUTED))
	return tile

func show_settings() -> void:
	var body := Kit.sheet(self)
	body.add_child(Kit.label("Settings", 26, Kit.CREAM, true))
	var language := Kit.row()
	language.add_child(Kit.paragraph("Language", 16))
	for code in GameText.SUPPORTED:
		var pick := Kit.button(GameText.LABELS[code], "gold" if GameText.current() == code else "plain", 15)
		pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		pick.pressed.connect(func() -> void:
			GameText.apply(code)
			var config := ConfigFile.new()
			config.set_value("ui", "locale", code)
			config.save("user://pocket-ui.cfg")
			Kit.close_sheet(body)
			show_home()
			show_settings())
		language.add_child(pick)
	body.add_child(language)
	for option in [["sound", "Sound"], ["reduced_motion", "Less motion"]]:
		var toggle := CheckButton.new()
		toggle.text = option[1]
		toggle.custom_minimum_size.y = 48
		toggle.focus_mode = Control.FOCUS_NONE
		toggle.add_theme_font_size_override("font_size", 16)
		toggle.button_pressed = profile.data.settings[option[0]]
		toggle.toggled.connect(func(value: bool) -> void: profile.set_setting(option[0], value))
		body.add_child(toggle)
	var saves := Kit.row()
	var copy := Kit.button("Copy my progress", "plain", 15)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(profile.export_text())
		copy.text = "Copied")
	saves.add_child(copy)
	var paste := Kit.button("Bring progress", "plain", 15)
	paste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paste.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		show_import())
	saves.add_child(paste)
	body.add_child(saves)
	body.add_child(Kit.paragraph("No account. Your progress lives on this device.", 13, Kit.MUTED))
	body.add_child(Kit.label(AlphaConfig.BUILD_ID, 12, Color(Kit.MUTED, 0.6)))
	var done := Kit.button("Done", "go", 18)
	done.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(done)

func show_import() -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Bring progress", 24, Kit.CREAM, true))
	body.add_child(Kit.paragraph("Paste what you copied on your other device. It replaces the progress here.", 14, Kit.MUTED))
	var field := TextEdit.new()
	field.custom_minimum_size.y = 110
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.add_child(field)
	var note := Kit.paragraph("", 14, Kit.GOLD)
	body.add_child(note)
	var apply := Kit.button("Replace progress", "go", 18)
	apply.pressed.connect(func() -> void:
		var reason := profile.import_text(field.text)
		if reason.is_empty():
			Kit.close_sheet(body)
			show_home()
		else:
			note.text = reason)
	body.add_child(apply)
