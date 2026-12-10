extends Control
## Draws the street: the blocks, the path to your flat, the corners your neighbors
## hold and the wave walking in.

signal slot_tapped(slot: int)
signal coin_landed

const Kit = preload("res://pocket/kit.gd")
const Run = preload("res://pocket/hora_pico/run.gd")
const Wave = preload("res://pocket/hora_pico/wave.gd")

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
## Board v3 (slice 17): the rules walk the grid; the picture walks a street with rounded turns.
## Away from a turn a walker stands exactly where the rules put them; within a bend's reach
## they follow the curve, so the street, walkers, actors, shots and bubbles never disagree.
const BEND := 650.0 # the largest bend radius, in thousandths of a tile
var grid_points: Array[Vector2] = []
var grid_dist: Array[float] = []
var bends: Array[Dictionary] = [] # {"d", "at", "in", "out", "r"}
var ribbon := PackedVector2Array() # the street's centre line, sampled along the curve
var specks: Array[Vector2] = [] # grit on the asphalt, kept inside the curve
var planters: Array[Dictionary] = [] # {"at": centre, "shape": PackedVector2Array in tiles}
var trees: Array[Dictionary] = [] # {"tile", "seed", "flip", "size"}
var wires: Array = [] # [lamp a, lamp b]
var tags: Array[Vector2i] = [] # sidewalk tiles the street writes on as the run goes
var birds_up := 0.0 # seconds since the palomas on the wire took off
## Crew moves (slice 18). The rules settle every hit on the tick it happens; the screen plays it
## as a windup, something thrown, and an impact. The target's flash, number and eviction wait
## for the impact, so what you see land is what hurt them.
const WINDUP := 0.07
const FLIGHT := {"splash": 0.3, "slow": 0.24, "intercept": 0.16, "ranged": 0.36, "buff": 0.24}
var flashes: Dictionary = {} # uid -> seconds of hit flash left
var dying: Dictionary = {} # uid -> true while the hit that evicts them is still in the air
var leaving: Array[Dictionary] = [] # evicted gentrifiers heading off with their suitcase
var coins: Array[Dictionary] = [] # a coin per eviction, flying to the Varos counter
var decals: Array[Dictionary] = [] # salsa on the asphalt where a taco landed
var hitstop := 0.0 # a beat of stillness on the biggest hits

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
	_plan_curve()
	_plan_street()
	queue_redraw()

func _plan_curve() -> void:
	var path: Array = run.street().path
	grid_points.clear()
	grid_dist.clear()
	bends.clear()
	var total := 0.0
	for i in path.size():
		var point := Vector2(int(path[i][0]) * 1000 + 500, int(path[i][1]) * 1000 + 500)
		if i > 0:
			total += grid_points[-1].distance_to(point)
		grid_points.append(point)
		grid_dist.append(total)
	for i in range(1, grid_points.size() - 1):
		var into := (grid_points[i] - grid_points[i - 1]).normalized()
		var out := (grid_points[i + 1] - grid_points[i]).normalized()
		if into.is_equal_approx(out):
			continue
		var r := minf(BEND, 0.5 * minf(grid_dist[i] - grid_dist[i - 1], grid_dist[i + 1] - grid_dist[i]))
		bends.append({"d": grid_dist[i], "at": grid_points[i], "in": into, "out": out, "r": r})
	ribbon = PackedVector2Array()
	var d := 0.0
	while d < total:
		ribbon.append(curve_at(d))
		d += 100.0
	ribbon.append(curve_at(total))
	specks.clear()
	for tile in path_tiles:
		for i in 6:
			var speck := Vector2(tile.x * 1000 + posmod(tile.x * 370 + tile.y * 110 + i * 230, 1000), tile.y * 1000 + posmod(tile.x * 130 + tile.y * 290 + i * 410, 1000))
			if _to_ribbon(speck) < 400.0:
				specks.append(speck)

## How far a point is from the street's centre line, in thousandths of a tile.
func _to_ribbon(at: Vector2) -> float:
	var best := INF
	for point in ribbon:
		best = minf(best, at.distance_squared_to(point))
	return sqrt(best)

## Where the rules' distance d puts a walker on the grid.
func grid_at(d: float) -> Vector2:
	if grid_points.is_empty():
		return Vector2.ZERO
	var left := clampf(d, 0.0, grid_dist[-1])
	for i in range(1, grid_points.size()):
		if left <= grid_dist[i]:
			return grid_points[i - 1].lerp(grid_points[i], (left - grid_dist[i - 1]) / maxf(1.0, grid_dist[i] - grid_dist[i - 1]))
	return grid_points[-1]

## The same distance on the drawn street: the grid point, eased round each bend.
func curve_at(d: float) -> Vector2:
	for bend in bends:
		var k: float = d - float(bend.d)
		var r: float = bend.r
		if absf(k) < r:
			var f := (k + r) / (2.0 * r)
			var a: Vector2 = bend.at - bend.in * r
			var c: Vector2 = bend.at + bend.out * r
			return a * (1.0 - f) * (1.0 - f) + bend.at * 2.0 * (1.0 - f) * f + c * f * f
	return grid_at(d)

