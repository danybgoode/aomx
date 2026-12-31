extends Control

signal navigate(tile: Vector2i)
const Skirmish = preload("res://skirmish.gd")
const HudSkin = preload("res://ui/hud_skin.gd")
var sim: RefCounted
var camera_tile := Vector2i(10, 10)
var view_span := Vector2(20, 20)
var terrain_classifier: Callable
var terrain_texture: ImageTexture
var cached_game_id := -1
## Which match this is, when the board is built again with every message from the host.
var board_id := 0
var fog_texture: Texture2D
var ping_tile := Vector2i(-1, -1)
var ping_seconds := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2.ZERO
	tooltip_text = "LA ROMA MAP • click to center view"

static func knows_source(game: RefCounted, tile: Vector2i) -> bool:
	# Everyone knows their own block: the four starting sources show from the
	# first second. Expansions, discoveries and enemy sources need scouting.
	if game.is_explored(Skirmish.HUMAN, tile) or game.is_visible(Skirmish.HUMAN, tile):
		return true
	for source in game.resource_sources[Skirmish.HUMAN].values():
		if source.get("pos", Vector2i(-1, -1)) == tile:
			return true
	return false

func ping(tile: Vector2i, seconds: float = 6.0) -> void:
	ping_tile = tile
	ping_seconds = seconds
	queue_redraw()

