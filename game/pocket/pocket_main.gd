extends Control
## The portrait hub. It owns the profile, the art and the play record, and hands the
## screen to one mode at a time.

const Kit = preload("res://pocket/kit.gd")
const Tips = preload("res://pocket/tips.gd")
const Profile = preload("res://pocket/profile.gd")
const Depa = preload("res://pocket/depa.gd")
const Neighborhood = preload("res://pocket/neighborhood.gd")
const Outbox = preload("res://funnel_outbox.gd")
const ArtCatalog = preload("res://art_catalog.gd")
const AlphaConfig = preload("res://alpha_config.gd")
const Neighbors = preload("res://neighbors.gd")
const PlayerName = preload("res://player_name.gd")
const FunnelSync = preload("res://funnel_sync.gd")
const Tabla = preload("res://pocket/tabla.gd")
const BASE := Vector2i(390, 760)
const MAX_WIDTH := 520.0
const GAME_VERSION := "godot-4.7.2-pocket-1"
## Modes appear here as they ship. `scene` empty means the tile is a promise, not a button.
const MODES := [
	{"id": "pleito", "name": "Pleito de Vecindad", "line": "Hire neighbors, pair them up, watch the fight.", "time": "6 min", "card": "card_taquero", "scene": "res://pocket/pleito/pleito.gd"},
	{"id": "hora_pico", "name": "Hora Pico", "line": "Defend your flat from the 6 p. m. wave.", "time": "8 min", "card": "card_repartidor", "scene": "res://pocket/hora_pico/hora_pico.gd"},
	{"id": "bronca", "name": "Bronca en la Glorieta", "line": "Live street duel: your Cibeles against theirs.", "time": "3 min", "card": "card_mirrey", "scene": "res://pocket/bronca/bronca.gd"},
	{"id": "turnos", "name": "La Roma en 30 Turnos", "line": "Take the neighborhood, one turn at a time.", "time": "12 min", "card": "card_broker", "scene": "res://pocket/turnos/turnos.gd"},
	{"id": "mudanza", "name": "La Mudanza", "line": "Everything you own has to fit in the truck.", "time": "3 min", "card": "card_foraneo", "scene": "res://pocket/mudanza/mudanza.gd"}
]

var profile: Profile
var classic_filter := -1
var depa: Depa
## What the last finished match earned for the apartment, for the result screen.
var last_reward: Dictionary = {}
var outbox: Outbox
var art := ArtCatalog.new()
var content: Control
var screen: Control
var locale_path := "user://ui-settings.v2.json"
var sounds: Dictionary = {}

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
	depa = Depa.new(profile)
	depa.start_clock(now())
	if outbox == null:
		outbox = Outbox.new("user://pocket-outbox.json")
	outbox.game_version = GAME_VERSION
	outbox.content_version = str(Canon.data().canon_id)
	# D5 (2026-12-13): Pocket counts. The build decides whether it's test play (source checkouts are).
	outbox.test_account = AlphaConfig.TEST_ACCOUNT
	outbox.queue_open_for_launch()
	# Everyone plays for a colonia from the start, so every match can count; change it in Settings.
	share_name()
	if Neighborhood.colonia(self).is_empty():
		var list: Array = Neighborhood.colonias()
		profile.data.extra.colonia = str(list[absi(str(profile.data.install_id).hash()) % list.size()].id)
		profile.save()
	keep_name()
	funnel_sync = FunnelSync.new()
	funnel_sync.name = "FunnelSync"
	funnel_sync.outbox = outbox
	add_child(funnel_sync)
	art.load_manifest()
	apply_art_style()
	_audio()
	content = Control.new()
	content.name = "Content"
	add_child(content)
	resized.connect(_frame)
	_frame()
	# iOS can settle the safe area a moment after launch without resizing the page.
	get_tree().create_timer(0.6).timeout.connect(_frame)
	show_home()
	_open_shared_duel()

## A shared Bronca link (…/play/pocket/?duelo=ID) opens straight on that match.
func _open_shared_duel() -> void:
	if not OS.has_feature("web"):
		return
	var id := str(JavaScriptBridge.eval("(new URLSearchParams(window.location.search).get('duelo')||'')", true))
	if RegEx.create_from_string("^[A-Za-z0-9_-]{16}$").search(id) == null:
		return
	# Once: a reload shouldn't bring it back.
	JavaScriptBridge.eval("history.replaceState(null,'',window.location.pathname)", true)
	open_mode("bronca", false, id)

func _frame() -> void:
	# Keep the game column tied to the viewport width. Mobile browsers change the
	# visible height as their chrome moves; using height here made Pocket reflow
	# horizontally while a run was open.
	var width := minf(size.x, MAX_WIDTH)
	var inset := safe_insets()
	content.position = Vector2((size.x - width) * 0.5, inset.x)
	content.size = Vector2(width, maxf(0.0, size.y - inset.x - inset.y))

