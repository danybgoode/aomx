extends Control
## Draws the street: the blocks, the path to your flat, the corners your neighbors
## hold and the wave walking in.

signal slot_tapped(slot: int)
signal coin_landed
signal critter_tapped(id: String)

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
## Slice 25: a neighbor is picked in the hire bar during a wave, so free corners glow.
var inviting := false
var clock := 0.0
var shots: Array[Dictionary] = []
var floats: Array[Dictionary] = []
var path_tiles: Dictionary = {}
var hurt := 0.0 # the flat flashes and shakes when someone gets in
var bubble: Dictionary = {} # one speech bubble at a time: {"text", "uid" or "slot" or "flat", "left"}
var quiet := 1.5 # seconds until the street can talk again
var announced: Dictionary = {} # bosses that already said hello this wave
## Slice 19: visitors as set pieces. Each is announced, drives in from a side street or a lot,
## parks or crosses where it acts (on the curb, never stuck in the walkers' lane), and leaves.
## Their beats follow the rules' ticks, so the effect starts exactly when they arrive.
var street_actors: Array[Dictionary] = [] # {"id", "kind", "deal", "start", "lead", "act", "leave", "route", ...}
const EXIT_TICKS := 14.0
var gifts: Array[Dictionary] = [] # tamales flying from the cart to the crew
## Slice 20: the wave's critter, drawn at its spot; tap it to befriend it.
var befriended := "" # "<wave>:<critter>" once befriended this wave
var critter_screen := Vector2(-999, -999)
var critter_acted := -1.0 # tick the critter did its thing
var pet_bounce := 0.0 # a short reaction when a neighbor taps the critter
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
var cuadra_spots: Array[Vector2i] = [] # La cuadra cambia: the rótulo, two FOR RENT signs and a scooter dock
var cuadra := -1.0 # how gentrified the block looks right now; eases toward cuadra_target()
var birds_up := 0.0 # seconds since the palomas on the wire took off
## Crew moves (slice 18). The rules settle every hit on the tick it happens; the screen plays it
## as a windup, something thrown, and an impact. The target's flash, number and eviction wait
## for the impact, so what you see land is what hurt them.
const WINDUP := 0.07
const FLIGHT := {"splash": 0.3, "slow": 0.24, "intercept": 0.16, "ranged": 0.36, "buff": 0.24}
var flashes: Dictionary = {} # uid -> seconds of hit flash left
var dying: Dictionary = {} # uid -> true while the hit that evicts them is still in the air
var leaving: Array[Dictionary] = [] # evicted gentrifiers heading off, each in their own way (slice 31)
var shades_off := {} # uid -> seconds since a Mirrey's aviators flew off at half health
var posing := {} # uid -> seconds left of an Airbnb host's selfie (slice 32)
var cuts: Array[Dictionary] = [] # a Valet's shortcut, drawn as a dash across the corner (slice 32)
const LEAVE := 1.3 # seconds a sent-home exit plays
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
	befriended = ""
	cuadra = -1.0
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
			# Board v3 (slice 27): fewer props, so the people are what you see.
			if posmod(col * 7 + row * 3, 13) == 0:
				var shape := PackedVector2Array()
				var seed := float(col * 13 + row * 7)
				for k in 26:
					var angle := float(k) / 26.0 * TAU
					var r := 0.4 * (0.86 + 0.1 * sin(angle * 3.0 + seed) + 0.05 * sin(angle * 5.0 + seed * 1.7))
					shape.append(Vector2(cos(angle) * r, sin(angle) * r * 0.86))
				planters.append({"at": Vector2(col + 0.5, row + 0.5), "shape": shape, "seed": seed})
			if (col * 5 + row * 3) % 11 == 0:
				trees.append({"tile": here, "seed": float(col * 31 + row * 17), "flip": posmod(col + row * 3, 3) == 0, "size": 0.92 + 0.08 * float(posmod(col * 3 + row, 3))})
			elif not lamps.has(here) and posmod(col * 7 + row * 3, 13) != 0:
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
	# La cuadra cambia (slice 30): where the block changes hands, near the street but clear of the
	# tags, your flat, and the corners (a neighbor standing below would hide a sign).
	cuadra_spots.clear()
	var open := free.filter(func(tile: Vector2i) -> bool: return not tags.has(tile) and absi(tile.x - home.x) + absi(tile.y - home.y) > 1 and not taken.has(tile + Vector2i.DOWN))
	if open.size() < 4:
		open = free.filter(func(tile: Vector2i) -> bool: return not tags.has(tile))
	for k in mini(4, open.size()):
		var pick: Vector2i = open[posmod(int(run.seed) * (k + 3) + k * 7, open.size())]
		cuadra_spots.append(pick)
		open.erase(pick)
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
	street_actors.clear()
	gifts.clear()
	critter_acted = -1.0
	critter_spot = Vector2.INF
	shots.clear()
	floats.clear()
	flashes.clear()
	dying.clear()
	leaving.clear()
	shades_off.clear()
	posing.clear()
	cuts.clear()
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
	if run == null or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	# A critter can be befriended any time it's on the street, waves included.
	if not run.critter.is_empty() and befriended != _critter_key() and event.position.distance_to(critter_screen) <= tile() * 0.7:
		befriended = _critter_key()
		pet_bounce = 0.72 if not _calm() else 0.0
		critter_tapped.emit(run.critter)
		accept_event()
		return
	# Corners take taps during a wave too (slice 25); the screen decides what a tap does.
	var local: Vector2 = (event.position - origin()) / tile()
	var at := Vector2i(floori(local.x), floori(local.y))
	var slots: Array = run.street().slots
	for i in slots.size():
		if Vector2i(int(slots[i][0]), int(slots[i][1])) == at:
			slot_tapped.emit(i)
			return

