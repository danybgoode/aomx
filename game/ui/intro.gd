extends Control
## The opening: somebody comes up from the Metro at dawn with a speaker on wheels, the street wakes up around
## them, two clubs are already waiting at Cibeles, and the name of the game lands. Any key, click or tap skips it.
## The first time it plays whole; after that, only the ending. Scenery: art/pixel/intro.py. View only.

signal finished

const HudSkin = preload("res://ui/hud_skin.gd")
const PixelActor = preload("res://pixel_actor.gd")
const ENDING_AT := 5.0  # where it starts for whoever has seen it
const LANDS := 5.9
const LEAVES := 8.2
const WALL := 138.0  # where the houses meet the pavement, in pixels of the scene
const SCENE := Vector2(320, 190)
const PLAZA := 430.0
const STOPS := 398.0
# who, club, act while they wait, where they stand, which way they look
const CREW := [["taquero", "blue", "serve", Vector2(330, 152), 1], ["asambleista", "blue", "idle", Vector2(349, 158), 1], ["barista", "blue", "idle", Vector2(312, 160), 1],
	["godin", "red", "idle", Vector2(516, 152), -1], ["broker", "red", "idle", Vector2(536, 159), -1], ["mirrey", "red", "idle", Vector2(553, 153), -1]]

# The top band of each sky, to fill whatever a tall screen shows above it.
const HIGH_SKY := [Color("1b1028"), Color("141d4b"), Color("6d46b5"), Color("6cb0ee")]

var clock := 0.0
var done := false
var art: RefCounted
var actors: PixelActor
var player: AudioStreamPlayer
var hint: Label

