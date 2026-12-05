extends RefCounted
## The computer rivals of La Roma en 30 Turnos. next() looks at the game and returns
## one legal move for a seat, or {"a": "end"}. It never reads the dice, so it plays the
## same way on every machine. The test bot plays the human seat with it too.
##
## Levels: 0 Learner takes its time and only fights free colonias early; 1 Standard
## grows, ages up on a schedule and comes for you; 2 Challenger also trades toward
## the next age, focuses its hits and picks its cards.

const CARD_TASTE := [3, 5, 4, 1, 0, 2] # which age-up cards the Challenger likes, best first
const AGE_BY := [0, 7, 14, 21] # the turn a Standard rival wants to reach each age by
const RESOURCES := ["comida", "materiales", "varos", "terrenos"]

static func next(g: RefCounted, s: int, level: int) -> Dictionary:
	if g.phase == "card":
		return {"a": "card", "i": _card(g, level)}
	if _should_age(g, s, level):
		return {"a": "age"}
	if level >= 2:
		var swap := _trade(g, s)
		if not swap.is_empty():
			return swap
	if g.faction(s) == "regios" and level >= 1:
		for c in g.cities.size():
			if g.can_buy(c).is_empty():
				return {"a": "buy", "city": c}
	var uids: Array = g.army(s).map(func(u: Dictionary) -> int: return int(u.uid))
	for uid in uids:
		var i: int = g.unit_by_uid(uid)
		if i < 0:
			continue
		var hits: Array = g.targets(i)
		if not hits.is_empty():
			var at: Vector2i = _pick_target(g, i, hits, level)
			return {"a": "attack", "u": uid, "to": [at.x, at.y]}
		if not bool(g.units[i].moved):
			var to: Vector2i = _step(g, i, s, level)
			if to != g.units[i].at:
				return {"a": "move", "u": uid, "to": [to.x, to.y]}
	for c in g.owned(s):
		if bool(g.cities[c].busy):
			continue
		var order := _city_order(g, s, c, level)
		if not order.is_empty():
			return order
	return {"a": "end"}

static func _card(g: RefCounted, level: int) -> int:
	if level < 2:
		return 0
	for want in CARD_TASTE:
		var k: int = g.offer.find(want)
		if k >= 0:
			return k
	return 0

static func _should_age(g: RefCounted, s: int, level: int) -> bool:
	var cost: Dictionary = g.age_cost(s)
	if cost.is_empty() or not g.affordable(s, cost):
		return false
	return level > 0 or g.turn >= 10

## Behind schedule for the next age: keep the stock for it instead of growing.
static func _saving(g: RefCounted, s: int, level: int) -> bool:
	var next := int(g.players[s].age) + 1
	if level == 0 or next >= AGE_BY.size():
		return false
	return g.turn >= AGE_BY[next] - 1

## One trade toward the next age, from whatever is piled up beyond it.
static func _trade(g: RefCounted, s: int) -> Dictionary:
	var need: Dictionary = g.age_cost(s)
	if need.is_empty():
		return {}
	var stock: Dictionary = g.players[s].stock
	var rate: int = g.trade_rate(s)
	for want in RESOURCES:
		if int(stock[want]) >= int(need.get(want, 0)):
			continue
		for give in RESOURCES:
			if give != want and int(stock[give]) - int(need.get(give, 0)) >= rate:
				return {"a": "trade", "give": give, "get": want, "n": 1}
	return {}

static func _pick_target(g: RefCounted, i: int, hits: Array, level: int) -> Vector2i:
	if level == 0:
		return hits[0]
	var me: Dictionary = g.units[i]
	var best: Vector2i = hits[0]
	var best_value := 1 << 30
	for at in hits:
		var other: int = g.unit_at(at)
		var value: int
		if other >= 0:
			var hp := int(g.units[other].hp)
			value = hp
			if level >= 2 and hp <= g.strike(me) - g.armor(g.units[other]):
				value -= 1000 # a sure knockout first
		else:
			value = int(g.cities[g.city_at(at)].hp) + (0 if level >= 2 else 200)
		if value < best_value:
			best_value = value
			best = at
	return best