func _process(delta: float) -> void:
	if ping_seconds > 0.0:
		ping_seconds = maxf(0.0, ping_seconds - delta)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), HudSkin.INK)
	var inner := Rect2(Vector2(7, 7), size - Vector2(14, 14))
	draw_rect(inner, Color("383b31"))
	var width: int = sim.map_width if sim != null else Skirmish.WIDTH
	var height: int = sim.map_height if sim != null else Skirmish.HEIGHT
	var game_id: int = 0 if sim == null else board_id if board_id != 0 else sim.get_instance_id()
	if terrain_texture == null or cached_game_id != game_id:
		# The ground is fixed for a match; only the shared fog texture changes.
		var pixels := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
		for x in width:
			for y in height:
				var terrain: String = terrain_classifier.call(Vector2i(x, y)) if terrain_classifier.is_valid() else "terrain_grass_0"
				pixels.set_pixel(x, y, HudSkin.BRONZE if terrain.contains("plaza") else Color("3f86b8") if terrain.contains("water") else Color("a9743f") if terrain.contains("bridge") else Color("6f6a3c") if terrain.contains("chinampa") else Color("454945") if terrain.contains("asphalt") else Color("777368") if terrain.contains("sidewalk") else Color("4e624b"))
		terrain_texture = ImageTexture.create_from_image(pixels)
		cached_game_id = game_id
	draw_texture_rect(terrain_texture, inner, false)
	if fog_texture != null and fog_texture.get_size() == Vector2(width, height):
		draw_texture_rect(fog_texture, inner, false)
	if sim != null:
		var resource_colors := {"comida": Color("93d38b"), "materiales": Color("c4c8d2"), "varos": Color("f3c666"), "terrenos": Color("b9a4e8")}
		for side in sim._sides():
			for id in Skirmish.RESOURCE_IDS:
				var sites: Array = [sim.resource_sources[side][id]]
				if sim.expansion_sources[side].has(id):
					sites.append(sim.expansion_sources[side][id])
				for source in sites:
					if knows_source(sim, source.pos):
						var visible: bool = sim.is_visible(Skirmish.HUMAN, source.pos)
						var tint: Color = resource_colors[id] if visible else resource_colors[id].darkened(0.12)
						_draw_resource_marker(_point(inner, source.pos), id, tint if not visible or int(source.amount) > 0 else Color("7d8489"), visible and int(source.amount) <= 0)
		for source in sim.map_sites:
			if sim.is_explored(Skirmish.HUMAN, source.pos):
				var visible: bool = sim.is_visible(Skirmish.HUMAN, source.pos)
				var tint: Color = resource_colors[source.resource_id] if visible else resource_colors[source.resource_id].darkened(0.12)
				_draw_resource_marker(_point(inner, source.pos), source.resource_id, tint if not visible or int(source.amount) > 0 else Color("7d8489"), visible and int(source.amount) <= 0)
		for lot in sim.lots:
			if lot.building == -1 and sim.is_explored(Skirmish.HUMAN, lot.pos):
				draw_rect(Rect2(_point(inner, lot.pos) - Vector2(3, 3), Vector2(7, 7)), Color("ffe23a"), false, 1.5)
		for station in sim.metro_stations:
			var spot := _point(inner, station)
			draw_rect(Rect2(spot - Vector2(4, 4), Vector2(8, 8)), Color("e8672a"))
			draw_polyline(PackedVector2Array([spot + Vector2(-2.5, 2.5), spot + Vector2(-2.5, -2.5), spot, spot + Vector2(2.5, -2.5), spot + Vector2(2.5, 2.5)]), Color.WHITE, 1.0)
		for field in sim.food_fields[Skirmish.HUMAN]:
			_draw_resource_marker(_point(inner, field.pos), "comida", resource_colors.comida, int(field.amount) <= 0)
		for entity in sim.entities.values():
			if entity.hp <= 0 or (sim._is_enemy(Skirmish.HUMAN, entity.side) and not sim.is_entity_visible(Skirmish.HUMAN, entity)):
				continue
			var c: Color = Color("70d5e7") if sim._team(entity.side) == 0 else Color("ed796a")
			var p := _point(inner, entity.pos)
			if entity.kind in sim.content.buildings:
				draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), c)
			else:
				draw_circle(p, 3, c)
	var camera_p := _point(inner, camera_tile)
	var view_size := inner.size * view_span / Vector2(width, height)
	var camera_rect := Rect2(camera_p - view_size * 0.5, view_size).intersection(inner)
	draw_rect(camera_rect, HudSkin.TEXT, false, 1.5)
	draw_rect(Rect2(Vector2.ZERO, size), HudSkin.BRONZE, false, 2)
	if sim != null and sim.objective_id == "la_roma":
		var low := Vector2i(int(sim.content.map.district_min[0]), int(sim.content.map.district_min[1]))
		var high := Vector2i(int(sim.content.map.district_max[0]), int(sim.content.map.district_max[1]))
		var corner := _point(inner, low)
		draw_rect(Rect2(corner, _point(inner, high) - corner).grow(3.0), HudSkin.GOLD, false, 1.5)
	if ping_seconds > 0.0 and ping_tile.x >= 0:
		var phase := fmod(ping_seconds, 1.0)
		draw_arc(_point(inner, ping_tile), 6.0 + 16.0 * (1.0 - phase), 0, TAU, 28, Color(HudSkin.RED, 0.35 + 0.65 * phase), 3.0)

func _draw_resource_marker(at: Vector2, id: String, tint: Color, depleted: bool) -> void:
	match id:
		"comida": draw_circle(at, 3.5, tint)
		"materiales": draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), tint)
		"varos": draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(4, 0), at + Vector2(0, 4), at + Vector2(-4, 0)]), tint)
		"terrenos": draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(4, 3), at + Vector2(-4, 3)]), tint)
	if depleted:
		draw_line(at + Vector2(-4, -4), at + Vector2(4, 4), HudSkin.INK, 1.5)

func _point(inner: Rect2, tile: Vector2i) -> Vector2:
	var width: int = sim.map_width if sim != null else Skirmish.WIDTH
	var height: int = sim.map_height if sim != null else Skirmish.HEIGHT
	return inner.position + (Vector2(tile) + Vector2(0.5, 0.5)) / Vector2(width, height) * inner.size

func _gui_input(event: InputEvent) -> void:
	if sim == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var inner := Rect2(Vector2(7, 7), size - Vector2(14, 14))
		var p: Vector2 = ((event.position - inner.position) / inner.size).clamp(Vector2.ZERO, Vector2.ONE * 0.999)
		navigate.emit(Vector2i(floori(p.x * sim.map_width), floori(p.y * sim.map_height)))
		accept_event()
