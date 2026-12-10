extends Control
## Draws the street: the blocks, the path to your flat, the corners your neighbors
## hold and the wave walking in.

signal slot_tapped(slot: int)

const Kit = preload("res://pocket/kit.gd")
const Run = preload("res://pocket/hora_pico/run.gd")

var hub: Control
var run: Run
var wave: RefCounted
var previous: Dictionary = {} # uid -> d before the last step
var blend := 1.0
var selected := -1
## The hire shelf's pick, shown on the selected corner: {"id", "reach" and "boost" in tiles}.
var preview: Dictionary = {}
var clock := 0.0
var shots: Array[Dictionary] = []
var floats: Array[Dictionary] = []
var path_tiles: Dictionary = {}
var hurt := 0.0 # the flat flashes and shakes when someone gets in
var bubble: Dictionary = {} # one speech bubble at a time: {"text", "uid" or "slot" or "flat", "left"}
var quiet := 1.5 # seconds until the street can talk again
var announced: Dictionary = {} # bosses that already said hello this wave
var street_actors: Array[Dictionary] = [] # surprises driving through: {id, kind, d, left}
var landmark_at := Vector2i(-1, -1) # top-left of the 2x2 lot holding this map's landmark
var lamps: Array[Vector2i] = [] # sidewalk tiles with a streetlamp

func _ready() -> void:
	clip_contents = true
	# Maqueta art is drawn at 2x with mipmaps; Classic stays pixel-sharp.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hub != null and hub.art.style == "maqueta" else CanvasItem.TEXTURE_FILTER_NEAREST

func set_run(next: Run) -> void:
	run = next
	path_tiles.clear()
	var path: Array = run.street().path
	for i in range(1, path.size()):
		var a := Vector2i(int(path[i - 1][0]), int(path[i - 1][1]))
		var b := Vector2i(int(path[i][0]), int(path[i][1]))
		var at := a
		while true:
			path_tiles[at] = true
			if at == b:
				break
			at += Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	_plan_street()
	queue_redraw()

## Where this map's landmark and streetlamps stand: the first free 2x2 lot from the middle out,
## and a lamp on every few sidewalk tiles that touch the street. Looks only.
func _plan_street() -> void:
	var content: Dictionary = Run.content()
	var cols := int(content.cols)
	var rows := int(content.rows)
	var taken := {}
	for at in run.street().slots:
		taken[Vector2i(int(at[0]), int(at[1]))] = true
	landmark_at = Vector2i(-1, -1)
	var order: Array[int] = []
	for i in rows:
		order.append(rows / 2 + (i / 2 + 1) * (1 if i % 2 == 0 else -1) - (1 if i % 2 == 0 else 0))
	for row in order:
		if row < 0 or row >= rows - 1 or landmark_at.x >= 0:
			continue
		for col in cols - 1:
			var lot := [Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col, row + 1), Vector2i(col + 1, row + 1)]
			if lot.all(func(tile: Vector2i) -> bool: return not path_tiles.has(tile) and not taken.has(tile)):
				landmark_at = Vector2i(col, row)
				break
	lamps.clear()
	for row in rows:
		for col in cols:
			var here := Vector2i(col, row)
			if path_tiles.has(here) or taken.has(here) or _in_landmark(here) or posmod(col * 3 + row * 5, 4) != 0:
				continue
			for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if path_tiles.has(here + side):
					lamps.append(here)
					break

func _in_landmark(tile: Vector2i) -> bool:
	return landmark_at.x >= 0 and tile.x >= landmark_at.x and tile.x <= landmark_at.x + 1 and tile.y >= landmark_at.y and tile.y <= landmark_at.y + 1

func begin(next: RefCounted) -> void:
	wave = next
	shots.clear()
	floats.clear()
	bubble = {}
	quiet = 1.5
	announced.clear()
	remember()

func remember() -> void:
	previous.clear()
	if wave != null:
		for e in wave.enemies:
			previous[e.uid] = int(e.d)

func finish() -> void:
	wave = null
	shown_lives = -1
	queue_redraw()

func tile() -> float:
	var content: Dictionary = Run.content()
	return floorf(minf(size.x / float(content.cols), size.y / float(content.rows)))

func origin() -> Vector2:
	var content: Dictionary = Run.content()
	return Vector2((size.x - tile() * float(content.cols)) * 0.5, (size.y - tile() * float(content.rows)) * 0.5)

## A point in thousandths of a tile, on screen.
func spot(at: Vector2) -> Vector2:
	return origin() + at / 1000.0 * tile()

func _gui_input(event: InputEvent) -> void:
	if run == null or wave != null or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	var local: Vector2 = (event.position - origin()) / tile()
	var at := Vector2i(floori(local.x), floori(local.y))
	var slots: Array = run.street().slots
	for i in slots.size():
		if Vector2i(int(slots[i][0]), int(slots[i][1])) == at:
			slot_tapped.emit(i)
			return