func begin(pictures: RefCounted, seen: bool, volume_db: float, muted: bool) -> void:
	art = pictures
	actors = PixelActor.new()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = ENDING_AT if seen else 0.0
	hint = Label.new()
	hint.text = "Tap or press any key to skip"
	HudSkin.label(hint, 14, HudSkin.PAPER)
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Color("1b1028"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -34.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	# A browser stays silent until somebody touches the page, and touching it skips this.
	if not muted and not OS.has_feature("web"):
		player = AudioStreamPlayer.new()
		player.stream = load("res://assets/audio/street/intro.mp3")
		player.volume_db = volume_db
		add_child(player)
		player.play(clock)

func _input(event: InputEvent) -> void:
	if done or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo():
		finish()

func finish() -> void:
	if done:
		return
	done = true
	finished.emit()
	var goodbye := create_tween()
	goodbye.tween_property(self, "modulate:a", 0.0, 0.25)
	if player != null:
		goodbye.parallel().tween_property(player, "volume_db", -40.0, 0.25)
	goodbye.tween_callback(queue_free)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	# The first frames after loading can be long: nobody should miss the Metro because of them.
	clock += minf(delta, 0.05)
	hint.modulate.a = clampf(clock - 1.0, 0.0, 0.75) * clampf(LANDS - clock, 0.0, 1.0)
	queue_redraw()
	if clock >= LEAVES:
		finish()

static func _ease(from: float, to: float, at: float) -> float:
	var part := clampf((at - from) / (to - from), 0.0, 1.0)
	return part * part * (3.0 - 2.0 * part)

static func walker_x(at: float) -> float:
	return 92.0 + (STOPS - 92.0) * clampf((at - 0.6) / 5.0, 0.0, 1.0)

## How many screen pixels a drawn pixel takes: always whole, and on a phone upright the scene is cut, not shrunk.
static func times(view: Vector2) -> float:
	return maxf(1.0, floorf(minf(view.x / 190.0, view.y / 180.0)))

func _draw() -> void:
	if art == null:
		return
	var k := times(size)
	var wide := ceilf(size.x / k)
	var high := ceilf(size.y / k)
	var shake := 0.0
	if clock > LANDS and clock < LANDS + 0.35:
		shake = roundf(sin(clock * 90.0) * 3.0 * (1.0 - (clock - LANDS) / 0.35))
	# At the end one looks up a little: there has to be sky for the name, above the goddess and not on her.
	var top := floorf((high - SCENE.y) * 0.62) + roundf(14.0 * _ease(4.4, 5.8, clock)) + shake
	draw_set_transform(Vector2(0, top * k), 0.0, Vector2(k, k))
	var eye := roundf(lerpf(118.0, PLAZA, _ease(0.8, 5.7, clock)) - wide * 0.5)
	# --- the sky, from the last hour of the night to the first of the day ---
	var hour := clampf(clock / 1.75, 0.0, 2.999)
	for page in [int(hour), int(hour) + 1]:
		var tone := 1.0 if page == int(hour) else fposmod(hour, 1.0)
		var heaven: Texture2D = art.frame("px_intro_sky", "f%d" % page)
		draw_rect(Rect2(0, -top - 8.0, wide, maxf(0.0, top + 4.0)), Color(HIGH_SKY[page], tone))
		for x in range(0, int(wide), 320):
			draw_texture(heaven, Vector2(x, -4), Color(1, 1, 1, tone))
	var light := Color("6f66b8").lerp(Color.WHITE, _ease(0.6, 4.4, clock))
	var sun := _ease(2.2, 5.6, clock)
	if sun > 0.0:
		draw_circle(Vector2(PLAZA + 74.0 - eye * 0.6 - PLAZA * 0.4 + wide * 0.2, 128.0 - sun * 62.0).round(), 15.0, Color("fff0a0"))
	draw_texture(art.texture("px_intro_far"), Vector2(roundf(-60.0 - eye * 0.25), 50), light)
	for x in range(-int(fposmod(eye, 320.0)), int(wide), 320):
		draw_texture(art.texture("px_intro_ground"), Vector2(x, WALL), light)
	draw_rect(Rect2(0, WALL + 59.0, wide, maxf(0.0, high - top - WALL)), Color("3c3854") * light)
	draw_texture(art.texture("px_intro_street"), Vector2(-200.0 - eye, 6.0), light)
	# --- the taqueria opens as they walk by ---
	var open := int(clampf((clock - 1.3) / 0.13, 0.0, 5.0))
	if open > 0:
		_person("taquero", "blue", "serve", Vector2(162, 136), 1, clock * 1000.0, eye, Color.WHITE)
		draw_rect(Rect2(126.0 + 13.0 - eye, 129, 70, 9), Color("fffdf4"))
		for tile in 12:
			draw_rect(Rect2(126.0 + 12.0 + tile * 6.0 - eye, 132, 6, 6), Color("d8323f") if tile % 2 else Color("fffdf4"))
	draw_texture(art.frame("px_intro_shutter", "f%d" % open), Vector2(138.0 - eye, 104), light)
	draw_texture(art.frame("px_intro_fuente", "f%d" % (int(clock / 0.17) % 6)), Vector2(PLAZA - 120.0 - eye, 38), light)
	draw_texture(art.frame("px_intro_metro", "f0"), Vector2(70.0 - eye, 70), light)
	# --- everybody ---
	var party := clock > LANDS
	for who: Array in CREW:
		_person(who[0], who[1], "party" if party else who[2], who[3], who[4], clock * 1000.0 + who[3].x * 7.0, eye, light)
	var here := walker_x(clock)
	var walking := here < STOPS
	var foot := Vector2(here, 164.0 - 8.0 * (1.0 - _ease(0.4, 1.0, clock)))
	var cart := Vector2(maxf(98.0, here - 27.0), foot.y + roundf(30.0 * (1.0 - _ease(0.8, 1.5, clock))))
	if clock > 0.4:
		var bump := int(clock / 0.12) % 2 if walking or party else 0
		if clock > 1.35:
			draw_line(Vector2(cart.x + 9.0 - eye, cart.y - 8.0).round(), Vector2(here - 5.0 - eye, foot.y - 11.0).round(), Color("ffd05a"), 1.0)
		# On the stairs only what is above the wall shows.
		var shows := clampf(168.0 - cart.y + 32.0, 0.0, 34.0)
		draw_texture_rect_region(art.frame("px_intro_carrito", "f%d" % bump), Rect2(Vector2(cart.x - 14.0 - eye, cart.y - 32.0).round(), Vector2(28, shows)), Rect2(0, 0, 28, shows), light)
		_person("foraneo", "blue", "walk" if walking else "party" if party else "idle", foot, 1, clock * 1000.0, eye, light)
	draw_texture(art.frame("px_intro_metro", "f1"), Vector2(70.0 - eye, 70 + 26), light)
	# The dog was asleep outside the taqueria. Now it has plans.
	var dog := maxf(196.0, minf(here - 62.0, STOPS - 66.0))
	var chasing := here - 62.0 > 196.0 and walking
	var trot: String = "walk_a" if int(clock / 0.13) % 2 else "walk_b"
	var pose := trot if chasing else "idle" if here > 190.0 else "sleep_%d" % (int(clock / 0.3) % 6)
	draw_texture(art.frame("px_critter_firulais", pose), (Vector2(dog - eye, 166) - art.pivot("px_critter_firulais")).round(), light)
	if party:
		for note in 4:
			var life := fposmod(clock - LANDS + note * 0.4, 1.6) / 1.6
			var at := Vector2(cart.x - eye + sin(life * 6.0 + note) * 7.0 + (note - 1.5) * 7.0, cart.y - 34.0 - life * 34.0).round()
			var ink := Color(["ffd05a", "ff7fb0", "7be0c8", "fffdf4"][note], 1.0 - life)
			draw_rect(Rect2(at, Vector2(3, 2)), ink)
			draw_rect(Rect2(at + Vector2(2, -6), Vector2(1, 6)), ink)
			draw_rect(Rect2(at + Vector2(3, -6), Vector2(2, 1)), ink)
	draw_set_transform(Vector2.ZERO)
	# --- the name ---
	var dark := 1.0 - _ease(0.0, 0.7, clock) if clock < 1.0 else 0.0
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Color("1b1028"), dark))
	if clock > LANDS - 0.28:
		var logo: Texture2D = HudSkin.LOGO
		var fall := clampf((clock - LANDS + 0.28) / 0.28, 0.0, 1.0)
		var after := clock - LANDS
		var squash := 1.0 + (2.2 * (1.0 - fall * fall) if after < 0.0 else exp(-after * 7.0) * sin(after * 26.0) * 0.07)
		var crown := (top - shake + 61.0) * k
		var room := Vector2(minf(size.x * 0.86, size.y * 0.95), minf(size.y * 0.42, crown - 6.0))
		var shape := logo.get_size() * minf(room.x / logo.get_width(), room.y / logo.get_height())
		var middle := Vector2(size.x * 0.5, crown - shape.y * 0.5 - minf(12.0 * k, (crown - shape.y) * 0.5) + shake * k)
		draw_texture_rect(logo, Rect2(middle - shape * squash * 0.5, shape * squash), false, Color(1, 1, 1, minf(1.0, fall * 4.0)))

func _person(who: String, club: String, act: String, at: Vector2, way: int, ms: float, eye: float, light: Color) -> void:
	var pose := actors.pose(who, club, act, Vector2(way, 0.0 if act == "walk" else 0.5), ms)
	if act == "party":
		pose = actors.pose(who, club, act, Vector2(way, 0.5), ms)
	var origin: Vector2 = pose.origin
	var place := Vector2(at.x - eye, at.y).round()
	draw_rect(Rect2(place + Vector2(-9, -1), Vector2(18, 3)), Color(0.1, 0.06, 0.16, 0.3))
	if pose.flip:
		var own: Vector2 = pose.texture.get_size()
		draw_texture_rect(pose.texture, Rect2(place.x + origin.x - own.x, place.y - origin.y, -own.x, own.y), false, light)
	else:
		draw_texture(pose.texture, place - origin, light)
