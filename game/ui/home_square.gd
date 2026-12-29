extends TextureRect
## The square behind the menus, in the light of the player's own clock: morning when it is morning,
## and at night the windows and lamps are on.

const Daylight = preload("res://ui/daylight.gd")
const LAMPS := [Vector2(-86, -86), Vector2(28, 126), Vector2(126, 28), Vector2(-126, 30), Vector2(30, -126), Vector2(176, 176),
	Vector2(98, 94), Vector2(-46, 186), Vector2(184, -42), Vector2(46, 152), Vector2(-92, -92), Vector2(0, 0)]  # art/pixel/menu.py, in world units
const SHIFT := 10  # tiles between the map's corner and the fountain
const CENTER := Vector2(320, 214)
## Hour of the day: second of the match with that light.
const CLOCK := [[0.0, 600.0], [5.0, 790.0], [6.5, 870.0], [7.2, 900.0], [7.8, 0.0], [10.0, 200.0], [16.0, 220.0], [18.0, 300.0], [19.0, 365.0], [20.0, 440.0], [21.0, 490.0], [24.0, 600.0]]

var hour := -1.0  # a fixed hour, for pictures and tests

func _init() -> void:
	texture = preload("res://assets/render/menu/home.png")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = preload("res://ui/crisp_pixel.gdshader")
	var spots := LAMPS.map(func(at: Vector2) -> Vector3: return Vector3(at.x / 24.0 + SHIFT, at.y / 24.0 + SHIFT, 2.6))
	material.set_shader_parameter("lamps", ImageTexture.create_from_image(Daylight.light_map(Vector2i.ONE * SHIFT * 2, spots)))
	material.set_shader_parameter("lamp_low", Vector2.ONE * -Daylight.MARGIN)
	material.set_shader_parameter("lamp_size", Vector2.ONE * (SHIFT + Daylight.MARGIN) * 2.0)
	material.set_shader_parameter("board_origin", CENTER - Vector2(0, SHIFT * 24.0))

func _ready() -> void:
	resized.connect(light)
	visibility_changed.connect(light)
	var minute := Timer.new()
	minute.wait_time = 60.0
	minute.autostart = true
	minute.timeout.connect(light)
	add_child(minute)
	light()

static func match_second(at: float) -> float:
	for i in range(1, CLOCK.size()):
		if at <= CLOCK[i][0]:
			# Early morning is second 0, right after dawn at 870.
			var from: float = CLOCK[i - 1][1] if CLOCK[i][1] >= CLOCK[i - 1][1] else 0.0
			return lerpf(from, CLOCK[i][1], (at - CLOCK[i - 1][0]) / (CLOCK[i][0] - CLOCK[i - 1][0]))
	return 600.0

func light() -> void:
	if not is_visible_in_tree():
		return
	var clock := Time.get_time_dict_from_system()
	var now := Daylight.at(match_second(hour if hour >= 0.0 else clock.hour + clock.minute / 60.0))
	var art := texture.get_size()
	var zoom := maxf(size.x / art.x, size.y / art.y)
	var values := {"sun": now.sun, "shade": now.shade, "haze": now.haze, "dark": now.dark, "zoom": zoom,
		"view_size": get_viewport_rect().size, "view_origin": global_position + (size - art * zoom) * 0.5}
	for what: String in values:
		material.set_shader_parameter(what, values[what])
