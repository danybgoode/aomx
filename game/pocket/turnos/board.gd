extends Control
## Draws the hex map: the terrain, the colonias and who holds them, everyone's people,
## and where the selected person can walk (light) or hit (red).

signal hex_tapped(at: Vector2i)

const Kit = preload("res://pocket/kit.gd")
const Game = preload("res://pocket/turnos/game.gd")
const SEAT_COLORS := [Color("63b3ee"), Color("d93a52"), Color("f1c765"), Color("a58be8")]
const FREE_COLOR := Color("a9b3c1")
const SQRT3 := 1.7320508

var hub: Control
var game: Game
var selected := -1 # uid of the selected person
var walk: Dictionary = {}
var hits: Array = []
var picked := Vector2i(-1, -1) # a colonia or hex tapped for its details
var viewer := 0 # whose people wear blue
var hint_at := Vector2i(-1, -1) # the advisor's suggestion, pulsing gold
var clock := 0.0

func _ready() -> void:
	clip_contents = true
	# Maqueta art is drawn at 2x with mipmaps; Classic stays pixel-sharp.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hub != null and hub.art.style == "maqueta" else CanvasItem.TEXTURE_FILTER_NEAREST

static func seat_color(s: int) -> Color:
	return SEAT_COLORS[s] if s >= 0 and s < SEAT_COLORS.size() else FREE_COLOR

func _process(delta: float) -> void:
	if hint_at.x >= 0:
		clock += delta
		queue_redraw()

func radius() -> float:
	var across := size.x / (SQRT3 * (float(Game.cols()) + 0.5))
	var down := size.y / (1.5 * float(Game.rows() - 1) + 2.0)
	return floorf(minf(across, down))

func origin() -> Vector2:
	var r := radius()
	var wide := SQRT3 * r * (float(Game.cols()) + 0.5)
	var tall := r * (1.5 * float(Game.rows() - 1) + 2.0)
	return Vector2((size.x - wide) * 0.5, (size.y - tall) * 0.5)

func center(at: Vector2i) -> Vector2:
	var r := radius()
	var w := SQRT3 * r
	return origin() + Vector2(w * (float(at.x) + 0.5 * float(at.y & 1)) + w * 0.5, r + 1.5 * r * float(at.y))