func _process(delta: float) -> void:
	clock += delta
	if wave != null:
		var now := _now()
		street_actors = street_actors.filter(func(a: Dictionary) -> bool: return float(a.leave) < 0.0 or now - float(a.leave) < EXIT_TICKS)
	for gift in gifts:
		gift.age = float(gift.age) + delta
	gifts = gifts.filter(func(gift: Dictionary) -> bool: return gift.age < 0.7)
	birds_up = birds_up + delta if wave != null and not _calm() else 0.0
	hurt = maxf(0.0, hurt - delta)
	if run != null:
		var aim := cuadra_target()
		cuadra = aim if cuadra < 0.0 or _calm() else move_toward(cuadra, aim, delta * 0.45)
	quiet -= delta
	pet_bounce = maxf(0.0, pet_bounce - delta)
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
	leaving = leaving.filter(func(item: Dictionary) -> bool: return item.age < LEAVE)
	# Slice 31: a Mirrey's aviators fly off the moment he's down to half.
	if wave != null:
		for e in wave.enemies:
			if e.alive and str(e.sprite) == "unit_canon_mirrey" and int(e.health) * 2 <= int(e.max) and not shades_off.has(e.uid):
				shades_off[e.uid] = 0.0
		for uid in shades_off.keys():
			shades_off[uid] = float(shades_off[uid]) + delta
	for uid in posing.keys():
		posing[uid] = float(posing[uid]) - delta
		if posing[uid] <= 0.0:
			posing.erase(uid)
	for cut in cuts:
		cut.age = float(cut.age) + delta
	cuts = cuts.filter(func(cut: Dictionary) -> bool: return cut.age < 0.6)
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
				# Announced: sound first, their name, an arrow where they'll come in. They arrive `lead` ticks later.
				var who := Run.actor_of(str(event.actor))
				floats.append({"at": Vector2(float(Run.content().cols) * 500.0 + 30.0, float(Run.content().rows) * 380.0), "text": tr(who.name) + "!", "color": Kit.GOLD, "left": 1.6, "big": true})
				hub.cue("actor_" + ("pesero" if str(event.actor) == "micro" else str(event.actor)))
				stage_actor(str(event.actor), str(event.get("deal", "")), float(event.get("lead", 15)))
				_talk(tr(who.joke), {"flat": true, "kind": "leak"})
			"actor_act":
				for a in street_actors:
					if a.id == str(event.actor) and float(a.act) < 0.0:
						a.act = float(wave.tick)
						a.target_uid = int(event.get("uid", -1))
						a.route.spot = _actor_spot(a)
						var deal := str(event.get("deal", ""))
						if deal == "honk":
							floats.append({"at": a.route.spot, "text": tr("HONK!"), "color": Kit.GOLD, "left": 0.9})
						elif deal == "tamales":
							_hand_out_tamales(a.route.spot)
			"actor_leave":
				for a in street_actors:
					if a.id == str(event.actor) and float(a.leave) < 0.0:
						a.leave = float(wave.tick)
						var who := Run.actor_of(str(event.actor))
						if str(who.kind) == "stop" and str(a.deal) != "honk":
							floats.append({"at": a.route.spot, "text": tr("+%d s of calm") % (int(who.ticks) / 10), "color": Kit.SKY, "left": 1.0})
			"critter":
				critter_acted = float(wave.tick)
				var bicho := Run.critter_of(str(event.critter))
				match str(bicho.get("does", "")):
					"varos":
						floats.append({"at": _critter_home(), "text": "+$%d" % int(bicho.amount), "color": Kit.GOLD, "left": 0.9})
						coins.append({"at": _critter_home(), "age": 0.0})
					"lives":
						floats.append({"at": Vector2(wave.points[-1]), "text": "♥ +%d" % int(bicho.amount), "color": Kit.GREEN, "left": 1.2})
					"leak_discount":
						floats.append({"at": Vector2(wave.points[-1]), "text": tr("The Xolo keeps watch"), "color": Kit.SKY, "left": 1.4})
			# Slice 32 (hora-pico-7): the gentrifiers' bits.
			"selfie":
				posing[event.uid] = float(Wave.SELFIE_TICKS) * 0.1
				floats.append({"at": street_at(float(wave.enemies[event.uid].d)), "text": tr("Selfie!"), "color": Kit.CREAM, "left": 0.9})
			"shortcut":
				cuts.append({"from": street_at(float(event.from)), "to": street_at(float(event.to)), "age": 0.0})
				floats.append({"at": street_at(float(event.to)), "text": tr("Shortcut!"), "color": Color("ff8a2a"), "left": 1.0})
			"shortcut_blocked":
				floats.append({"at": street_at(float(wave.enemies[event.uid].d)), "text": tr("No shortcuts!"), "color": Color("12b5a5"), "left": 1.0})
				_talk(tr("Not on my watch."), {"slot": event.slot})
			"board":
				var at: Array = run.street().slots[int(event.slot)]
				floats.append({"at": Vector2(int(at[0]) * 1000 + 500, int(at[1]) * 1000 + 500), "text": tr("FOR SALE"), "color": Color("d2413a"), "left": 1.2})
			"board_down":
				var down: Array = run.street().slots[int(event.slot)]
				floats.append({"at": Vector2(int(down[0]) * 1000 + 500, int(down[1]) * 1000 + 500), "text": tr("Board down!"), "color": Kit.GREEN, "left": 1.0})
			"leak":
				hurt = 0.5
				if quiet <= 0.0 or bubble.is_empty():
					_talk(_line(wave.enemies[event.uid], "leak"), {"flat": true, "kind": "leak"})
				var lost := int(event.get("lost", wave.enemies[event.uid].lives))
				floats.append({"at": Vector2(wave.points[-1]), "text": "♥ -%d" % lost if lost > 0 else tr("Saved by the Xolo"), "color": Kit.CHILI if lost > 0 else Kit.SKY, "left": 1.0})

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
			face = face.lerp(Color("8f9196"), cuadra_step(0.15 + 0.7 * fposmod(float(seed) * 0.37, 1.0)))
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
	var inward := (spot(Vector2(int(path[1][0]) * 1000 + 500, int(path[1][1]) * 1000 + 500)) - start).normalized()
	_draw_entry_arrow(start + inward * t * 0.88, inward, t)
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
		if not held and boards_now().has(i):
			_draw_for_sale(at, t)
			continue
		if held and boards_now().has(i):
			# Whoever stands here stops working while the board is up: drawn dimmed, the board in front.
			_draw_person(str(run.towers[i].id), int(run.towers[i].star), at + Vector2(0, t * 0.3), false, _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))), Color(0.6, 0.6, 0.65))
			_draw_for_sale(at + Vector2(t * 0.22, t * 0.08), t * 0.8)
			continue
		if held:
			var pose := _pose(i, t)
			_draw_person(str(run.towers[i].id), int(run.towers[i].star), at + Vector2(0, t * 0.3) + pose[0], _attacking(i), _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))), Color.WHITE, pose[1])
		elif _open() and i == selected and not preview.is_empty():
			_draw_preview(at, t, _street_side(Vector2i(int(slots[i][0]), int(slots[i][1]))))
		elif wave == null and hub.art.style != "maqueta":
			draw_string(ThemeDB.fallback_font, at + Vector2(-6, 7), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Kit.CREAM, 0.8))
	if wave != null:
		_draw_wave()
	elif hub.art.style == "maqueta" and not run.critter.is_empty():
		_draw_critter(_critter_place(), t, clampf(t / 52.0, 0.55, 1.0))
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
		var at := spot(item.at) + Vector2(-50, -t * 0.4 - (1.0 - item.left) * 24.0)
		draw_string_outline(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, 4, Color(0, 0, 0, 0.8))
		draw_string(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, item.color)

## Where they come in: a drawn arrowhead (the Web build's fonts have no "▼", it showed as a box).
## It points the way the street comes in, so streets that enter from a side show it too.
func _draw_entry_arrow(at: Vector2, inward: Vector2, t: float) -> void:
	var w := t * 0.2
	var side := Vector2(-inward.y, inward.x)
	var arrow := PackedVector2Array([at - inward * w * 0.7 - side * w, at - inward * w * 0.7 + side * w, at + inward * w * 0.7])
	var rim := PackedVector2Array([at - inward * (w * 0.7 + 2) - side * (w + 3), at - inward * (w * 0.7 + 2) + side * (w + 3), at + inward * (w * 0.7 + 3.5)])
	draw_colored_polygon(rim, Kit.NIGHT)
	draw_colored_polygon(arrow, Kit.CHILI)

## Your flat, in four states that follow your patience: home, fresh paint, a lockbox
## on the door, a glass tower. Every leak shakes it.
func flat_state() -> int:
	var full := maxf(1.0, float(maxi(int(Run.content().start.lives), int(run.lives))))
	var share := float(shown_lives if shown_lives >= 0 else run.lives) / full
	return 0 if share > 0.75 else 1 if share > 0.5 else 2 if share > 0.25 else 3

var shown_lives := -1 # patience on screen during a wave; -1 means the run's own

## La cuadra cambia (slice 30): how far the block has gone, 0 (still yours) to 1 (concept stores
## and FOR RENT signs everywhere). Patience lost pushes it up; every clean wave in a row gives some
## color back, and a leak takes that back. Looks only: the rules never read it.
func cuadra_target() -> float:
	var full := maxf(1.0, float(maxi(int(Run.content().start.lives), int(run.lives))))
	var left := float(shown_lives if shown_lives >= 0 else run.lives)
	var streak := int(run.clean) if wave == null or int(wave.leaked) == 0 else 0
	return clampf((1.0 - left / full) * 1.6 - 0.22 * float(streak), 0.0, 1.0)

## How far one piece of the block has turned, 0 to 1, once the block passes its threshold.
func cuadra_step(at: float) -> float:
	return smoothstep(at, at + 0.06, maxf(0.0, cuadra))

const CUADRA_GRAY := Color("b9b8b4")
const ROTULOS := ["TACOS", "TORTAS", "JUGOS"]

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
			# The word shrinks to fit the banner (in Spanish too) instead of being cut off.
			var word := tr("RENOVATED")
			var size := 9
			while size > 5 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > banner.size.x - 6:
				size -= 1
			draw_string(font, banner.position + Vector2(3, banner.size.y - 4), word, HORIZONTAL_ALIGNMENT_CENTER, banner.size.x - 6, size, Kit.NIGHT)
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
const IL_CANTERA := Color("e8dcc4")
const IL_ASPHALT := Color("4b4f61")
const PAPEL := [Color("e2445c"), Color("f2c14e"), Color("1f8a7a"), Color("9b6ad6"), Color("3a7bd5")]

