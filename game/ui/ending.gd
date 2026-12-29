extends "res://ui/intro.gd"
## How a match ends, on the street where the game opens. A win: your club has Cibeles, and the others walk home.
## A loss: they have Cibeles, and yours are at the taquería, in the rain, under a tarp. A draw: one taquería, two
## clubs. The result card comes down over the sky and the street goes on living under it. View only.

signal settled

const SETTLES := {"win": 4.4, "loss": 5.0, "draw": 3.0}
const TUNES := {"win": "final-gana", "loss": "final-pierde", "draw": "final-empate"}
const TAQUERIA := 184.0
const PARTY := [Vector2(400, 154), Vector2(461, 154), Vector2(381, 161), Vector2(480, 161), Vector2(362, 154), Vector2(499, 154)]
const CONFETTI := [Color("ffd05a"), Color("ff7fb0"), Color("7be0c8"), Color("fffdf4"), Color("6cb0ee")]

var outcome := "win"
var ours: Array = []  # who they are, by their pixel names
var theirs: Array = []
var is_settled := false
var still := false

## `quiet` is reduced motion: one picture, and the card at once.
func show_ending(pictures: RefCounted, how: String, club: Array, rivals: Array, volume_db: float, muted: bool, quiet: bool) -> void:
	outcome = how
	ours = club
	theirs = rivals
	still = quiet
	art = pictures
	actors = PixelActor.new()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hint = Label.new()
	hint.text = "Tap the street to see the board"
	HudSkin.label(hint, 14, HudSkin.PAPER)
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Color("1b1028"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -30.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.modulate.a = 0.0
	add_child(hint)
	if not muted and not quiet:
		player = AudioStreamPlayer.new()
		player.stream = load("res://assets/audio/street/%s.mp3" % TUNES[outcome])
		player.volume_db = volume_db
		add_child(player)
		player.play()
	if quiet:
		clock = SETTLES[outcome] + 2.0
		_settle()

func _settle() -> void:
	if is_settled:
		return
	is_settled = true
	clock = maxf(clock, SETTLES[outcome])
	hint.modulate.a = 0.85
	settled.emit()
	queue_redraw()

## Before the card, anything brings the card. After it, touching the street itself goes back to the board.
func _input(event: InputEvent) -> void:
	if done or is_settled or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	# The last order of the match is still under the finger: nobody meant to skip with it.
	if event.is_pressed() and not event.is_echo() and clock > 0.6:
		_settle()

func _gui_input(event: InputEvent) -> void:
	if is_settled and event is InputEventMouseButton and event.is_pressed():
		accept_event()
		finish()

func _process(delta: float) -> void:
	if still:
		return
	clock += minf(delta, 0.05)
	queue_redraw()
	if clock >= SETTLES[outcome]:
		_settle()

func _eye() -> float:
	match outcome:
		"win": return lerpf(530.0, PLAZA, _ease(0.5, 2.4, clock))
		"loss": return lerpf(PLAZA + 6.0, TAQUERIA, _ease(1.5, 3.9, clock))
	return lerpf(TAQUERIA + 40.0, TAQUERIA, _ease(0.2, 2.2, clock))

func _draw() -> void:
	if art == null:
		return
	var k := times(size)
	var wide := ceilf(size.x / k)
	var high := ceilf(size.y / k)
	var top := floorf((high - SCENE.y) * 0.62) + 14.0
	# On a low screen the card needs the sky, so the street goes down as far as its feet allow.
	top = maxf(top, high - 176.0)
	draw_set_transform(Vector2(0, top * k), 0.0, Vector2(k, k))
	var eye := roundf(_eye() - wide * 0.5)
	var night := outcome == "loss"
	var page := 0 if night else 3
	var light := Color("7c78c4") if night else Color.WHITE
	draw_rect(Rect2(0, -top - 8.0, wide, maxf(0.0, top + 4.0)), HIGH_SKY[page])
	for x in range(0, int(wide), 320):
		draw_texture(art.frame("px_intro_sky", "f%d" % page), Vector2(x, -4))
	if outcome == "win":
		draw_circle(Vector2(wide * 0.5 + 92.0, 44.0).round(), 15.0, Color("fff0a0"))
		_draw_rockets(wide)
	draw_texture(art.texture("px_intro_far"), Vector2(roundf(-60.0 - eye * 0.25), 50), light)
	for x in range(-int(fposmod(eye, 320.0)), int(wide), 320):
		draw_texture(art.texture("px_intro_ground"), Vector2(x, WALL), light)
	draw_rect(Rect2(0, WALL + 59.0, wide, maxf(0.0, high - top - WALL)), Color("3c3854") * light)
	draw_texture(art.texture("px_intro_street"), Vector2(-200.0 - eye, 6.0), light)
	_draw_counter(eye, light)
	draw_texture(art.frame("px_intro_fuente", "f%d" % _beat(0.17, 6)), Vector2(PLAZA - 120.0 - eye, 38), light)
	match outcome:
		"win": _draw_win(eye, light)
		"loss": _draw_loss(eye, light, wide, high - top)
		_: _draw_draw(eye, light)
	draw_set_transform(Vector2.ZERO)
	if clock < 0.5:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Color("1b1028"), 1.0 - clock / 0.5))

