extends RefCounted
## One street fight of Pleito de Vecindad. Whole numbers and a fixed 50 ms tick, so
## the same boards, event and seed always give the same fight on any machine.
##
## Positions are thousandths of a tile on a 7x6 street: the player holds rows 3-5,
## the rival rows 0-2. Every rule comes from the canon; nothing here names a unit.

const COLS := 7
const ROWS := 6
const TICK_MS := 50
const MAX_TICKS := 800
const RUSH_TICK := 500 # after 25 s everyone hits twice as hard, so fights always end
const TILE := 1000
const MIN_DAMAGE := 10
const PERSONAL_SPACE := 560

var fighters: Array[Dictionary] = []
var traits := [{}, {}]
var events: Array[Dictionary] = [] # what happened during the last tick, for the view
var tick := 0
var winner := -1 # 0 player, 1 rival, 2 nobody left
var opening_hold_ms := 0
var opening_slow := [{}, {}]
var rng := 1

## board: [{"id", "star", "col", "row", "boss"?}] with rows 0-5 in street coordinates.
func _init(player: Array, rival: Array, event_id: String, seed: int) -> void:
	rng = maxi(1, posmod(seed, 2147483647))
	var effects: Array = Canon.event(event_id).modes.pleito if not event_id.is_empty() else []
	for side in 2:
		var board: Array = player if side == 0 else rival
		traits[side] = count_traits(board)
		for unit in board:
			fighters.append(_enlist(unit, side, effects))
	for effect in effects:
		if effect.kind == "opening_hold":
			opening_hold_ms = int(effect.ms)
	for side in 2:
		for effect in _trait_effects(side):
			if effect.kind == "opening_slow":
				opening_slow[1 - side] = effect
	_take_shortcuts()

## Different archetypes of the same class or faction, which is what traits count.
static func count_traits(board: Array) -> Dictionary:
	var seen := {}
	var counts := {}
	for unit in board:
		if seen.has(unit.id):
			continue
		seen[unit.id] = true
		var who := Canon.archetype(unit.id)
		for group in [who["class"], who.faction]:
			counts[group] = int(counts.get(group, 0)) + 1
	return counts

static func star_scale(value: int, star: int) -> int:
	return value * int(Canon.data().star_percent[clampi(star, 1, 3) - 1]) / 100

func _trait_effects(side: int) -> Array:
	var out: Array = []
	for group in Canon.ids("traits"):
		if int(traits[side].get(group, 0)) >= int(Canon.trait_of(group).needs):
			out.append_array(Canon.trait_of(group).effects)
	return out

func _enlist(unit: Dictionary, side: int, event_effects: Array) -> Dictionary:
	var boss: Dictionary = Canon.boss(unit.boss) if unit.has("boss") else {}
	var who := Canon.archetype(unit.id)
	var f := {"uid": fighters.size(), "id": unit.id, "star": int(unit.star), "side": side, "boss": unit.get("boss", ""),
		"x": int(unit.col) * TILE + TILE / 2, "y": int(unit.row) * TILE + TILE / 2,
		"health": star_scale(int(who.stats.health), unit.star), "damage": star_scale(int(who.stats.damage), unit.star),
		"range": int(who.stats.range), "attack_ms": int(who.stats.attack_ms), "move": int(who.stats.move), "armor": int(who.stats.armor),
		"healing": 100, "ability": boss.ability if not boss.is_empty() else who.ability, "wait": 0, "stun": 0, "target": -1, "first": true, "alive": true, "timer": 0}
	if f.ability.id == "thick_skin":
		f.armor += int(f.ability.armor)
	if not boss.is_empty():
		f.health = f.health * int(boss.health_percent) / 100
		f.damage = f.damage * int(boss.damage_percent) / 100
	for effect in _trait_effects(side) + event_effects:
		if effect.has("target") and _matches(str(effect.target), who) and unit.id not in effect.get("except", []):
			match effect.kind:
				"armor": f.armor += int(effect.amount)
				"add": f[effect.stat] = maxi(1, int(f[effect.stat]) + int(effect.amount))
				"scale":
					if effect.stat == "attack_speed":
						f.attack_ms = maxi(TICK_MS, int(f.attack_ms) * 100 / int(effect.percent))
					else:
						f[effect.stat] = maxi(1, int(f[effect.stat]) * int(effect.percent) / 100)
	f.max = f.health
	# Stagger first blows a little so lines don't swing in lockstep.
	f.wait = _roll(8) * TICK_MS
	return f