## Where to draw someone at distance d: on the curve with Maqueta art, on the grid in Classic.
func street_at(d: float) -> Vector2:
	return curve_at(d) if hub != null and hub.art.style == "maqueta" else grid_at(d)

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
	# Soft planters (camellones), trees that sway out of step, and the spots the street writes on.
	planters.clear()
	trees.clear()
	tags.clear()
	var free: Array[Vector2i] = []
	for row in rows:
		for col in cols:
			var here := Vector2i(col, row)
			if path_tiles.has(here) or taken.has(here) or _in_landmark(here):
				continue
			if posmod(col * 7 + row * 3, 9) == 0:
				var shape := PackedVector2Array()
				var seed := float(col * 13 + row * 7)
				for k in 26:
					var angle := float(k) / 26.0 * TAU
					var r := 0.4 * (0.86 + 0.1 * sin(angle * 3.0 + seed) + 0.05 * sin(angle * 5.0 + seed * 1.7))
					shape.append(Vector2(cos(angle) * r, sin(angle) * r * 0.86))
				planters.append({"at": Vector2(col + 0.5, row + 0.5), "shape": shape, "seed": seed})
			if (col * 5 + row * 3) % 7 == 0:
				trees.append({"tile": here, "seed": float(col * 31 + row * 17), "flip": posmod(col + row * 3, 3) == 0, "size": 0.92 + 0.08 * float(posmod(col * 3 + row, 3))})
			elif not lamps.has(here) and posmod(col * 7 + row * 3, 9) != 0:
				free.append(here)
	# Two tags, near the street, picked from the seed so each run writes in its own places.
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _street_side(a).length_squared() < _street_side(b).length_squared() or (_street_side(a).length_squared() == _street_side(b).length_squared() and a.y * 100 + a.x < b.y * 100 + b.x))
	var home := Vector2i(int(run.street().path[-1][0]), int(run.street().path[-1][1]))
	var near := free.filter(func(tile: Vector2i) -> bool: return tile.x > 0 and tile.x < cols - 1 and absi(tile.x - home.x) + absi(tile.y - home.y) > 2 and _street_side(tile).length_squared() <= 1 and not taken.keys().any(func(slot: Vector2i) -> bool: return absi(slot.x - tile.x) <= 1 and absi(slot.y - tile.y) <= 1))
	if not near.is_empty():
		var first: Vector2i = near[posmod(int(run.seed), near.size())]
		tags.append(first)
		var far := near.filter(func(tile: Vector2i) -> bool: return absi(tile.x - first.x) + absi(tile.y - first.y) >= 3)
		if not far.is_empty():
			tags.append(far[posmod(int(run.seed) / 7, far.size())])
	# Sagging cables between streetlamps that stand a few tiles apart, each lamp on one cable.
	wires.clear()
	var used := {}
	for a in lamps:
		if used.has(a):
			continue
		var best := Vector2i(-99, -99)
		for b in lamps:
			var gap := Vector2(b - a).length()
			var straight := absi(b.x - a.x) <= 1 or absi(b.y - a.y) <= 1
			if straight and b != a and not used.has(b) and gap >= 1.5 and gap <= 3.1 and (best.x < -50 or gap < Vector2(best - a).length()):
				best = b
		if best.x > -50 and wires.size() < 3:
			used[a] = true
			used[best] = true
			wires.append([a, best])

func _in_landmark(tile: Vector2i) -> bool:
	return landmark_at.x >= 0 and tile.x >= landmark_at.x and tile.x <= landmark_at.x + 1 and tile.y >= landmark_at.y and tile.y <= landmark_at.y + 1

func begin(next: RefCounted) -> void:
	wave = next
	shots.clear()
	floats.clear()
	flashes.clear()
	dying.clear()
	leaving.clear()
	coins.clear()
	decals.clear()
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
	birds_up = birds_up + delta if wave != null else 0.0
	hurt = maxf(0.0, hurt - delta)
	quiet -= delta
	if not bubble.is_empty():
		bubble.left -= delta
		if bubble.left <= 0.0 or (bubble.has("uid") and wave != null and not wave.enemies[bubble.uid].alive and bubble.get("kind", "") != "leak"):
			bubble = {}
	if wave != null:
		_chatter()
	hitstop = maxf(0.0, hitstop - delta)
	for shot in shots:
		shot.age = float(shot.get("age", 0.0)) + delta
		if not shot.get("landed", true) and shot.age >= WINDUP + float(FLIGHT.get(shot.verb, 0.25)):
			shot.landed = true
			_land(shot)
	for uid in flashes.keys():
		flashes[uid] = float(flashes[uid]) - delta
		if flashes[uid] <= 0.0:
			flashes.erase(uid)
	for list in [leaving, coins, decals]:
		for item in list:
			item.age = float(item.age) + delta
	for i in range(coins.size() - 1, -1, -1):
		if coins[i].age >= 0.55:
			coins.remove_at(i)
			coin_landed.emit()
	leaving = leaving.filter(func(item: Dictionary) -> bool: return item.age < 0.85)
	decals = decals.filter(func(item: Dictionary) -> bool: return item.age < 1.3)
	for list in [shots, floats]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	queue_redraw()

func _calm() -> bool:
	return bool(hub.profile.data.settings.get("reduced_motion", false))

func _tower(slot: int) -> Dictionary:
	if wave != null:
		for tower in wave.towers:
			if tower.slot == slot:
				return tower
	return {}

## The thrown thing arrives: flash and squash who it hit, a number over the main target, salsa
## where a taco lands, and anyone it evicted starts leaving.
func _land(shot: Dictionary) -> void:
	if wave == null:
		return
	for hit in shot.hurts:
		flashes[hit.uid] = 0.16
		if hit.uid == shot.uid:
			var e: Dictionary = wave.enemies[hit.uid]
			var crit: bool = shot.crit
			floats.append({"at": street_at(float(e.d)), "text": (tr("ZAS!") + " " if crit else "") + "-%d" % int(hit.amount), "color": Color("ff8a3d") if crit else Kit.CREAM, "left": 0.7, "hit": true, "crit": crit})
	if shot.verb == "splash":
		decals.append({"at": shot.to, "age": 0.0, "seed": float(shot.uid)})
	var target: Dictionary = wave.enemies[shot.uid]
	if not _calm() and (target.get("boss", false) or (int(shot.star) >= 3 and not shot.kills.is_empty())):
		hitstop = 0.05
	for uid in shot.kills:
		dying.erase(uid)
		_evict(uid)