func _process(delta: float) -> void:
	clock += delta
	# Surprise actors drive the street from the corner they came in at, then leave.
	for i in range(street_actors.size() - 1, -1, -1):
		var a: Dictionary = street_actors[i]
		a.left = float(a.left) - delta
		# The gas truck and the tamalero drive in and park a third of the way along; Firulais and the pesero dash through.
		var park := float(wave.length) * 0.32 if wave != null else 3000.0
		var speed := 2200.0 if a.kind == "hurt" else 2600.0 if a.kind == "push" else (1800.0 if float(a.d) < park or float(a.left) < 0.7 else 0.0)
		a.d = float(a.d) + delta * speed
		if a.left <= 0.0:
			street_actors.remove_at(i)
	hurt = maxf(0.0, hurt - delta)
	quiet -= delta
	if not bubble.is_empty():
		bubble.left -= delta
		if bubble.left <= 0.0 or (bubble.has("uid") and wave != null and not wave.enemies[bubble.uid].alive and bubble.get("kind", "") != "leak"):
			bubble = {}
	if wave != null:
		_chatter()
	for list in [shots, floats]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	queue_redraw()

## Turns what the simulation reported into things to look at.
func show_events() -> void:
	for event in wave.events:
		match event.kind:
			"shot":
				shots.append({"slot": event.slot, "uid": event.uid, "verb": event.verb, "left": 0.18})
				if quiet <= 0.0 and randf() < 0.03 and run.towers.has(event.slot):
					_talk(Canon.fresh(Canon.archetype(str(run.towers[event.slot].id)), "ability"), {"slot": event.slot})
			"evicted":
				var e: Dictionary = wave.enemies[event.uid]
				floats.append({"at": Vector2(wave.position(e.d)), "text": "+$%d" % (int(e.reward) + int(wave.bounty)), "color": Kit.GOLD, "left": 0.8})
			"actor":
				# Someone from the street shows up: their name over the street and a line.
				var who := Run.actor_of(str(event.actor))
				floats.append({"at": Vector2(float(Run.content().cols) * 500.0 + 30.0, float(Run.content().rows) * 380.0), "text": tr(who.name) + "!", "color": Kit.GOLD, "left": 1.6, "big": true})
				hub.cue("actor_" + ("pesero" if str(event.actor) == "micro" else str(event.actor)))
				street_actors.append({"id": str(event.actor), "kind": str(who.get("kind", "stop")), "d": 900.0, "left": 3.2})
				_talk(tr(who.joke), {"flat": true, "kind": "leak"})
			"leak":
				hurt = 0.5
				if quiet <= 0.0 or bubble.is_empty():
					_talk(_line(wave.enemies[event.uid], "leak"), {"flat": true, "kind": "leak"})
				floats.append({"at": Vector2(wave.points[-1]), "text": "♥ -%d" % int(wave.enemies[event.uid].lives), "color": Kit.CHILI, "left": 1.0})

## Who says what: gentrifiers while they walk and when they get in, bosses when they arrive.
func _line(e: Dictionary, moment: String) -> String:
	if e.get("boss", false):
		for entry in Run.content().mid_bosses.pool + Run.content().finals:
			if entry.id == e.id:
				return tr(str(Canon.pick("hp/%s/%s" % [e.id, moment], entry.get("arrive" if moment == "arrive" else "walk", []))))
		return Canon.fresh(Canon.boss(str(e.id)), "select" if moment == "arrive" else "ability") if Canon.has("bosses", str(e.id)) else ""
	for entry in Run.content().enemies:
		if entry.id == e.id:
			return tr(str(Canon.pick("hp/%s/%s" % [e.id, moment], entry.get(moment, []))))
	return ""

func _talk(text: String, where: Dictionary) -> void:
	if text.is_empty():
		return
	bubble = where
	bubble.text = text
	bubble.left = 2.2
	quiet = 3.5
	if hub.has_method("say_line"):
		hub.say_line(text)

func _chatter() -> void:
	for e in wave.enemies:
		if e.alive and e.get("boss", false) and not announced.has(e.uid):
			announced[e.uid] = true
			hub.cue("boss")
			_talk(_line(e, "arrive"), {"uid": e.uid})
			return
	if quiet > 0.0 or not bubble.is_empty():
		return
	var walking: Array = wave.enemies.filter(func(e: Dictionary) -> bool: return e.alive and int(e.d) > 400)
	if walking.is_empty() or randf() > 0.02:
		return
	var who: Dictionary = walking[randi() % walking.size()]
	_talk(_line(who, "walk"), {"uid": who.uid})

func _bubble_at() -> Vector2:
	var t := tile()
	if bubble.has("flat"):
		var path: Array = run.street().path
		return spot(Vector2(int(path[-1][0]) * 1000 + 500, int(path[-1][1]) * 1000 + 500)) - Vector2(0, t * 1.4)
	if bubble.has("slot"):
		var at: Array = run.street().slots[int(bubble.slot)]
		return spot(Vector2(int(at[0]) * 1000 + 500, int(at[1]) * 1000 + 500)) - Vector2(0, t * 0.9)
	var e: Dictionary = wave.enemies[bubble.uid]
	var d := lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend)
	return spot(Vector2(wave.position(int(d)))) - Vector2(0, t * (1.3 if e.get("boss", false) else 0.9))