## Board v2 (Maqueta): sidewalks with pavers and planters, asphalt with lane marks and curbs,
## a crosswalk where they come in, streetlamps, and this map's landmark on a free 2x2 lot.
func _draw_street_maqueta(corner: Vector2, t: float, content: Dictionary, slot_tiles: Dictionary) -> void:
	var cols := int(content.cols)
	var rows := int(content.rows)
	var ground: Array = run.street().get("ground", [])
	var walk := SIDEWALK.lerp(Color(ground[0]), 0.35) if not ground.is_empty() else SIDEWALK
	# Ilustrado (slice 28): a quiet warm cantera street with an inked curb, so the people stay loudest.
	var il: bool = hub.art.ilustrado
	if il:
		walk = IL_CANTERA.lerp(Color(ground[0]), 0.15) if not ground.is_empty() else IL_CANTERA
	walk = walk.lerp(CUADRA_GRAY, maxf(0.0, cuadra) * 0.5)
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
	for p in planters.size():
		var planter: Dictionary = planters[p]
		var centre: Vector2 = corner + planter.at * t
		var cube := cuadra_step(0.3 + 0.2 * float(p % 3))
		if cube > 0.0:
			_draw_concrete_planter(centre, t, cube)
		if cube >= 1.0:
			continue
		var green := 1.0 - cube
		var outline := PackedVector2Array()
		var rim := PackedVector2Array()
		for point in planter.shape:
			outline.append(centre + point * t)
			rim.append(centre + point * t * 1.12 + Vector2(0, t * 0.03))
		draw_colored_polygon(rim, Color("5d8f4c", green))
		draw_colored_polygon(outline, Color("7fb866", green))
		for k in 6:
			var angle := float(k) * 1.9 + float(planter.seed)
			var at := centre + Vector2(cos(angle), sin(angle) * 0.8) * t * 0.22 * (0.4 + 0.6 * float(k % 3) / 2.0)
			var sway := sin(motion * 2.0 + float(k) + float(planter.seed)) * t * 0.03
			draw_line(at, at + Vector2(-t * 0.05 + sway, -t * 0.11), Color("4f8a40", green), 1.5, true)
			draw_line(at, at + Vector2(t * 0.06 + sway, -t * 0.1), Color("4f8a40", green), 1.5, true)
			if k % 2 == 0:
				draw_circle(at + Vector2(t * 0.07, -t * 0.03), maxf(1.5, t * 0.035), Color([Color("ffc83a"), Color("ff8fc6"), Color.WHITE][posmod(k + int(planter.seed), 3)], green))
	# The street: one ribbon with rounded turns, a curb, grit and a lane mark that follows it.
	var line := PackedVector2Array()
	for point in ribbon:
		line.append(spot(point))
	if line.size() >= 2:
		var shadow := PackedVector2Array()
		for point in line:
			shadow.append(point + Vector2(0, t * 0.05))
		draw_polyline(shadow, Color(0.1, 0.06, 0.15, 0.2), t * 1.16, true)
		if il:
			draw_polyline(line, Kit.NIGHT, t * 1.2, true)
		draw_polyline(line, CURB.darkened(0.12), t * 1.15, true)
		draw_polyline(line, CURB, t * 1.11, true)
		if il:
			draw_polyline(line, Kit.NIGHT, t * 1.01, true)
		draw_polyline(line, IL_ASPHALT if il else ASPHALT, t * 0.97, true)
		for end in [line[0], line[line.size() - 1]]:
			draw_circle(end, t * 0.555, CURB)
			draw_circle(end, t * 0.485, IL_ASPHALT if il else ASPHALT)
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
	if il:
		_draw_papel_picado(corner, t, cols, motion)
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
	_draw_cuadra(corner, t, motion)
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

## La cuadra cambia (slice 30): the block changes hands as your patience runs out, one piece at a
## time, and gets its color back after clean waves. A FOR RENT sign goes up first, then the
## rótulo flips into a CONCEPT STORE, a scooter dock moves in, and a second FOR RENT sign.
func _draw_cuadra(corner: Vector2, t: float, motion: float) -> void:
	for k in cuadra_spots.size():
		var base := corner + (Vector2(cuadra_spots[k]) + Vector2(0.5, 0.84)) * t
		match k:
			0: _draw_rotulo(base, t, cuadra_step(0.2))
			1: _draw_rent_sign(base, t, cuadra_step(0.06), motion, _hangs_left(cuadra_spots[k]))
			2: _draw_scooters(base, t, cuadra_step(0.45))
			3: _draw_rent_sign(base, t, cuadra_step(0.7), motion + 1.7, _hangs_left(cuadra_spots[k]))

## Signs hang toward the middle of the board, so the ones on the right edge stay on screen.
func _hangs_left(tile: Vector2i) -> bool:
	return tile.x * 2 >= int(Run.content().cols)

## The size that fits a word into a width.
func _fit(font: Font, word: String, width: float, start: int) -> int:
	var size := start
	while size > 6 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size

## A hand-painted rótulo on a stand that flips over into a black CONCEPT STORE board.
func _draw_rotulo(base: Vector2, t: float, turned: float) -> void:
	var board := Vector2(t * 0.88, t * 0.46)
	var centre := base - Vector2(0, t * 0.52)
	draw_set_transform(base + Vector2(0, t * 0.02), 0.0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, t * 0.32, Color(0.1, 0.06, 0.15, 0.16))
	draw_set_transform(Vector2.ZERO)
	for side in [-1.0, 1.0]:
		draw_line(base + Vector2(side * t * 0.3, 0), centre + Vector2(side * t * 0.26, 0), Kit.NIGHT, 3.0)
	var concept := turned >= 0.5
	draw_set_transform(centre, 0.0, Vector2(1, maxf(0.06, absf(cos(turned * PI)))))
	var rect := Rect2(-board * 0.5, board)
	draw_rect(rect.grow(2.0), Kit.NIGHT)
	if concept:
		# Black, thin and on two lines: the words have to read at phone size.
		draw_rect(rect, Color("1d1a24"))
		var lines := tr("CONCEPT STORE").split(" ", false, 1)
		var font := Kit.display()
		var size := int(t * 0.2)
		for line in lines:
			size = mini(size, _fit(font, line, board.x - 8, int(t * 0.2)))
		for i in lines.size():
			var y := (float(i) - float(lines.size() - 1) * 0.5) * size * 1.0 + size * 0.36
			draw_string(font, Vector2(rect.position.x + 4, y), lines[i], HORIZONTAL_ALIGNMENT_CENTER, board.x - 8, size, Color("f4f1ea"))
	else:
		draw_rect(rect, Color("ffd23f"))
		draw_rect(rect.grow(-3.0), Color("e2445c"), false, 1.5)
		var word := tr(ROTULOS[posmod(int(run.seed), ROTULOS.size())])
		var font := Kit.display()
		var size := _fit(font, word, board.x - 12, int(t * 0.27))
		draw_string(font, Vector2(rect.position.x + 6, size * 0.38), word, HORIZONTAL_ALIGNMENT_CENTER, board.x - 12, size, Color("e2445c"))
	draw_set_transform(Vector2.ZERO)

## A FOR RENT board hung from a post; it pops up when its turn comes and swings a little.
func _draw_rent_sign(base: Vector2, t: float, up: float, motion: float, left := false) -> void:
	if up <= 0.0:
		return
	var pop := up * (1.0 + 0.22 * sin(up * PI))
	var way := -1.0 if left else 1.0
	var top := base - Vector2(0, t * 0.95 * pop)
	draw_line(base, top, Kit.NIGHT, 3.5)
	draw_line(top, top + Vector2(way * t * 0.34 * pop, 0), Kit.NIGHT, 3.0)
	var board := Vector2(t * 0.7, t * 0.32) * pop
	var hang := top + Vector2(way * t * 0.02, t * 0.08 * pop)
	draw_set_transform(hang, sin(motion * 1.6) * 0.04, Vector2.ONE)
	var rect := Rect2(Vector2(-board.x * 0.1 if not left else -board.x * 0.9, 0), board)
	draw_rect(rect.grow(2.0), Kit.NIGHT)
	draw_rect(rect, Color("fffaf0"))
	draw_rect(rect.grow(-2.0), Color("d2413a"), false, 2.0)
	var word := tr("FOR RENT")
	var font := Kit.display()
	var size := _fit(font, word, board.x - 8, int(t * 0.2 * pop))
	draw_string(font, rect.position + Vector2(4, board.y * 0.5 + size * 0.2), word, HORIZONTAL_ALIGNMENT_CENTER, board.x - 8, size, Color("d2413a"))
	draw_line(rect.position + Vector2(board.x * 0.25, board.y * 0.8), rect.position + Vector2(board.x * 0.75, board.y * 0.8), Color(0.3, 0.3, 0.3, 0.6), 1.5)
	draw_set_transform(Vector2.ZERO)