func _evict(uid: int) -> void:
	var e: Dictionary = wave.enemies[uid]
	var at := street_at(float(e.d))
	var along := (street_at(float(e.d) + 200.0) - at).normalized()
	var side := Vector2(-along.y, along.x)
	var middle := Vector2(Run.content().cols, Run.content().rows) * 500.0
	if side.dot(at - middle) < 0.0:
		side = -side
	leaving.append({"uid": uid, "at": at, "side": side, "age": 0.0})
	coins.append({"at": at, "age": 0.0})
	floats.append({"at": at, "text": "+$%d" % (int(e.reward) + int(wave.bounty)), "color": Kit.GOLD, "left": 0.8})

## Turns what the simulation reported into things to look at.
func show_events() -> void:
	var last: Dictionary = {}
	for event in wave.events:
		match event.kind:
			"shot":
				var target: Dictionary = wave.enemies[event.uid]
				var tower := _tower(int(event.slot))
				var verb := str(event.verb)
				last = {"slot": event.slot, "uid": event.uid, "verb": verb, "age": 0.0, "landed": false,
					"left": WINDUP + float(FLIGHT.get(verb, 0.25)) + 0.35, "star": int(tower.get("star", 1)),
					"from": Vector2(tower.get("at", Vector2i.ZERO)), "to": street_at(float(target.d)),
					"crit": verb == "intercept" and int(target.move) >= Wave.HURRY, "hurts": [], "kills": []}
				shots.append(last)
				if quiet <= 0.0 and randf() < 0.03 and run.towers.has(event.slot):
					_talk(Canon.fresh(Canon.archetype(str(run.towers[event.slot].id)), "ability"), {"slot": event.slot})
			"hurt":
				if last.is_empty():
					flashes[event.uid] = 0.16 # a street actor, not a shot: no wait
				else:
					last.hurts.append({"uid": event.uid, "amount": int(event.amount)})
			"evicted":
				if not last.is_empty() and last.hurts.any(func(hit: Dictionary) -> bool: return hit.uid == event.uid):
					last.kills.append(event.uid)
					dying[event.uid] = true
				else:
					_evict(int(event.uid))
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
	return spot(street_at(d)) - Vector2(0, t * (1.3 if e.get("boss", false) else 0.9))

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
	if hub.art.style == "maqueta":
		_draw_barista_steam(t)
	for i in slots.size():
		var at := spot(Vector2(int(slots[i][0]) * 1000 + 500, int(slots[i][1]) * 1000 + 500))
		var held: bool = run.towers.has(i)
		if hub.art.style == "maqueta":
			_draw_corner(at, t, i, held)
		else:
			draw_set_transform(at + Vector2(0, t * 0.22), 0.0, Vector2(1, 0.5))
			draw_circle(Vector2.ZERO, t * 0.42, Color(0, 0, 0, 0.35))
			var ring := Kit.GOLD if i == selected else (Kit.SKY if held else Color(Kit.GOLD, 0.6 + 0.3 * sin(clock * 3.0)))
			draw_arc(Vector2.ZERO, t * 0.42, 0, TAU, 28, ring, 3.0 if i == selected else 2.0)
			draw_set_transform(Vector2.ZERO)
		if held:
			var pose := _pose(i, t)
			_draw_person(str(run.towers[i].id), int(run.towers[i].star), at + Vector2(0, t * 0.3) + pose[0], _attacking(i), _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))), Color.WHITE, pose[1])
		elif wave == null and i == selected and not preview.is_empty():
			_draw_preview(at, t, _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))))
		elif wave == null and hub.art.style != "maqueta":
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
		if item.get("hit", false):
			# Damage pops up and drops back a little, like it bounced off them.
			var k := 1.0 - float(item.left) / 0.7
			var rise := sin(minf(1.0, k * 1.6) * PI * 0.5) * t * 0.5 - maxf(0.0, k - 0.6) * t * 0.3
			var font_size := 16 if item.get("crit", false) else 12
			var hit_at := spot(item.at) + Vector2(-40, -t * 0.9 - rise)
			draw_string_outline(Kit.display(), hit_at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 80, font_size, 4, Color(0, 0, 0, 0.8 * minf(1.0, float(item.left) * 4.0)))
			draw_string(Kit.display(), hit_at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 80, font_size, Color(item.color, minf(1.0, float(item.left) * 4.0)))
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
	var calm := bool(hub.profile.data.settings.get("reduced_motion", false))
	var motion := 0.0 if calm else clock
	# One sidewalk, no tile seams: long staggered pavers.
	var board := Rect2(corner, Vector2(cols, rows) * t)
	draw_rect(board, walk)
	var joint := Color(0, 0, 0, 0.055)
	var course := t * 0.5
	for k in int(rows * 2):
		var y := board.position.y + k * course
		draw_line(Vector2(board.position.x, y), Vector2(board.end.x, y), joint, 1.0)
		var shift := t * (0.0 if k % 2 == 0 else 0.45)
		var x := board.position.x + shift
		while x < board.end.x:
			draw_line(Vector2(x, y), Vector2(x, y + course), joint, 1.0)
			x += t * 0.9
	# Camellones: soft green patches with tufts that move and a few flowers.
	for planter in planters:
		var centre: Vector2 = corner + planter.at * t
		var outline := PackedVector2Array()
		var rim := PackedVector2Array()
		for point in planter.shape:
			outline.append(centre + point * t)
			rim.append(centre + point * t * 1.12 + Vector2(0, t * 0.03))
		draw_colored_polygon(rim, Color("5d8f4c"))
		draw_colored_polygon(outline, Color("7fb866"))
		for k in 6:
			var angle := float(k) * 1.9 + float(planter.seed)
			var at := centre + Vector2(cos(angle), sin(angle) * 0.8) * t * 0.22 * (0.4 + 0.6 * float(k % 3) / 2.0)
			var sway := sin(motion * 2.0 + float(k) + float(planter.seed)) * t * 0.03
			draw_line(at, at + Vector2(-t * 0.05 + sway, -t * 0.11), Color("4f8a40"), 1.5, true)
			draw_line(at, at + Vector2(t * 0.06 + sway, -t * 0.1), Color("4f8a40"), 1.5, true)
			if k % 2 == 0:
				draw_circle(at + Vector2(t * 0.07, -t * 0.03), maxf(1.5, t * 0.035), [Color("ffc83a"), Color("ff8fc6"), Color.WHITE][posmod(k + int(planter.seed), 3)])
	# The street: one ribbon with rounded turns, a curb, grit and a lane mark that follows it.
	var line := PackedVector2Array()
	for point in ribbon:
		line.append(spot(point))
	if line.size() >= 2:
		var shadow := PackedVector2Array()
		for point in line:
			shadow.append(point + Vector2(0, t * 0.05))
		draw_polyline(shadow, Color(0.1, 0.06, 0.15, 0.2), t * 1.16, true)
		draw_polyline(line, CURB.darkened(0.12), t * 1.15, true)
		draw_polyline(line, CURB, t * 1.11, true)
		draw_polyline(line, ASPHALT, t * 0.97, true)
		for end in [line[0], line[line.size() - 1]]:
			draw_circle(end, t * 0.555, CURB)
			draw_circle(end, t * 0.485, ASPHALT)
		for speck in specks:
			draw_rect(Rect2(spot(speck), Vector2(2, 1)), Color(1, 1, 1, 0.06))
		_draw_lane(line, Color("f4e9c8", 0.7), 2.0, 9.0)
	# The run leaves its marks: jacaranda petals pile up wave after wave.
	if str(run.street().get("decor", "prop_jacaranda")) == "prop_jacaranda" and ribbon.size() > 4:
		var fallen := clampi((int(run.wave) - 1) * 5, 0, 45)
		for k in fallen:
			var along := ribbon[posmod(k * 37 + int(run.seed), ribbon.size())]
			var side := Vector2(fposmod(k * 0.618, 1.0) - 0.5, fposmod(k * 0.382, 1.0) - 0.5) * 700.0
			draw_set_transform(spot(along + side), float(k), Vector2(1, 0.55))
			draw_circle(Vector2.ZERO, maxf(2.0, t * 0.045), Color(Kit.JACARANDA, 0.85))
			draw_set_transform(Vector2.ZERO)
	_draw_tags(corner, t)
	var path: Array = run.street().path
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
	# The street's trees (or its own decor), off the landmark's lot. Trees sway out of step and
	# cast a shadow that follows the time of day; props stand still.
	var decor := str(run.street().get("decor", "prop_jacaranda"))
	var swaying := decor == "prop_jacaranda"
	var lean: Vector2 = [Vector2(0.12, 0.04), Vector2(0.2, 0.05), Vector2(0.0, 0.04), Vector2(0.05, 0.04)][daytime()]
	var texture: Texture2D = hub.art.texture(decor)
	for tree in trees:
		var base := corner + (Vector2(tree.tile) + Vector2(0.5, 0.86)) * t
		var grow: float = tree.size
		if swaying:
			draw_set_transform(base + lean * t, 0.0, Vector2(1, 0.42))
			draw_circle(Vector2.ZERO, t * 0.3 * grow, Color(0.12, 0.08, 0.2, 0.1 if daytime() != 2 else 0.05))
			draw_set_transform(Vector2.ZERO)
		var angle := sin(motion * 1.3 + float(tree.seed)) * 0.035 if swaying else 0.0
		draw_set_transform(base, angle, Vector2(-grow if tree.flip else grow, grow))
		draw_texture_rect(texture, Rect2(Vector2(-t * 0.45, -t * 1.08), Vector2(t * 0.9, t * 1.1)), false)
		draw_set_transform(Vector2.ZERO)
	# Streetlamps on the curb, with sagging cables between them.
	for lamp in lamps:
		var foot := corner + (Vector2(lamp) + Vector2(0.5, 0.75)) * t
		draw_line(foot, foot - Vector2(0, t * 0.7), Color("2c2c36"), 2.0)
		draw_rect(Rect2(foot - Vector2(t * 0.09, t * 0.78), Vector2(t * 0.18, t * 0.08)), Color("2c2c36"))
		draw_circle(foot - Vector2(0, t * 0.72), t * 0.05, Color("ffd479") if daytime() == 2 else Color("e6dccb"))
	_draw_wires(corner, t, motion)
	# This map's landmark.
	var landmark := "landmark_" + str(run.street().id)
	if landmark_at.x >= 0 and hub.art.is_maqueta(landmark):
		var ground_at := corner + (Vector2(landmark_at) + Vector2(1.0, 1.25)) * t
		var tex: Texture2D = hub.art.texture(landmark)
		var scale := t * 2.0 / 96.0
		draw_texture_rect(tex, Rect2(ground_at - hub.art.pivot(landmark) * scale, tex.get_size() * scale), false)