func corners(at: Vector2i, scale: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var c := center(at)
	var r := radius() * scale
	for k in 6:
		var angle := deg_to_rad(60.0 * float(k) - 90.0)
		points.append(c + Vector2(cos(angle), sin(angle)) * r)
	return points

func hex_at(point: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for row in Game.rows():
		for col in Game.cols():
			var at := Vector2i(col, row)
			var d := point.distance_squared_to(center(at))
			if d < best_d:
				best_d = d
				best = at
	return best if best_d <= radius() * radius() else Vector2i(-1, -1)

func select(uid: int) -> void:
	selected = uid
	walk = {}
	hits = []
	if game != null and uid >= 0:
		var i := game.unit_by_uid(uid)
		if i >= 0:
			walk = game.moves(i)
			hits = game.targets(i)
		else:
			selected = -1
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if game == null or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	var at := hex_at(event.position)
	if at.x >= 0:
		accept_event()
		hex_tapped.emit(at)

func _draw() -> void:
	if game == null:
		return
	var r := radius()
	var font := Kit.display()
	for row in Game.rows():
		for col in Game.cols():
			var at := Vector2i(col, row)
			var kind := Game.terrain_of(game.terrain_at(at))
			var fill := Color(str(kind.color))
			if (col + row) % 2 == 1:
				fill = fill.darkened(0.05)
			draw_colored_polygon(corners(at, 0.97), fill)
			var prop := str(kind.get("prop", ""))
			if not prop.is_empty() and game.city_at(at) < 0:
				_draw_picture(hub.art.texture(prop), center(at), r * 0.8, Color(1, 1, 1, 0.42))
	# Each colonia's ground, outlined in its holder's color.
	for c in game.cities.size():
		var city: Dictionary = game.cities[c]
		var color := seat_color(int(city.owner))
		for at in Game.around(city.at):
			if Game.on_map(at) and game.passable(at):
				draw_colored_polygon(corners(at, 0.97), Color(color, 0.16))
	for at in walk:
		draw_colored_polygon(corners(at, 0.9), Color(Kit.GREEN, 0.5))
		var edge := corners(at, 0.9)
		edge.append(edge[0])
		draw_polyline(edge, Color(Kit.CREAM, 0.9), 2.0)
	for c in game.cities.size():
		var city: Dictionary = game.cities[c]
		var color := seat_color(int(city.owner))
		var spot := center(city.at)
		var pts := corners(city.at, 0.94)
		draw_colored_polygon(pts, Color(color, 0.42))
		pts.append(pts[0])
		draw_polyline(pts, color, 2.5 if int(city.capital) >= 0 else 1.5)
		var art := "building_cdmx_roma_command_post" if int(city.capital) >= 0 else "building_cdmx_housing"
		_draw_picture(hub.art.texture(art), spot + Vector2(0, -r * 0.08), r * 1.35, Color.WHITE)
		draw_circle(spot + Vector2(r * 0.55, -r * 0.5), r * 0.27, color)
		var mark := str(int(city.size))
		draw_string(font, spot + Vector2(r * 0.55 - r * 0.13, -r * 0.5 + r * 0.16), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.42), Kit.NIGHT)
		var most: int = game.city_max(c)
		if int(city.hp) < most:
			_bar(spot + Vector2(0, r * 0.62), r * 1.1, float(city.hp) / float(most), color)
	for u in game.units:
		var spot := center(u.at)
		var color := seat_color(int(u.owner))
		draw_set_transform(spot + Vector2(0, r * 0.42), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, r * 0.5, Color(color, 0.85))
		draw_set_transform(Vector2.ZERO)
		var sprite := "%s_%s" % [Canon.archetype(u.id).art.sprite, "blue" if int(u.owner) == viewer else "red"]
		var spent: bool = int(u.owner) == game.seat and game.is_human(game.seat) and bool(u.moved) and bool(u.acted)
		var tint := Color(0.6, 0.62, 0.68) if spent else Color.WHITE
		var tex: Texture2D = hub.art.texture(sprite)
		var tall := r * 1.25
		var wide := tall * float(tex.get_width()) / float(tex.get_height())
		var flip: bool = (int(u.owner) != viewer) != hub.art.faces_left(sprite)
		var rect := Rect2(spot + Vector2(-wide * 0.5, r * 0.45 - tall), Vector2(wide, tall))
		if flip:
			draw_set_transform(Vector2(rect.position.x * 2.0 + rect.size.x, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(tex, rect, false, tint)
		draw_set_transform(Vector2.ZERO)
		_bar(spot + Vector2(0, r * 0.66), r * 0.9, float(u.hp) / float(u.max), color)
		if int(u.uid) == selected:
			var ring := corners(u.at, 0.92)
			ring.append(ring[0])
			draw_polyline(ring, Kit.GOLD, 3.0)
	for at in hits:
		var ring := corners(at, 0.86)
		ring.append(ring[0])
		draw_polyline(ring, Kit.CHILI, 3.5)
	if hint_at.x >= 0:
		var pulse := 0.55 + 0.45 * sin(clock * 5.0)
		var glow := corners(hint_at, 1.0)
		glow.append(glow[0])
		draw_polyline(glow, Color(Kit.GOLD, pulse), 5.0)
	if picked.x >= 0:
		var ring := corners(picked, 0.95)
		ring.append(ring[0])
		draw_polyline(ring, Kit.CREAM, 2.0)

func _draw_picture(tex: Texture2D, spot: Vector2, longest: float, tint: Color) -> void:
	if tex == null:
		return
	var scale := longest / float(maxi(tex.get_width(), tex.get_height()))
	var extent := Vector2(tex.get_width(), tex.get_height()) * scale
	draw_texture_rect(tex, Rect2(spot - extent * 0.5, extent), false, tint)

func _bar(spot: Vector2, width: float, fill: float, color: Color) -> void:
	var rect := Rect2(spot - Vector2(width * 0.5, 2.5), Vector2(width, 5))
	draw_rect(rect, Color(Kit.NIGHT, 0.85))
	draw_rect(Rect2(rect.position, Vector2(width * clampf(fill, 0.0, 1.0), 5)), color)