## Rental scooters, two of them, parked where the jacaranda petals used to settle.
func _draw_scooters(base: Vector2, t: float, up: float) -> void:
	if up <= 0.0:
		return
	var pop := up * (1.0 + 0.2 * sin(up * PI))
	for k in 2:
		var foot := base + Vector2((-0.2 + 0.32 * k) * t, -k * t * 0.04)
		var back := foot + Vector2(-t * 0.16, 0) * pop
		var front := foot + Vector2(t * 0.14, 0) * pop
		var bar := front + Vector2(-t * 0.04, -t * 0.46) * pop
		draw_line(back, front, Kit.NIGHT, 5.0)
		draw_line(front, bar, Kit.NIGHT, 5.0)
		draw_line(back, front, Color("2c2c36"), 3.0)
		draw_line(front, bar, Color("8fd14f"), 3.0)
		draw_line(bar - Vector2(t * 0.06, 0) * pop, bar + Vector2(t * 0.06, 0) * pop, Kit.NIGHT, 3.0)
		for wheel in [back, front]:
			draw_circle(wheel, t * 0.055 * pop, Kit.NIGHT)
			draw_circle(wheel, t * 0.025 * pop, Color("8fd14f"))

## A camellón poured over: a concrete cube with one lonely succulent.
func _draw_concrete_planter(centre: Vector2, t: float, amount: float) -> void:
	var w := t * 0.66
	var top := Rect2(centre - Vector2(w * 0.5, t * 0.2), Vector2(w, t * 0.24))
	var face := Rect2(top.position + Vector2(0, top.size.y), Vector2(w, t * 0.18))
	draw_rect(Rect2(top.position, top.size + Vector2(0, face.size.y)).grow(2.0), Color(Kit.NIGHT, amount))
	draw_rect(face, Color("9d9c98", amount))
	draw_rect(top, Color("c8c6c0", amount))
	var plant := top.get_center() - Vector2(0, t * 0.02)
	for leaf in 5:
		var angle := -PI * 0.5 + (float(leaf) - 2.0) * 0.5
		draw_line(plant, plant + Vector2(cos(angle), sin(angle)) * t * 0.12, Color("5f8f74", amount), 4.0, true)
	draw_circle(plant, t * 0.05, Color("7fae8f", amount))

## Ilustrado: a string of papel picado across the top of the street, flags fluttering out of step.
func _draw_papel_picado(corner: Vector2, t: float, cols: int, motion: float) -> void:
	var left := corner + Vector2(0, t * 0.08)
	var width := float(cols) * t
	var sag := t * 0.22
	var rope := PackedVector2Array()
	for k in 25:
		var f := float(k) / 24.0
		rope.append(left + Vector2(width * f, sin(f * PI) * sag))
	draw_polyline(rope, Kit.NIGHT, 1.5, true)
	var flags := cols * 2 + 1
	for k in flags:
		var f := (float(k) + 0.5) / float(flags)
		var top := left + Vector2(width * f, sin(f * PI) * sag)
		var w := t * 0.32
		var h := t * 0.36
		var flutter := sin(motion * 2.4 + float(k) * 1.3) * t * 0.025
		var flag := PackedVector2Array([top + Vector2(-w * 0.5, 0), top + Vector2(w * 0.5, 0), top + Vector2(w * 0.5 + flutter, h)])
		for z in 3:
			flag.append(top + Vector2(w * 0.5 - w * (float(z) + 0.5) / 3.0 + flutter, h - t * 0.06))
			flag.append(top + Vector2(w * 0.5 - w * (float(z) + 1.0) / 3.0 + flutter, h))
		draw_colored_polygon(flag, Color(PAPEL[k % PAPEL.size()]).lerp(Color("ece6da"), cuadra_step(0.12 + 0.68 * fposmod(float(k) * 0.618, 1.0))))
		flag.append(flag[0])
		draw_polyline(flag, Kit.NIGHT, 1.2, true)

## Free corners invite a hire between waves, or during one while a neighbor is picked.
func _open() -> bool:
	return wave == null or inviting

## A corner someone can stand on: a doormat on the sidewalk. Free corners get a chalk ✕ that
## glows between waves; held ones show the mat in sky; the chosen one is outlined in gold.
func _draw_corner(at: Vector2, t: float, slot: int, held: bool) -> void:
	var glow := 0.55 + 0.35 * sin(clock * 3.0 + slot)
	var mat := Rect2(at + Vector2(-t * 0.38, t * 0.04), Vector2(t * 0.76, t * 0.4))
	var fill := Color(Kit.SKY, 0.28) if held else Color("e0679b", 0.22 if _open() else 0.12)
	var edge := Kit.GOLD if slot == selected else (Color(Kit.SKY, 0.8) if held else Color(Kit.GOLD, glow if _open() else 0.3))
	draw_style_box(Kit.box(Color(0, 0, 0, 0.18), Color.TRANSPARENT, int(t * 0.12), 0, 0), Rect2(mat.position + Vector2(0, 2), mat.size))
	draw_style_box(Kit.box(fill, edge, int(t * 0.12), 3 if slot == selected else 2, 0), mat)
	if not held and _open() and not (slot == selected and not preview.is_empty()):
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
				var petting_pigeon := n == 1 and run.critter == "palomas" and pet_bounce > 0.0 and not _calm()
				var resting_flap := n == 1 and run.critter == "palomas" and not _calm() and posmod(int(clock * 3.0), 10) < 2
				if lift > 0.0 or petting_pigeon or resting_flap:
					var flap := sin(motion * 28.0 + n) * t * 0.06
					draw_line(at, at + Vector2(-t * 0.08, -flap), Color("6d7286"), 1.5, true)
					draw_line(at, at + Vector2(t * 0.08, -flap), Color("6d7286"), 1.5, true)
				else:
					draw_set_transform(at - Vector2(0, t * 0.05), 0.0, Vector2(1, 0.75))
					draw_circle(Vector2.ZERO, maxf(2.5, t * 0.06), Color("8a8fa3"))
					draw_set_transform(Vector2.ZERO)
					draw_circle(at + Vector2(t * 0.045, -t * 0.09), maxf(1.6, t * 0.035), Color("6d7286"))
					# When the palomas are this wave's critter, these birds are them: tap to befriend.
					if n == 1 and run.critter == "palomas":
						critter_screen = at
						_draw_invite(at, t)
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
		# La cuadra cambia: the wall gets "cleaned", a gray patch rolled over the words.
		var buff := cuadra_step(0.35 if k == 0 else 0.6)
		if buff > 0.0:
			var patch := Rect2(Vector2(-wide * 0.5 - 4, -size * 0.6), Vector2((wide + 8) * buff, size * 1.15))
			draw_rect(patch, Color(CUADRA_GRAY.lightened(0.12), 0.92))
			for stroke in 3:
				var y := patch.position.y + patch.size.y * (0.25 + 0.25 * float(stroke))
				draw_line(Vector2(patch.position.x + 2, y), Vector2(patch.end.x - 2, y), Color(1, 1, 1, 0.25), 1.0)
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
		var f := float(item.age) / LEAVE
		var base := str(e.sprite)
		# How each one goes home (slice 31): the Valet runs after his keys, the Mirrey after his car
		# on la grúa, the Broker after his render; the Airbnb host drags the suitcase; the rest sulk off.
		var pace: float = {"unit_canon_repartidor": 2200.0, "unit_canon_mirrey": 1900.0}.get(base, 1500.0)
		var at := spot(item.at + item.side * pace * f * f) + Vector2(0, t * 0.25 - sin(minf(f * 2.0, 1.0) * PI) * t * 0.15)
		var alpha := 1.0 - smoothstep(0.65, 1.0, f)
		var away := Vector2(item.side)
		match base:
			"unit_canon_mirrey":
				_draw_tow(spot(item.at + item.side * (700.0 + 2600.0 * f)) + Vector2(0, t * 0.25), t * 1.4, away, alpha)
			"unit_canon_repartidor":
				var hop := absf(sin(f * PI * 3.0)) * t * 0.35 * (1.0 - f)
				_draw_keys(spot(item.at + item.side * (500.0 + 2600.0 * f)) + Vector2(0, t * 0.05 - hop), t * 1.5, f, alpha)
			"unit_canon_broker":
				_draw_render(spot(item.at + item.side * 1500.0 * f) + Vector2(0, -t * (0.6 + 1.3 * f)), t * 1.5, f * 9.0, alpha)
		var sprite: String = base + ("_suit" if hub.art.is_maqueta(base + "_suit") else "_red")
		var look: Dictionary = hub.art.facing(sprite, item.side)
		var id: String = _bare(look.id) if base == "unit_canon_mirrey" else look.id
		var size_scale := scale * (1.35 if e.get("boss", false) else 1.0)
		if base == "unit_canon_influencer":
			var case_at := at + Vector2(-away.x * t * 0.28, -t * 0.12)
			draw_rect(Rect2(case_at - Vector2(t * 0.1, t * 0.13), Vector2(t * 0.2, t * 0.26)).grow(1.5), Color(Kit.NIGHT, alpha))
			draw_rect(Rect2(case_at - Vector2(t * 0.1, t * 0.13), Vector2(t * 0.2, t * 0.26)), Color(Color("f08a9c"), alpha))
			draw_line(case_at - Vector2(0, t * 0.13), case_at - Vector2(0, t * 0.24), Color(0.1, 0.1, 0.1, alpha), 1.5)
		var frame: Texture2D = hub.art.frame(id, "walk_a" if int(clock * (18.0 if pace > 1500.0 else 12.0)) % 2 == 0 else "walk_b")
		var lean := 0.12 * signf(away.x) if pace > 1500.0 else 0.0
		_draw_inked(frame, hub.art.pivot(id), at, Vector2(-size_scale if look.flip else size_scale, size_scale), pow(alpha, 4.0))
		draw_set_transform(at, lean, Vector2(-size_scale if look.flip else size_scale, size_scale))
		draw_texture(frame, -hub.art.pivot(id), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)

