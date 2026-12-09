extends Control
## Draws the street: the 7x6 board, everyone on it and the fight in motion.

signal cell_tapped(cell: String)
signal cell_held(cell: String)

const Kit = preload("res://pocket/kit.gd")
const Battle = preload("res://pocket/pleito/battle.gd")
const Depa = preload("res://pocket/depa.gd")

## Room above the board for the buildings across the street.
var HEADROOM: float:
	get: return clampf(size.y * 0.16, 30.0, 66.0)
var hub: Control
var run: RefCounted
var battle: RefCounted
var selected := ""
var previous: Array = []
var blend := 1.0
var floats: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []
var swing: Dictionary = {}
var flash: Dictionary = {}
var fallen: Dictionary = {}
var blasts: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var clock := 0.0
var press_at := -1.0
var press_cell := ""
var blocks := ["prop_block_romanorte", "prop_block_condesa", "prop_block_tepito", "prop_block_coyoacan", "prop_block_delvalle"]

func _ready() -> void:
	clip_contents = true
	# Maqueta art is drawn at 2x with mipmaps; Classic stays pixel-sharp.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hub != null and hub.art.style == "maqueta" else CanvasItem.TEXTURE_FILTER_NEAREST

func begin(fight: RefCounted) -> void:
	battle = fight
	floats.clear()
	bubbles.clear()
	swing.clear()
	flash.clear()
	fallen.clear()
	blasts.clear()
	shots.clear()
	remember()

func remember() -> void:
	previous = battle.fighters.map(func(f: Dictionary) -> Vector2: return Vector2(f.x, f.y))

func finish() -> void:
	battle = null
	queue_redraw()

func cell_size() -> Vector2:
	return Vector2(size.x / Battle.COLS, (size.y - HEADROOM - 8.0) / Battle.ROWS)

func spot(x: float, y: float) -> Vector2:
	var cell := cell_size()
	return Vector2(x / 1000.0 * cell.x, HEADROOM + y / 1000.0 * cell.y)

func _gui_input(event: InputEvent) -> void:
	if battle != null or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell := cell_size()
	var at := Vector2i(floori(event.position.x / cell.x), floori((event.position.y - HEADROOM) / cell.y))
	var name := "%d,%d" % [at.x, at.y]
	if event.pressed:
		press_cell = name
		press_at = clock
	elif name == press_cell:
		if press_at >= 0.0:
			cell_tapped.emit(name)
		press_at = -1.0
		press_cell = ""

func _process(delta: float) -> void:
	clock += delta
	if press_at >= 0.0 and clock - press_at > 0.45:
		press_at = -1.0
		cell_held.emit(press_cell)
	for list in [floats, bubbles, blasts, shots]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	for table in [swing, flash]:
		for key in table.keys():
			table[key] -= delta
			if table[key] <= 0.0:
				table.erase(key)
	queue_redraw()

## Turns what the simulation reported into things to look at.
func show_events(turn: int) -> void:
	for event in battle.events:
		var f: Dictionary = battle.fighters[event.uid] if event.has("uid") else {}
		match event.kind:
			"attack":
				swing[event.uid] = 0.22
				if event.ranged:
					var to: Dictionary = battle.fighters[event.to]
					shots.append({"from": Vector2(f.x, f.y), "to": Vector2(to.x, to.y), "left": 0.16, "side": f.side})
			"hurt":
				flash[event.uid] = 0.12
				_float(f, "-%d" % event.amount, Kit.CREAM if f.side == 1 else Color("ff9a8a"))
			"heal":
				_float(f, "+%d" % event.amount, Kit.GREEN)
			"stun":
				_float(f, tr("Meeting!") if event.by == "godin" else tr("Stunned"), Kit.GOLD)
			"fall":
				fallen[event.uid] = true
				if turn % 2 == 0:
					say(f, "defeat", turn)
			"ability":
				say(f, "ability", turn)
			"blast":
				blasts.append({"at": Vector2(event.x, event.y), "radius": float(event.radius), "left": 0.5})

func say(f: Dictionary, moment: String, turn: int) -> void:
	if bubbles.size() >= 2:
		return
	var source: Dictionary = Canon.boss(f.boss) if not str(f.boss).is_empty() else Canon.archetype(f.id)
	var line := Canon.fresh(source, moment)
	bubbles.append({"uid": f.uid, "text": line, "left": 1.7})
	if hub != null and hub.has_method("say_line"):
		hub.say_line(line)

func _float(f: Dictionary, text: String, color: Color) -> void:
	if floats.size() < 26:
		floats.append({"at": Vector2(int(f.x) + (int(f.uid) * 137) % 360 - 180, f.y), "text": text, "color": color, "left": 0.75})

