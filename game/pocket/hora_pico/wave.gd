extends RefCounted
## One wave of Hora Pico. Whole numbers and a fixed 100 ms tick, so the same street,
## defenders, wave and effects always end the same way on any machine.
##
## Positions are thousandths of a tile. Gentrifiers walk the street's path from its
## first point to the flat at its last; defenders stand on build slots beside it.

const TICK_MS := 100
const TILE := 1000
const MAX_TICKS := 3000
const MIN_DAMAGE := 5
const SPAWN_GAP := 11 # ticks between arrivals (slice 27: 8 → 11 so the bigger walkers don't pile up)
const SPLASH_RADIUS := 1000
const BARISTA_REACH := 1500
const SLOW_TICKS := 15
const HURRY := 1120 # a gentrifier this fast takes double damage from a Bicitaxista
# Slice 32 (hora-pico-7): each gentrifier does its bit on the street.
const SELFIE_AT := 45 # percent of the street where an Airbnb host stops for a selfie...
const SELFIE_TICKS := 8 # ...for most of a second
const SHORTCUT_AT := 30 # percent of the street where a Valet cuts through a parking lot...
const SHORTCUT := 2000 # ...two tiles ahead, unless a Bicitaxista has him in reach
const BOARD_REACH := 1200 # a Broker plants SE VENDE on a corner this close to him...
const BOARD_TICKS := 20 # ...and it stands two seconds at most

var points: Array[Vector2i] = []
var lengths: Array[int] = []
var length := 0
var towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var queue: Array = []
var tick := 0
var hold_ticks := 0
var leaked := 0 # patience lost
var earned := 0
var evicted := 0
var done := false
var events: Array[Dictionary] = [] # what happened during the last tick, for the view
var slow_percent := 60
var buff_percent := 25
var bounty := 0
var move_percent := 100
var health_percent := 100
var extra_armor := 0
var actors: Array[Dictionary] = [] # surprise actors: {"actor", "does", "tick", ...}
var stopped_until := 0 # the street is blocked until this tick
var critters: Array[Dictionary] = [] # a critter on the street: {"critter", "does", "tick", ...}
var healed := 0 # patience given back during the wave (the Ajolote)
var discount := 0 # patience the next leak doesn't cost (the Xolo)
var fx: Array = [] # the effects this wave was made with, for neighbors hired during it
var slots: Array[Vector2i] = [] # every corner on the street, by slot index
var boards: Array = [] # corners with a Broker's SE VENDE board: nobody works or is hired there
var board_until := {} # corner -> the tick its board comes down on its own

## path: [[col,row]...]; towers: [{"slot", "col", "row", "id", "star"}];
## spawns: [{"id", "health", "move", "armor", "reward", "lives", "boss"?, "sprite"}];
## effects: the wave's event effects plus every card taken so far.
## street_slots: every corner [[col,row]...], for the Broker's SE VENDE board.
func _init(path: Array, placed: Array, spawns: Array, effects: Array, street_slots: Array = []) -> void:
	for at in street_slots:
		slots.append(Vector2i(int(at[0]) * TILE + TILE / 2, int(at[1]) * TILE + TILE / 2))
	for point in path:
		points.append(Vector2i(int(point[0]) * TILE + TILE / 2, int(point[1]) * TILE + TILE / 2))
	for i in range(1, points.size()):
		var step: int = absi(points[i].x - points[i - 1].x) + absi(points[i].y - points[i - 1].y)
		lengths.append(step)
		length += step
	for effect in effects:
		match str(effect.kind):
			"scale":
				if effect.stat == "move":
					move_percent = move_percent * int(effect.percent) / 100
				elif effect.stat == "health":
					health_percent = health_percent * int(effect.percent) / 100
			"armor":
				extra_armor += int(effect.amount)
			"opening_hold":
				hold_ticks = int(effect.ms) / TICK_MS
			"slow":
				slow_percent = maxi(20, slow_percent - int(effect.percent))
			"buff":
				buff_percent += int(effect.percent)
			"bounty":
				bounty += int(effect.amount)
			"actor":
				actors.append(effect)
			"critter":
				critters.append(effect)
	fx = effects
	for spot in placed:
		towers.append(_post(spot, effects))
	_line_up()
	for i in spawns.size():
		queue.append(spawns[i].duplicate())
		queue[-1].at = hold_ticks + i * SPAWN_GAP