## A Valet's shortcut: dust and speed lines straight across, from where he left the street to where he came back.
func _draw_cut(cut: Dictionary, t: float) -> void:
	var a := spot(cut.from) + Vector2(0, t * 0.2)
	var b := spot(cut.to) + Vector2(0, t * 0.2)
	var fade := 1.0 - float(cut.age) / 0.6
	var along := (b - a).normalized()
	var side := Vector2(-along.y, along.x)
	for k in 3:
		var off := side * (float(k) - 1.0) * t * 0.12
		draw_dashed_line(a + off, b + off, Color(Kit.CREAM, 0.8 * fade), 3.0, 10.0)
	for k in 4:
		draw_circle(a.lerp(b, float(k) / 3.0) + side * sin(float(k) * 2.1) * t * 0.1, t * (0.08 + 0.05 * float(cut.age)), Color(0.85, 0.8, 0.7, 0.5 * fade))

## The corners with a Broker's SE VENDE board, right now (they only stand during a wave).
func boards_now() -> Array:
	return wave.boards if wave != null else []

## SE VENDE: a red-and-white board on a stake, planted on a corner nobody can be hired on.
func _draw_for_sale(at: Vector2, t: float) -> void:
	var foot := at + Vector2(0, t * 0.3)
	draw_line(foot, foot - Vector2(0, t * 0.75), Kit.NIGHT, 4.0)
	var board := Rect2(foot - Vector2(t * 0.38, t * 0.9), Vector2(t * 0.76, t * 0.4))
	draw_rect(board.grow(2.0), Kit.NIGHT)
	draw_rect(board, Color("fffaf0"))
	draw_rect(board.grow(-2.5), Color("d2413a"), false, 2.5)
	var word := tr("FOR SALE")
	var font := Kit.display()
	var size := _fit(font, word, board.size.x - 8, int(t * 0.24))
	draw_string(font, board.position + Vector2(4, board.size.y * 0.5 + size * 0.36), word, HORIZONTAL_ALIGNMENT_CENTER, board.size.x - 8, size, Color("d2413a"))

## The Ilustrado Mirrey without his aviators, where there's one for this view (not from behind).
func _bare(id: String) -> String:
	var name := id.trim_prefix("il_").trim_prefix("mq_")
	if name.ends_with("_back"):
		return id
	var bare := "il_" + (name.trim_suffix("_front") + "_bare_front" if name.ends_with("_front") else name + "_bare")
	return bare if hub.art.ilustrado and hub.art.textures.has(bare) else id

## A pair of aviators spinning off a Mirrey's face, up and away behind him.
func _draw_flying_shades(at: Vector2, f: float, facing: float, size_scale: float) -> void:
	var where := at + Vector2(-facing * 34.0 * f, -46.0 * sin(f * PI * 0.8) + 20.0 * f * f) * size_scale
	draw_set_transform(where, f * 11.0 * -facing, Vector2.ONE * size_scale)
	for side in [-1.0, 1.0]:
		var lens := PackedVector2Array([Vector2(side * 2.0, -3.0), Vector2(side * 10.0, -3.0), Vector2(side * 9.0, 3.0), Vector2(side * 4.0, 4.0)])
		draw_colored_polygon(lens, Kit.NIGHT)
		draw_line(Vector2(side * 4.0, -1.5), Vector2(side * 7.0, -1.5), Color("8fd3f4"), 1.2)
	draw_line(Vector2(-2.0, -3.0), Vector2(2.0, -3.0), Kit.GOLD, 1.5)
	draw_set_transform(Vector2.ZERO)

## The Airbnb host's selfie: a flash off the phone every few seconds.
func _draw_selfie_flash(at: Vector2, size_scale: float) -> void:
	var r := 9.0 * size_scale
	for k in 4:
		var angle := float(k) * PI * 0.5 + PI * 0.25
		draw_line(at + Vector2(cos(angle), sin(angle)) * r * 0.5, at + Vector2(cos(angle), sin(angle)) * r * 1.3, Color(1, 1, 1, 0.9), 2.0)
	draw_circle(at, r * 0.55, Color(1, 1, 0.85, 0.95))

## La grúa: a tow truck hauls off the Mirrey's red sports car.
func _draw_tow(at: Vector2, t: float, away: Vector2, alpha: float) -> void:
	var dir := 1.0 if away.x >= 0.0 else -1.0
	var ink := Color(Kit.NIGHT, alpha)
	var cab := Rect2(at + Vector2(-t * 0.15, -t * 0.34), Vector2(t * 0.3, t * 0.28))
	var bed := Rect2(at + Vector2(-t * 0.45 if dir > 0.0 else t * 0.15, -t * 0.2), Vector2(t * 0.3, t * 0.14))
	var car_at := at + Vector2(-dir * t * 0.78, -t * 0.02)
	var car := Rect2(car_at + Vector2(-t * 0.28, -t * 0.24), Vector2(t * 0.56, t * 0.17))
	draw_line(bed.get_center() + Vector2(-dir * t * 0.1, -t * 0.05), car_at + Vector2(dir * t * 0.28, -t * 0.2), ink, 2.5)
	for box in [[car, Color("e2445c")], [bed, Color("f2c14e")], [cab, Color("f2c14e")]]:
		draw_rect(box[0].grow(2.0), ink)
		draw_rect(box[0], Color(box[1], alpha))
	draw_rect(Rect2(car.position + Vector2(t * 0.14, -t * 0.08), Vector2(t * 0.26, t * 0.09)).grow(1.5), ink)
	draw_rect(Rect2(car.position + Vector2(t * 0.14, -t * 0.08), Vector2(t * 0.26, t * 0.09)), Color(Color("8fd3f4"), alpha))
	draw_rect(Rect2(cab.position + Vector2(t * 0.06, t * 0.04), Vector2(t * 0.18, t * 0.1)), Color(Color("8fd3f4"), alpha))
	draw_circle(cab.position + Vector2(t * 0.15, -t * 0.03), t * 0.04, Color(Color("ff8a2a"), alpha))
	for wheel in [car.position + Vector2(t * 0.1, t * 0.17), car.end - Vector2(t * 0.1, 0), bed.position + Vector2(t * 0.06, t * 0.14), cab.end - Vector2(t * 0.06, 0)]:
		draw_circle(wheel, t * 0.06, ink)

