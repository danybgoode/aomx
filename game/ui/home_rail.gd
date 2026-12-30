extends Control

# The home menu as a Metro line: one line, one station per section, each with its color.
signal go(section: String)
const HudSkin = preload("res://ui/hud_skin.gd")
const GAP := 10.0

class Station extends Button:
	var color := Color.WHITE
	var glyph: Texture2D
	var words := ""
	var wordless := false
	var lit := false
	var k := 1.0

	func _init() -> void:
		HudSkin.apply_button(self)
		add_theme_font_override("font", HudSkin.SIGN)
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func dress() -> void:
		text = "" if wordless else words
		add_theme_font_size_override("font_size", roundi(16.0 * k))
		# Without words the tile is the button, so it wears the color all the time.
		var face := color if lit or wordless else Color("2d2350")
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box := HudSkin.button("plain", "pressed" if state == "hover_pressed" else state)
			if state != "disabled":
				box.bg_color = face.lightened(0.12) if state == "hover" else face
				box.border_color = color.darkened(0.45) if lit or wordless else Color("130d26")
			box.set_corner_radius_all(roundi(9.0 * k))
			box.content_margin_left = 0.0 if wordless else tile().end.x + 10.0 * k
			if wordless:
				box.content_margin_right = 0.0
			add_theme_stylebox_override(state, box)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			add_theme_color_override(state, Color.WHITE)
		queue_redraw()

	func tile() -> Rect2:
		var side := size.y - HudSkin.LIP - 12.0 * k
		if wordless:
			return Rect2(Vector2((size.x - side) * 0.5, 6.0 * k), Vector2(side, side))
		return Rect2(Vector2(7.0, 6.0) * k, Vector2(side, side))

	func _draw() -> void:
		var box := tile()
		var sunk := 3.0 if button_pressed or get_draw_mode() == DRAW_PRESSED else 0.0
		box.position.y += sunk
		# Every picture sits on the same cream tile, like a Metro sign.
		var plate := HudSkin.bar(HudSkin.FLAT if disabled else HudSkin.BUTTONS.chosen[0] if lit else HudSkin.PAPER, 0, 8)
		plate.line = HudSkin.INK
		draw_style_box(plate, box)
		draw_texture_rect(glyph, box.grow(-box.size.x * 0.1), false, HudSkin.FADED if disabled else Color.WHITE)

var stations: Dictionary = {}
var lit := ""
var mode := "wide"
var band := Rect2()

func add_station(section: String, words: String, icon: String) -> Button:
	var station := Station.new()
	station.words = words
	station.tooltip_text = words
	station.glyph = HudSkin.ICONS[icon]
	station.color = HudSkin.STATIONS[section]
	station.pressed.connect(func() -> void: go.emit(section))
	stations[section] = station
	add_child(station)
	return station

func light(section: String) -> void:
	lit = section
	_place()

## `wide` is a column with words, `side` a column of icons and `tall` a row of icons.
func layout(new_mode: String, room: Vector2, top: float, k: float) -> void:
	mode = new_mode
	size = room
	for station: Station in stations.values():
		station.k = k
	set_meta("top", top)
	_place()

func side_columns(room: float) -> int:
	return 1 if (room - 2.0) / stations.size() >= 48.0 else 2

func _place() -> void:
	var top := float(get_meta("top", 0.0))
	var i := 0
	for section in stations:
		var station: Station = stations[section]
		station.lit = section == lit
		station.wordless = mode != "wide"
		var k := station.k
		match mode:
			"wide":
				station.position = Vector2(14.0 * k, top + i * (52.0 * k + GAP * k))
				station.size = Vector2(size.x - (14.0 if station.lit else 34.0) * k, 52.0 * k)
				if section == "exit":
					station.position.y = size.y - 66.0 * k
			"side":
				# Two by two on a short phone, so every station stays whole and easy to press.
				var lines := side_columns(size.y - top)
				var side_step := minf(52.0, (size.y - top - 2.0) / ceilf(float(stations.size()) / lines))
				station.size = Vector2(48, side_step - 4.0)
				station.position = Vector2(size.x * 0.5 + (-24.0 if lines == 1 else -50.0 + 52.0 * (i % lines)), top + (i / lines) * side_step)
			"tall":
				var step := size.x / stations.size()
				station.size = Vector2(minf(56.0, step - 5.0), 52)
				station.position = Vector2(step * (i + 0.5) - station.size.x * 0.5, top)
		station.dress()
		i += 1
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.055, 0.15, 0.6))
	var stops: Array = stations.values().filter(func(s: Station) -> bool: return s != stations.get("exit") or mode != "wide")
	if stops.size() < 2:
		return
	var way := PackedVector2Array()
	for stop: Station in stops:
		way.append(stop.position + stop.tile().get_center())
	draw_polyline(way, HudSkin.STATIONS.get(lit, Color.WHITE), 7.0 * stops[0].k)