## The phone's own top and bottom edges, in this screen's units: (top, bottom). The
## installed iPhone PWA draws to the bottom of the glass (viewport-fit=cover), so the home
## bar would sit on the hire shelf and the go button without this. Godot doesn't report the
## browser's safe area, so on the Web it's read from CSS env().
func safe_insets() -> Vector2:
	if OS.has_feature("web"):
		var reading = JavaScriptBridge.eval("""(function(){var d=document.getElementById('bflr-safe-area');if(!d){d=document.createElement('div');d.id='bflr-safe-area';d.style.cssText='position:fixed;left:0;top:0;width:0;height:0;visibility:hidden;pointer-events:none;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)';document.body.appendChild(d);}var s=getComputedStyle(d);return [parseFloat(s.paddingTop)||0,parseFloat(s.paddingBottom)||0,window.innerHeight||0].join(',');})()""", true)
		var parts := str(reading).split(",")
		if parts.size() == 3 and float(parts[2]) > 0.0:
			var units := size.y / float(parts[2]) # this screen's units per CSS pixel
			return Vector2(float(parts[0]), float(parts[1])) * units
		return Vector2.ZERO
	if OS.has_feature("mobile"):
		var screen_size := Vector2(DisplayServer.screen_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if screen_size.y > 0.0 and safe.size.y > 0.0:
			var units := size.y / screen_size.y
			return Vector2(safe.position.y, screen_size.y - safe.end.y) * units
	return Vector2.ZERO

func _open(next: Control) -> void:
	if is_instance_valid(screen):
		content.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(screen)
	_set_pocket_playing(true)

## The site's own home and full-screen buttons sit at the top left, where every screen but the
## hub has its back button, so the site only shows them on the hub.
func _set_pocket_playing(playing: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.body.classList.toggle('bflr-pocket-playing', %s);" % ("true" if playing else "false"))

func mode_enabled(mode: Dictionary) -> bool:
	return not str(mode.scene).is_empty()

## `daily` opens straight into today's chamba, for modes that have one.
func open_mode(id: String, daily: bool = false, replay: String = "") -> void:
	for mode in MODES:
		if mode.id == id and mode_enabled(mode):
			var next: Control = load(mode.scene).new()
			next.hub = self
			if daily and "wants_daily" in next:
				next.wants_daily = true
			if not replay.is_empty() and "wants_replay" in next:
				next.wants_replay = replay
			_open(next)
			play_music(id)

## Every mode reports the same way, so modes can be compared.
func report_start(mode: String) -> String:
	var match_id := mode + "_" + Crypto.new().generate_random_bytes(12).hex_encode()
	profile.started(mode)
	outbox.queue("match_started", match_id, "", false, mode)
	return match_id

## `ranked` false keeps a match off La Tabla (30 Turnos played with people: no computer par to score against).
func report_finish(mode: String, match_id: String, won: bool, score: int, recording: Dictionary, daily: bool = false, day: String = "", ranked: bool = true) -> bool:
	outbox.queue("match_completed", match_id, "win" if won else "loss", false, mode)
	_submit_run(mode, recording if ranked else {}, daily, day)
	if funnel_sync != null:
		funnel_sync.kick()
	var best := profile.finished(mode, won, score, recording)
	last_reward = depa.finished(won, daily, now())
	return best

## La Tabla: every finished match goes to the host to be replayed and scored. Modes read the answer
## with `await submission()`; the result screen shows the points.
signal submitted(answer: Dictionary)
var submit_pending := false
var submit_answer: Dictionary = {}

func _submit_run(mode: String, recording: Dictionary, daily: bool, day: String) -> void:
	submit_answer = {}
	if not online() or recording.is_empty():
		submit_answer = {"ok": false, "reason": "offline"}
		return
	submit_pending = true
	var probe := Neighbors.new()
	add_child(probe)
	var answer: Dictionary = await probe.post("/v1/match/pocket/submit", {"mode": mode, "install_id": profile.data.install_id,
		"colonia": Neighborhood.colonia(self), "daily": daily, "day": day, "recording": recording})
	probe.queue_free()
	submit_answer = answer
	submit_pending = false
	submitted.emit(answer)

## The host's answer for the last finished match (waits for it if it's still on its way).
func submission() -> Dictionary:
	if submit_pending:
		return await submitted
	return submit_answer

## Tests and captures turn this off so the hub never calls the real host.
var room_nudges := true
var funnel_sync: Node

## Tests move the clock to check the rooms; zero means the real one.
var clock_override := 0

func now() -> int:
	return clock_override if clock_override > 0 else int(Time.get_unix_time_from_system())

## Whether this build can reach the pocket service (the daily needs it).
func online() -> bool:
	var probe := Neighbors.new()
	var ok := probe.available()
	probe.free()
	return ok

## The one line the apartment tile uses to call you back, most useful first.
func depa_nudge() -> Array:
	if depa.full(now()):
		return ["Your rooms are full. Collect your Varos", Kit.GREEN]
	if depa.chest_ready(now()):
		return ["Quincena chest ready", Kit.GREEN]
	if online() and not depa.daily_done(now()):
		return ["Today's chamba is waiting", Kit.GOLD]
	if depa.pending(now()) > 0:
		return [tr("%d Varos waiting in your rooms") % depa.pending(now()), Kit.MUTED]
	return ["Every match moves you up", Kit.MUTED]

## The RTS cue names the modes already use, played with Pocket's own sounds.
const POCKET_CUES := {"construction": "hire", "economy": "coin", "objective": "card", "threat": "wave", "destruction": "hit", "result-win": "win"}
const MUSIC := {"pleito": "pleito", "hora_pico": "hora_pico", "turnos": "turnos", "mudanza": "mudanza", "bronca": "pleito"}
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var music_player: AudioStreamPlayer
var speech: AudioStreamPlayer
var last_cue: Dictionary = {}
var voices: Dictionary = {}
var playing_music := ""

func _audio() -> void:
	for i in 4:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -15.0
	add_child(music_player)
	speech = AudioStreamPlayer.new()
	speech.volume_db = -3.0
	add_child(speech)
	var index := FileAccess.get_file_as_string("res://assets/audio/pocket/voice/index.json")
	var parsed: Variant = JSON.parse_string(index) if not index.is_empty() else null
	voices = parsed if parsed is Dictionary else {}

func cue(kind: String) -> void:
	if not profile.data.settings.sound or players.is_empty():
		return
	var name: String = POCKET_CUES.get(kind, kind)
	# The same sound twice in a frame is one sound.
	var now := Time.get_ticks_msec()
	if now - int(last_cue.get(name, -1000)) < 70:
		return
	last_cue[name] = now
	if not sounds.has(name):
		var pocket := "res://assets/audio/pocket/%s.wav" % name
		sounds[name] = load(pocket) if ResourceLoader.exists(pocket) else load("res://assets/audio/%s.wav" % name)
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stream = sounds[name]
	player.volume_db = -8.0
	player.play()

## Speaks a line out loud when it has a voice in this language. One voice at a time.
func say_line(text: String) -> void:
	if not profile.data.settings.sound or speech == null or speech.playing:
		return
	var lang := "es" if TranslationServer.get_locale().begins_with("es") else "en"
	var path: Variant = voices.get(lang, {}).get(text.trim_prefix("«").trim_suffix("»"))
	if path is String and ResourceLoader.exists(path):
		speech.stream = load(path)
		speech.play()

## Each mode has its loop; the hub is quiet.
## The owner-approved Maqueta art (2026-12-09) is on by default; Classic keeps the previous art.
func apply_art_style() -> void:
	var maqueta: bool = profile.data.settings.get("maqueta", true)
	art.style = "maqueta" if maqueta else "classic"
	art.aliases.clear()
	# Rótulo dresses Pocket's UI whenever Maqueta dresses its world.
	Kit.rotulo = maqueta
	Kit.calm = bool(profile.data.settings.get("reduced_motion", false))
	if classic_filter < 0:
		classic_filter = get_viewport().canvas_item_default_texture_filter
	get_viewport().canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if maqueta else classic_filter as Viewport.DefaultCanvasItemTextureFilter

func play_music(mode: String) -> void:
	playing_music = MUSIC.get(mode, "")
	sound_changed()

func sound_changed() -> void:
	if music_player == null:
		return
	var wanted: bool = not playing_music.is_empty() and profile.data.settings.sound and profile.data.settings.get("music", true)
	if not wanted:
		music_player.stop()
		return
	var path := "res://assets/audio/pocket/music/%s.mp3" % playing_music
	if music_player.playing and music_player.stream != null and music_player.stream.resource_path == path:
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamMP3:
		stream.loop = true
	music_player.stream = stream
	music_player.play()

func show_home() -> void:
	play_music("")
	var home := Control.new()
	_open(home)
	_set_pocket_playing(false)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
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
	var name_label := Kit.label("BATTLE FOR LA ROMA POCKET", 32, Kit.CREAM, true)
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
	var banner := Kit.label("", 15, Kit.GOLD, true)
	banner.name = "CibelesBanner"
	banner.visible = false
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(banner)
	# La Tabla: the leaderboard, first thing on the hub. The line fills in once the host answers.
	var tabla := Kit.button("Leaderboard", "gold", 18)
	tabla.name = "TablaTile"
	tabla.pressed.connect(func() -> void: Tabla.show(self, self))
	body.add_child(tabla)
	body.add_child(_depa_tile())
	for mode in MODES:
		body.add_child(_mode_tile(mode))
	var settings := Kit.button("Settings")
	settings.pressed.connect(show_settings)
	body.add_child(settings)
	if online() and room_nudges:
		_room_nudge()
		_week_nudge()
		_tabla_nudge()

## The leaderboard tile says where you stand this week.
func _tabla_nudge() -> void:
	var probe := Neighbors.new()
	add_child(probe)
	var answer: Dictionary = await probe.post("/v1/match/pocket/tabla", {"install_id": profile.data.install_id, "window": "week"})
	probe.queue_free()
	var tile: Button = find_child("TablaTile", true, false)
	if answer.get("ok") != true or not is_instance_valid(tile):
		return
	tile.text = tr("Leaderboard · #%d this week · %d points") % [int(answer.mine.rank), int(answer.mine.points)] if answer.get("mine") is Dictionary else tr("Leaderboard · finish a match to get on it")

## Last week's winner of the fight for Cibeles, and the fountain once you've shown up 5 days.
func _week_nudge() -> void:
	var probe := Neighbors.new()
	add_child(probe)
	var answer: Dictionary = await probe.post("/v1/match/pocket/week", {"install_id": profile.data.install_id})
	probe.queue_free()
	if answer.get("ok") != true:
		return
	var banner: Label = find_child("CibelesBanner", true, false)
	if not is_instance_valid(banner):
		return
	if answer.get("mine") is Dictionary and depa.earn_cibeles(int(answer.mine.get("played", 0)), int(answer.mine.get("goal", 0))):
		banner.text = tr("Five days this week: the Cibeles fountain is in your flat")
		banner.visible = true
	elif answer.get("last_week") is Dictionary:
		banner.text = tr("Last week %s took Cibeles") % Neighborhood.colonia_name(str(answer.last_week.colonia))
		banner.visible = true

## The 30 Turnos tile says when a friend's room is waiting on your move.
func _room_nudge() -> void:
	var probe := Neighbors.new()
	add_child(probe)
	var answer: Dictionary = await probe.post("/v1/match/pocket/room/mine", {"install_id": profile.data.install_id})
	probe.queue_free()
	if answer.get("ok") != true or not answer.get("rooms") is Array:
		return
	var count: int = answer.rooms.filter(func(entry: Variant) -> bool: return entry is Dictionary and entry.get("your_move") == true).size()
	var stat: Label = find_child("Stat_turnos", true, false)
	if count > 0 and is_instance_valid(stat):
		stat.text = tr("Your move in a friend's game") if count == 1 else tr("Your move in %d friends' games") % count
		stat.add_theme_color_override("font_color", Kit.GREEN)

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
	var face := Kit.framed_picture(art.texture(mode.card), Vector2(84 if open else 44, 0), 10)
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
		var stat_label := Kit.label(stat, 13, Kit.GOLD)
		stat_label.name = "Stat_" + str(mode.id)
		text.add_child(stat_label)
	else:
		line.add_child(Kit.label("Soon", 13, Kit.MUTED))
	# The tile grows with its text (a narrow phone wraps the line), so nothing is cut at the border.
	var grow := func() -> void:
		tile.custom_minimum_size.y = maxf(118.0 if open else 74.0, line.get_combined_minimum_size().y + 16.0)
	line.minimum_size_changed.connect(grow)
	grow.call_deferred()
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
	for option in [["sound", "Sound"], ["music", "Music"], ["reduced_motion", "Less motion"], ["maqueta", "Maqueta art (new look)"], ["ilustrado", "Hora Pico: Ilustrado art (preview)"]]:
		var toggle := CheckButton.new()
		toggle.text = option[1]
		toggle.custom_minimum_size.y = 48
		toggle.focus_mode = Control.FOCUS_NONE
		toggle.add_theme_font_size_override("font_size", 16)
		toggle.name = "Setting_" + option[0]
		toggle.button_pressed = profile.data.settings.get(option[0], option[0] != "ilustrado")
		toggle.toggled.connect(func(value: bool) -> void:
			profile.set_setting(option[0], value)
			if option[0] == "maqueta":
				apply_art_style()
				Kit.close_sheet(body)
				show_home()
				show_settings()
			else:
				sound_changed())
		body.add_child(toggle)
	var tips := Kit.button("Show the tips again", "plain", 15)
	tips.name = "TipsAgain"
	tips.pressed.connect(func() -> void:
		Tips.reset(self)
		tips.text = "Tips are back")
	body.add_child(tips)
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
	var colonia_row := Kit.row()
	var playing := Kit.paragraph(tr("Your colonia: %s") % Neighborhood.colonia_name(Neighborhood.colonia(self)), 15)
	playing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonia_row.add_child(playing)
	var change_colonia := Kit.button("Change", "plain", 14)
	change_colonia.name = "ChangeColonia"
	change_colonia.pressed.connect(func() -> void:
		Neighborhood.pick_colonia(self, self, func() -> void:
			playing.text = tr("Your colonia: %s") % Neighborhood.colonia_name(Neighborhood.colonia(self))))
	colonia_row.add_child(change_colonia)
	body.add_child(colonia_row)
	_name_settings(body)
	body.add_child(Kit.paragraph("No account. Your progress lives on this device.", 13, Kit.MUTED))
	body.add_child(Kit.paragraph("Anonymous play stats: the game sends a random device ID, the matches you start and finish, and which boards you look at. No name, no account, nothing you type. We use them to see whether people come back.", 12, Kit.MUTED))
	body.add_child(Kit.label(AlphaConfig.BUILD_ID, 12, Color(Kit.MUTED, 0.6)))
	var done := Kit.button("Done", "go", 18)
	done.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(done)

## The RTS on this same site already may have a name. A Pocket nobody has played takes it; a name brought
## with a code goes everywhere; otherwise Pocket's own name is the one both games use.
func share_name() -> void:
	if profile.path != Profile.PATH:
		return
	var known := PlayerName.kept()
	if known.is_empty() or known.id == profile.data.install_id:
		return
	if known.linked or (profile.data.runs.is_empty() and profile.data.days.is_empty()):
		profile.data.install_id = known.id
		profile.data.extra.colonia = known.colonia
		profile.save()

func keep_name(linked: bool = false) -> void:
	if profile.path == Profile.PATH:
		var known := PlayerName.kept()
		PlayerName.keep(profile.data.install_id, Neighborhood.colonia(self), linked or (known.get("id") == profile.data.install_id and known.linked))

## One name on every device: this one gives a code, or takes the code of another.
func _name_settings(body: Control) -> void:
	if not Neighbors.available_here():
		return
	var said := Kit.paragraph("", 15, Kit.GOLD)
	said.name = "NameSaid"
	said.hide()
	var give := Kit.button("Use this name on another device", "plain", 15)
	give.name = "GiveName"
	give.pressed.connect(func() -> void:
		var answer: Dictionary = await _ask_name("/v1/match/pocket/name/give", {"colonia": Neighborhood.colonia(self)})
		if is_instance_valid(said):
			said.text = tr("On your other device open the leaderboard, choose «I have a code» and type %s. It works once, for 10 minutes.") % str(answer.code).insert(4, " ") if answer.get("ok") == true else tr("There is no connection right now. Try again in a moment.")
			said.show())
	body.add_child(give)
	var take := Kit.button("I have a code from my other device", "plain", 15)
	take.name = "TakeName"
	var code := LineEdit.new()
	code.name = "NameCode"
	code.max_length = 9
	code.custom_minimum_size.y = 48
	code.placeholder_text = "The 8 letters and numbers"
	code.hide()
	take.pressed.connect(func() -> void:
		if not code.visible:
			code.show()
			take.text = "Use that name here"
			said.text = "This device's own points, trophies and rooms stay with its old name."
			said.show()
			return
		var answer: Dictionary = await _ask_name("/v1/match/pocket/name/take", {"code": code.text})
		if answer.get("ok") == true and PlayerName.valid(answer.get("install_id")):
			profile.data.install_id = answer.install_id
			profile.data.extra.colonia = str(answer.colonia)
			profile.save()
			keep_name(true)
		if is_instance_valid(said):
			said.text = tr("Done. Here you are %s too.") % str(answer.alias) if answer.get("ok") == true else tr("That code doesn't work. Ask for a new one on your other device.") if answer.get("reason") == "code_unknown" else tr("There is no connection right now. Try again in a moment.")
			said.show())
	body.add_child(take)
	body.add_child(code)
	body.add_child(said)

func _ask_name(path: String, more: Dictionary) -> Dictionary:
	var probe := Neighbors.new()
	add_child(probe)
	var answer: Dictionary = await probe.post(path, {"install_id": profile.data.install_id}.merged(more))
	probe.queue_free()
	return answer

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
			keep_name(true)
			Kit.close_sheet(body)
			show_home()
		else:
			note.text = reason)
	body.add_child(apply)

const ROMAN := ["I", "II", "III", "IV"]

## Paints a progress bar from two rectangles, so it looks the same everywhere.
func _bar(fill: float, color: Color = Kit.GOLD) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size.y = 8
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(Kit.LINE, 0.6))
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * clampf(fill, 0.0, 1.0), bar.size.y)), color))
	return bar