## A corner someone can stand on: a doormat on the sidewalk. Free corners get a chalk ✕ that
## glows between waves; held ones show the mat in sky; the chosen one is outlined in gold.
func _draw_corner(at: Vector2, t: float, slot: int, held: bool) -> void:
	var glow := 0.55 + 0.35 * sin(clock * 3.0 + slot)
	var mat := Rect2(at + Vector2(-t * 0.38, t * 0.04), Vector2(t * 0.76, t * 0.4))
	var fill := Color(Kit.SKY, 0.28) if held else Color("e0679b", 0.22 if wave == null else 0.12)
	var edge := Kit.GOLD if slot == selected else (Color(Kit.SKY, 0.8) if held else Color(Kit.GOLD, glow if wave == null else 0.3))
	draw_style_box(Kit.box(Color(0, 0, 0, 0.18), Color.TRANSPARENT, int(t * 0.12), 0, 0), Rect2(mat.position + Vector2(0, 2), mat.size))
	draw_style_box(Kit.box(fill, edge, int(t * 0.12), 3 if slot == selected else 2, 0), mat)
	if not held and wave == null and not (slot == selected and not preview.is_empty()):
		var c := mat.get_center()
		var arm := t * 0.13
		var chalk := Color(1, 1, 1, 0.55 + 0.4 * glow)
		draw_line(c + Vector2(-arm, -arm * 0.6), c + Vector2(arm, arm * 0.6), chalk, 3.0, true)
		draw_line(c + Vector2(arm, -arm * 0.6), c + Vector2(-arm, arm * 0.6), chalk, 3.0, true)