func _draw_bubble() -> void:
	if bubble.is_empty() or (wave == null and not bubble.has("flat")):
		return
	var font := ThemeDB.fallback_font
	var wide := minf(190.0, size.x - 16.0)
	var text_size := font.get_multiline_string_size(bubble.text, HORIZONTAL_ALIGNMENT_CENTER, wide - 16.0, 12)
	var box := Vector2(minf(wide, text_size.x + 18.0), text_size.y + 10.0)
	var tip := _bubble_at()
	var corner := Vector2(clampf(tip.x - box.x * 0.5, 4.0, size.x - box.x - 4.0), maxf(4.0, tip.y - box.y - 8.0))
	var alpha := clampf(float(bubble.left) / 0.3, 0.0, 1.0)
	draw_style_box(Kit.box(Color(Kit.CREAM, 0.96 * alpha), Color(0, 0, 0, 0.5 * alpha), 10, 1, 0), Rect2(corner, box))
	var stem := Vector2(clampf(tip.x, corner.x + 10.0, corner.x + box.x - 10.0), corner.y + box.y)
	draw_colored_polygon(PackedVector2Array([stem + Vector2(-6, -1), stem + Vector2(6, -1), stem + Vector2(0, 7)]), Color(Kit.CREAM, 0.96 * alpha))
	draw_multiline_string(font, corner + Vector2(9, 15), bubble.text, HORIZONTAL_ALIGNMENT_CENTER, box.x - 18.0, 12, -1, Color(Kit.NIGHT, alpha))

const FACADES := ["ec9a8a", "f0b44c", "e9e4da", "b7d8c8", "dd6a3d", "cfc3ae", "8fa3c9"]

## The city keeps going past the playable street: sidewalk and façades fill every side the board
## doesn't reach, so a tall phone never shows dead strips. Darker than the board, never in the way.
func _draw_city_edges(corner: Vector2, t: float, cols: int, rows: int) -> void:
	var board := Rect2(corner, Vector2(cols, rows) * t)
	draw_rect(Rect2(Vector2.ZERO, size), Color("b9ae9b"))
	var lot := t * 1.5
	var areas: Array[Rect2] = [Rect2(0, 0, board.position.x, size.y), Rect2(board.end.x, 0, size.x - board.end.x, size.y),
		Rect2(board.position.x, 0, board.size.x, board.position.y), Rect2(board.position.x, board.end.y, board.size.x, size.y - board.end.y)]
	for side in areas.size():
		var area: Rect2 = areas[side]
		if area.size.x < 3.0 or area.size.y < 3.0:
			continue
		var vertical := side < 2
		var count := int(ceilf((area.size.y if vertical else area.size.x) / lot))
		for i in count:
			var seed := side * 3 + i * 5
			var face := Color(FACADES[posmod(seed, FACADES.size())]).darkened(0.25)
			var block := Rect2(area.position + (Vector2(0, i * lot) if vertical else Vector2(i * lot, 0)), Vector2(area.size.x, lot - 2.0) if vertical else Vector2(lot - 2.0, area.size.y))
			block = block.intersection(area)
			draw_rect(Rect2(block.position + Vector2(2, 3), block.size), Color(0.08, 0.05, 0.15, 0.25))
			draw_rect(block, face)
			var front := Rect2(block.position.x, block.end.y - block.size.y * 0.28, block.size.x, block.size.y * 0.28)
			draw_rect(front, face.darkened(0.3))
			var windows := maxi(1, int(block.size.x / 12.0))
			for w in windows:
				var lit := posmod(seed + w * 3, 5) == 0
				draw_rect(Rect2(block.position.x + 4.0 + w * 12.0, front.position.y + front.size.y * 0.25, 6, front.size.y * 0.5), Color("ffd479") if lit and daytime() == 2 else face.darkened(0.55))
	draw_rect(board.grow(2.0), Color(0.08, 0.05, 0.15, 0.35), false, 2.0)