func _depa_tile() -> Control:
	var tile := Button.new()
	tile.name = "Depa"
	tile.custom_minimum_size.y = 104
	tile.clip_contents = true
	tile.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		tile.add_theme_stylebox_override(state, Kit.box(Kit.PANEL if state != "pressed" else Kit.RAISED, Kit.GOLD, 14, 2, 0))
	tile.pressed.connect(show_depa)
	var line := Kit.row(12)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_top = 8
	line.offset_right = -12
	line.offset_bottom = -8
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(line)
	line.add_child(Kit.framed_picture(art.texture(depa.age().art.stage), Vector2(112, 0), 10))
	var text := Kit.column(3)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(text)
	text.add_child(Kit.label(tr("Your place · %s") % ROMAN[depa.stage()], 13, Kit.GOLD))
	var name_label := Kit.label(Depa.STAGES[depa.stage()].name, 18, Kit.CREAM, true)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	text.add_child(name_label)
	text.add_child(_bar(depa.progress()))
	var nudge := depa_nudge()
	var call := Kit.label(nudge[0], 13, nudge[1])
	call.name = "Nudge"
	call.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	call.clip_text = true
	text.add_child(call)
	return tile

## The apartment: where you live now, who you've met, the chest and moving out.
func show_depa() -> void:
	var view := Control.new()
	view.name = "DepaView"
	_open(view)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.add_child(scroll)
	var inset := MarginContainer.new()
	for side in ["left", "right", "top"]:
		inset.add_theme_constant_override("margin_" + side, 14)
	inset.add_theme_constant_override("margin_bottom", 24)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inset)
	var body := Kit.column(10)
	inset.add_child(body)
	var top := Kit.row()
	var back := Kit.button("‹ Hub", "plain", 15)
	back.name = "Back"
	back.pressed.connect(show_home)
	top.add_child(back)
	var title := Kit.label("Your place", 26, Kit.CREAM, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	body.add_child(top)
	_check_in(body)
	var at := depa.stage()
	var room := Kit.panel(Kit.PANEL, Kit.GOLD, 14, 0)
	room.clip_contents = true
	var picture := Kit.picture(art.texture(depa.age().art.stage), Vector2(0, 190), true, true)
	room.add_child(picture)
	body.add_child(room)
	if not depa.state.wall.is_empty():
		var wall := Kit.row(6)
		wall.name = "Wall"
		wall.alignment = BoxContainer.ALIGNMENT_CENTER
		for id in depa.state.wall:
			wall.add_child(Kit.picture(art.texture(Depa.item(id).art), Vector2(56, 56), false, true))
		body.add_child(wall)
	body.add_child(Kit.label(tr("Stage %s · %s") % [ROMAN[at], tr(Depa.STAGES[at].name)], 21, Kit.GOLD, true))
	body.add_child(Kit.paragraph(Depa.STAGES[at].rent, 15, Kit.CHILI))
	body.add_child(Kit.paragraph(depa.age().joke, 14, Kit.MUTED))
	body.add_child(_bar(depa.progress()))
	if at < Depa.STAGES.size() - 1:
		body.add_child(Kit.paragraph(tr("City experience %d of %d. Next: %s.") % [int(depa.state.xp), int(Depa.STAGES[at + 1].xp), tr(Depa.STAGES[at + 1].name)], 14, Kit.CREAM))
	else:
		body.add_child(Kit.paragraph(tr("City experience %d. You made it to the top floor.") % int(depa.state.xp), 14, Kit.CREAM))
	body.add_child(Kit.paragraph("Every finished match in any mode counts: 10, plus 10 for a win and 5 for today's chamba. Your place unlocks people and looks, never strength.", 13, Kit.MUTED))
	if int(depa.state.moves) > 0:
		body.add_child(Kit.label(tr("Moving days: %d") % int(depa.state.moves), 15, Kit.JACARANDA))
	_rooms(body)
	body.add_child(Kit.label("People you've met", 18, Kit.CREAM, true))
	var people := GridContainer.new()
	people.columns = 4
	people.add_theme_constant_override("h_separation", 6)
	people.add_theme_constant_override("v_separation", 6)
	people.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for who in Canon.data().archetypes:
		var met := depa.met(str(who.id))
		var face := Kit.column(0)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card := Kit.picture(art.texture(who.art.portrait), Vector2(0, 92), true)
		card.modulate = Color.WHITE if met else Color(0.25, 0.28, 0.35)
		face.add_child(card)
		var caption := Kit.label(who.name if met else Canon.data().ages[_age_index(str(who.unlock_age))].name, 11, Kit.CREAM if met else Kit.MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.clip_text = true
		face.add_child(caption)
		people.add_child(face)
	body.add_child(people)
	body.add_child(Kit.paragraph("People you haven't met don't come to your Pleito market. Today's chamba always has everyone, so the board stays fair.", 13, Kit.MUTED))
	var chest := Kit.button("Open the quincena chest", "gold", 17)
	chest.name = "Chest"
	chest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # one long line would stretch the whole page
	if int(depa.state.best_stage) < Depa.CHEST_STAGE:
		chest.text = "The quincena chest arrives with the Narvarte flat"
		chest.disabled = true
	elif not depa.chest_ready(now()):
		chest.text = "Next quincena chest on Monday"
		chest.disabled = true
	chest.pressed.connect(func() -> void:
		var got := depa.open_chest(now())
		show_depa()
		_show_gift(got))
	body.add_child(chest)
	var collection := Kit.button("Collection", "plain", 17)
	collection.name = "Collection"
	collection.pressed.connect(show_collection)
	body.add_child(collection)
	if depa.can_move_out():
		var move := Kit.button("Move out and start again", "go", 18)
		move.name = "MoveOut"
		move.pressed.connect(_confirm_move_out)
		body.add_child(move)

func _age_index(id: String) -> int:
	for i in Canon.data().ages.size():
		if Canon.data().ages[i].id == id:
			return i
	return 0

func _show_gift(id: String) -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Quincena!", 30, Kit.GOLD, true))
	if id.is_empty():
		body.add_child(Kit.paragraph("Payday came and went. You already own everything this chest can hold.", 15, Kit.MUTED))
	else:
		var entry := Depa.item(id)
		if entry.has("art"):
			body.add_child(Kit.picture(art.texture(entry.art), Vector2(0, 120), false, true))
		body.add_child(Kit.label(item_name(entry), 20, Kit.CREAM, true))
		body.add_child(Kit.paragraph("It's in your collection.", 14, Kit.MUTED))
	var done := Kit.button("Nice", "go", 18)
	done.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(done)

func item_name(entry: Dictionary) -> String:
	return tr(entry.name) % tr(entry.who) if entry.has("who") else tr(entry.name)

func _confirm_move_out() -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Moving day?", 28, Kit.GOLD, true))
	body.add_child(Kit.paragraph("You go back to a rooftop room with a moving-day badge. You keep your collection and everyone you've met. Your wall gets smaller.", 15, Kit.CREAM))
	var go := Kit.button("Pack the truck", "go", 18)
	go.name = "ConfirmMove"
	go.pressed.connect(func() -> void:
		depa.move_out()
		Kit.close_sheet(body)
		show_depa())
	body.add_child(go)
	var stay := Kit.button("Stay a while")
	stay.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(stay)

## Everything you can earn, what you own, and what you use.
func show_collection() -> void:
	var view := Control.new()
	view.name = "CollectionView"
	_open(view)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.add_child(scroll)
	var inset := MarginContainer.new()
	for side in ["left", "right", "top"]:
		inset.add_theme_constant_override("margin_" + side, 14)
	inset.add_theme_constant_override("margin_bottom", 24)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inset)
	var body := Kit.column(10)
	inset.add_child(body)
	var top := Kit.row()
	var back := Kit.button("‹ Your place", "plain", 15)
	back.name = "Back"
	back.pressed.connect(show_depa)
	top.add_child(back)
	var title := Kit.label("Collection", 26, Kit.CREAM, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	body.add_child(top)
	var owned: int = depa.state.owned.size()
	body.add_child(Kit.paragraph(tr("%d of %d. Nothing here is for sale.") % [owned, Depa.all_items().size()], 14, Kit.MUTED))
	for section in [["skin", "Street", "The ground your Pleito fights happen on."], ["frame", "Rings", "The ring under your people on the street."], ["decor", "Wall", tr("Decor for your place. Room for %d right now.") % depa.wall_room()]]:
		body.add_child(Kit.label(section[1], 19, Kit.GOLD, true))
		body.add_child(Kit.paragraph(section[2], 13, Kit.MUTED))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for entry in Depa.all_items():
			if entry.kind == section[0]:
				grid.add_child(_item_tile(entry))
		body.add_child(grid)
	_bichos_shelf(body)

func _item_tile(entry: Dictionary) -> Control:
	var have := depa.owns(entry.id)
	var used: bool = depa.state.get(entry.kind, "") == entry.id or entry.id in depa.state.wall
	var tile := Button.new()
	tile.name = "Item_" + str(entry.id)
	tile.custom_minimum_size = Vector2(0, 150)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.focus_mode = Control.FOCUS_NONE
	tile.disabled = not have
	tile.clip_contents = true
	for state in ["normal", "hover", "pressed", "disabled"]:
		tile.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if state == "pressed" else Kit.PANEL, Kit.GOLD if used else Kit.LINE if have else Color(Kit.LINE, 0.4), 12, 2 if used else 1, 0))
	tile.pressed.connect(func() -> void:
		if entry.kind == "decor":
			depa.toggle_wall(entry.id)
		else:
			depa.equip(entry.id)
		show_collection())
	var inner := Kit.column(4)
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		inner.set("offset_" + side, 8 if side in ["left", "top"] else -8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(inner)
	inner.add_child(_preview(entry, have))
	var name_label := Kit.label(item_name(entry), 14, Kit.CREAM if have else Kit.MUTED)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	inner.add_child(name_label)
	var status := "In use" if used else ("Tap to hang it" if entry.kind == "decor" else "Tap to use") if have else str(entry.how)
	var note := Kit.paragraph(status, 12, Kit.GOLD if used else Kit.GREEN if have else Kit.MUTED)
	note.max_lines_visible = 2
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(note)
	return tile

## Bichos del barrio: the critters you've befriended on Hora Pico's streets. The ones you
## haven't met yet are dark silhouettes with a hint where to look; meeting one again shines it up.
func _bichos_shelf(body: Control) -> void:
	var critters: Array = load("res://pocket/hora_pico/run.gd").content().get("critters", [])
	var friends: Dictionary = profile.data.extra.get("bichos", {})
	body.add_child(Kit.label("Bichos", 19, Kit.GOLD, true))
	body.add_child(Kit.paragraph(tr("Critters you've befriended on Hora Pico's streets: %d of %d. Tap one on the board to make a friend.") % [critters.filter(func(c: Dictionary) -> bool: return friends.has(c.id)).size(), critters.size()], 13, Kit.MUTED))
	var grid := GridContainer.new()
	grid.name = "Bichos"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for critter in critters:
		var met := int(friends.get(critter.id, 0))
		var tile := Kit.panel(Kit.PANEL, Kit.GOLD if met >= 6 else Kit.LINE if met > 0 else Color(Kit.LINE, 0.4), 12, 8)
		tile.name = "Bicho_" + str(critter.id)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner := Kit.column(4)
		tile.add_child(inner)
		var sprite := "bicho_" + str(critter.id)
		var face := Kit.picture(art.frame(sprite, "idle") if art.is_maqueta(sprite) else null, Vector2(0, 64))
		face.modulate = Color.WHITE if met > 0 else Color(0.05, 0.04, 0.1, 0.9)
		inner.add_child(face)
		var name_label := Kit.label(tr(critter.name) if met > 0 else "???", 14, Kit.CREAM if met > 0 else Kit.MUTED, true)
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		inner.add_child(name_label)
		var badge := ""
		if met > 0:
			badge = (tr("Gold") if met >= 6 else tr("Silver") if met >= 3 else tr("Bronze")) + " · ×%d" % met
		var note := Kit.paragraph(badge + "\n" + tr(critter.plain) if met > 0 else tr(critter.hint), 12, Kit.GOLD if met >= 6 else Kit.MUTED)
		note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		inner.add_child(note)
		grid.add_child(tile)
	body.add_child(grid)

func _preview(entry: Dictionary, have: bool) -> Control:
	var shade := Color.WHITE if have else Color(0.35, 0.38, 0.45)
	if entry.kind == "decor":
		var out := Kit.picture(art.texture(entry.art), Vector2(0, 70), entry.id.begins_with("poster_"), not entry.id.begins_with("poster_"))
		out.modulate = shade
		return out
	var swatch := Control.new()
	swatch.custom_minimum_size.y = 70
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.draw.connect(func() -> void:
		if entry.kind == "skin":
			swatch.draw_rect(Rect2(Vector2.ZERO, swatch.size), Color(entry.base) * shade)
			var half := swatch.size * Vector2(0.5, 0.5)
			for i in 4:
				var cell := Rect2(Vector2(half.x * (i % 2), half.y * (i / 2)), half).grow(-3)
				swatch.draw_rect(cell, Color(Color(entry.mine if i >= 2 else entry.theirs), 0.4) * shade)
		else:
			var middle := swatch.size * 0.5
			swatch.draw_set_transform(middle, 0.0, Vector2(1, 0.45))
			swatch.draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.35))
			for ring in int(entry.rings):
				swatch.draw_arc(Vector2.ZERO, 30.0 - ring * 5.0, 0, TAU, 32, Color(entry.color) * shade, 3.0)
			swatch.draw_set_transform(Vector2.ZERO))
	return swatch