## Slice 25 (hora-pico-5): a neighbor hired while the wave is on joins before the next tick.
## spot: {"slot", "col", "row", "id", "star"}, like the ones the wave was made with.
func hire(spot: Dictionary) -> void:
	towers.append(_post(spot, fx))
	_line_up()

## Neighbors act in slot order, and every Barista boosts whoever stands near them.
func _line_up() -> void:
	towers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.slot < b.slot)
	for tower in towers:
		tower.boost = 0
	for tower in towers:
		if tower.id == "barista":
			for other in towers:
				if other != tower and _near(other.at, tower.at, BARISTA_REACH):
					other.boost += buff_percent

static func matches(target: String, id: String) -> bool:
	var who := Canon.archetype(id)
	if target == "all":
		return true
	if target.begins_with("id:"):
		return target.trim_prefix("id:") == id
	if target.begins_with("class:"):
		return target.trim_prefix("class:") == who["class"]
	if target == "melee":
		return int(who.stats.range) <= 1
	if target == "ranged":
		return int(who.stats.range) >= 3
	return false

func _post(spot: Dictionary, effects: Array) -> Dictionary:
	var who := Canon.archetype(spot.id)
	var damage := int(who.stats.damage) * int(Canon.data().star_percent[int(spot.star) - 1]) / 100
	var speed := 100
	for effect in effects:
		if not effect.has("target") or not matches(str(effect.target), spot.id):
			continue
		if effect.kind == "scale" and effect.stat == "damage":
			damage = damage * int(effect.percent) / 100
		elif effect.kind == "scale" and effect.stat == "attack_speed":
			speed = speed * int(effect.percent) / 100
	return {"slot": int(spot.slot), "id": str(spot.id), "star": int(spot.star),
		"at": Vector2i(int(spot.col) * TILE + TILE / 2, int(spot.row) * TILE + TILE / 2),
		"damage": damage, "speed": speed, "boost": 0, "reach": reach_of(str(spot.id), effects),
		"cool": 0, "attack_ms": int(who.stats.attack_ms), "verb": _verb(spot.id)}

## How far a neighbor reaches, in thousandths of a tile, with the cards taken so far.
static func reach_of(id: String, effects: Array) -> int:
	var reach := int(Canon.archetype(id).stats.range)
	for effect in effects:
		if effect.has("target") and matches(str(effect.target), id) and effect.kind == "add" and effect.stat == "range":
			reach += int(effect.amount)
	return maxi(1, reach) * TILE + TILE / 2

static func _verb(id: String) -> String:
	return {"taquero": "splash", "asambleista": "slow", "bicitaxista": "intercept", "godin": "ranged", "barista": "buff"}.get(id, "ranged")

static func _near(a: Vector2i, b: Vector2i, reach: int) -> bool:
	var d := a - b
	return d.x * d.x + d.y * d.y <= reach * reach

## Where along the street a gentrifier `d` thousandths of a tile in stands.
func position(d: int) -> Vector2i:
	var left := clampi(d, 0, length)
	for i in lengths.size():
		if left <= lengths[i]:
			var from := points[i]
			var to := points[i + 1]
			return from + Vector2i(signi(to.x - from.x), signi(to.y - from.y)) * left
		left -= lengths[i]
	return points[-1]

func run() -> void:
	while not done:
		step()