## Where this person should head, and the hex on the way they can reach this turn.
static func _step(g: RefCounted, i: int, s: int, level: int) -> Vector2i:
	var me: Dictionary = g.units[i]
	var here: Vector2i = me.at
	# Someone holds the capital while rivals are close.
	var home: int = g.city_at(here)
	if level >= 1 and home >= 0 and int(g.cities[home].capital) == s and _enemy_near(g, s, here, 3):
		return here
	var goal := _goal(g, s, here, level)
	if goal == Vector2i(-1, -1):
		return here
	var far: Dictionary = g._flood(goal)
	var ranged: bool = "ranged" in g.tags(me.id)
	var options: Array = g.moves(i).keys()
	options.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return g.index(a) < g.index(b))
	var best := here
	var best_value: int = _value(g, far, here, goal, ranged)
	for at in options:
		var value: int = _value(g, far, at, goal, ranged)
		if value < best_value:
			best_value = value
			best = at
	return best

static func _value(g: RefCounted, far: Dictionary, at: Vector2i, goal: Vector2i, ranged: bool) -> int:
	var d := int(far.get(at, 999))
	if ranged and g.distance(at, goal) == 2:
		return -1
	if d == 0:
		var c: int = g.city_at(at)
		# Walk into a colonia only once it has fallen.
		return -2 if c >= 0 and int(g.cities[c].hp) <= 0 else d
	return d

static func _goal(g: RefCounted, s: int, from: Vector2i, level: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_value := 1 << 30
	for c in g.cities.size():
		var city: Dictionary = g.cities[c]
		var owner := int(city.owner)
		if owner == s:
			continue
		if level == 0 and owner >= 0 and g.turn < 12:
			continue
		# Free colonias first; a rival's only once the nearby free ones are gone.
		var value: int = g.distance(from, city.at) * 10 + (0 if owner < 0 else 45)
		if value < best_value:
			best_value = value
			best = city.at
	if level >= 1:
		for u in g.units:
			if int(u.owner) != s and g.distance(from, u.at) <= 3:
				var value: int = g.distance(from, u.at) * 10 - 5
				if value < best_value:
					best_value = value
					best = u.at
	return best

static func _enemy_near(g: RefCounted, s: int, at: Vector2i, within: int) -> bool:
	return g.units.any(func(u: Dictionary) -> bool: return int(u.owner) != s and g.distance(u.at, at) <= within)

static func _city_order(g: RefCounted, s: int, c: int, level: int) -> Dictionary:
	var count: int = g.army(s).size()
	var wanted: int = [1 + g.turn / 8, 2 + g.turn / 5, 2 + g.turn / 5][level]
	var threat := _enemy_near(g, s, g.cities[c].at, 2)
	var saving := _saving(g, s, level)
	if threat or (count < wanted and (not saving or count < 2)):
		var id := _hire(g, s, c, level)
		if not id.is_empty():
			return {"a": "recruit", "city": c, "id": id}
	var target: int = [3, 4, 4][level]
	if not saving and int(g.cities[c].size) < target and g.affordable(s, g.grow_cost(c)):
		return {"a": "grow", "city": c}
	return {}

static func _hire(g: RefCounted, s: int, c: int, level: int) -> String:
	var open: Array = []
	for id in Canon.ids("archetypes"):
		if g.can_recruit(c, id).is_empty():
			open.append(id)
	if open.is_empty():
		return ""
	if level == 0:
		open.sort_custom(func(a: String, b: String) -> bool: return int(Canon.archetype(a).cost) < int(Canon.archetype(b).cost))
		return open[(g.turn + c) % mini(3, open.size())]
	var ranged: int = g.army(s).filter(func(u: Dictionary) -> bool: return "ranged" in g.tags(u.id)).size()
	var want_ranged: bool = ranged * 2 < g.army(s).size()
	var best := ""
	var best_value := -1
	for id in open:
		var value := int(Canon.archetype(id).cost) * 10
		if ("ranged" in g.tags(id)) == want_ranged:
			value += 15
		if level >= 2 and str(Canon.archetype(id).faction) == g.faction(s):
			value += 5
		if value > best_value:
			best_value = value
			best = id
	return best