## The one-minute visit: collect, then straight into today's chamba.
func _check_in(body: Control) -> void:
	var waiting := depa.pending(now())
	var line := Kit.row()
	var collect := Kit.button(tr("Collect %d Varos") % waiting if waiting > 0 else "Nothing yet", "gold", 16)
	collect.name = "Collect"
	collect.disabled = waiting <= 0
	collect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collect.pressed.connect(func() -> void:
		var paid := depa.collect(now())
		show_depa()
		if paid.rent > 0:
			_rent_notice(paid))
	collect.clip_text = true
	collect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	collect.custom_minimum_size.x = 0
	line.add_child(collect)
	if online():
		var chamba := Kit.button("Played today" if depa.daily_done(now()) else "Today's chamba", "go" if not depa.daily_done(now()) else "plain", 16)
		chamba.name = "Chamba"
		chamba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chamba.clip_text = true
		chamba.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		chamba.custom_minimum_size.x = 0
		chamba.pressed.connect(func() -> void: open_mode("pleito", true))
		line.add_child(chamba)
	body.add_child(line)
	var hours := float(depa.away(now())) / 3600.0
	body.add_child(Kit.paragraph(tr("You have %d apartment Varos. Your rooms make %d an hour and fill up after 8 hours (%.1f hours so far). They never count inside a run.") % [int(depa.state.varos), depa.per_hour(), hours], 13, Kit.MUTED))