func _beat(seconds: float, count: int) -> int:
	return int(clock / seconds) % count

## The taquería never closes, whoever won. Whoever serves in it has a favourite and does not say.
func _draw_counter(eye: float, light: Color) -> void:
	var warm := Color("fff2cf") if outcome == "loss" else Color.WHITE
	if outcome == "loss":
		# The only place with the lights on: the counter and its sign, as they look by day.
		for lit: Rect2 in [Rect2(338, 98, 72, 30), Rect2(332, 82, 84, 11)]:
			draw_texture_rect_region(art.texture("px_intro_street"), Rect2(lit.position + Vector2(-200.0 - eye, 6.0), lit.size), lit, warm)
	_person("taquero", "blue", "serve", Vector2(162, 136), 1, clock * 1000.0, eye, warm)
	draw_rect(Rect2(139.0 - eye, 129, 70, 9), Color("fffdf4") * warm)
	for tile in 12:
		draw_rect(Rect2(138.0 + tile * 6.0 - eye, 132, 6, 6), (Color("d8323f") if tile % 2 else Color("fffdf4")) * warm)
	draw_texture(art.frame("px_intro_shutter", "f5"), Vector2(138.0 - eye, 104), light)

func _draw_win(eye: float, light: Color) -> void:
	# The others go home by Metro, the last one looking back.
	for i in mini(4, theirs.size()):
		var x := 520.0 + i * 24.0 + maxf(0.0, clock - 0.2 - (3 - i) * 0.12) * 46.0
		if x < 900.0:
			_person(theirs[i], "red", "walk", Vector2(x, 153.0 + (i % 2) * 6.0), 1, clock * 1000.0 + i * 130.0, eye, light)
	for i in range(mini(PARTY.size(), ours.size()) - 1, -1, -1):
		var place: Vector2 = PARTY[i]
		var from := place + Vector2(-90.0 if place.x < PLAZA else -40.0, 0)
		var here := from.lerp(place, clampf((clock - 0.3 - i * 0.12) / 1.5, 0.0, 1.0))
		_person(ours[i], "blue", "party" if here.is_equal_approx(place) else "walk", here.round(), 1 if place.x < PLAZA else -1 if here.is_equal_approx(place) else 1, clock * 1000.0 + i * 90.0, eye, light)
	draw_texture(art.frame("px_intro_carrito", "f%d" % _beat(0.12, 2)), Vector2(416.0 - eye, 132), light)
	_dog(Vector2(444, 167), "walk_a" if _beat(0.16, 2) else "walk_b", eye, light)
	for i in 90:
		var fall := fposmod(clock * (26.0 + i % 5 * 5.0) + i * 41.0, 190.0)
		if clock < 1.2 + (i % 7) * 0.1 and not still:
			continue
		var at := Vector2(PLAZA - 170.0 + fposmod(i * 73.0, 340.0) + sin(clock * 2.0 + i) * 5.0 - eye, fall - 20.0).round()
		draw_rect(Rect2(at, Vector2(2, 1) if (_beat(0.15, 2) + i) % 2 else Vector2(1, 2)), CONFETTI[i % CONFETTI.size()])