## A dashed line that follows a curved line, the way lane paint follows the street.
func _draw_lane(line: PackedVector2Array, color: Color, width: float, dash: float) -> void:
	var walked := 0.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var length := a.distance_to(b)
		var done := 0.0
		while done < length:
			var phase := fposmod(walked + done, dash * 2.0)
			var step := minf(length - done, dash - phase if phase < dash else dash * 2.0 - phase)
			if phase < dash:
				draw_line(a.lerp(b, done / length), a.lerp(b, (done + step) / length), color, width, true)
			done += maxf(step, 0.01)
		walked += length

## Cables between streetlamps, palomas on the first one (they take off when a wave starts and
## are back by the next), and a pair of sneakers thrown over another.
func _draw_wires(corner: Vector2, t: float, motion: float) -> void:
	for k in wires.size():
		var a: Vector2 = corner + (Vector2(wires[k][0]) + Vector2(0.5, 0.0)) * t
		var b: Vector2 = corner + (Vector2(wires[k][1]) + Vector2(0.5, 0.0)) * t
		var sag := (a + b) * 0.5 + Vector2(0, t * (0.38 + 0.02 * sin(motion * 1.1 + k)))
		var cable := PackedVector2Array()
		for n in 13:
			var f := float(n) / 12.0
			cable.append(a * (1.0 - f) * (1.0 - f) + sag * 2.0 * (1.0 - f) * f + b * f * f)
		draw_polyline(cable, Color(0.12, 0.1, 0.16, 0.7), 1.3, true)
		if k == 0:
			for n in 3:
				var f := 0.34 + n * 0.13
				var perch := a * (1.0 - f) * (1.0 - f) + sag * 2.0 * (1.0 - f) * f + b * f * f
				var lift := clampf(birds_up - n * 0.12, 0.0, 3.0)
				if lift >= 2.5:
					continue
				var at := perch + Vector2(lift * t * 0.9, -lift * lift * t * 0.6)
				if lift > 0.0:
					var flap := sin(motion * 28.0 + n) * t * 0.06
					draw_line(at, at + Vector2(-t * 0.08, -flap), Color("6d7286"), 1.5, true)
					draw_line(at, at + Vector2(t * 0.08, -flap), Color("6d7286"), 1.5, true)
				else:
					draw_set_transform(at - Vector2(0, t * 0.05), 0.0, Vector2(1, 0.75))
					draw_circle(Vector2.ZERO, maxf(2.5, t * 0.06), Color("8a8fa3"))
					draw_set_transform(Vector2.ZERO)
					draw_circle(at + Vector2(t * 0.045, -t * 0.09), maxf(1.6, t * 0.035), Color("6d7286"))
		elif k == 1:
			var hang := (a + b) * 0.5 + Vector2(0, t * 0.19)
			var swing := sin(motion * 1.7) * t * 0.03
			draw_line(hang, hang + Vector2(-t * 0.06 + swing, t * 0.16), Color(1, 1, 1, 0.8), 1.0)
			draw_line(hang, hang + Vector2(t * 0.06 + swing, t * 0.16), Color(1, 1, 1, 0.8), 1.0)
			draw_rect(Rect2(hang + Vector2(-t * 0.13 + swing, t * 0.16), Vector2(t * 0.12, t * 0.06)), Color("ff4fa3"))
			draw_rect(Rect2(hang + Vector2(t * 0.01 + swing, t * 0.16), Vector2(t * 0.12, t * 0.06)), Color("12b5a5"))

## The street writes on itself as you hold it: a tag after the first boss, another after the second.
func _draw_tags(corner: Vector2, t: float) -> void:
	var words := [tr("WE LIVE HERE"), tr("NOT FOR SALE")]
	var after := [3, 8]
	for k in mini(tags.size(), 2):
		if int(run.wave) <= after[k]:
			continue
		var at := corner + (Vector2(tags[k]) + Vector2(0.5, 0.55)) * t
		var font := Kit.display()
		var size := maxi(10, int(t * 0.27))
		var wide := font.get_string_size(words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_set_transform(at, -0.12 if k == 0 else 0.1, Vector2.ONE)
		draw_string_outline(font, Vector2(-wide * 0.5, size * 0.35), words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.1, 0.06, 0.15, 0.55))
		draw_string(font, Vector2(-wide * 0.5, size * 0.35), words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("ff4fa3") if k == 0 else Color("12b5a5"))
		draw_set_transform(Vector2.ZERO)

## Where a thrown thing is now: from the thrower's hands toward the target, who may have moved.
func _flight(shot: Dictionary, t: float) -> Array:
	var f := clampf((float(shot.age) - WINDUP) / float(FLIGHT.get(shot.verb, 0.25)), 0.0, 1.0)
	var target: Dictionary = wave.enemies[shot.uid]
	var aim: Vector2 = street_at(float(target.d)) if target.alive or dying.has(target.uid) else shot.to
	var from := spot(shot.from) - Vector2(0, t * 0.55)
	var to := spot(aim) - Vector2(0, t * 0.3)
	return [f, from, to]