func _rent_notice(paid: Dictionary) -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Rent day", 28, Kit.CHILI, true))
	var text := tr("The landlord came by and took %d Varos.") % int(paid.rent)
	if int(paid.rent) < int(paid.rent_due):
		text += " " + tr("It was all you had. He'll be back next week.")
	body.add_child(Kit.paragraph(text, 15, Kit.CREAM))
	var done := Kit.button("Fair enough", "go", 18)
	done.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(done)

func _rooms(body: Control) -> void:
	body.add_child(Kit.label("Rooms", 18, Kit.CREAM, true))
	body.add_child(Kit.paragraph(tr("Upgrades cost apartment Varos and count %d toward moving up. Rent this week: %d, charged at the first collection of each week.") % [Depa.UPGRADE_XP, int(Depa.RENT[depa.stage()])], 13, Kit.MUTED))
	for entry in Depa.ROOMS:
		var card := Kit.panel()
		var line := Kit.row(10)
		card.add_child(line)
		var text := Kit.column(2)
		line.add_child(text)
		var level := int(depa.state.rooms[entry.id])
		var open := depa.room_open(str(entry.id))
		text.add_child(Kit.label(tr("%s · level %d") % [tr(entry.name), level] if open else tr(entry.name), 16, Kit.CREAM if open else Kit.MUTED, true))
		text.add_child(Kit.paragraph(entry.line, 13, Kit.MUTED))
		if open and level > 0:
			text.add_child(Kit.label(tr("%d an hour") % (int(entry.rate) * level), 13, Kit.GOLD))
		var button := Kit.button("", "plain", 14)
		button.name = "Upgrade_" + str(entry.id)
		button.custom_minimum_size.x = 112
		if not open:
			button.text = tr("Stage %s") % ROMAN[int(entry.stage)]
			button.disabled = true
		elif level >= Depa.MAX_LEVEL:
			button.text = "Top level"
			button.disabled = true
		else:
			var cost := depa.upgrade_cost(str(entry.id))
			button.text = (tr("Open · %d") if level == 0 else tr("Upgrade · %d")) % cost
			button.disabled = int(depa.state.varos) + depa.pending(now()) < cost
			button.pressed.connect(func() -> void:
				depa.upgrade(str(entry.id), now())
				show_depa())
		line.add_child(button)
		body.add_child(card)