func _draw() -> void:
	if run == null:
		return
	var content: Dictionary = Run.content()
	var t := tile()
	var corner := origin()
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b3a2e"))
	_draw_city_edges(corner, t, int(content.cols), int(content.rows))
	var slot_tiles := {}
	for at in run.street().slots:
		slot_tiles[Vector2i(int(at[0]), int(at[1]))] = true
	if hub.art.style == "maqueta":
		_draw_street_maqueta(corner, t, content, slot_tiles)
	for row in int(content.rows):
		for col in int(content.cols):
			if hub.art.style == "maqueta":
				break
			var rect := Rect2(corner + Vector2(col, row) * t, Vector2(t, t))
			var here := Vector2i(col, row)
			if path_tiles.has(here):
				draw_rect(rect, Color("4b5056"))
				for i in 4:
					var speck := rect.position + Vector2(posmod(col * 37 + row * 11 + i * 23, int(t)), posmod(col * 13 + row * 29 + i * 41, int(t)))
					draw_rect(Rect2(speck, Vector2(2, 1)), Color(0.7, 0.72, 0.74, 0.25))
			else:
				var ground: Array = run.street().get("ground", ["8a806f", "837a6a"])
				draw_rect(rect, Color(ground[(col + row) % 2]))
				draw_rect(rect, Color("6d6557"), false, 1.0)
				if not slot_tiles.has(here) and (col * 5 + row * 3) % 7 == 0:
					draw_texture_rect(hub.art.texture(str(run.street().get("decor", "prop_jacaranda"))), Rect2(rect.position + Vector2(t * 0.05, -t * 0.25), Vector2(t * 0.9, t * 1.1)), false)
	# Dashes down the middle of the street.
	var path: Array = run.street().path
	for i in (range(1, path.size()) if hub.art.style != "maqueta" else []):
		var a := spot(Vector2(int(path[i - 1][0]) * 1000 + 500, int(path[i - 1][1]) * 1000 + 500))
		var b := spot(Vector2(int(path[i][0]) * 1000 + 500, int(path[i][1]) * 1000 + 500))
		draw_dashed_line(a, b, Color("e9dfbd", 0.55), 2.0, 8.0)
	# Where they come from, and the flat at the end.
	var start := spot(Vector2(int(path[0][0]) * 1000 + 500, int(path[0][1]) * 1000 + 500))
	draw_string_outline(ThemeDB.fallback_font, start + Vector2(-8, t * 0.9), "▼", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Kit.NIGHT)
	draw_string(ThemeDB.fallback_font, start + Vector2(-8, t * 0.9), "▼", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Kit.CHILI)
	var flat := spot(Vector2(int(path[-1][0]) * 1000 + 500, int(path[-1][1]) * 1000 + 500))
	_draw_flat(flat, t)
	var slots: Array = run.street().slots
	for i in slots.size():
		var at := spot(Vector2(int(slots[i][0]) * 1000 + 500, int(slots[i][1]) * 1000 + 500))
		var held: bool = run.towers.has(i)
		draw_set_transform(at + Vector2(0, t * 0.22), 0.0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, t * 0.42, Color(0, 0, 0, 0.35))
		var ring := Kit.GOLD if i == selected else (Kit.SKY if held else Color(Kit.GOLD, 0.6 + 0.3 * sin(clock * 3.0)))
		draw_arc(Vector2.ZERO, t * 0.42, 0, TAU, 28, ring, 3.0 if i == selected else 2.0)
		draw_set_transform(Vector2.ZERO)
		if held:
			_draw_person(str(run.towers[i].id), int(run.towers[i].star), at + Vector2(0, t * 0.3), _attacking(i), _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))))
		elif wave == null and i == selected and not preview.is_empty():
			_draw_preview(at, t, _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))))
		elif wave == null:
			draw_string(ThemeDB.fallback_font, at + Vector2(-6, 7), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Kit.CREAM, 0.8))
	if wave != null:
		_draw_wave()
	_draw_weather()
	_draw_bubble()
	for item in floats:
		if item.get("big", false):
			var top := Vector2(0, size.y * 0.42 - (1.6 - item.left) * 10.0)
			draw_string_outline(Kit.display(), top, item.text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, 8, Color(0, 0, 0, 0.85))
			draw_string(Kit.display(), top, item.text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, item.color)
			continue
		var at := spot(item.at) + Vector2(-30, -t * 0.4 - (1.0 - item.left) * 24.0)
		draw_string_outline(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, 4, Color(0, 0, 0, 0.8))
		draw_string(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, item.color)

## Your flat, in four states that follow your patience: home, fresh paint, a lockbox
## on the door, a glass tower. Every leak shakes it.
func flat_state() -> int:
	var full := maxf(1.0, float(maxi(int(Run.content().start.lives), int(run.lives))))
	var share := float(shown_lives if shown_lives >= 0 else run.lives) / full
	return 0 if share > 0.75 else 1 if share > 0.5 else 2 if share > 0.25 else 3

var shown_lives := -1 # patience on screen during a wave; -1 means the run's own

func _draw_flat(flat: Vector2, t: float) -> void:
	var calm := bool(hub.profile.data.settings.get("reduced_motion", false))
	var jolt := Vector2(sin(clock * 60.0) * 3.0 * hurt / 0.5, 0.0) if not calm else Vector2.ZERO
	var state := flat_state()
	var rect := Rect2(flat - Vector2(t * 0.8, t * 1.25) + jolt, Vector2(t * 1.6, t * 1.6))
	var tint: Color = [Color.WHITE, Color(1.08, 1.05, 1.0), Color(0.95, 0.9, 0.95), Color(0.62, 0.78, 0.95)][state]
	draw_texture_rect(hub.art.texture("building_cdmx_housing"), rect, false, tint.lerp(Color(1.0, 0.45, 0.45), hurt / 0.5))
	var font := ThemeDB.fallback_font
	match state:
		0:
			# Home: laundry on the roof.
			for i in 3:
				draw_rect(Rect2(rect.position + Vector2(t * (0.35 + i * 0.3), t * 0.12 + sin(clock * 2.0 + i) * 1.5), Vector2(t * 0.18, t * 0.16)), [Kit.CHILI, Kit.SKY, Kit.GOLD][i])
		1:
			# Fresh paint: a banner and a bucket.
			var banner := Rect2(rect.position + Vector2(t * 0.15, t * 0.55), Vector2(t * 1.3, t * 0.28))
			draw_rect(banner, Color("f6ecd6"))
			draw_string(font, banner.position + Vector2(3, banner.size.y - 4), tr("RENOVATED"), HORIZONTAL_ALIGNMENT_CENTER, banner.size.x - 6, 9, Kit.NIGHT)
			draw_rect(Rect2(rect.end - Vector2(t * 0.3, t * 0.25), Vector2(t * 0.2, t * 0.2)), Kit.SKY)
		2:
			# Short stays: a lockbox on the door and suitcases on the curb.
			draw_rect(Rect2(rect.position + Vector2(t * 0.72, t * 1.05), Vector2(t * 0.16, t * 0.18)), Color("2b2b2b"))
			draw_rect(Rect2(rect.position + Vector2(t * 0.75, t * 1.08), Vector2(t * 0.1, t * 0.06)), Kit.GOLD)
			for i in 2:
				draw_rect(Rect2(rect.position + Vector2(t * (1.15 + i * 0.22), t * 1.2), Vector2(t * 0.18, t * 0.3)), [Color("e0679b"), Color("5f7fd6")][i])
			var sign := Rect2(rect.position + Vector2(t * 0.1, t * 0.3), Vector2(t * 0.8, t * 0.24))
			draw_rect(sign, Color("e0679b"))
			draw_string(font, sign.position + Vector2(2, sign.size.y - 4), tr("FOR RENT"), HORIZONTAL_ALIGNMENT_CENTER, sign.size.x - 4, 9, Color.WHITE)
		3:
			# A glass tower: reflections sweep across it and a crane stands behind.
			var sweep := fposmod(clock * 0.4, 1.6) - 0.3
			draw_line(rect.position + Vector2(t * (0.2 + sweep), t * 1.5), rect.position + Vector2(t * (0.6 + sweep), t * 0.1), Color(1, 1, 1, 0.45), 3.0)
			var crane := rect.position + Vector2(t * 1.45, t * 1.55)
			draw_line(crane, crane - Vector2(0, t * 1.9), Kit.GOLD, 2.0)
			draw_line(crane - Vector2(t * 0.9, t * 1.9), crane - Vector2(-t * 0.3, t * 1.9), Kit.GOLD, 2.0)