## The Valet's key ring, bouncing away ahead of him.
func _draw_keys(at: Vector2, t: float, f: float, alpha: float) -> void:
	draw_set_transform(at, f * 14.0, Vector2.ONE)
	draw_arc(Vector2.ZERO, t * 0.07, 0, TAU, 14, Color(Kit.NIGHT, alpha), 4.0)
	draw_arc(Vector2.ZERO, t * 0.07, 0, TAU, 14, Color(Kit.GOLD, alpha), 2.0)
	for k in 3:
		var angle := float(k) * 0.8 + 1.2
		var tip := Vector2(cos(angle), sin(angle)) * t * 0.22
		draw_line(Vector2(cos(angle), sin(angle)) * t * 0.07, tip, Color(Kit.NIGHT, alpha), 5.0)
		draw_line(Vector2(cos(angle), sin(angle)) * t * 0.07, tip, Color(Kit.GOLD if k != 1 else Color("c9d1d9"), alpha), 2.5)
	draw_set_transform(Vector2.ZERO)

## The Broker's render of your building with a gym on top, blowing away.
func _draw_render(at: Vector2, t: float, spin: float, alpha: float) -> void:
	draw_set_transform(at, sin(spin) * 0.6, Vector2(absf(cos(spin * 0.7)) * 0.8 + 0.2, 1.0))
	var sheet := Rect2(Vector2(-t * 0.22, -t * 0.28), Vector2(t * 0.44, t * 0.56))
	draw_rect(sheet.grow(2.0), Color(Kit.NIGHT, alpha))
	draw_rect(sheet, Color(Color("fffaf0"), alpha))
	draw_rect(Rect2(Vector2(-t * 0.08, -t * 0.2), Vector2(t * 0.16, t * 0.36)), Color(Color("8fd3f4"), alpha))
	for k in 4:
		draw_line(Vector2(-t * 0.06, -t * (0.14 - k * 0.08)), Vector2(t * 0.06, -t * (0.14 - k * 0.08)), Color(1, 1, 1, alpha), 1.0)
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


# ---------------------------------------------------------------- visitors (slice 19)

func _now() -> float:
	return float(wave.tick) - 1.0 + blend if wave != null else 0.0

func _board_size() -> Vector2:
	return Vector2(int(Run.content().cols), int(Run.content().rows)) * 1000.0

func _is_slot(tile_at: Vector2i) -> bool:
	return run.street().slots.any(func(at: Array) -> bool: return int(at[0]) == tile_at.x and int(at[1]) == tile_at.y)

## Where a line from `from` heading `dir` leaves the board, a tile further on: visitors come
## from (and go to) a side street off the edge of the screen.
func _edge(from: Vector2, dir: Vector2) -> Vector2:
	var board := _board_size()
	var d := dir.normalized()
	var k := INF
	if d.x > 0.01:
		k = minf(k, (board.x - from.x) / d.x)
	elif d.x < -0.01:
		k = minf(k, -from.x / d.x)
	if d.y > 0.01:
		k = minf(k, (board.y - from.y) / d.y)
	elif d.y < -0.01:
		k = minf(k, -from.y / d.y)
	return from + d * ((maxf(0.0, k) if k != INF else 0.0) + 1300.0)

## The side of the street at `centre` with open sidewalk (no corner, on the board) to pull onto.
func _side(centre: Vector2, along: Vector2) -> Vector2:
	var normal := Vector2(-along.y, along.x)
	var board := _board_size()
	for sign in [1.0, -1.0]:
		var probe: Vector2 = centre + normal * sign * 1000.0
		var at := Vector2i(floori(probe.x / 1000.0), floori(probe.y / 1000.0))
		if probe.x > 0.0 and probe.y > 0.0 and probe.x < board.x and probe.y < board.y and not path_tiles.has(at) and not _is_slot(at):
			return normal * sign
	return normal

## Stages a visitor when they're announced (captures call it too).
func stage_actor(id: String, deal: String, lead: float) -> void:
	var who := Run.actor_of(id)
	var a := {"id": id, "kind": str(who.get("kind", "stop")), "deal": deal, "start": float(wave.tick) if wave != null else 0.0,
		"lead": maxf(1.0, lead), "act": -1.0, "leave": -1.0, "target_uid": -1, "dist": 0.0, "last": Vector2.INF, "route": {}}
	var total: float = grid_dist[-1] if not grid_dist.is_empty() else 1000.0
	if a.kind == "stop":
		# The gas truck and the tamalero pull in from a side street and park on the curb.
		var d := total * 0.32
		var centre := curve_at(d)
		var along := (curve_at(d + 150.0) - curve_at(d - 150.0)).normalized()
		var side := _side(centre, along)
		var park := centre + side * 640.0
		a.route = {"spot": park, "along": along, "side": side, "entry": _edge(park, side), "exit": _edge(park + along * 1500.0, side)}
	else:
		# Firulais and the pesero cut across the street at whoever they're after.
		var at := _actor_spot(a)
		var d := _target_d(a)
		var along := (curve_at(d + 150.0) - curve_at(d - 150.0)).normalized()
		var side := _side(at, along)
		a.route = {"spot": at, "along": -side, "side": side, "entry": _edge(at, side), "exit": _edge(at, -side)}
	street_actors.append(a)

## How far along the street the one a crossing visitor is after is right now.
func _target_d(a: Dictionary) -> float:
	if wave == null or grid_dist.is_empty():
		return 0.0
	var who := Run.actor_of(str(a.id))
	var best := -1.0
	for e in wave.enemies:
		if not e.alive:
			continue
		if a.kind == "hurt" and str(e.id) != str(who.get("target", "")) and best >= 0.0:
			continue
		var d := lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend)
		if best < 0.0 or (a.kind == "hurt" and str(e.id) == str(who.get("target", ""))) or d > best:
			best = d
	return best if best >= 0.0 else float(grid_dist[-1]) * 0.5

## Where a visitor does their thing: their parking spot, or (crossing) on whoever they're after.
func _actor_spot(a: Dictionary) -> Vector2:
	if a.kind == "stop" and a.route.has("spot"):
		return a.route.spot
	if float(a.act) >= 0.0 and a.route.has("spot"):
		return a.route.spot
	return curve_at(_target_d(a))

func _cubic(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, f: float) -> Vector2:
	var u := 1.0 - f
	return p0 * u * u * u + p1 * 3.0 * u * u * f + p2 * 3.0 * u * f * f + p3 * f * f * f

## Where a visitor is now and which way they're heading: [board point, heading, moving].
func _actor_place(a: Dictionary, now: float) -> Array:
	var r: Dictionary = a.route
	var spot: Vector2 = _actor_spot(a)
	var side: Vector2 = r.side
	var along: Vector2 = r.along
	var parked := along if a.kind == "stop" else -side
	var arrive := float(a.start) + float(a.lead)
	var path: Array
	var f: float
	if float(a.act) < 0.0 and now < arrive:
		f = clampf((now - float(a.start)) / float(a.lead), 0.0, 1.0)
		f = f * f * (3.0 - 2.0 * f) # pull out of the side street, cruise, brake into the spot
		if a.kind == "stop":
			path = [r.entry, spot + side * 1800.0, spot - along * 900.0 + side * 250.0, spot]
		else:
			path = [r.entry, r.entry.lerp(spot, 0.5), spot + side * 700.0, spot]
	elif float(a.leave) < 0.0:
		return [spot, parked, false]
	else:
		f = clampf((now - float(a.leave)) / EXIT_TICKS, 0.0, 1.0)
		f = f * f # pull away
		if a.kind == "stop":
			path = [spot, spot + along * 900.0, spot + along * 1500.0 + side * 900.0, r.exit]
		else:
			path = [spot, spot - side * 700.0, r.exit.lerp(spot, 0.3), r.exit]
	var at := _cubic(path[0], path[1], path[2], path[3], f)
	var ahead := _cubic(path[0], path[1], path[2], path[3], minf(1.0, f + 0.03)) - at
	return [at, ahead if ahead.length() > 1.0 else parked, f < 1.0]

## Tamales go from the cart to everyone holding a corner.
func _hand_out_tamales(from: Vector2) -> void:
	if wave == null:
		return
	for tower in wave.towers:
		gifts.append({"from": from, "to": Vector2(tower.at), "age": 0.0})
	floats.append({"at": from, "text": tr("Tamales! +20%"), "color": Kit.GOLD, "left": 1.2})