## What the match did for the apartment.
func reward_lines(body: Control) -> void:
	# La Tabla first: the points this match earned and where that puts you this week.
	var points := Kit.label("Counting your points…", 20, Kit.MUTED, true)
	points.name = "Points"
	body.add_child(points)
	var more := Kit.paragraph("", 13, Kit.MUTED)
	more.name = "PointsMore"
	more.visible = false
	body.add_child(more)
	_fill_points(points, more)
	# Your place, in one line; the details live in the apartment.
	var reward: Dictionary = last_reward
	if reward.is_empty():
		return
	var news: Array = []
	if reward.stage_up:
		news.append(tr("you moved to %s") % tr(Depa.STAGES[int(reward.stage)].name))
	var count: int = reward.met.size() + reward.items.size()
	if count > 0:
		news.append(tr("%d new in your place") % count)
	var line := Kit.paragraph(tr("Your place: +%d XP") % int(reward.xp) + ("" if news.is_empty() else " · " + " · ".join(news)), 13, Kit.MUTED)
	line.name = "Reward"
	body.add_child(line)

func _fill_points(points: Label, more: Label) -> void:
	var answer: Dictionary = await submission()
	if not is_instance_valid(points):
		return
	var earned: Variant = answer.get("points")
	if earned is Dictionary:
		points.text = tr("+%d points · #%d this week") % [int(earned.earned), int(earned.rank)] if earned.get("rank") != null else tr("+%d points") % int(earned.earned)
		points.add_theme_color_override("font_color", Kit.GOLD)
		var notes: Array = []
		if earned.get("ahead") is Dictionary:
			notes.append(tr("%d behind %s") % [int(earned.ahead.gap), str(earned.ahead.alias)])
		var counted: Variant = earned.get("counted")
		if counted is Array and not counted.has(int(earned.earned)):
			notes.append(tr("Doesn't beat your 2 best here today"))
		if not notes.is_empty():
			more.text = " · ".join(notes)
			more.visible = true
	elif answer.get("reason") == "offline":
		points.text = tr("Play online to get on the leaderboard")
	elif answer.get("status") == "quarantined":
		points.text = tr("This match couldn't be checked, so it earns no points")
	else:
		points.text = tr("Couldn't reach the leaderboard. This match stays on your phone.")
