extends RefCounted
## A whole game of La Roma en 30 Turnos: a seeded hex map of colonias, two to four
## seats, thirty turns. Whole numbers only, so the same seed, seats and moves rebuild
## the same game anywhere.
##
## Hexes are "odd-r" offset: odd rows sit half a hex to the right. Every human move
## goes through act(), which records it; computer seats play inside the rules, so a
## recording only needs the human moves.

const Ai = preload("res://pocket/turnos/ai.gd")
const MAX_ACTIONS := 3000
const AI_STEPS := 120 # most moves one computer seat makes in one turn
const EVEN := [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const ODD := [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const RESOURCES := ["comida", "materiales", "varos", "terrenos"]
const HUMAN := -1

static var _content: Dictionary = {}

var seed := 1
var rng := 1
var seats: Array = [] # [{"faction", "ai"}], ai is HUMAN or a level 0..2
var players: Array = [] # [{"stock", "age", "cards", "alive"}], one per seat
var terrain: Array = [] # terrain id per hex, row by row
var cities: Array = [] # [{"name", "at", "owner", "size", "hp", "capital", "busy"}], owner -1 is free
var units: Array = [] # [{"uid", "owner", "id", "at", "hp", "max", "moved", "acted", "pinned"}]
var next_uid := 1
var turn := 1
var seat := 0
var phase := "play" # play, card (a human picks an age-up card), over
var event_id := ""
var offer: Array = [] # age-up card indexes on offer to the seat that just aged up
var winner := -1
var won := false
var ended_by := "" # score, conquest, out
var actions: Array = []
var log: Array = [] # what happened since the last human turn, for the screen
var _city_spots: Dictionary = {} # hex -> city index
var _unit_spots: Dictionary = {} # hex -> unit index

static func content() -> Dictionary:
	if _content.is_empty():
		_content = JSON.parse_string(FileAccess.get_file_as_string("res://content/turnos.v1.json"))
	return _content

static func rules() -> String:
	return str(content().rules)

static func cols() -> int:
	return int(content().cols)

static func rows() -> int:
	return int(content().rows)

static func faction_of(id: String) -> Dictionary:
	for entry in content().factions:
		if entry.id == id:
			return entry
	return {}

static func terrain_of(id: String) -> Dictionary:
	for entry in content().terrain:
		if entry.id == id:
			return entry
	return {}

static func person(id: String) -> Dictionary:
	return content().people.get(id, {})

static func tags(id: String) -> Array:
	return person(id).get("tags", [])

## The setup a game starts from: the player's faction first, then the rivals'.
static func make_seats(faction: String, rivals: int, level: int) -> Array:
	var out: Array = [{"faction": faction, "ai": HUMAN}]
	for entry in content().factions:
		if out.size() > rivals:
			break
		if entry.id != faction:
			out.append({"faction": str(entry.id), "ai": clampi(level, 0, 2)})
	return out

## A table of people only, for passing the phone or a room: the first side, then the rest in order.
static func make_table(faction: String, people: int) -> Array:
	var out: Array = [{"faction": faction, "ai": HUMAN}]
	for entry in content().factions:
		if out.size() >= clampi(people, 2, 4):
			break
		if entry.id != faction:
			out.append({"faction": str(entry.id), "ai": HUMAN})
	return out

static func seats_valid(value: Variant) -> bool:
	if not value is Array or value.size() < 2 or value.size() > 4:
		return false
	var seen := {}
	var humans := 0
	for entry in value:
		if not entry is Dictionary or not entry.get("faction") is String or faction_of(entry.faction).is_empty() or seen.has(entry.faction):
			return false
		if not (entry.get("ai") is int or entry.get("ai") is float) or int(entry.ai) < HUMAN or int(entry.ai) > 2:
			return false
		seen[entry.faction] = true
		humans += 1 if int(entry.ai) == HUMAN else 0
	return humans >= 1 and int(value[0].ai) == HUMAN

func _init(game_seed: int, setup: Array) -> void:
	seed = maxi(1, posmod(game_seed, 2147483647))
	rng = seed
	for entry in setup:
		seats.append({"faction": str(entry.faction), "ai": int(entry.ai)})
		players.append({"stock": content().start.duplicate(), "age": 0, "cards": [], "alive": true})
	# Moving first is worth something, so every later seat starts with a little more.
	for s in seats.size():
		for key in content().catch_up:
			players[s].stock[key] = int(players[s].stock[key]) + int(content().catch_up[key]) * s
	_make_map()
	_roll_event()
	_begin_seat(0)

# --- The map ---------------------------------------------------------------------

static func index(at: Vector2i) -> int:
	return at.y * cols() + at.x

static func on_map(at: Vector2i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < cols() and at.y < rows()

## The six hexes around `at`, in a fixed order, including any off the map.
static func around(at: Vector2i) -> Array:
	var out: Array = []
	for step in (ODD if at.y % 2 == 1 else EVEN):
		out.append(at + step)
	return out

## Every hex on the map from 1 to `most` steps away, nearest first.
static func within(at: Vector2i, most: int) -> Array:
	var out: Array = []
	var seen := {at: true}
	var edge: Array = [at]
	for step in most:
		var next_edge: Array = []
		for from in edge:
			for next in around(from):
				if on_map(next) and not seen.has(next):
					seen[next] = true
					next_edge.append(next)
		out.append_array(next_edge)
		edge = next_edge
	return out

static func distance(a: Vector2i, b: Vector2i) -> int:
	var ax := a.x - (a.y - (a.y & 1)) / 2
	var bx := b.x - (b.y - (b.y & 1)) / 2
	var dx := ax - bx
	var dz := a.y - b.y
	return (absi(dx) + absi(dz) + absi(dx + dz)) / 2

func terrain_at(at: Vector2i) -> String:
	return str(terrain[index(at)]) if on_map(at) else "periferico"

func passable(at: Vector2i) -> bool:
	return on_map(at) and not terrain_of(terrain_at(at)).get("blocked", false)

func _make_map() -> void:
	var kinds: Array = content().terrain.filter(func(entry: Dictionary) -> bool: return int(entry.weight) > 0)
	var total := 0
	for entry in kinds:
		total += int(entry.weight)
	for i in cols() * rows():
		var pick := _roll(total)
		for entry in kinds:
			pick -= int(entry.weight)
			if pick < 0:
				terrain.append(str(entry.id))
				break
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/colonias.v1.json")).colonias.filter(
		func(entry: Dictionary) -> bool: return str(entry.id) not in ["otra_cdmx", "otra_ciudad", "fuera"]).map(
		func(entry: Dictionary) -> String: return str(entry.id))
	_shuffle(names)
	var homes: Array = content().seats[str(seats.size())]
	for s in seats.size():
		var at := Vector2i(int(homes[s][0]), int(homes[s][1]))
		var ring := around(at)
		for i in ring.size():
			terrain[index(ring[i])] = content().capital_ring[i]
		_add_city(names.pop_front(), at, s, 1, s)
	# Every seat gets its own free colonias at the same distances from its capital, each
	# closer to it than to any rival, so moving first doesn't win the race for them.
	var plan: Array = content().neutrals[str(seats.size())]
	for s in seats.size():
		for k in plan.size():
			var spots: Array = []
			var want := int(plan[k][0]) + 1
			while spots.is_empty() and want > 2:
				want -= 1
				for row in rows():
					for col in cols():
						var at := Vector2i(col, row)
						if passable(at) and distance(at, cities[s].at) == want and _fair_spot(at, s, want):
							spots.append(at)
			if not spots.is_empty():
				_add_city(names.pop_front(), spots[_roll(spots.size())], -1, int(plan[k][1]), -1)
	# A blocked Periférico never cuts a colonia off.
	var reach := _flood(cities[0].at)
	if not cities.all(func(city: Dictionary) -> bool: return reach.has(city.at)):
		for i in terrain.size():
			if terrain[i] == "periferico":
				terrain[i] = "parque"

## A free colonia's spot: nearer seat `s` than every other capital, and not next to another colonia.
func _fair_spot(at: Vector2i, s: int, want: int) -> bool:
	for i in cities.size():
		var d := distance(cities[i].at, at)
		if d < 2 or (int(cities[i].capital) >= 0 and i != s and d <= want):
			return false
	return true

func _add_city(name: String, at: Vector2i, owner: int, size: int, capital: int) -> void:
	terrain[index(at)] = "plaza"
	var city := {"name": name, "at": at, "owner": owner, "size": size, "hp": 0, "capital": capital, "busy": false}
	cities.append(city)
	_city_spots[at] = cities.size() - 1
	city.hp = city_max(cities.size() - 1)

func _flood(from: Vector2i) -> Dictionary:
	var seen := {from: 0}
	var queue: Array = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		for next in around(at):
			if passable(next) and not seen.has(next):
				seen[next] = int(seen[at]) + 1
				queue.append(next)
	return seen

func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _roll(i + 1)
		var keep: Variant = list[i]
		list[i] = list[j]
		list[j] = keep

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)

# --- Lookups ---------------------------------------------------------------------

func city_at(at: Vector2i) -> int:
	return int(_city_spots.get(at, -1))

func unit_at(at: Vector2i) -> int:
	return int(_unit_spots.get(at, -1))

## Rebuilds who stands where after anyone moves, arrives or falls.
func _reindex() -> void:
	_unit_spots.clear()
	for i in units.size():
		_unit_spots[units[i].at] = i

func unit_by_uid(uid: int) -> int:
	for i in units.size():
		if int(units[i].uid) == uid:
			return i
	return -1

func faction(s: int) -> String:
	return str(seats[s].faction)

func is_human(s: int) -> bool:
	return int(seats[s].ai) == HUMAN

func owned(s: int) -> Array:
	var out: Array = []
	for i in cities.size():
		if int(cities[i].owner) == s:
			out.append(i)
	return out

func army(s: int) -> Array:
	return units.filter(func(u: Dictionary) -> bool: return int(u.owner) == s)

func unit_cap(s: int) -> int:
	return int(content().unit.cap_base) + int(content().unit.cap_per_city) * owned(s).size()

func age_of(s: int) -> Dictionary:
	return Canon.age(str(content().ages[int(players[s].age)].id))

func city_max(i: int) -> int:
	var city: Dictionary = cities[i]
	var value := int(content().city.health) + int(content().city.health_per_size) * (int(city.size) - 1)
	if int(city.owner) >= 0 and faction(int(city.owner)) == "poblanos":
		value = value * 125 / 100
	return value

func city_strike(i: int) -> int:
	var city: Dictionary = cities[i]
	var value := int(content().city.strike) + int(content().city.strike_per_size) * int(city.size)
	if int(city.owner) >= 0 and faction(int(city.owner)) == "poblanos":
		value = value * 150 / 100
	return value

## What a colonia makes each turn: its own plaza plus its best `size` hexes around it.
func city_yield(i: int) -> Dictionary:
	var out := {"comida": 0, "materiales": 0, "varos": 0, "terrenos": 0}
	for key in content().city.base_yield:
		out[key] += int(content().city.base_yield[key])
	var ring: Array = around(cities[i].at).filter(func(at: Vector2i) -> bool: return on_map(at) and city_at(at) < 0)
	var worth := func(at: Vector2i) -> int:
		var total := 0
		for value in terrain_of(terrain_at(at)).yield.values():
			total += int(value)
		return total
	var order: Array = range(ring.size())
	order.sort_custom(func(a: int, b: int) -> bool: return worth.call(ring[a]) > worth.call(ring[b]) if worth.call(ring[a]) != worth.call(ring[b]) else a < b)
	for k in mini(int(cities[i].size), order.size()):
		var made: Dictionary = terrain_of(terrain_at(ring[order[k]])).yield
		for key in made:
			out[key] += int(made[key])
	return out

## A seat's whole turn of income before rent.
func income(s: int) -> Dictionary:
	var out := {"comida": 0, "materiales": 0, "varos": 0, "terrenos": 0}
	for i in owned(s):
		var made := city_yield(i)
		for key in made:
			out[key] += int(made[key])
	for u in army(s):
		if "economy" in tags(u.id):
			out.varos += 2
	if faction(s) == "regios":
		out.varos += owned(s).size()
	for effect in effects():
		if effect.kind == "varos":
			out.varos += int(effect.amount)
	# Computer rivals: a Learner makes a bit less, a Challenger gets a little extra.
	if not is_human(s):
		var level: Dictionary = content().levels[int(seats[s].ai)]
		for key in out:
			out[key] = int(out[key]) * int(level.income) / 100 + int(level.bonus.get(key, 0))
	return out

func rent(s: int) -> int:
	var per := int(age_of(s).rent)
	for effect in effects():
		if effect.kind == "rent":
			per += int(effect.amount)
	return per * owned(s).size()

func effects() -> Array:
	return Canon.event(event_id).modes.turnos if not event_id.is_empty() else []

func card_effects(s: int) -> Array:
	var out: Array = []
	for i in players[s].cards:
		out.append_array(content().cards[int(i)].effects)
	return out

static func matches(target: String, id: String) -> bool:
	var who := Canon.archetype(id)
	if target == "all":
		return true
	if target.begins_with("id:"):
		return target.trim_prefix("id:") == id
	if target.begins_with("class:"):
		return target.trim_prefix("class:") == who["class"]
	if target == "melee":
		return "ranged" not in tags(id)
	if target == "ranged":
		return "ranged" in tags(id)
	return false

# --- People ----------------------------------------------------------------------

func health_for(s: int, id: String) -> int:
	var value := int(Canon.archetype(id).stats.health)
	if str(Canon.archetype(id).faction) == faction(s):
		value = value * int(content().unit.home_health) / 100
	for effect in card_effects(s):
		if effect.kind == "health" and matches(str(effect.target), id):
			value = value * int(effect.percent) / 100
	return value

func steps(u: Dictionary) -> int:
	if int(u.pinned) > 0:
		return 0
	var value := 2 if "fast" in tags(u.id) else 1
	if faction(int(u.owner)) == "veracruzanos":
		value += 1
	for effect in effects():
		if effect.kind == "scale" and effect.stat == "move" and str(u.id) not in effect.get("except", []):
			value += 1 if int(effect.percent) > 100 else -1
	return maxi(1, value)

func reach(u: Dictionary) -> int:
	var value := 2 if "ranged" in tags(u.id) else 1
	for effect in effects():
		if effect.kind == "add" and effect.stat == "range" and matches(str(effect.target), u.id):
			value += int(effect.amount)
	return clampi(value, 1, 2)

func armor(u: Dictionary) -> int:
	var value := 10 if "tough" in tags(u.id) else 0
	for effect in card_effects(int(u.owner)) + effects():
		if effect.kind == "armor" and matches(str(effect.get("target", "all")), u.id):
			value += int(effect.amount)
	return value

func strike(u: Dictionary) -> int:
	var stats: Dictionary = Canon.archetype(u.id).stats
	var value := int(stats.damage) * 1000 / int(stats.attack_ms) * int(content().unit.strike_percent) / 100
	for effect in card_effects(int(u.owner)):
		if effect.kind == "damage" and matches(str(effect.target), u.id):
			value = value * int(effect.percent) / 100
	for effect in effects():
		if effect.kind == "scale" and effect.stat in ["damage", "attack_speed"] and matches(str(effect.target), u.id):
			value = value * int(effect.percent) / 100
	for other in units:
		if int(other.owner) == int(u.owner) and other != u and "aura" in tags(other.id) and distance(other.at, u.at) == 1:
			value = value * 120 / 100
			break
	return value

## Hexes a person can walk to this turn, with how many steps each takes.
func moves(i: int) -> Dictionary:
	var u: Dictionary = units[i]
	var out := {}
	if bool(u.moved):
		return out
	var seen := {u.at: 0}
	var queue: Array = [u.at]
	var most := steps(u)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if int(seen[at]) >= most:
			continue
		for next in around(at):
			if not passable(next) or seen.has(next) or unit_at(next) >= 0:
				continue
			var c := city_at(next)
			if c >= 0 and int(cities[c].owner) != int(u.owner):
				# A colonia that isn't yours can only be walked into once it has fallen.
				if int(cities[c].hp) <= 0:
					seen[next] = int(seen[at]) + 1
					out[next] = seen[next]
				continue
			seen[next] = int(seen[at]) + 1
			out[next] = seen[next]
			queue.append(next)
	return out

## Hexes a person can hit right now: rival people, or rival and free colonias.
func targets(i: int) -> Array:
	var u: Dictionary = units[i]
	var out: Array = []
	if bool(u.acted):
		return out
	for at in within(u.at, reach(u)):
		var other := unit_at(at)
		if other >= 0:
			if int(units[other].owner) != int(u.owner):
				out.append(at)
			continue
		var c := city_at(at)
		if c >= 0 and int(cities[c].owner) != int(u.owner) and int(cities[c].hp) > 0:
			out.append(at)
	return out

func can_recruit(c: int, id: String) -> String:
	var city: Dictionary = cities[c]
	var s := int(city.owner)
	if phase != "play" or s != seat or bool(city.busy):
		return "This colonia already did something this turn."
	var who := Canon.archetype(id)
	if who.is_empty() or person(id).is_empty():
		return "Nobody by that name."
	var ages: Array = content().ages.map(func(entry: Dictionary) -> String: return str(entry.id))
	if ages.find(str(who.unlock_age)) > int(players[s].age) or int(who.cost) > int(age_of(s).max_cost):
		return "They don't come to this side of town yet. Age up first."
	if army(s).size() >= unit_cap(s):
		return "No room for more people. Take another colonia."
	if _spawn_spot(c) == Vector2i(-1, -1):
		return "There's no room around this colonia."
	if not affordable(s, recruit_cost(id, s)):
		return "Not enough to pay them."
	return ""

func recruit_cost(id: String, s: int = -1) -> Dictionary:
	var k := int(Canon.archetype(id).cost)
	var price: Dictionary = content().recruit
	# Veracruzanos pay one more Varo per hire, like their RTS combat cost.
	var extra := 1 if s >= 0 and faction(s) == "veracruzanos" else 0
	return {"comida": int(price.comida) * k + int(price.comida_base), "materiales": int(price.materiales) * k + int(price.materiales_base), "varos": int(price.varos) * k + int(price.varos_base) + extra}

func grow_cost(c: int) -> Dictionary:
	var size := int(cities[c].size)
	var food := int(content().city.grow.comida) * size
	if faction(int(cities[c].owner)) == "oaxaquenos":
		food = food * 70 / 100
	var stuff := int(content().city.grow.materiales) * size
	if faction(int(cities[c].owner)) == "poblanos":
		stuff = stuff / 2
	return {"comida": food, "materiales": stuff}

func age_cost(s: int) -> Dictionary:
	var next := int(players[s].age) + 1
	return content().ages[next].cost if next < content().ages.size() else {}

func buy_cost(c: int) -> int:
	return 12 + 6 * int(cities[c].size)

func trade_rate(s: int) -> int:
	return 2 if faction(s) == "veracruzanos" else int(content().trade)

func affordable(s: int, cost: Dictionary) -> bool:
	for key in cost:
		if int(players[s].stock.get(key, 0)) < int(cost[key]):
			return false
	return true

func _pay(s: int, cost: Dictionary) -> void:
	for key in cost:
		players[s].stock[key] = int(players[s].stock[key]) - int(cost[key])

func _spawn_spot(c: int) -> Vector2i:
	var at: Vector2i = cities[c].at
	if unit_at(at) < 0:
		return at
	for next in around(at):
		if passable(next) and unit_at(next) < 0 and city_at(next) < 0:
			return next
	return Vector2i(-1, -1)

## A free colonia the Regios could buy: one of their people stands next to it.
func can_buy(c: int) -> String:
	if phase != "play" or faction(seat) != "regios" or int(cities[c].owner) != -1:
		return "Only the Regios buy colonias, and only free ones."
	if not army(seat).any(func(u: Dictionary) -> bool: return distance(u.at, cities[c].at) <= 1):
		return "Get one of your people next to it first."
	if int(players[seat].stock.varos) < buy_cost(c):
		return "Not enough Varos."
	return ""

# --- Moves -----------------------------------------------------------------------

func act(action: Dictionary) -> String:
	if actions.size() >= MAX_ACTIONS:
		return "That's enough moves for one game."
	if phase == "over" or not is_human(seat):
		return "Not now."
	var problem := _apply(action)
	if problem.is_empty():
		actions.append(action.duplicate(true))
	return problem

func _apply(action: Dictionary) -> String:
	match str(action.get("a", "")):
		"move":
			var i := unit_by_uid(int(action.get("u", -1)))
			var to := _hex(action.get("to"))
			if phase != "play" or i < 0 or int(units[i].owner) != seat or not moves(i).has(to):
				return "They can't get there."
			units[i].at = to
			units[i].moved = true
			_reindex()
			var c := city_at(to)
			if c >= 0 and int(cities[c].owner) != seat:
				_capture(c, seat)
		"attack":
			var i := unit_by_uid(int(action.get("u", -1)))
			var at := _hex(action.get("to"))
			if phase != "play" or i < 0 or int(units[i].owner) != seat or not targets(i).has(at):
				return "Nobody to hit there."
			_attack(i, at)
		"recruit":
			var c := int(action.get("city", -1))
			var id := str(action.get("id", ""))
			if c < 0 or c >= cities.size():
				return "That's not your colonia."
			var problem := can_recruit(c, id)
			if not problem.is_empty():
				return problem
			_pay(seat, recruit_cost(id, seat))
			var health := health_for(seat, id)
			units.append({"uid": next_uid, "owner": seat, "id": id, "at": _spawn_spot(c), "hp": health, "max": health, "moved": true, "acted": true, "pinned": 0})
			next_uid += 1
			_reindex()
			cities[c].busy = true
		"grow":
			var c := int(action.get("city", -1))
			if phase != "play" or c < 0 or c >= cities.size() or int(cities[c].owner) != seat or bool(cities[c].busy):
				return "This colonia already did something this turn."
			if int(cities[c].size) >= int(content().city.max_size):
				return "This colonia can't get any bigger."
			if not affordable(seat, grow_cost(c)):
				return "Not enough to grow it."
			_pay(seat, grow_cost(c))
			cities[c].size = int(cities[c].size) + 1
			cities[c].hp = int(cities[c].hp) + int(content().city.health_per_size)
			cities[c].busy = true
		"age":
			if phase != "play" or age_cost(seat).is_empty():
				return "You're as gentrified as it gets."
			if not affordable(seat, age_cost(seat)):
				return "Not enough to age up."
			_pay(seat, age_cost(seat))
			players[seat].age = int(players[seat].age) + 1
			_deal()
			phase = "card"
			_note("age", seat, {"age": str(content().ages[int(players[seat].age)].id)})
		"card":
			var k := int(action.get("i", -1))
			if phase != "card" or k < 0 or k >= offer.size():
				return "Pick one of the cards."
			_take(seat, int(offer[k]))
		"buy":
			var c := int(action.get("city", -1))
			if c < 0 or c >= cities.size():
				return "No colonia there."
			var problem := can_buy(c)
			if not problem.is_empty():
				return problem
			players[seat].stock.varos = int(players[seat].stock.varos) - buy_cost(c)
			_capture(c, seat)
		"trade":
			var give := str(action.get("give", ""))
			var get := str(action.get("get", ""))
			var n := int(action.get("n", 1))
			var rate := trade_rate(seat)
			if phase != "play" or give not in RESOURCES or get not in RESOURCES or give == get or n < 1 or n > 20:
				return "That trade doesn't work."
			if int(players[seat].stock[give]) < rate * n:
				return "Not enough to trade."
			players[seat].stock[give] = int(players[seat].stock[give]) - rate * n
			players[seat].stock[get] = int(players[seat].stock[get]) + n
		"end":
			if phase != "play":
				return "Pick a card first."
			_end_seat()
		_:
			return "Unknown move."
	return ""

static func _hex(value: Variant) -> Vector2i:
	if value is Array and value.size() == 2 and (value[0] is int or value[0] is float) and (value[1] is int or value[1] is float):
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i(-99, -99)

func _deal() -> void:
	var pool: Array = []
	for k in content().cards.size():
		if k not in players[seat].cards:
			pool.append(k)
	offer.clear()
	while offer.size() < 2 and not pool.is_empty():
		offer.append(pool.pop_at(_roll(pool.size())))

func _take(s: int, k: int) -> void:
	players[s].cards.append(k)
	offer.clear()
	phase = "play"
	# Health cards reach the people already on the street too.
	for u in army(s):
		var fresh := health_for(s, u.id)
		if fresh > int(u.max):
			u.hp = int(u.hp) + fresh - int(u.max)
			u.max = fresh

func _attack(i: int, at: Vector2i) -> void:
	var u: Dictionary = units[i]
	u.acted = true
	u.moved = true
	var d := distance(u.at, at)
	var other := unit_at(at)
	if other >= 0:
		var target: Dictionary = units[other]
		var hit := strike(u)
		if "finisher" in tags(u.id) and int(target.hp) * 2 < int(target.max):
			hit = hit * 150 / 100
		_hurt(target, hit)
		if "pin" in tags(u.id):
			target.pinned = 1
		if "splash" in tags(u.id):
			for next in around(at):
				var near := unit_at(next)
				if near >= 0 and int(units[near].owner) != int(u.owner):
					_hurt(units[near], hit * int(content().unit.splash_percent) / 100)
		if int(target.hp) > 0 and reach(target) >= d:
			_hurt(u, strike(target) * int(content().unit.hit_back_percent) / 100)
		_note("hit", int(u.owner), {"who": u.id, "at": at, "on": target.id, "seat": int(target.owner), "fell": int(target.hp) <= 0})
	else:
		var c := city_at(at)
		var hit := strike(u) * (2 if "siege" in tags(u.id) else 1)
		cities[c].hp = maxi(0, int(cities[c].hp) - hit)
		_note("siege", int(u.owner), {"who": u.id, "city": c, "seat": int(cities[c].owner)})
		if int(cities[c].hp) > 0 and d == 1:
			_hurt(u, city_strike(c))
		elif int(cities[c].hp) <= 0 and d == 1 and int(u.hp) > 0:
			# Whoever knocks a colonia down from next door walks right in.
			u.at = at
			_reindex()
			_capture(c, int(u.owner))
	units = units.filter(func(entry: Dictionary) -> bool: return int(entry.hp) > 0)
	_reindex()

func _hurt(u: Dictionary, amount: int) -> void:
	u.hp = int(u.hp) - maxi(int(content().unit.min_damage), amount - armor(u))

func _capture(c: int, s: int) -> void:
	var before := int(cities[c].owner)
	cities[c].owner = s
	cities[c].size = maxi(1, int(cities[c].size) - (1 if before >= 0 else 0))
	cities[c].hp = city_max(c) / 2
	cities[c].busy = true
	for effect in card_effects(s):
		if effect.kind == "capture_varos":
			players[s].stock.varos = int(players[s].stock.varos) + int(effect.amount)
	_note("take", s, {"city": c, "from": before})
	if before >= 0 and owned(before).is_empty():
		players[before].alive = false
		units = units.filter(func(u: Dictionary) -> bool: return int(u.owner) != before)
		_reindex()
		_note("out", before, {})
	_check_over()

## The game ends when a human is out, someone holds every capital, or one seat is left.
func _check_over() -> void:
	if phase == "over":
		return
	var alive: Array = []
	for s in seats.size():
		if players[s].alive:
			alive.append(s)
	var capitals: Array = cities.filter(func(city: Dictionary) -> bool: return int(city.capital) >= 0)
	for s in alive:
		if capitals.all(func(city: Dictionary) -> bool: return int(city.owner) == s) or alive.size() == 1:
			_finish(s, "conquest")
			return
	if alive.all(func(o: int) -> bool: return not is_human(o)):
		_finish(_leader(), "out")

func _finish(best: int, how: String) -> void:
	winner = best
	won = best == 0
	ended_by = how
	phase = "over"
	offer.clear()

func _leader() -> int:
	var best := -1
	for s in seats.size():
		if players[s].alive and (best < 0 or score(s) > score(best)):
			best = s
	return best

# --- Turns -----------------------------------------------------------------------

func _end_seat() -> void:
	while phase != "over":
		seat += 1
		if seat >= seats.size():
			seat = 0
			turn += 1
			if turn > int(content().turns):
				turn = int(content().turns)
				_finish(_leader(), "score")
				return
			_roll_event()
		if not players[seat].alive:
			continue
		_begin_seat(seat)
		if is_human(seat):
			return
		_play_computer(seat)

func _play_computer(s: int) -> void:
	for step in AI_STEPS:
		if phase == "over":
			return
		var action: Dictionary = Ai.next(self, s, int(seats[s].ai))
		if action.get("a") == "end":
			return
		if not _apply(action).is_empty():
			return

func _begin_seat(s: int) -> void:
	var made := income(s)
	for key in made:
		players[s].stock[key] = int(players[s].stock[key]) + int(made[key])
	players[s].stock.varos = maxi(0, int(players[s].stock.varos) - rent(s))
	var heal := int(content().unit.heal_percent)
	for effect in card_effects(s):
		if effect.kind == "heal":
			heal += int(effect.percent)
	for u in army(s):
		var c := city_at(u.at)
		var percent := heal + (int(content().unit.home_heal_percent) if c >= 0 and int(cities[c].owner) == s else 0)
		for other in army(s):
			if other != u and "heal" in tags(other.id) and distance(other.at, u.at) == 1:
				percent += 15
				break
		u.hp = mini(int(u.max), int(u.hp) + int(u.max) * percent / 100)
		u.moved = false
		u.acted = false
		if int(u.pinned) > 0:
			u.moved = true
			u.pinned = 0
	for i in owned(s):
		cities[i].busy = false
		cities[i].hp = mini(city_max(i), int(cities[i].hp) + int(content().city.heal))

func _roll_event() -> void:
	event_id = ""
	if turn == 1:
		return
	var pool: Array = Canon.data().events.filter(func(entry: Dictionary) -> bool: return matters(entry))
	var total := 0
	for entry in pool:
		total += int(entry.weight)
	# Most turns are ordinary; a city event shows up about one turn in three.
	var pick := _roll(total * 3)
	for entry in pool:
		pick -= int(entry.weight)
		if pick < 0:
			event_id = str(entry.id)
			return

## Only city events that change something on the map come up.
static func matters(entry: Dictionary) -> bool:
	var list: Array = entry.modes.get("turnos", [])
	return not list.is_empty() and list.all(func(effect: Dictionary) -> bool:
		return (effect.kind == "scale" and effect.stat in ["move", "damage", "attack_speed"]) or (effect.kind == "add" and effect.stat == "range") or effect.kind in ["armor", "varos", "rent"])

func _note(kind: String, s: int, more: Dictionary) -> void:
	var entry := more.duplicate()
	entry.kind = kind
	entry.by = s
	entry.turn = turn
	log.append(entry)
	if log.size() > 60:
		log.pop_front()

# --- Results ---------------------------------------------------------------------

func score(s: int) -> int:
	var points: Dictionary = content().score
	var value := int(players[s].age) * int(points.age) + army(s).size() * int(points.unit)
	for i in owned(s):
		value += int(points.city) + int(points.size) * int(cities[i].size) + (int(points.capital) if int(cities[i].capital) >= 0 else 0)
	var stock := 0
	for key in RESOURCES:
		stock += int(players[s].stock[key])
	return value + stock / int(points.stock_per_point)

func recording() -> Dictionary:
	return {"mode": "turnos", "rules": rules(), "canon": Canon.data().canon_id, "seed": seed, "seats": seats.duplicate(true),
		"actions": actions.duplicate(true), "result": {"won": won, "winner": winner, "turn": turn, "score": score(0), "hash": state_hash()}}

func state_hash() -> String:
	var city_state: Array = cities.map(func(c: Dictionary) -> Array: return [c.at.x, c.at.y, c.owner, c.size, c.hp, c.busy])
	var unit_state: Array = units.map(func(u: Dictionary) -> Array: return [u.uid, u.owner, u.id, u.at.x, u.at.y, u.hp, u.max, u.moved, u.acted, u.pinned])
	return JSON.stringify([seed, rng, seats, players, terrain, city_state, unit_state, next_uid, turn, seat, phase, event_id, offer, winner, ended_by]).sha256_text()

## Rebuilds a recorded game and says whether its claimed result is true.
static func verify(record: Variant) -> Dictionary:
	if not record is Dictionary or record.get("rules") != rules() or record.get("canon") != Canon.data().canon_id:
		return {"ok": false, "reason": "version_mismatch"}
	if not (record.get("seed") is int or record.get("seed") is float) or not seats_valid(record.get("seats")) or not record.get("actions") is Array or record.actions.size() > MAX_ACTIONS or not record.get("result") is Dictionary:
		return {"ok": false, "reason": "recording_invalid"}
	var game = new(int(record.seed), record.seats)
	for i in record.actions.size():
		if not record.actions[i] is Dictionary or not game.act(record.actions[i]).is_empty():
			return {"ok": false, "reason": "illegal_action", "index": i}
	if game.phase != "over":
		return {"ok": false, "reason": "unfinished"}
	if game.state_hash() != record.result.get("hash") or game.score(0) != int(record.result.get("score", -1)):
		return {"ok": false, "reason": "result_mismatch"}
	return {"ok": true, "won": game.won, "score": game.score(0), "turn": game.turn}

## Checks one member's turn in a room: everything before replays, and the new moves are
## one whole turn by `seat` that hands over with "end" (or finishes the game).
static func check_turn(record: Variant) -> Dictionary:
	if not record is Dictionary or record.get("rules") != rules() or record.get("canon") != Canon.data().canon_id:
		return {"ok": false, "reason": "version_mismatch"}
	if not (record.get("seed") is int or record.get("seed") is float) or not seats_valid(record.get("seats")) or not record.get("done") is Array or not record.get("turn") is Array or record.turn.is_empty() or not (record.get("seat") is int or record.get("seat") is float) or record.done.size() + record.turn.size() > MAX_ACTIONS:
		return {"ok": false, "reason": "recording_invalid"}
	var game = new(int(record.seed), record.seats)
	for entry in record.done:
		if not entry is Dictionary or not game.act(entry).is_empty():
			return {"ok": false, "reason": "history_invalid"}
	if game.phase == "over":
		return {"ok": false, "reason": "room_over"}
	if game.seat != int(record.seat):
		return {"ok": false, "reason": "not_your_turn"}
	for i in record.turn.size():
		var entry: Variant = record.turn[i]
		if i > 0 and record.turn[i - 1].get("a") == "end":
			return {"ok": false, "reason": "turn_too_long", "index": i}
		if not entry is Dictionary or not game.act(entry).is_empty():
			return {"ok": false, "reason": "illegal_action", "index": i}
	if game.phase != "over" and record.turn[-1].get("a") != "end":
		return {"ok": false, "reason": "turn_unfinished"}
	return {"ok": true, "seat": game.seat, "turn": game.turn, "phase": game.phase, "winner": game.winner}