static func _matches(target: String, who: Dictionary) -> bool:
	match target:
		"all": return true
		"ranged": return int(who.stats.range) >= 3
		"melee": return int(who.stats.range) < 3
	return target == "class:" + str(who["class"])

func _take_shortcuts() -> void:
	for f in fighters:
		if f.ability.id != "shortcut":
			continue
		var back: Dictionary = {}
		for other in fighters:
			if other.side != f.side and (back.is_empty() or (other.y < back.y if f.side == 0 else other.y > back.y)):
				back = other
		if not back.is_empty():
			f.x = clampi(int(back.x) + _roll(900) - 450, 300, COLS * TILE - 300)
			f.y = clampi(int(back.y) + (-800 if f.side == 0 else 800), 300, ROWS * TILE - 300)
			events.append({"kind": "ability", "uid": f.uid})

func step() -> void:
	if winner != -1:
		return
	if tick > 0:
		events.clear()
	tick += 1
	var hits: Array = [] # [from, to, amount], landed together at the end of the tick
	_side_timers()
	for f in fighters:
		if not f.alive:
			continue
		if f.stun > 0:
			f.stun -= TICK_MS
			continue
		if tick * TICK_MS <= opening_hold_ms:
			continue
		_boss_ability(f, hits)
		var target := _choose_target(f)
		if target.is_empty():
			continue
		var pace := 100
		if not opening_slow[f.side].is_empty() and tick * TICK_MS <= int(opening_slow[f.side].ms):
			pace = int(opening_slow[f.side].percent)
		if _distance(f, target) <= int(f.range) * TILE + 200:
			f.wait -= TICK_MS * pace / 100
			if f.wait <= 0:
				f.wait += int(f.attack_ms)
				_attack(f, target, hits)
		else:
			_walk(f, target, int(f.move) * pace / 100 * TICK_MS / 1000)
	_make_room()
	_land(hits)
	_check_end()

func run() -> int:
	while winner == -1:
		step()
	return winner

func _side_timers() -> void:
	for side in 2:
		if not fighters.any(func(f: Dictionary) -> bool: return f.alive and f.side == side):
			continue
		for effect in _trait_effects(side):
			if effect.kind == "periodic_stun" and tick * TICK_MS % int(effect.every_ms) == 0:
				var foes := fighters.filter(func(f: Dictionary) -> bool: return f.alive and f.side != side)
				if not foes.is_empty():
					var unlucky: Dictionary = foes[_roll(foes.size())]
					unlucky.stun = maxi(int(unlucky.stun), int(effect.ms))
					events.append({"kind": "stun", "uid": unlucky.uid, "by": "godin"})
			elif effect.kind == "regen" and tick % 20 == 0:
				for f in fighters:
					if f.alive and f.side == side:
						_heal(f, int(effect.per_second), false)

func _boss_ability(f: Dictionary, hits: Array) -> void:
	if f.boss.is_empty() or f.ability.id == "none":
		return
	f.timer += TICK_MS
	if f.timer < int(f.ability.every_ms):
		return
	f.timer = 0
	var foes := fighters.filter(func(o: Dictionary) -> bool: return o.alive and o.side != f.side)
	if foes.is_empty():
		return
	events.append({"kind": "ability", "uid": f.uid})
	if f.ability.id == "rent_due":
		for o in foes:
			hits.append([f, o, int(f.ability.damage)])
	elif f.ability.id == "demolition":
		# Drop it on whoever has the most company.
		var best: Dictionary = foes[0]
		var crowd := -1
		for o in foes:
			var near := foes.filter(func(p: Dictionary) -> bool: return _distance(o, p) <= int(f.ability.radius)).size()
			if near > crowd:
				crowd = near
				best = o
		events.append({"kind": "blast", "x": best.x, "y": best.y, "radius": f.ability.radius})
		for o in foes:
			if _distance(o, best) <= int(f.ability.radius):
				hits.append([f, o, int(f.ability.damage)])

func _choose_target(f: Dictionary) -> Dictionary:
	if f.target != -1 and fighters[f.target].alive:
		return fighters[f.target]
	var best: Dictionary = {}
	var score := 0
	for o in fighters:
		if not o.alive or o.side == f.side:
			continue
		var value: int = int(o.health) if f.ability.id == "hunt_weakest" else _distance(f, o)
		if best.is_empty() or value < score:
			best = o
			score = value
	f.target = best.uid if not best.is_empty() else -1
	return best