func step() -> void:
	events.clear()
	if done:
		return
	tick += 1
	for i in boards.duplicate():
		if tick >= int(board_until.get(i, 0)):
			boards.erase(i)
			events.append({"kind": "board_down", "slot": i})
	_surprise()
	_arrive()
	_walk()
	_defend()
	if queue.is_empty() and enemies.all(func(e: Dictionary) -> bool: return not e.alive):
		done = true
	elif tick >= MAX_TICKS:
		# Nobody stands in a queue forever: whoever is left walks in.
		for e in enemies:
			if e.alive:
				_leak(e)
		leaked += queue.reduce(func(sum: int, e: Dictionary) -> int: return sum + int(e.lives), 0)
		queue.clear()
		done = true

func _arrive() -> void:
	while not queue.is_empty() and int(queue[0].at) <= tick:
		var e: Dictionary = queue.pop_front()
		var health := int(e.health) * health_percent / 100
		enemies.append({"uid": enemies.size(), "id": str(e.id), "sprite": str(e.get("sprite", "")), "boss": bool(e.get("boss", false)),
			"d": 0, "health": health, "max": health, "move": int(e.move) * move_percent / 100, "armor": int(e.armor) + extra_armor,
			"reward": int(e.reward), "lives": int(e.lives), "slow": 0, "alive": true})

## Someone who isn't in either crew comes down the street: they're announced on their tick,
## arrive and act `lead` ticks later, and leave when they're done. The view plays the same beats.
func _surprise() -> void:
	for who in actors:
		var arrive := int(who.tick) + int(who.get("lead", 0))
		if int(who.tick) == tick:
			events.append({"kind": "actor", "actor": str(who.actor), "deal": str(who.get("deal", "")), "lead": int(who.get("lead", 0))})
		if arrive == tick:
			_act(who)
		if tick == arrive + _stay(who):
			events.append({"kind": "actor_leave", "actor": str(who.actor)})
	for bicho in critters:
		if int(bicho.tick) == tick:
			_critter(bicho)

## How long a visitor stays once they've arrived, in ticks.
func _stay(who: Dictionary) -> int:
	if str(who.does) == "stop" and str(who.get("deal", "")) != "honk":
		return int(who.ticks)
	return 8

func _act(who: Dictionary) -> void:
	var front := _front()
	events.append({"kind": "actor_act", "actor": str(who.actor), "deal": str(who.get("deal", "")), "uid": int(front.get("uid", -1))})
	match str(who.does):
		"stop":
			if str(who.get("deal", "")) == "honk":
				if not front.is_empty():
					front.d = maxi(0, int(front.d) - int(who.push))
			else:
				stopped_until = tick + int(who.ticks)
			if str(who.get("deal", "")) == "tamales":
				for tower in towers:
					tower.speed = int(tower.speed) * int(who.attack_speed) / 100
		"hurt":
			for e in enemies:
				if e.alive and e.id == str(who.target):
					_hurt(e, int(e.max) * int(who.percent) / 100 + int(e.armor))
		"push":
			if not front.is_empty():
				front.d = maxi(0, int(front.d) - int(who.amount))

## The gentrifier closest to the flat, or {}.
func _front() -> Dictionary:
	var first: Dictionary = {}
	for e in enemies:
		if e.alive and (first.is_empty() or int(e.d) > int(first.d)):
			first = e
	return first

## A critter does its one small thing.
func _critter(bicho: Dictionary) -> void:
	var front := _front()
	events.append({"kind": "critter", "critter": str(bicho.critter), "uid": int(front.get("uid", -1))})
	match str(bicho.does):
		"stop_front":
			if not front.is_empty():
				front.hold = tick + int(bicho.ticks)
		"varos":
			if not front.is_empty():
				earned += int(bicho.amount)
		"leak_discount":
			discount += int(bicho.amount)
		"lives":
			healed += int(bicho.amount)

func _walk() -> void:
	if tick < stopped_until:
		return
	for e in enemies:
		if not e.alive or tick < int(e.get("hold", 0)):
			continue
		var pace: int = int(e.move) * (slow_percent if int(e.slow) > 0 else 100) / 100
		e.d = int(e.d) + pace * TICK_MS / 1000
		e.slow = maxi(0, int(e.slow) - 1)
		_bit(e)
		if int(e.d) >= length:
			_leak(e)