## The time of day on this street, from the run's seed: looks only.
func daytime() -> int:
	return posmod(int(run.seed), 4) # 0 morning, 1 rush hour, 2 night, 3 rain

static func daytime_name(index: int) -> String:
	return ["Morning", "Rush hour", "Night", "Rain"][index]

const SIDEWALK := Color("cbbfa9")
const ASPHALT := Color("4f5566")
const CURB := Color("e6dccb")

## Board v2 (Maqueta): sidewalks with pavers and planters, asphalt with lane marks and curbs,
## a crosswalk where they come in, streetlamps, and this map's landmark on a free 2x2 lot.
func _draw_street_maqueta(corner: Vector2, t: float, content: Dictionary, slot_tiles: Dictionary) -> void:
	var cols := int(content.cols)
	var rows := int(content.rows)
	var ground: Array = run.street().get("ground", [])
	var walk := SIDEWALK.lerp(Color(ground[0]), 0.35) if not ground.is_empty() else SIDEWALK
	for row in rows:
		for col in cols:
			var here := Vector2i(col, row)
			var rect := Rect2(corner + Vector2(col, row) * t, Vector2(t, t))
			if path_tiles.has(here):
				draw_rect(rect.grow(0.5), ASPHALT)
				for i in 5:
					var speck := rect.position + Vector2(posmod(col * 37 + row * 11 + i * 23, int(t)), posmod(col * 13 + row * 29 + i * 41, int(t)))
					draw_rect(Rect2(speck, Vector2(2, 1)), Color(1, 1, 1, 0.06))
				for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if path_tiles.has(here + side):
						continue
					var curb := t * 0.07
					var strip: Rect2 = {Vector2i.UP: Rect2(rect.position, Vector2(t, curb)), Vector2i.DOWN: Rect2(rect.position + Vector2(0, t - curb), Vector2(t, curb)),
						Vector2i.LEFT: Rect2(rect.position, Vector2(curb, t)), Vector2i.RIGHT: Rect2(rect.position + Vector2(t - curb, 0), Vector2(curb, t))}[side]
					draw_rect(strip, CURB)
					draw_rect(strip.grow(-curb * 0.3).abs(), CURB.darkened(0.18), false, 1.0)
			else:
				var planter := not slot_tiles.has(here) and not _in_landmark(here) and posmod(col * 7 + row * 3, 9) == 0
				draw_rect(rect.grow(0.5), Color("7fb866") if planter else walk.darkened(0.04 if (col + row) % 2 else 0.0))
				if planter:
					draw_rect(rect.grow(-t * 0.06), Color("6aa456"), false, 2.0)
				else:
					var pave := Color(0, 0, 0, 0.1)
					draw_line(rect.position + Vector2(t * 0.5, 0), rect.position + Vector2(t * 0.5, t), pave, 1.0)
					draw_line(rect.position + Vector2(0, t * 0.5), rect.position + Vector2(t, t * 0.5), pave, 1.0)
	# Lane marks down the middle of the street.
	var path: Array = run.street().path
	for i in range(1, path.size()):
		var a := spot(Vector2(int(path[i - 1][0]) * 1000 + 500, int(path[i - 1][1]) * 1000 + 500))
		var b := spot(Vector2(int(path[i][0]) * 1000 + 500, int(path[i][1]) * 1000 + 500))
		draw_dashed_line(a, b, Color("f4e9c8", 0.7), 2.0, 9.0)
	# A crosswalk on the first street tile on the board.
	for i in range(1, path.size()):
		var entry := Vector2i(clampi(int(path[0][0]), 0, cols - 1), clampi(int(path[0][1]), 0, rows - 1))
		if path_tiles.has(entry):
			var r := Rect2(corner + Vector2(entry) * t, Vector2(t, t))
			var across := int(path[1][0]) != int(path[0][0])
			for k in 5:
				var bar := Rect2(r.position + (Vector2(t * 0.1, t * (0.1 + k * 0.17)) if across else Vector2(t * (0.1 + k * 0.17), t * 0.1)), Vector2(t * 0.22, t * 0.1) if across else Vector2(t * 0.1, t * 0.22))
				draw_rect(bar, Color(1, 1, 1, 0.75))
		break
	# The street's trees (or its own decor), kept off the landmark's lot.
	var decor := str(run.street().get("decor", "prop_jacaranda"))
	for row in rows:
		for col in cols:
			var here := Vector2i(col, row)
			if path_tiles.has(here) or slot_tiles.has(here) or _in_landmark(here) or (col * 5 + row * 3) % 7 != 0:
				continue
			var rect := Rect2(corner + Vector2(col, row) * t, Vector2(t, t))
			draw_texture_rect(hub.art.texture(decor), Rect2(rect.position + Vector2(t * 0.05, -t * 0.25), Vector2(t * 0.9, t * 1.1)), false)
	# Streetlamps on the curb.
	for lamp in lamps:
		var foot := corner + (Vector2(lamp) + Vector2(0.5, 0.75)) * t
		draw_line(foot, foot - Vector2(0, t * 0.7), Color("2c2c36"), 2.0)
		draw_rect(Rect2(foot - Vector2(t * 0.09, t * 0.78), Vector2(t * 0.18, t * 0.08)), Color("2c2c36"))
		draw_circle(foot - Vector2(0, t * 0.72), t * 0.05, Color("ffd479") if daytime() == 2 else Color("e6dccb"))
	# This map's landmark.
	var landmark := "landmark_" + str(run.street().id)
	if landmark_at.x >= 0 and hub.art.is_maqueta(landmark):
		var ground_at := corner + (Vector2(landmark_at) + Vector2(1.0, 1.25)) * t
		var tex: Texture2D = hub.art.texture(landmark)
		var scale := t * 2.0 / 96.0
		draw_texture_rect(tex, Rect2(ground_at - hub.art.pivot(landmark) * scale, tex.get_size() * scale), false)