func _draw_actor(a: Dictionary, place: Array, t: float, scale: float) -> void:
	var id: String = "actor_" + str(a.id if a.id != "micro" else "pesero")
	if not hub.art.is_maqueta(id):
		return
	var now := _now()
	var at: Vector2 = spot(place[0]) + Vector2(0, t * 0.25)
	var moving: bool = place[2]
	if a.last != Vector2.INF:
		a.dist = float(a.dist) + at.distance_to(a.last)
	a.last = at
	var heading: Vector2 = spot(place[0] + place[1].normalized() * 100.0) - spot(place[0])
	var look: Dictionary = hub.art.facing(id, heading)
	var size_scale := scale * 1.15
	var calm := _calm()
	# Rolling: a little bounce with the road. Arriving: it rocks to a stop.
	var bob := 0.0 if calm or not moving else -absf(sin(float(a.dist) * 0.18)) * t * 0.04
	var settle := now - (float(a.start) + float(a.lead))
	var rock := Vector2.ONE
	if not calm and float(a.act) >= 0.0 and settle >= 0.0 and settle < 4.0:
		var k := sin(settle * 2.4) * exp(-settle * 0.9)
		rock = Vector2(1.0 + 0.05 * k, 1.0 - 0.06 * k)
	if a.id in ["gas", "micro"] and not calm:
		var back := -heading.normalized()
		for n in 3:
			var age := fposmod(clock * (1.6 if moving else 0.7) + n / 3.0, 1.0)
			draw_circle(at + back * t * (0.45 + age * 0.4) - Vector2(0, t * (0.2 + age * 0.3)), t * (0.05 + age * 0.1), Color(0.9, 0.9, 0.95, 0.45 * (1.0 - age)))
	var frame := "drive_a" if int(float(a.dist) / maxf(4.0, t * 0.12)) % 2 == 0 else "drive_b"
	draw_set_transform(at + Vector2(0, bob), 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale) * rock)
	draw_texture(hub.art.frame(look.id, frame), -hub.art.pivot(look.id))
	draw_set_transform(Vector2.ZERO)
	# The honk: rings off the truck as it acts.
	if str(a.deal) == "honk" and float(a.act) >= 0.0:
		var since := now - float(a.act)
		if since >= 0.0 and since < 6.0:
			for n in 3:
				var g := fposmod(since / 6.0 * 2.0 + n / 3.0, 1.0)
				draw_arc(at - Vector2(0, t * 0.5), t * (0.4 + g * 1.0), 0, TAU, 28, Color(Kit.GOLD, 0.8 * (1.0 - g)), 2.5, true)

## While a visitor is on the way: an arrow on the board's edge where they'll come in.
func _draw_arrivals(t: float) -> void:
	var now := _now()
	var board := Rect2(origin(), _board_size() / 1000.0 * t)
	for a in street_actors:
		if float(a.act) >= 0.0 or now >= float(a.start) + float(a.lead):
			continue
		var entry: Vector2 = spot(a.route.entry)
		var aim: Vector2 = spot(_actor_spot(a))
		var at := Vector2(clampf(entry.x, board.position.x + t * 0.35, board.end.x - t * 0.35), clampf(entry.y, board.position.y + t * 0.35, board.end.y - t * 0.35))
		var dir := (aim - at).normalized()
		var pulse := 1.0 + 0.15 * sin(clock * 10.0)
		var r := t * 0.28 * pulse
		var tip := at + dir * r
		var wing := Vector2(-dir.y, dir.x) * r * 0.75
		var arrow := PackedVector2Array([tip, at - dir * r * 0.6 + wing, at - dir * r * 0.6 - wing])
		draw_colored_polygon(arrow, Kit.CHILI)
		draw_polyline(PackedVector2Array([tip, at - dir * r * 0.6 + wing, at - dir * r * 0.6 - wing, tip]), Kit.CREAM, 2.0, true)

func _draw_gifts(t: float) -> void:
	for gift in gifts:
		var f := float(gift.age) / 0.7
		var at := spot(gift.from).lerp(spot(gift.to), f) - Vector2(0, sin(f * PI) * t * 0.9 + t * 0.5)
		draw_set_transform(at, f * 6.0, Vector2.ONE)
		draw_rect(Rect2(Vector2(-t * 0.1, -t * 0.06), Vector2(t * 0.2, t * 0.12)), Color("8fb35a"))
		draw_rect(Rect2(Vector2(-t * 0.06, -t * 0.03), Vector2(t * 0.12, t * 0.06)), Color("f1d38a"))
		draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- critters (slice 20)

func _critter_key() -> String:
	return "%d:%s" % [int(run.wave), run.critter]

## Where the wave's critter hangs out before (and after) doing its thing, in board units.
func _critter_home() -> Vector2:
	var total: float = grid_dist[-1] if not grid_dist.is_empty() else 1000.0
	match run.critter:
		"tlacuache":
			var best := Vector2(500, 500)
			var near := INF
			for planter in planters:
				var at: Vector2 = planter.at * 1000.0
				var gap := _to_ribbon(at)
				if gap < near:
					near = gap
					best = at
			return best
		"ardilla":
			var best := Vector2(500, 500)
			var near := INF
			for tree in trees:
				var at := (Vector2(tree.tile) + Vector2(0.5, 0.9)) * 1000.0
				var gap := _to_ribbon(at)
				if gap < near:
					near = gap
					best = at
			return best
		"xolo":
			var flat := grid_points[-1]
			var along := (grid_points[-1] - grid_points[-2]).normalized()
			return flat + Vector2(-along.y, along.x) * 900.0
		"ajolote":
			var d := total * 0.6
			var along := (curve_at(d + 150.0) - curve_at(d - 150.0)).normalized()
			return curve_at(d) + Vector2(-along.y, along.x) * 330.0
	# Palomas without a cable to sit on: a spot on the sidewalk by the street.
	return Vector2(tags[0]) * 1000.0 + Vector2(500, 500) if not tags.is_empty() else Vector2(500, 500)

## The critter now: [board point, frame, moving]. The tlacuache walks out and plays dead in
## front of the leader; the ardilla darts out to a gentrifier and back to its tree.
func _critter_place() -> Array:
	var home := _critter_home()
	if _calm():
		return [home, "idle", false]
	if wave == null or critter_acted < 0.0:
		return _idle_critter_place(home)
	var since := _now() - critter_acted
	var bicho := Run.critter_of(run.critter)
	var out_to := home
	for e in wave.enemies:
		if e.alive and (out_to == home or float(e.d) > float(wave.enemies[0].d)):
			out_to = curve_at(lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend))
	match run.critter:
		"tlacuache":
			var lie := float(bicho.get("ticks", 10))
			if since < 4.0:
				return [home.lerp(out_to, since / 4.0), "walk_a" if int(since * 3.0) % 2 == 0 else "walk_b", true]
			if since < 4.0 + lie:
				return [out_to if critter_spot == Vector2.INF else critter_spot, "act", false]
			if since < 8.0 + lie:
				return [(critter_spot if critter_spot != Vector2.INF else out_to).lerp(home, (since - 4.0 - lie) / 4.0), "walk_a" if int(since * 3.0) % 2 == 0 else "walk_b", true]
		"ardilla":
			if since < 6.0:
				var f := sin(since / 6.0 * PI)
				return [home.lerp(out_to, f), "walk_a" if int(since * 4.0) % 2 == 0 else "walk_b", true]
	return [home, "idle", false]

## Critters roam a little while they wait, so the street has life between their
## special moments. The motion is visual only and stops with reduced motion.
func _idle_critter_place(home: Vector2) -> Array:
	if _calm():
		return [home, "idle", false]
	var phase := clock * 1.4 + float(posmod(run.seed, 17)) * 0.37
	var walking := absf(cos(phase)) > 0.55
	var pose := ("walk_a" if int(clock * 5.0) % 2 == 0 else "walk_b") if walking else "idle"
	return [home + Vector2(sin(phase) * 180.0, sin(phase * 0.5) * 24.0), pose, walking]

var critter_spot := Vector2.INF # where the tlacuache lies down, kept once it does