func _attack(f: Dictionary, target: Dictionary, hits: Array) -> void:
	var amount: int = f.damage
	for ally in fighters:
		if ally.alive and ally.side == f.side and ally.uid != f.uid and ally.ability.id == "live":
			amount = amount * int(ally.ability.percent) / 100
			break
	if tick >= RUSH_TICK:
		amount *= 2
	events.append({"kind": "attack", "uid": f.uid, "to": target.uid, "ranged": f.range >= 3})
	hits.append([f, target, amount])
	match f.ability.id:
		"opening_stun":
			if f.first:
				target.stun = maxi(int(target.stun), int(f.ability.ms))
				events.append({"kind": "ability", "uid": f.uid})
				events.append({"kind": "stun", "uid": target.uid, "by": f.id})
		"splash":
			for o in fighters:
				if o.alive and o.side != f.side and o.uid != target.uid and _distance(o, target) <= int(f.ability.radius):
					hits.append([f, o, amount * int(f.ability.percent) / 100])
		"brew":
			var hurt: Dictionary = {}
			for ally in fighters:
				if ally.alive and ally.side == f.side and (hurt.is_empty() or int(ally.health) * int(hurt.max) < int(hurt.health) * int(ally.max)):
					hurt = ally
			if not hurt.is_empty() and hurt.health < hurt.max:
				_heal(hurt, star_scale(int(f.ability.heal), f.star) * int(f.healing) / 100, true)
	f.first = false

func _heal(f: Dictionary, amount: int, show: bool) -> void:
	var before: int = f.health
	f.health = mini(int(f.max), int(f.health) + amount)
	if show and f.health > before:
		events.append({"kind": "heal", "uid": f.uid, "amount": f.health - before})

func _land(hits: Array) -> void:
	for hit in hits:
		var target: Dictionary = hit[1]
		if not target.alive:
			continue
		var amount := maxi(MIN_DAMAGE, int(hit[2]) - int(target.armor))
		target.health -= amount
		events.append({"kind": "hurt", "uid": target.uid, "amount": amount})
		if target.health <= 0:
			target.alive = false
			events.append({"kind": "fall", "uid": target.uid})
			for effect in _trait_effects(target.side):
				if effect.kind == "on_ally_fall_heal":
					for ally in fighters:
						if ally.alive and ally.side == target.side:
							_heal(ally, int(effect.amount), true)

func _walk(f: Dictionary, target: Dictionary, reach: int) -> void:
	var away := maxi(1, _distance(f, target))
	f.x += (int(target.x) - int(f.x)) * reach / away
	f.y += (int(target.y) - int(f.y)) * reach / away

func _make_room() -> void:
	for i in fighters.size():
		var a: Dictionary = fighters[i]
		if not a.alive:
			continue
		for j in range(i + 1, fighters.size()):
			var b: Dictionary = fighters[j]
			if not b.alive:
				continue
			var gap := _distance(a, b)
			if gap >= PERSONAL_SPACE:
				continue
			var push := (PERSONAL_SPACE - gap) / 2
			var dx: int = int(a.x) - int(b.x)
			var dy: int = int(a.y) - int(b.y)
			if gap == 0:
				dx = 1
				gap = 1
			a.x += dx * push / gap
			a.y += dy * push / gap
			b.x -= dx * push / gap
			b.y -= dy * push / gap
	for f in fighters:
		f.x = clampi(f.x, 300, COLS * TILE - 300)
		f.y = clampi(f.y, 300, ROWS * TILE - 300)

func _check_end() -> void:
	var left := [survivors(0), survivors(1)]
	if left[0] == 0 or left[1] == 0:
		winner = 2 if left[0] + left[1] == 0 else 0 if left[1] == 0 else 1
	elif tick >= MAX_TICKS:
		winner = 1

func survivors(side: int) -> int:
	return fighters.filter(func(f: Dictionary) -> bool: return f.alive and f.side == side).size()

static func _distance(a: Dictionary, b: Dictionary) -> int:
	return isqrt((int(a.x) - int(b.x)) * (int(a.x) - int(b.x)) + (int(a.y) - int(b.y)) * (int(a.y) - int(b.y)))

static func isqrt(value: int) -> int:
	if value < 2:
		return value
	var low := value
	var next := (low + 1) / 2
	while next < low:
		low = next
		next = (low + value / low) / 2
	return low

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)

func state_hash() -> String:
	var rows: Array = fighters.map(func(f: Dictionary) -> Array: return [f.uid, f.x, f.y, f.health, f.stun, f.wait, f.alive])
	return JSON.stringify([tick, winner, rng, rows]).sha256_text()