## The equipped street skin and ring from the apartment collection. Looks only.
func look(kind: String) -> Dictionary:
	var depa: RefCounted = hub.get("depa")
	return Depa.item(str(depa.state[kind]) if depa != null else Depa.clean(null)[kind])

func _draw() -> void:
	var cell := cell_size()
	var skin := look("skin")
	draw_rect(Rect2(Vector2.ZERO, size), Color("31392f"))
	# The far side of the street, so the fight happens somewhere.
	draw_rect(Rect2(0, 0, size.x, HEADROOM), Color("2c3a55"))
	for i in 6:
		var width := size.x / 5.0 + 26.0
		var tall := width * 1.29
		draw_texture_rect(hub.art.texture(blocks[i % blocks.size()]), Rect2(float(i) * (width - 26.0) - 28.0, HEADROOM - tall + 22.0, width, tall), false, Color(0.62, 0.64, 0.76))
	draw_rect(Rect2(0, HEADROOM - 7.0, size.x, 7), Color("9b917d"))
	draw_rect(Rect2(0, HEADROOM, size.x, size.y - HEADROOM), Color(skin.base))
	# Worn asphalt: the same specks every time, so nothing shimmers.
	for i in 150:
		var speck := Vector2(posmod(i * 73, int(size.x)), HEADROOM + posmod(i * 131, int(size.y - HEADROOM)))
		draw_rect(Rect2(speck, Vector2(2 + i % 3, 1 + i % 2)), Color(0.2, 0.22, 0.24, 0.5) if i % 2 == 0 else Color(0.62, 0.64, 0.66, 0.3))
	var drain := spot(1200, 4600)
	draw_set_transform(drain, 0.0, Vector2(1, 0.6))
	draw_circle(Vector2.ZERO, 13.0, Color("3a3e42"))
	draw_arc(Vector2.ZERO, 9.0, 0, TAU, 20, Color("6a6f74"), 2.0)
	draw_set_transform(Vector2.ZERO)
	for row in Battle.ROWS:
		for col in Battle.COLS:
			var rect := Rect2(Vector2(col * cell.x, HEADROOM + row * cell.y), cell).grow(-1.5)
			var mine := row >= 3
			draw_rect(rect, Color(Color(skin.mine), 0.3 if (row + col) % 2 == 0 else 0.22) if mine else Color(Color(skin.theirs), 0.2 if (row + col) % 2 == 0 else 0.13))
			if mine and battle == null and not selected.is_empty():
				draw_rect(rect, Color(Kit.GOLD, 0.35 + 0.2 * sin(clock * 5.0)), false, 2.0)
	var middle := HEADROOM + 3.0 * cell.y
	for x in range(0, int(size.x), 28):
		draw_rect(Rect2(x, middle - 1.5, 16, 3), Color("e9dfbd", 0.75))
	if battle != null:
		_draw_battle()
	elif run != null:
		_draw_lineup()

func _draw_lineup() -> void:
	var list: Array = []
	for unit in run.rival.board:
		list.append([unit, 1, "%d,%d" % [unit.col, unit.row]])
	for unit in run.board():
		list.append([unit, 0, "%d,%d" % [unit.col, unit.row]])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0].row < b[0].row)
	for entry in list:
		var unit: Dictionary = entry[0]
		var at := spot(unit.col * 1000 + 500, unit.row * 1000 + 820)
		var bob := 0.0 if hub.profile.data.settings.reduced_motion else sin(clock * 2.4 + unit.col * 1.7 + unit.row) * 1.2
		if entry[1] == 0 and entry[2] == selected:
			draw_circle(at + Vector2(0, -2), 21.0, Color(Kit.GOLD, 0.45))
		draw_unit(str(unit.id), int(unit.star), entry[1], at + Vector2(0, bob), "idle", entry[1] == 1, Color.WHITE if entry[1] == 0 else Color(1, 1, 1, 0.82), unit.has("boss"))