func _draw_weather() -> void:
	var t := tile()
	var calm := bool(hub.profile.data.settings.get("reduced_motion", false))
	var motion := 0.0 if calm else clock
	# Jacaranda petals drift down on streets that have the trees.
	if str(run.street().get("decor", "prop_jacaranda")) == "prop_jacaranda" and daytime() != 3:
		for i in 14:
			var x := fposmod(float(i * 53) + motion * (8.0 + float(i % 3) * 5.0) + sin(motion + i) * 6.0, size.x)
			var y := fposmod(float(i * 97) + motion * (18.0 + float(i % 5) * 4.0), size.y)
			draw_circle(Vector2(x, y), 2.2, Color(Kit.JACARANDA, 0.85))
	if hub.art.style == "maqueta":
		_draw_weather_maqueta(t, motion, calm)
		return
	match daytime():
		1:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.55, 0.2, 0.1))
		2:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.25, 0.32))
			# Windows light up across the blocks.
			for i in 18:
				var at := Vector2(fposmod(float(i * 71), size.x), fposmod(float(i * 133), size.y))
				var on := 0.5 + 0.5 * sin(motion * 0.7 + i * 1.7)
				draw_rect(Rect2(at, Vector2(3, 4)), Color(1.0, 0.85, 0.45, 0.35 + 0.4 * on))
		3:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.3, 0.45, 0.18))
			for i in 40:
				var x := fposmod(float(i * 37) + motion * 40.0, size.x)
				var y := fposmod(float(i * 61) + motion * 380.0, size.y)
				draw_line(Vector2(x, y), Vector2(x - 3, y + 10), Color(0.8, 0.88, 1.0, 0.5), 1.0)
	# The street sign where they come in.
	var path: Array = run.street().path
	var start := spot(Vector2(clampi(int(path[0][0]), 0, int(Run.content().cols) - 1) * 1000 + 500, clampi(int(path[0][1]), 0, int(Run.content().rows) - 1) * 1000 + 500))
	var name := tr(str(run.street().name))
	var street := name.get_slice("·", 1).strip_edges() if "·" in name else name
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(street, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 10.0
	var plate := Rect2(Vector2(clampf(start.x + t * 0.5, 2.0, size.x - wide - 2.0), clampf(start.y - t * 0.2, 2.0, size.y - 16.0)), Vector2(wide, 15))
	draw_rect(plate, Color("1f6b3a"))
	draw_rect(plate, Color.WHITE, false, 1.0)
	draw_string(font, plate.position + Vector2(5, 11), street, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

func _attacking(slot: int) -> bool:
	return shots.any(func(shot: Dictionary) -> bool: return shot.slot == slot and shot.left > 0.1)

## Which way the nearest street lies from a spot, so whoever stands there faces it.
func _street_side(spot_tile: Vector2i) -> Vector2:
	var best := Vector2i.ZERO
	var nearest := 1 << 30
	for tile in path_tiles:
		var d: int = absi(tile.x - spot_tile.x) + absi(tile.y - spot_tile.y)
		if d < nearest:
			nearest = d
			best = tile - spot_tile
	return Vector2(best)

## The shelf's pick standing on the corner, a little see-through, with the street they reach.
func _draw_preview(at: Vector2, t: float, street: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(clock * 3.0)
	var reach := float(preview.get("reach", 1.5)) * t
	draw_circle(at, reach, Color(Kit.GOLD, 0.1 + 0.05 * pulse))
	draw_arc(at, reach, 0, TAU, 72, Color(Kit.GOLD, 0.9), 2.5)
	var boost := float(preview.get("boost", 0.0)) * t
	if boost > 0.0:
		draw_circle(at, boost, Color(Kit.SKY, 0.12))
		draw_arc(at, boost, 0, TAU, 56, Color(Kit.SKY, 0.9), 2.0)
	var hop := 0.0 if bool(hub.profile.data.settings.get("reduced_motion", false)) else absf(sin(clock * 4.0)) * 3.0
	_draw_person(str(preview.id), 1, at + Vector2(0, t * 0.3 - hop), false, street, Color(1, 1, 1, 0.82))

func _draw_person(id: String, star: int, at: Vector2, attacking: bool, street := Vector2.RIGHT, tint := Color.WHITE) -> void:
	var base: String = Canon.archetype(id).art.sprite
	# Maqueta: your crew wear their club colour and face the street; Classic keeps blue.
	var sprite: String = base + ("_club" if hub.art.is_maqueta(base + "_club") else "_blue")
	sprite = hub.art.tiered(sprite, star)
	var look: Dictionary = hub.art.facing(sprite, street) if hub.art.is_maqueta(sprite) else {"id": sprite, "flip": false}
	sprite = look.id
	var mirror := -1.0 if look.flip else 1.0
	# Upgrades show: ★★ is bigger with a gold trim, ★★★ bigger still and on fire.
	var scale: float = clampf(tile() / 52.0, 0.6, 1.1) * [1.0, 1.0, 1.18, 1.34][clampi(star, 1, 3)]
	var frame: Texture2D = hub.art.frame(sprite, "attack" if attacking else "idle")
	var pivot: Vector2 = hub.art.pivot(sprite)
	if star >= 3:
		var flicker := 0.85 + 0.15 * sin(clock * 11.0 + at.x)
		for i in 3:
			var r := tile() * (0.62 - i * 0.14) * flicker
			draw_circle(at + Vector2(0, -tile() * (0.45 + i * 0.1)), r, Color([Color("ff6a2b"), Color("ffb347"), Color("ffe08a")][i], 0.45 + i * 0.12))
		# Flames lick up from behind.
		for i in 5:
			var x := (float(i) - 2.0) * tile() * 0.16
			var h := tile() * (0.55 + 0.25 * sin(clock * 9.0 + i * 1.3))
			draw_colored_polygon(PackedVector2Array([at + Vector2(x - 5, -tile() * 0.2), at + Vector2(x + 5, -tile() * 0.2), at + Vector2(x, -tile() * 0.2 - h)]), Color("ff8a3d", 0.75))
	if star >= 2:
		for offset in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, 1.5)]:
			draw_set_transform(at + offset, 0.0, Vector2(scale * mirror, scale))
			draw_texture(frame, -pivot, Color(Kit.GOLD, 0.9))
	draw_set_transform(at, 0.0, Vector2(scale * mirror, scale))
	draw_texture(frame, -pivot, tint)
	draw_set_transform(Vector2.ZERO)
	if star > 1:
		for i in star:
			var x := at + Vector2(-float(star) * 5.0 + i * 10.0, 10)
			draw_string_outline(ThemeDB.fallback_font, x, "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK)
			draw_string(ThemeDB.fallback_font, x, "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Kit.GOLD)

func _draw_wave() -> void:
	var t := tile()
	var scale := clampf(t / 52.0, 0.55, 1.0)
	var order: Array = wave.enemies.filter(func(e: Dictionary) -> bool: return e.alive)
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return wave.position(a.d).y < wave.position(b.d).y)
	for e in order:
		var d := lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend)
		var at := spot(Vector2(wave.position(int(d)))) + Vector2(0, t * 0.25)
		var size_scale := scale * (1.4 if e.boss else 1.0)
		if int(e.slow) > 0:
			draw_set_transform(at, 0.0, Vector2(1, 0.45))
			draw_arc(Vector2.ZERO, 14.0 * size_scale, 0, TAU, 20, Color(Kit.JACARANDA, 0.9), 2.5)
			draw_set_transform(Vector2.ZERO)
		var sprite: String = str(e.sprite) + ("_suit" if hub.art.is_maqueta(str(e.sprite) + "_suit") else "_red")
		# Walkers face where the street takes them next: front going down, back going up, mirrored going left.
		var ahead := spot(Vector2(wave.position(int(d) + 400))) - spot(Vector2(wave.position(int(d))))
		var look: Dictionary = hub.art.facing(sprite, ahead)
		sprite = look.id
		var walk := "walk_a" if int(clock * 7.0 + e.uid) % 2 == 0 else "walk_b"
		draw_set_transform(at, 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale))
		draw_texture(hub.art.frame(sprite, walk), -hub.art.pivot(sprite))
		draw_set_transform(Vector2.ZERO)
		var wide := 26.0 * size_scale
		var top := at + Vector2(-wide * 0.5, -48.0 * size_scale)
		draw_rect(Rect2(top - Vector2(1, 1), Vector2(wide + 2, 5)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top, Vector2(wide * clampf(float(e.health) / float(e.max), 0.0, 1.0), 3)), Kit.CHILI)
	# The surprises: the gas truck and the tamalero stop everyone (a "…" over the gentrifiers),
	# Firulais goes after the Valets, the pesero cuts in. Classic has no sprites for them.
	var stopping := street_actors.any(func(a: Dictionary) -> bool: return a.kind == "stop")
	if stopping:
		for e in order:
			var over := spot(Vector2(wave.position(int(e.d)))) + Vector2(-8, -t * 0.85)
			draw_string_outline(ThemeDB.fallback_font, over, "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Kit.NIGHT)
			draw_string(ThemeDB.fallback_font, over, "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.CREAM)
	for a in street_actors:
		var id: String = "actor_" + str(a.id if a.id != "micro" else "pesero")
		if not hub.art.is_maqueta(id):
			continue
		var d := int(a.d)
		var where := spot(Vector2(wave.position(d))) + Vector2(0, t * 0.25)
		var look: Dictionary = hub.art.facing(id, spot(Vector2(wave.position(d + 400))) - spot(Vector2(wave.position(d))))
		var fade := clampf(float(a.left) / 0.4, 0.0, 1.0) * clampf((3.2 - float(a.left)) / 0.3, 0.0, 1.0)
		var size_scale := scale * 1.15
		draw_set_transform(where, 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale))
		draw_texture(hub.art.frame(look.id, "drive_a" if int(clock * 8.0) % 2 == 0 else "drive_b"), -hub.art.pivot(look.id), Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
	for shot in shots:
		var tower: Dictionary = {}
		for candidate in wave.towers:
			if candidate.slot == shot.slot:
				tower = candidate
		var target: Dictionary = wave.enemies[shot.uid]
		if tower.is_empty():
			continue
		var from := spot(Vector2(tower.at)) - Vector2(0, t * 0.2)
		var to := spot(Vector2(wave.position(target.d))) - Vector2(0, t * 0.1)
		var color: Color = {"splash": Color("ffb35c"), "slow": Kit.JACARANDA, "intercept": Kit.GREEN, "ranged": Color("bfe3ff"), "buff": Color("d9b38c")}.get(shot.verb, Kit.CREAM)
		draw_line(from, to, Color(color, shot.left / 0.18), 3.0)
		if shot.verb == "splash":
			draw_circle(to, t * 0.5 * (1.0 - shot.left / 0.18), Color(color, 0.3))

## Weather v2 (Maqueta): the street itself changes. Rush hour is golden with a few pigeons, night
## lights the lamps and windows, rain darkens and wets the asphalt with puddles and splashes,
## morning has a thin haze. Reduced motion keeps the looks and drops the moving particles.
func _draw_weather_maqueta(t: float, motion: float, calm: bool) -> void:
	var corner := origin()
	match daytime():
		0:
			for band in 6:
				draw_rect(Rect2(0, band * size.y / 12.0, size.x, size.y / 12.0), Color(1, 0.97, 0.9, 0.1 - band * 0.015))
		1:
			for band in 8:
				draw_rect(Rect2(0, band * size.y / 8.0, size.x, size.y / 8.0), Color(1.0, 0.62, 0.28, 0.16 - band * 0.014))
			if not calm:
				var pass_x := fposmod(motion * 60.0, size.x + 200.0) - 100.0
				for i in 5:
					var bird := Vector2(pass_x + i * 14.0 - (i % 2) * 6.0, size.y * 0.22 + (i % 3) * 9.0 + sin(motion * 9.0 + i) * 2.0)
					draw_line(bird - Vector2(4, 2), bird, Color(0.2, 0.2, 0.26, 0.7), 1.5)
					draw_line(bird, bird + Vector2(4, -2), Color(0.2, 0.2, 0.26, 0.7), 1.5)
		2:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.22, 0.32))
			for lamp in lamps:
				var at := corner + (Vector2(lamp) + Vector2(0.5, 0.9)) * t
				for ring in 4:
					draw_circle(at, t * (0.95 - ring * 0.2), Color(1.0, 0.8, 0.45, 0.05 + ring * 0.025))
		3:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.26, 0.42, 0.22))
			var n := 0
			for tile in path_tiles:
				n += 1
				var here := corner + (Vector2(tile) + Vector2(0.5, 0.5)) * t
				draw_line(here + Vector2(-t * 0.35, t * 0.3), here + Vector2(t * 0.2, -t * 0.35), Color(0.85, 0.92, 1.0, 0.08), 3.0)
				if posmod(tile.x * 7 + tile.y * 3, 5) == 0:
					draw_set_transform(here + Vector2(t * 0.1, t * 0.15), 0.0, Vector2(1, 0.4))
					draw_circle(Vector2.ZERO, t * 0.3, Color(0.55, 0.7, 0.95, 0.28))
					draw_arc(Vector2.ZERO, t * 0.3, PI * 1.1, PI * 1.6, 8, Color(1, 1, 1, 0.45), 2.0)
					draw_set_transform(Vector2.ZERO)
			if not calm:
				for i in 12:
					var age := fposmod(motion * 1.6 + i * 0.37, 1.0)
					var at := Vector2(fposmod(float(i * 97), size.x), fposmod(float(i * 151), size.y))
					draw_set_transform(at, 0.0, Vector2(1, 0.4))
					draw_arc(Vector2.ZERO, 3.0 + age * 9.0, 0, TAU, 14, Color(0.85, 0.92, 1.0, 0.6 * (1.0 - age)), 1.2)
					draw_set_transform(Vector2.ZERO)
				for i in 46:
					var x := fposmod(float(i * 37) + motion * 40.0, size.x)
					var y := fposmod(float(i * 61) + motion * 420.0, size.y)
					draw_line(Vector2(x, y), Vector2(x - 3, y + 11), Color(0.85, 0.9, 1.0, 0.55), 1.0)