## Rockets from three rooftops. Nobody has a permit and everybody knows who it is.
func _draw_rockets(wide: float) -> void:
	for i in 3:
		var life := fposmod(clock + i * 0.77, 2.3)
		var at := Vector2(wide * [0.16, 0.8, 0.36][i], [18.0, 26.0, 4.0][i])
		var ink: Color = CONFETTI[(i + int((clock + i * 0.77) / 2.3)) % 3]
		if life < 0.6:
			draw_rect(Rect2(at.x, 90.0 - (90.0 - at.y) * life / 0.6, 1, 4), Color("fff0a0"))
		elif life < 1.5:
			var burst := (life - 0.6) / 0.9
			for ray in 12:
				for ring in 2:
					var out := Vector2.from_angle(TAU * ray / 12.0) * (6.0 + 16.0 * sqrt(burst)) * (1.0 if ring == 0 else 0.55)
					draw_rect(Rect2((at + out + Vector2(0, burst * burst * 6.0)).round(), Vector2(2, 2) if burst < 0.5 else Vector2.ONE), Color(ink if ring == 0 else Color("fffdf4"), 1.0 - burst * burst))

func _draw_loss(eye: float, light: Color, wide: float, floor_at: float) -> void:
	for i in range(mini(4, theirs.size()) - 1, -1, -1):
		_person(theirs[i], "red", "party", PARTY[i], 1 if i % 2 == 0 else -1, clock * 1000.0 + i * 90.0, eye, light.lerp(Color.WHITE, 0.25))
	# Light from the counter on a wet pavement.
	for band in 5:
		draw_rect(Rect2(140.0 - band * 7.0 - eye, 139.0 + band * 5.0, 68.0 + band * 14.0, 5), Color(1.0, 0.83, 0.45, 0.26 - band * 0.045))
	var under := Rect2(128.0 - eye, 104, 134, 72)
	_draw_rain(wide, floor_at, under)
	_sitters(ours.filter(func(who: String) -> bool: return who != "taquero").slice(0, 4), "blue", 146.0, eye, Color("d9d2ea"))
	_dog(Vector2(248, 168), "idle", eye, Color("c9c4e6"))
	draw_texture(art.frame("px_intro_lona", "f%d" % _beat(0.2, 6)), Vector2(127.0 - eye, 98), Color("b9b6e8"))

func _draw_rain(wide: float, floor_at: float, dry: Rect2) -> void:
	for i in 110:
		var speed := 210.0 + i % 4 * 30.0
		var at := Vector2(fposmod(i * 47.0 - clock * 34.0, wide + 20.0) - 10.0, fposmod(clock * speed + i * 83.0, floor_at + 60.0) - 50.0).round()
		if not dry.has_point(at):
			draw_line(at, at + Vector2(-1, 5), Color(0.75, 0.83, 1.0, 0.4), 1.0)
	for i in 26:
		var ground := Vector2(fposmod(i * 61.0, wide), 142.0 + fposmod(i * 17.3, maxf(20.0, floor_at - 144.0))).round()
		var life := fposmod(clock * 2.6 + i * 0.37, 1.0)
		if life < 0.5 and not dry.has_point(ground):
			draw_rect(Rect2(ground - Vector2(1.0 + life * 4.0, 0), Vector2(1, 1)), Color(0.8, 0.87, 1.0, 0.6))
			draw_rect(Rect2(ground + Vector2(1.0 + life * 4.0, 0), Vector2(1, 1)), Color(0.8, 0.87, 1.0, 0.6))

func _draw_draw(eye: float, light: Color) -> void:
	_sitters(theirs.filter(func(who: String) -> bool: return who != "taquero").slice(0, 3), "red", 200.0, eye, light)
	_sitters(ours.filter(func(who: String) -> bool: return who != "taquero").slice(0, 3), "blue", 118.0, eye, light)
	_dog(Vector2(192, 169), "idle", eye, light)

func _sitters(who: Array, club: String, from: float, eye: float, light: Color) -> void:
	for i in who.size():
		var id := "px_intro_sit_%s_%s" % [who[i], club]
		var at := Vector2(from + i * 27.0 - eye, 158.0 + (i % 2) * 5.0)
		draw_rect(Rect2(at + Vector2(-10, 0), Vector2(20, 2)), Color(0.1, 0.06, 0.16, 0.3))
		draw_texture(art.frame(id, "f%d" % ((_beat(0.42, 6) + i * 2) % 6)), (at - Vector2(20, 38)).round(), light)

func _dog(at: Vector2, pose: String, eye: float, light: Color) -> void:
	draw_texture(art.frame("px_critter_firulais", pose), (at - Vector2(eye, 0) - art.pivot("px_critter_firulais")).round(), light)