func _draw_battle() -> void:
	var order: Array = range(battle.fighters.size())
	order.sort_custom(func(a: int, b: int) -> bool: return battle.fighters[a].y < battle.fighters[b].y)
	for blast in blasts:
		var at := spot(blast.at.x, blast.at.y)
		draw_circle(at, blast.radius / 1000.0 * cell_size().x * (1.2 - blast.left), Color(1.0, 0.62, 0.25, blast.left))
	for i in order:
		var f: Dictionary = battle.fighters[i]
		if not f.alive:
			continue
		var moved := Vector2(f.x, f.y) - Vector2(previous[i])
		var at := spot(lerpf(previous[i].x, f.x, blend), lerpf(previous[i].y, f.y, blend) + 320.0)
		var pose := "idle"
		if swing.has(f.uid):
			pose = "attack"
		elif moved.length() > 8.0:
			pose = "walk_a" if int(clock * 8.0 + i) % 2 == 0 else "walk_b"
		var look_left: bool = f.target != -1 and battle.fighters[f.target].x < f.x
		var tint := Color(1.6, 1.5, 1.4) if flash.has(f.uid) else Color.WHITE
		draw_unit(str(f.id), int(f.star), int(f.side), at, pose, look_left, tint, not str(f.boss).is_empty())
		var wide := 30.0 if str(f.boss).is_empty() else 46.0
		var top := at + Vector2(-wide * 0.5, -54.0 if str(f.boss).is_empty() else -74.0)
		draw_rect(Rect2(top - Vector2(1, 1), Vector2(wide + 2, 6)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top, Vector2(wide * clampf(float(f.health) / float(f.max), 0.0, 1.0), 4)), Kit.SKY if f.side == 0 else Kit.CHILI)
		if f.stun > 0:
			for star in 3:
				draw_circle(at + Vector2(cos(clock * 6.0 + star * 2.1) * 12.0, -58.0 + sin(clock * 6.0 + star * 2.1) * 4.0), 2.6, Kit.GOLD)
	for shot in shots:
		var t: float = 1.0 - shot.left / 0.16
		var from := spot(shot.from.x, shot.from.y - 100.0)
		var to := spot(shot.to.x, shot.to.y - 100.0)
		draw_line(from.lerp(to, maxf(0.0, t - 0.25)), from.lerp(to, t), Color("bfe3ff") if shot.side == 0 else Color("ffc0b0"), 3.0)
	for item in floats:
		var at := spot(item.at.x, item.at.y) + Vector2(-40, -34.0 - (0.75 - item.left) * 34.0)
		var shade := Color(item.color, clampf(item.left * 3.0, 0.0, 1.0))
		draw_string_outline(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 80, 14, 5, Color(0, 0, 0, shade.a * 0.8))
		draw_string(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 80, 14, shade)
	for bubble in bubbles:
		_draw_bubble(bubble)

func draw_unit(id: String, star: int, side: int, at: Vector2, pose: String, look_left: bool, tint: Color, boss: bool) -> void:
	var sprite: String = "%s_%s" % [Canon.archetype(id).art.sprite, "blue" if side == 0 else "red"]
	sprite = hub.art.tiered(sprite, star)
	var scale := 1.0 if not boss else 1.45
	draw_set_transform(at, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 16.0 * scale, Color(0, 0, 0, 0.35))
	if side == 0:
		var frame := look("frame")
		for ring in int(frame.rings):
			draw_arc(Vector2.ZERO, (16.0 - ring * 3.5) * scale, 0, TAU, 24, Color(Color(frame.color), 0.9), 2.5)
	else:
		draw_arc(Vector2.ZERO, 16.0 * scale, 0, TAU, 24, Color(Kit.CHILI, 0.9), 2.5)
	var flip: bool = look_left != hub.art.faces_left(sprite)
	draw_set_transform(at, 0.0, Vector2(-scale if flip else scale, scale))
	draw_texture(hub.art.frame(sprite, pose), -hub.art.pivot(sprite), tint)
	draw_set_transform(Vector2.ZERO)
	if star > 1:
		for i in star:
			draw_string_outline(ThemeDB.fallback_font, at + Vector2(-float(star) * 5.5 + i * 11.0, 11), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
			draw_string(ThemeDB.fallback_font, at + Vector2(-float(star) * 5.5 + i * 11.0, 11), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Kit.GOLD)

func _draw_bubble(bubble: Dictionary) -> void:
	var f: Dictionary = battle.fighters[bubble.uid]
	var font := ThemeDB.fallback_font
	var width := minf(190.0, font.get_string_size(bubble.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0)
	var lines := ceili((font.get_string_size(bubble.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0) / 182.0)
	var height := 10.0 + 17.0 * float(lines)
	var anchor := spot(f.x, f.y) + Vector2(0, -44)
	var corner := Vector2(clampf(anchor.x - width * 0.5, 4.0, size.x - width - 4.0), clampf(anchor.y - height, 2.0, size.y - height - 10.0))
	draw_style_box(Kit.box(Kit.CREAM, Kit.NIGHT, 9, 2, 0), Rect2(corner, Vector2(width, height)))
	draw_multiline_string(font, corner + Vector2(9, 18), bubble.text, HORIZONTAL_ALIGNMENT_LEFT, width - 14.0, 13, 3, Kit.NIGHT)
