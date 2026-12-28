extends RefCounted
## The computer in a duel. It plays by the same rules, sees the same street and gets the same
## Varos as you; the levels only change how fast it thinks and how well it answers. It is part
## of the match itself, so the host can replay a solo match without being told what it did.

const Duel = preload("res://pocket/bronca/duel.gd")

var side := 1
var level := 1
var rules: Dictionary
var rng := 1

func _init(match_seed: int, my_side: int, my_level: int) -> void:
	side = my_side
	level = my_level
	rules = Duel.content().bots[my_level]
	rng = posmod(match_seed * 31 + 7919 * (my_side + 1), 2147483646) + 1

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)

## Everything below is seen from this side's end of the street (own Cibeles at the bottom).
func think(duel: RefCounted) -> void:
	if duel.tick % int(rules.think) != 0 or duel.tick < 20 or _roll(100) < int(rules.skip):
		return
	var hand: Array = duel.hands[side].filter(func(id: String) -> bool: return int(Duel.card(id).cost) * 1000 <= duel.varos[side])
	if hand.is_empty():
		return
	var danger := [0, 0]
	var front := [{}, {}]
	var push := [0, 0]
	var tank := [{}, {}]
	for f in duel.people:
		var at := Duel.flip(Vector2i(f.x, f.y), side)
		var lane := 0 if at.x < Duel.W / 2 else 1
		var worth := int(Duel.card(f.id).cost) * 100 / int(Duel.card(f.id).count) * int(f.health) / int(f.max)
		if f.side == side:
			if at.y > 5500:
				danger[lane] -= worth
			push[lane] += worth
			if tank[lane].is_empty() or f.max > tank[lane].max:
				tank[lane] = f
		elif at.y > 5200:
			danger[lane] += worth
			if front[lane].is_empty() or at.y > Duel.flip(Vector2i(front[lane].x, front[lane].y), side).y:
				front[lane] = f
	var hot := 0 if danger[0] >= danger[1] else 1
	# The rough one lets the stands handle small trouble and answers the rest in kind.
	var bother: int = [150, 0, 250][level]
	if not front[hot].is_empty() and danger[hot] > bother:
		_defend(duel, hand, front[hot], hot)
		return
	if hand.has("quincena") and level > 0 and duel.payday[side] == 0:
		duel.act(side, "quincena", Duel.W / 2, Duel.H / 2)
		return
	var lane := _attack_lane(duel, push)
	if duel.varos[side] < int(rules.attack_at) and not (level > 0 and push[lane] >= 250 and duel.varos[side] >= (4000 if level == 2 else 5000)):
		return
	_attack(duel, hand, lane, tank[lane])

func _defend(duel: RefCounted, hand: Array, threat: Dictionary, lane: int) -> void:
	var at := Duel.flip(Vector2i(threat.x, threat.y), side)
	var crowd := 0
	for f in duel.people:
		if f.side != side and Duel._away(f.x, f.y, threat.x, threat.y) <= 1700:
			crowd += 1
	if hand.has("marcha") and crowd >= 3:
		_play(duel, "marcha", at)
		return
	var best := ""
	var most := -999
	for id in hand:
		if Duel.card(id).kind == "event":
			continue
		var value := _roll(40) - int(Duel.card(id).cost) * 6
		if rules.counter:
			value += _answer(id, threat, crowd)
		if value > most:
			most = value
			best = id
	if best.is_empty():
		return
	var ranged := int(Canon.archetype(best).stats.range) >= 3
	_play(duel, best, Vector2i(clampi(at.x + _roll(500) - 250, 400, Duel.W - 400), clampi(at.y + (2200 if ranged else 900), 7000, 12300)))

## Who is good against whom: groups against one big person, area damage against groups.
func _answer(id: String, threat: Dictionary, crowd: int) -> int:
	var role: String = Canon.archetype(id).role
	var big: bool = int(threat.max) >= 700
	if crowd >= 3:
		return 60 if role in ["splash", "siege"] else 0
	if big:
		return {"skirmisher": 45, "ranged": 40, "control": 35, "aura": 15}.get(role, 0)
	if int(threat.reach) >= 2000:
		return {"raider": 45, "finisher": 40, "skirmisher": 25}.get(role, 0)
	return {"tank": 25, "control": 25, "splash": 20, "ranged": 15}.get(role, 0)

func _attack_lane(duel: RefCounted, push: Array) -> int:
	if absi(push[0] - push[1]) >= 200:
		return 0 if push[0] > push[1] else 1
	if level == 0:
		return _roll(2)
	# The most battered stand; a fallen one means a clear road to Cibeles.
	var health := [0, 0]
	for stand in duel.stands:
		if stand.side != side and not stand.king:
			health[0 if Duel.flip(Vector2i(stand.x, stand.y), side).x < Duel.W / 2 else 1] = stand.health
	if level == 1:
		return _roll(2)
	return _roll(2) if health[0] == health[1] else 0 if health[0] < health[1] else 1

func _attack(duel: RefCounted, hand: Array, lane: int, lead: Dictionary) -> void:
	var best := ""
	var most := -999
	var led: bool = not lead.is_empty() and lead.max >= 600
	for id in hand:
		if Duel.card(id).kind == "event":
			continue
		var role: String = Canon.archetype(id).role
		var value := _roll(50)
		if level > 0:
			value += {"tank": 0 if led else 40, "siege": 60 if led else 25, "ranged": 30 if led else 0, "aura": 30 if led else 0, "healer": 30 if led else 0,
				"economy": 20, "raider": 10, "splash": 15}.get(role, 10) / (1 if level == 2 else 3)
		if value > most:
			most = value
			best = id
	if best.is_empty():
		return
	var x: int = Duel.LANES[lane] + _roll(600) - 300
	var y := 7300 + _roll(500)
	if best == "bicitaxista":
		y = 5600
	elif led:
		y = clampi(Duel.flip(Vector2i(lead.x, lead.y), side).y + 1300, 7000, 12000)
	elif level > 0 and int(Canon.archetype(best).stats.move) <= 1100 and Canon.archetype(best).role == "tank":
		y = 9000
	_play(duel, best, Vector2i(x, y))

func _play(duel: RefCounted, id: String, at: Vector2i) -> void:
	var there := Duel.flip(at, side)
	duel.act(side, id, there.x, there.y)