## Slice 32 (hora-pico-7): the Airbnb host stops for a selfie, the Valet cuts through a parking
## lot unless a Bicitaxista is watching, the Broker plants SE VENDE on the first corner he passes:
## whoever stands there stops working and nobody can be hired there until he's sent home, or for
## two seconds at most.
func _bit(e: Dictionary) -> void:
	match str(e.id):
		"airbnb":
			if not e.get("posed", false) and int(e.d) >= length * SELFIE_AT / 100:
				e.posed = true
				e.hold = maxi(int(e.get("hold", 0)), tick + SELFIE_TICKS)
				events.append({"kind": "selfie", "uid": e.uid})
		"valet":
			if not e.get("cut", false) and int(e.d) >= length * SHORTCUT_AT / 100:
				e.cut = true
				for tower in towers:
					if tower.verb == "intercept" and _near(position(e.d), tower.at, tower.reach):
						events.append({"kind": "shortcut_blocked", "uid": e.uid, "slot": tower.slot})
						return
				var from := int(e.d)
				e.d = mini(length, from + SHORTCUT)
				events.append({"kind": "shortcut", "uid": e.uid, "from": from, "to": int(e.d)})
		"broker":
			if e.get("planted", false):
				return
			var here := position(e.d)
			for i in slots.size():
				if boards.has(i) or not _near(slots[i], here, BOARD_REACH):
					continue
				e.planted = true
				e.board = i
				boards.append(i)
				board_until[i] = tick + BOARD_TICKS
				events.append({"kind": "board", "uid": e.uid, "slot": i})
				return

func _leak(e: Dictionary) -> void:
	e.alive = false
	var lost := maxi(0, int(e.lives) - discount)
	discount = maxi(0, discount - int(e.lives))
	leaked += lost
	events.append({"kind": "leak", "uid": e.uid, "lost": lost})

func _defend() -> void:
	for tower in towers:
		if boards.has(int(tower.slot)):
			continue
		if tower.cool > 0:
			tower.cool -= 1
			continue
		var target := _first_in_reach(tower)
		if target.is_empty():
			continue
		tower.cool = maxi(1, int(tower.attack_ms) * 10000 / (TICK_MS * int(tower.speed) * (100 + int(tower.boost))))
		events.append({"kind": "shot", "slot": tower.slot, "uid": target.uid, "verb": tower.verb})
		var hit: int = tower.damage
		if tower.verb == "intercept" and int(target.move) >= HURRY:
			hit *= 2
		_hurt(target, hit)
		if tower.verb == "splash":
			for other in enemies:
				if other.alive and other != target and _near(position(other.d), position(target.d), SPLASH_RADIUS):
					_hurt(other, hit * 40 / 100)
		elif tower.verb == "slow":
			for other in enemies:
				if other.alive and _near(position(other.d), tower.at, tower.reach):
					other.slow = SLOW_TICKS

## The gentrifier closest to the flat that this defender can reach.
func _first_in_reach(tower: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for e in enemies:
		if e.alive and _near(position(e.d), tower.at, tower.reach) and (best.is_empty() or int(e.d) > int(best.d)):
			best = e
	return best

func _hurt(e: Dictionary, amount: int) -> void:
	var taken := maxi(MIN_DAMAGE, amount - int(e.armor))
	e.health = int(e.health) - taken
	events.append({"kind": "hurt", "uid": e.uid, "amount": taken})
	if int(e.health) <= 0 and e.alive:
		e.alive = false
		evicted += 1
		earned += int(e.reward) + bounty
		events.append({"kind": "evicted", "uid": e.uid})
		if e.has("board") and boards.has(int(e.board)):
			boards.erase(int(e.board))
			events.append({"kind": "board_down", "slot": int(e.board)})