func _draw_critter(place: Array, t: float, scale: float) -> void:
	if run.critter == "palomas" and not wires.is_empty():
		return # palomas on a cable are the birds already drawn there (and set the tap spot)
	critter_screen = Vector2(-999, -999)
	if run.critter.is_empty():
		return
	if run.critter == "ajolote" and daytime() != 3:
		return
	var id := "bicho_" + run.critter
	if not hub.art.is_maqueta(id):
		return
	var at: Vector2 = spot(place[0]) + Vector2(0, t * 0.25)
	var pose := str(place[1])
	if pet_bounce > 0.0 and not _calm():
		var progress := 1.0 - pet_bounce / 0.72
		at.y -= sin(progress * PI) * t * 0.22
		pose = "act"
	if run.critter == "tlacuache" and str(place[1]) == "act" and critter_spot == Vector2.INF:
		critter_spot = place[0]
	if run.critter == "ajolote":
		draw_set_transform(at + Vector2(0, -t * 0.05), 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, t * 0.42, Color(0.55, 0.75, 1.0, 0.35))
		draw_set_transform(Vector2.ZERO)
	var size_scale := scale * 1.05
	var flip: bool = wave != null and bool(place[2]) and spot(_critter_home()).x > at.x
	draw_set_transform(at, 0.0, Vector2(-size_scale if flip else size_scale, size_scale))
	draw_texture(hub.art.frame(id, pose), -hub.art.pivot(id))
	draw_set_transform(Vector2.ZERO)
	critter_screen = at - Vector2(0, t * 0.2)
	_draw_invite(critter_screen, t)

## A little sparkle over a critter you haven't befriended this wave: tap me.
func _draw_invite(at: Vector2, t: float) -> void:
	if befriended == _critter_key():
		return
	var turn := clock * 2.0
	var top := at - Vector2(0, t * 0.55 + sin(clock * 4.0) * 2.5)
	draw_circle(top, t * 0.17, Color(Kit.GOLD, 0.18 + 0.1 * sin(clock * 5.0)))
	for k in 4:
		var dir := Vector2.from_angle(turn + k * PI * 0.5)
		draw_line(top + dir * t * 0.05, top + dir * t * 0.16, Color(Kit.GOLD, 0.95), 2.5, true)
	draw_circle(top, t * 0.04, Color.WHITE)

## A big friendly line over the street: a critter befriended.
func cheer(text: String) -> void:
	floats.append({"at": Vector2.ZERO, "text": text, "color": Kit.GREEN, "left": 1.6, "big": true})
	queue_redraw()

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
	var scale: float = clampf(tile() / 55.0, 0.6, 1.3) * [1.0, 1.0, 1.18, 1.34][clampi(star, 1, 3)]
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
		for offset in INK_RIM:
			draw_set_transform(at + offset * 1.9, 0.0, Vector2(scale * mirror, scale) * pose)
			draw_texture(frame, -pivot, Color(Kit.GOLD, 0.9 * tint.a))
	_draw_inked(frame, pivot, at, Vector2(scale * mirror, scale) * pose, tint.a)
	draw_set_transform(at, 0.0, Vector2(scale * mirror, scale) * pose)
	draw_texture(frame, -pivot, tint)
	draw_set_transform(Vector2.ZERO)
	if star > 1:
		for i in star:
			var x := at + Vector2(-float(star) * 5.0 + i * 10.0, 10)
			draw_string_outline(ThemeDB.fallback_font, x, "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK)
			draw_string(ThemeDB.fallback_font, x, "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Kit.GOLD)

## Board v3 (slice 27): every unit wears a dark ink outline so it reads against the street.
const INK_RIM: Array[Vector2] = [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4), Vector2(1.4, 1.4)]

func _draw_inked(frame: Texture2D, pivot: Vector2, at: Vector2, scale: Vector2, alpha := 1.0) -> void:
	for offset in INK_RIM:
		draw_set_transform(at + offset, 0.0, scale)
		draw_texture(frame, -pivot, Color(Kit.NIGHT, 0.95 * alpha))

func _draw_wave() -> void:
	var t := tile()
	# Visitors and critters keep their size; gentrifiers are the joke, so they stand taller than a cell.
	var scale := clampf(t / 52.0, 0.55, 1.2)
	var walker := clampf(t / 38.0, 0.55, 1.8)
	var maqueta: bool = hub.art.style == "maqueta"
	if maqueta:
		_draw_decals(t)
	var order: Array = wave.enemies.filter(func(e: Dictionary) -> bool: return e.alive or dying.has(e.uid))
	# Walkers, visitors and the critter share one pass, nearest the bottom drawn last, so a
	# truck parked on the curb is in front of whoever walks behind it and behind whoever's ahead.
	var now := _now()
	var scene: Array = []
	for e in order:
		scene.append({"y": street_at(lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend)).y, "e": e})
	if maqueta:
		for a in street_actors:
			var place := _actor_place(a, now)
			scene.append({"y": float(place[0].y), "a": a, "place": place})
		if not run.critter.is_empty():
			var bicho := _critter_place()
			scene.append({"y": float(bicho[0].y), "c": bicho})
	scene.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.y) < float(y.y))
	for item in scene:
		if item.has("a"):
			_draw_actor(item.a, item.place, t, scale)
			continue
		if item.has("c"):
			_draw_critter(item.c, t, scale)
			continue
		var e: Dictionary = item.e
		var d := lerpf(float(previous.get(e.uid, e.d)), float(e.d), blend)
		var at := spot(street_at(d)) + Vector2(0, t * 0.25)
		var size_scale := walker * (1.35 if e.boss else 1.0)
		if int(e.slow) > 0:
			draw_set_transform(at, 0.0, Vector2(1, 0.45))
			draw_arc(Vector2.ZERO, 14.0 * size_scale, 0, TAU, 20, Color(Kit.JACARANDA, 0.9), 2.5)
			draw_set_transform(Vector2.ZERO)
		var sprite: String = str(e.sprite) + ("_suit" if hub.art.is_maqueta(str(e.sprite) + "_suit") else "_red")
		# Walkers face where the street takes them next: front going down, back going up, mirrored going left.
		var ahead := spot(street_at(d + 400.0)) - spot(street_at(d))
		var look: Dictionary = hub.art.facing(sprite, ahead)
		sprite = _bare(look.id) if shades_off.has(e.uid) else look.id
		var walk := "walk_a" if int(clock * 7.0 + e.uid) % 2 == 0 else "walk_b"
		# A hit lands: a warm flash and a squash, then they shake it off.
		var flash := clampf(float(flashes.get(e.uid, 0.0)) / 0.16, 0.0, 1.0)
		var squash := Vector2(1.0 + 0.1 * flash, 1.0 - 0.12 * flash) if not _calm() else Vector2.ONE
		var frame: Texture2D = hub.art.frame(sprite, walk)
		_draw_inked(frame, hub.art.pivot(sprite), at, Vector2(-size_scale if look.flip else size_scale, size_scale) * squash)
		draw_set_transform(at, 0.0, Vector2(-size_scale if look.flip else size_scale, size_scale) * squash)
		draw_texture(frame, -hub.art.pivot(sprite), Color.WHITE.lerp(Color(1.0, 0.55, 0.45), flash))
		draw_set_transform(Vector2.ZERO)
		if shades_off.has(e.uid) and float(shades_off[e.uid]) < 0.9 and not _calm():
			_draw_flying_shades(at + Vector2(0, -42.0 * size_scale), float(shades_off[e.uid]) / 0.9, -1.0 if look.flip else 1.0, size_scale)
		if str(e.sprite) == "unit_canon_influencer" and not look.id.ends_with("_back") and (fposmod(clock * 0.45 + float(e.uid) * 0.37, 1.0) < 0.07 or (posing.has(e.uid) and fposmod(clock * 3.0, 1.0) < 0.35)):
			_draw_selfie_flash(at + Vector2((-14.0 if look.flip else 14.0) * size_scale, -46.0 * size_scale), size_scale * (1.6 if posing.has(e.uid) else 1.0))
		var wide := 26.0 * size_scale
		var top := at + Vector2(-wide * 0.5, -48.0 * size_scale)
		draw_rect(Rect2(top - Vector2(1, 1), Vector2(wide + 2, 5)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top, Vector2(wide * clampf(float(e.health) / float(e.max), 0.0, 1.0), 3)), Kit.CHILI)
	# While a visitor stops the street, the gentrifiers wait with a "…" over their heads.
	var stopping := street_actors.any(func(a: Dictionary) -> bool: return a.kind == "stop" and str(a.deal) != "honk" and float(a.act) >= 0.0 and float(a.leave) < 0.0)
	if stopping:
		for e in order:
			var over := spot(street_at(float(e.d))) + Vector2(-8, t * 0.25 - 50.0 * walker)
			draw_string_outline(ThemeDB.fallback_font, over, "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Kit.NIGHT)
			draw_string(ThemeDB.fallback_font, over, "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.CREAM)
	if maqueta:
		_draw_arrivals(t)
		_draw_gifts(t)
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
	for cut in cuts:
		_draw_cut(cut, t)
	if maqueta:
		_draw_leaving(t, walker)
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