## The five signature moves, one shape each so you can tell who's hitting without the colors:
## a taco in an arc, megaphone waves, a bike swipe, a paper plane, a splash of coffee.
func _draw_move(shot: Dictionary, t: float) -> void:
	var age := float(shot.age)
	if age < WINDUP:
		return
	var flight := _flight(shot, t)
	var f: float = flight[0]
	var from: Vector2 = flight[1]
	var to: Vector2 = flight[2]
	var grow := 1.0 + 0.15 * float(int(shot.star) - 1)
	var after := age - WINDUP - float(FLIGHT.get(shot.verb, 0.25)) # time since impact
	match str(shot.verb):
		"splash":
			if f < 1.0:
				for copy in (range(3) if int(shot.star) >= 3 else [0]):
					var g := clampf(f - copy * 0.08, 0.0, 1.0)
					var at := from.lerp(to, g) - Vector2(0, sin(g * PI) * t * 0.9)
					_taco(at, g * 9.0, t * 0.17 * grow, 1.0 - copy * 0.35)
				if int(shot.star) == 2 and f > 0.1:
					var g2 := f - 0.1
					_taco(from.lerp(to, g2) + Vector2(t * 0.15, -sin(g2 * PI) * t * 0.75), g2 * 9.0, t * 0.14, 1.0)
			elif after < 0.25:
				var ring := after / 0.25
				draw_set_transform(to + Vector2(0, t * 0.3), 0.0, Vector2(1, 0.5))
				draw_arc(Vector2.ZERO, t * float(Wave.SPLASH_RADIUS) / 1000.0 * (0.6 + 0.4 * ring), 0, TAU, 40, Color("ff8a3d", 0.8 * (1.0 - ring)), 3.0, true)
				draw_set_transform(Vector2.ZERO)
		"slow":
			if f < 1.0:
				var dir := (to - from).normalized()
				for k in 3:
					var g := f - k * 0.2
					if g <= 0.0 or g >= 1.0:
						continue
					var at := from.lerp(to, g)
					draw_arc(at - dir * t * 0.2, t * (0.14 + 0.12 * g) * grow, dir.angle() - 0.8, dir.angle() + 0.8, 10, Color(Kit.JACARANDA, 0.95 * (1.0 - g * 0.5)), 3.0, true)
			elif after < 0.3:
				var ring := after / 0.3
				draw_set_transform(to + Vector2(0, t * 0.3), 0.0, Vector2(1, 0.5))
				draw_arc(Vector2.ZERO, t * (0.25 + 0.4 * ring), 0, TAU, 28, Color(Kit.JACARANDA, 0.9 * (1.0 - ring)), 3.0, true)
				draw_set_transform(Vector2.ZERO)
		"intercept":
			# The rider does the moving (see _pose); here: dust behind and the bell.
			if not _calm() and f < 1.0:
				for k in 3:
					var puff := from.lerp(to, maxf(0.0, f - 0.15 - k * 0.12)) + Vector2(0, t * 0.5)
					draw_circle(puff, t * (0.07 + 0.03 * k), Color(0.9, 0.85, 0.75, 0.45 - k * 0.12))
			if after >= 0.0 and after < 0.25:
				var burst := after / 0.25
				for k in 6:
					var angle := k * TAU / 6.0 + 0.3
					draw_line(to + Vector2.from_angle(angle) * t * (0.15 + 0.2 * burst), to + Vector2.from_angle(angle) * t * (0.25 + 0.3 * burst), Color(1, 1, 1, 0.9 * (1.0 - burst)), 2.5, true)
		"ranged":
			if f < 1.0:
				var wobble := sin(f * 12.0) * t * 0.12
				var dir := (to - from).normalized()
				var side := Vector2(-dir.y, dir.x)
				var at := from.lerp(to, f) + side * wobble - Vector2(0, sin(f * PI) * t * 0.35)
				_plane(at, dir.angle() + cos(f * 12.0) * 0.35, t * 0.16 * grow)
			elif after < 0.35 and not _calm():
				for k in 3:
					var bit := to + Vector2((k - 1) * t * 0.14 + sin(after * 18.0 + k) * 3.0, after * t * 0.9)
					draw_set_transform(bit, after * 8.0 + k, Vector2.ONE)
					draw_rect(Rect2(Vector2(-t * 0.05, -t * 0.035), Vector2(t * 0.1, t * 0.07)), Color(1, 1, 1, 0.9 * (1.0 - after / 0.35)))
					draw_set_transform(Vector2.ZERO)
		"buff":
			if f < 1.0:
				for k in 3:
					var g := clampf(f - k * 0.07, 0.0, 1.0)
					var at := from.lerp(to, g) - Vector2(0, sin(g * PI) * t * 0.6)
					draw_circle(at, t * (0.07 - k * 0.015) * grow, Color("8a5a35", 1.0 - k * 0.25))
			elif after < 0.4:
				for k in 3:
					draw_circle(to + Vector2((k - 1) * t * 0.12, -after * t * 1.2 - k * 3.0), t * (0.06 + after * 0.2), Color(1, 1, 1, 0.5 * (1.0 - after / 0.4)))

func _taco(at: Vector2, spin: float, r: float, alpha: float) -> void:
	draw_set_transform(at, spin, Vector2.ONE)
	var shell := PackedVector2Array()
	for k in 11:
		var angle := PI * float(k) / 10.0
		shell.append(Vector2(cos(angle) * r, sin(angle) * r * 0.75))
	draw_colored_polygon(shell, Color(Color("f1d38a"), alpha))
	draw_rect(Rect2(Vector2(-r * 0.75, -r * 0.18), Vector2(r * 1.5, r * 0.3)), Color(Color("c0392b"), alpha))
	draw_rect(Rect2(Vector2(-r * 0.45, -r * 0.32), Vector2(r * 0.35, r * 0.2)), Color(Color("3fa34d"), alpha))
	draw_rect(Rect2(Vector2(r * 0.15, -r * 0.3), Vector2(r * 0.3, r * 0.18)), Color(Color("f4f1ea"), alpha))
	draw_set_transform(Vector2.ZERO)

func _plane(at: Vector2, angle: float, r: float) -> void:
	draw_set_transform(at, angle, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(r, 0), Vector2(-r * 0.8, -r * 0.55), Vector2(-r * 0.35, 0), Vector2(-r * 0.8, r * 0.55)]), Color.WHITE)
	draw_line(Vector2(r, 0), Vector2(-r * 0.35, 0), Color("9aa3b5"), 1.2, true)
	draw_set_transform(Vector2.ZERO)

## Salsa where a taco landed, fading over a second: the splash area, on the street.
func _draw_decals(t: float) -> void:
	for decal in decals:
		var fade := 1.0 - float(decal.age) / 1.3
		var at := spot(decal.at) + Vector2(0, t * 0.3)
		var blob := PackedVector2Array()
		for k in 18:
			var angle := k * TAU / 18.0
			var r := t * 0.36 * (0.8 + 0.25 * sin(angle * 5.0 + float(decal.seed)))
			blob.append(at + Vector2(cos(angle) * r, sin(angle) * r * 0.45))
		draw_colored_polygon(blob, Color(0.84, 0.27, 0.18, 0.55 * fade))
		draw_circle(at + Vector2(t * 0.12, -t * 0.02), t * 0.06, Color(0.25, 0.6, 0.3, 0.6 * fade))

## Evicted: they grab a rolling suitcase and hurry off the street, fading as they go.
func _draw_leaving(t: float, scale: float) -> void:
	for item in leaving:
		var e: Dictionary = wave.enemies[item.uid]
		var f := float(item.age) / 0.85
		var at := spot(item.at + item.side * 1500.0 * f * f) + Vector2(0, t * 0.25 - sin(f * PI) * t * 0.15)
		var sprite: String = str(e.sprite) + ("_suit" if hub.art.is_maqueta(str(e.sprite) + "_suit") else "_red")
		var look: Dictionary = hub.art.facing(sprite, item.side)
		var size_scale := scale * (1.4 if e.get("boss", false) else 1.0)
		var alpha := 1.0 - f * f
		var case_at := at + Vector2(-item.side.x * t * 0.28, -t * 0.12)
		draw_rect(Rect2(case_at - Vector2(t * 0.1, t * 0.13), Vector2(t * 0.2, t * 0.26)), Color(Color("e0679b"), alpha))
		draw_line(case_at - Vector2(0, t * 0.13), case_at - Vector2(0, t * 0.24), Color(0.1, 0.1, 0.1, alpha), 1.5)
		draw_set_transform(at, 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale))
		draw_texture(hub.art.frame(look.id, "walk_a" if int(clock * 14.0) % 2 == 0 else "walk_b"), -hub.art.pivot(look.id), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)

## A coin per eviction arcs up to the Varos counter's corner; the counter bumps when it lands.
func _draw_coins(t: float) -> void:
	for coin in coins:
		var f := float(coin.age) / 0.55
		var from := spot(coin.at) - Vector2(0, t * 0.6)
		var to := Vector2(size.x - 24.0, 6.0)
		var at := from.lerp(to, f * f) - Vector2(0, sin(f * PI) * t * 0.8)
		var r := maxf(5.0, t * 0.12)
		draw_circle(at, r + 1.5, Color("8a6a1f"))
		draw_circle(at, r, Kit.GOLD)
		draw_string(ThemeDB.fallback_font, at + Vector2(-r * 0.45, r * 0.5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.4), Color("8a6a1f"))

## The Barista's steam curls over to the neighbors they boost, with a cup over each.
func _draw_barista_steam(t: float) -> void:
	var slots: Array = run.street().slots
	for i in slots.size():
		if not run.towers.has(i) or str(run.towers[i].id) != "barista":
			continue
		var home := Vector2(int(slots[i][0]) * 1000 + 500, int(slots[i][1]) * 1000 + 500)
		for j in slots.size():
			if j == i or not run.towers.has(j):
				continue
			var there := Vector2(int(slots[j][0]) * 1000 + 500, int(slots[j][1]) * 1000 + 500)
			if home.distance_to(there) > float(Wave.BARISTA_REACH):
				continue
			var a := spot(home) - Vector2(0, t * 0.7)
			var b := spot(there) - Vector2(0, t * 0.9)
			var lift := (a + b) * 0.5 - Vector2(0, t * 0.5)
			var curl := PackedVector2Array()
			for n in 15:
				var g := float(n) / 14.0
				var wave_off := Vector2(0, sin(g * 9.0 - clock * 4.0) * t * 0.05)
				curl.append(a * (1.0 - g) * (1.0 - g) + lift * 2.0 * (1.0 - g) * g + b * g * g + wave_off)
			draw_polyline(curl, Color(1, 1, 1, 0.35 + 0.15 * sin(clock * 3.0 + j)), maxf(2.0, t * 0.05), true)
			var cup := b - Vector2(0, t * 0.15)
			draw_rect(Rect2(cup - Vector2(t * 0.09, t * 0.08), Vector2(t * 0.18, t * 0.15)), Color("f3e6c8"))
			draw_rect(Rect2(cup - Vector2(t * 0.07, t * 0.06), Vector2(t * 0.14, t * 0.04)), Color("6b4226"))
			draw_arc(cup + Vector2(t * 0.1, 0), t * 0.04, -1.5, 1.5, 6, Color("f3e6c8"), 1.5)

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
	return shots.any(func(shot: Dictionary) -> bool: return shot.slot == slot and float(shot.get("age", 0.0)) < WINDUP + 0.14)

## How someone holding a corner moves when they attack: a squash in the windup, a stretch on the
## release, and the Bicitaxista rides out to the target and back. [offset in px, scale].
func _pose(slot: int, t: float) -> Array:
	if _calm() or hub.art.style != "maqueta":
		return [Vector2.ZERO, Vector2.ONE]
	for shot in shots:
		if shot.slot != slot:
			continue
		var age := float(shot.get("age", 1.0))
		if age < WINDUP:
			var k := sin(age / WINDUP * PI)
			return [Vector2.ZERO, Vector2(1.0 + 0.06 * k, 1.0 - 0.1 * k)]
		if shot.verb == "intercept":
			var span := float(FLIGHT.intercept) + 0.16
			var f := clampf((age - WINDUP) / span, 0.0, 1.0)
			var reach := spot(shot.to) - spot(shot.from)
			if reach.length() > t * 1.3:
				reach = reach.normalized() * t * 1.3
			return [reach * 0.7 * sin(f * PI), Vector2.ONE]
		if age < WINDUP + 0.1:
			return [Vector2.ZERO, Vector2(0.96, 1.06)]
	return [Vector2.ZERO, Vector2.ONE]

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

func _draw_person(id: String, star: int, at: Vector2, attacking: bool, street := Vector2.RIGHT, tint := Color.WHITE, pose := Vector2.ONE) -> void:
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
			draw_set_transform(at + offset, 0.0, Vector2(scale * mirror, scale) * pose)
			draw_texture(frame, -pivot, Color(Kit.GOLD, 0.9))
	draw_set_transform(at, 0.0, Vector2(scale * mirror, scale) * pose)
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
	var maqueta: bool = hub.art.style == "maqueta"
	if maqueta:
		_draw_decals(t)
	var order: Array = wave.enemies.filter(func(e: Dictionary) -> bool: return e.alive or dying.has(e.uid))
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return street_at(float(a.d)).y < street_at(float(b.d)).y)
	for e in order:
		var d := lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend)
		var at := spot(street_at(d)) + Vector2(0, t * 0.25)
		var size_scale := scale * (1.4 if e.boss else 1.0)
		if int(e.slow) > 0:
			draw_set_transform(at, 0.0, Vector2(1, 0.45))
			draw_arc(Vector2.ZERO, 14.0 * size_scale, 0, TAU, 20, Color(Kit.JACARANDA, 0.9), 2.5)
			draw_set_transform(Vector2.ZERO)
		var sprite: String = str(e.sprite) + ("_suit" if hub.art.is_maqueta(str(e.sprite) + "_suit") else "_red")
		# Walkers face where the street takes them next: front going down, back going up, mirrored going left.
		var ahead := spot(street_at(d + 400.0)) - spot(street_at(d))
		var look: Dictionary = hub.art.facing(sprite, ahead)
		sprite = look.id
		var walk := "walk_a" if int(clock * 7.0 + e.uid) % 2 == 0 else "walk_b"
		# A hit lands: a warm flash and a squash, then they shake it off.
		var flash := clampf(float(flashes.get(e.uid, 0.0)) / 0.16, 0.0, 1.0)
		var squash := Vector2(1.0 + 0.1 * flash, 1.0 - 0.12 * flash) if not _calm() else Vector2.ONE
		draw_set_transform(at, 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale) * squash)
		draw_texture(hub.art.frame(sprite, walk), -hub.art.pivot(sprite), Color.WHITE.lerp(Color(1.0, 0.55, 0.45), flash))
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
			var over := spot(street_at(float(e.d))) + Vector2(-8, -t * 0.85)
			draw_string_outline(ThemeDB.fallback_font, over, "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Kit.NIGHT)
			draw_string(ThemeDB.fallback_font, over, "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.CREAM)
	for a in street_actors:
		var id: String = "actor_" + str(a.id if a.id != "micro" else "pesero")
		if not hub.art.is_maqueta(id):
			continue
		var d := int(a.d)
		var where := spot(street_at(float(d))) + Vector2(0, t * 0.25)
		var look: Dictionary = hub.art.facing(id, spot(street_at(float(d + 400))) - spot(street_at(float(d))))
		var fade := clampf(float(a.left) / 0.4, 0.0, 1.0) * clampf((3.2 - float(a.left)) / 0.3, 0.0, 1.0)
		var size_scale := scale * 1.15
		draw_set_transform(where, 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale))
		draw_texture(hub.art.frame(look.id, "drive_a" if int(clock * 8.0) % 2 == 0 else "drive_b"), -hub.art.pivot(look.id), Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
	for shot in shots:
		if maqueta:
			_draw_move(shot, t)
			continue
		var tower := _tower(int(shot.slot))
		if tower.is_empty():
			continue
		var target: Dictionary = wave.enemies[shot.uid]
		var from := spot(Vector2(tower.at)) - Vector2(0, t * 0.2)
		var to := spot(street_at(float(target.d))) - Vector2(0, t * 0.1)
		var color: Color = {"splash": Color("ffb35c"), "slow": Kit.JACARANDA, "intercept": Kit.GREEN, "ranged": Color("bfe3ff"), "buff": Color("d9b38c")}.get(shot.verb, Kit.CREAM)
		var fade := clampf(1.0 - float(shot.age) / 0.18, 0.0, 1.0)
		draw_line(from, to, Color(color, fade), 3.0)
		if shot.verb == "splash":
			draw_circle(to, t * 0.5 * (1.0 - fade), Color(color, 0.3))
	if maqueta:
		_draw_leaving(t, scale)
		_draw_coins(t)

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
