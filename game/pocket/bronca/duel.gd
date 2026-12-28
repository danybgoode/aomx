extends RefCounted
## One street duel of Bronca en la Glorieta: two lanes, two stands and a Cibeles each side.
## Whole numbers and a fixed 100 ms tick, so the same seed, decks and plays always give the
## same match: on both phones, on the match host and in a replay.
##
## Positions are thousandths of a tile on an 8x13 street. Side 0 lives at the bottom.

const PATH := "res://content/bronca.v1.json"
const W := 8000
const H := 13000
const TICK_MS := 100
const SPACE := 520
const MIN_DAMAGE := 10
const BODY := 700 # a stand's half width: you hit its edge, not its middle
const LANES := [1700, 6300]

static var _content: Dictionary = {}
static var _cards: Dictionary = {}

var seed := 1
var decks: Array = [[], []]
var bot := -1 # level of the computer on side 1; -1 when a person plays it
var tick := 0
var winner := -1 # 0, 1, or 2 for a draw
var forfeit := -1 # the side that left
var rng := 1
var hands: Array = [[], []]
var queues: Array = [[], []]
var varos := [0, 0]
var payday := [0, 0] # ticks of quincena left
var people: Array[Dictionary] = []
var stands: Array[Dictionary] = [] # 0-2 are side 0 (left, right, Cibeles), 3-5 side 1
var zones: Array[Dictionary] = []
var events: Array[Dictionary] = [] # what happened in the last tick, for the view
var actions: Array = [] # [tick, side, card, x, y], people's plays only
var next_uid := 0
var brain: RefCounted

static func content() -> Dictionary:
	if _content.is_empty():
		_content = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		for entry in _content.cards:
			_cards[entry.id] = entry
	return _content

static func card(id: String) -> Dictionary:
	content()
	return _cards.get(id, {})

static func deck_ok(value: Variant) -> bool:
	if not value is Array or value.size() != int(content().deck_size):
		return false
	var seen := {}
	for id in value:
		if not id is String or card(id).is_empty() or seen.has(id):
			return false
		seen[id] = true
	return true

## Total length of a match, overtime included.
## The eight cards the computer brings to a match with this seed.
static func bot_deck(match_seed: int) -> Array:
	var ids: Array = content().cards.map(func(entry: Dictionary) -> String: return entry.id)
	var roll := posmod(match_seed * 17 + 101, 2147483646) + 1
	var out: Array = []
	while out.size() < 8:
		roll = roll * 48271 % 2147483647
		out.append(ids.pop_at(roll % ids.size()))
	return out

static func last_tick() -> int:
	return int(content().regular_ticks) + int(content().overtime_ticks)

func _init(match_seed: int, both_decks: Array, bot_level: int = -1) -> void:
	seed = match_seed
	rng = maxi(1, posmod(match_seed, 2147483647))
	bot = bot_level
	for side in 2:
		decks[side] = both_decks[side].duplicate()
		var pile: Array = both_decks[side].duplicate()
		for i in range(pile.size() - 1, 0, -1):
			var j := _roll(i + 1)
			var held = pile[i]
			pile[i] = pile[j]
			pile[j] = held
		hands[side] = pile.slice(0, int(content().hand))
		queues[side] = pile.slice(int(content().hand))
		varos[side] = int(content().varos.start)
		for spot in 3:
			var king := spot == 2
			var rules: Dictionary = content().cibeles if king else content().stand
			var at := flip(Vector2i(W / 2 if king else LANES[spot], 11900 if king else 10000), side)
			stands.append({"side": side, "king": king, "lane_x": 0 if at.x < W / 2 else 1, "x": at.x, "y": at.y, "health": int(rules.health), "max": int(rules.health),
				"damage": int(rules.damage), "range": int(rules.range), "attack_ms": int(rules.attack_ms), "wait": 0, "awake": not king, "target": -1})
	if bot >= 0:
		brain = load("res://pocket/bronca/bot.gd").new(match_seed, 1, bot)

## The street is the same from both ends: turn it half way round for side 1.
static func flip(at: Vector2i, side: int) -> Vector2i:
	return at if side == 0 else Vector2i(W - at.x, H - at.y)

func rushing() -> bool:
	return tick >= int(content().rush_ticks)

func overtime() -> bool:
	return tick >= int(content().regular_ticks)

func gain(side: int) -> int:
	var rate: int = content().varos.per_tick
	if rushing():
		rate = rate * int(content().varos.rush_percent) / 100
	if payday[side] > 0:
		var event := card("quincena")
		rate += int(event.varos) / (int(event.ms) / TICK_MS)
	return rate

## How many of the rival's buildings `side` has taken; Cibeles counts as all three.
func crowns(side: int) -> int:
	var count := 0
	for stand in stands:
		if stand.side != side and stand.health <= 0:
			if stand.king:
				return 3
			count += 1
	return count

## Why this card can't go there right now, or "" when it can.
func refuse(side: int, id: String, x: int, y: int) -> String:
	if winner != -1:
		return "over"
	if side < 0 or side > 1 or not hands[side].has(id):
		return "not_in_hand"
	var entry := card(id)
	if varos[side] < int(entry.cost) * 1000:
		return "varos"
	if x < 300 or y < 300 or x > W - 300 or y > H - 300:
		return "outside"
	if entry.kind == "event":
		return ""
	if Canon.archetype(id).ability.id == "shortcut":
		for stand in stands:
			if stand.side != side and stand.health > 0 and _away(x, y, stand.x, stand.y) < 1900:
				return "too_close"
		return ""
	var mine := flip(Vector2i(x, y), side)
	if mine.y >= 6900:
		return ""
	# A fallen stand opens its side of the avenue.
	var lane := 0 if x < W / 2 else 1
	for stand in stands:
		if stand.side != side and not stand.king and stand.lane_x == lane and stand.health <= 0 and mine.y >= 4600:
			return ""
	return "their_side"

func act(side: int, id: String, x: int, y: int) -> String:
	var why := refuse(side, id, x, y)
	if not why.is_empty():
		return why
	if side == 0 or bot < 0:
		actions.append([tick, side, id, x, y])
	var entry := card(id)
	varos[side] -= int(entry.cost) * 1000
	hands[side][hands[side].find(id)] = queues[side].pop_front()
	queues[side].append(id)
	if id == "marcha":
		zones.append({"side": side, "x": x, "y": y, "radius": int(entry.radius), "left": int(entry.ms) / TICK_MS})
		for foe in people:
			if foe.side != side and _away(x, y, foe.x, foe.y) <= int(entry.radius):
				_hurt(foe, int(entry.damage))
		for stand in stands:
			if stand.side != side and stand.health > 0 and _away(x, y, stand.x, stand.y) <= int(entry.radius) + BODY:
				_hurt_stand(stand, int(entry.structure_damage))
		events.append({"kind": "march", "side": side, "x": x, "y": y})
	elif id == "quincena":
		payday[side] += int(entry.ms) / TICK_MS
		events.append({"kind": "payday", "side": side})
	else:
		var count := int(entry.count)
		for i in count:
			# A group arrives in a row across the lane, mirrored for the far side.
			var shift := (i * 2 - count + 1) * 330 * (1 if side == 0 else -1)
			_arrive(side, id, clampi(x + shift, 300, W - 300), y)
	return ""

func _arrive(side: int, id: String, x: int, y: int) -> void:
	var who := Canon.archetype(id)
	var entry := card(id)
	var reach := int(who.stats.range)
	var f := {"uid": next_uid, "id": id, "side": side, "x": x, "y": y, "lane": 0 if x < W / 2 else 1,
		"health": int(who.stats.health) * int(entry.health) / 100, "damage": int(who.stats.damage) * int(entry.damage) / 100,
		"structure": int(entry.structure), "reach": 900 if reach == 1 else reach * 1000, "attack_ms": int(who.stats.attack_ms),
		"move": int(who.stats.move), "armor": int(who.stats.armor), "class": who["class"], "ability": who.ability,
		"wait": 0, "still": int(content().deploy_ms) / TICK_MS, "stun": 0, "target": -1, "at_stand": -1, "first": true, "age": 0}
	if f.ability.id == "thick_skin":
		f.armor += int(f.ability.armor)
	f.max = f.health
	next_uid += 1
	people.append(f)
	events.append({"kind": "arrive", "uid": f.uid})

## Plays one tick: the computer thinks, everybody acts, blows land together.
func step() -> void:
	if winner != -1:
		return
	if brain != null:
		brain.think(self)
	tick += 1
	for side in 2:
		varos[side] = mini(int(content().varos.max), int(varos[side]) + gain(side))
		payday[side] = maxi(0, payday[side] - 1)
	var hits: Array = []
	for f in people:
		_live(f, hits)
	for stand in stands:
		_guard(stand, hits)
	_make_room()
	for hit in hits:
		if hit[1]:
			_hurt_stand(hit[0], hit[2])
		elif hit[0].health > 0:
			_hurt(hit[0], hit[2])
	people = people.filter(func(f: Dictionary) -> bool: return f.health > 0)
	for zone in zones:
		zone.left -= 1
	zones = zones.filter(func(zone: Dictionary) -> bool: return zone.left > 0)
	_check_end()

## The view reads the events of a tick and then clears them.
func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out

func _live(f: Dictionary, hits: Array) -> void:
	f.age += 1
	if f.still > 0:
		f.still -= 1
		return
	if f.ability.id == "payday" and f.age % (int(card(f.id).pay_ms) / TICK_MS) == 0:
		varos[f.side] = mini(int(content().varos.max), int(varos[f.side]) + int(f.ability.varos) * 1000)
		events.append({"kind": "coin", "uid": f.uid})
	if f.stun > 0:
		f.stun -= TICK_MS
		return
	var pace := 100
	var angry := false
	for zone in zones:
		if _away(f.x, f.y, zone.x, zone.y) <= zone.radius:
			if zone.side != f.side:
				pace = int(card("marcha").slow_percent)
			elif f["class"] == "activista":
				angry = true
	f.wait = maxi(0, int(f.wait) - pace * TICK_MS / 100)
	var foe := _pick(f)
	if not foe.is_empty():
		f.target = foe.uid
		f.at_stand = -1
		if _away(f.x, f.y, foe.x, foe.y) <= f.reach:
			if f.wait <= 0:
				_strike(f, foe, angry, hits)
		else:
			_walk(f, foe.x, foe.y, pace)
		return
	f.target = -1
	var goal := _goal(f)
	f.at_stand = goal
	var stand: Dictionary = stands[goal]
	if _away(f.x, f.y, stand.x, stand.y) - BODY <= f.reach:
		if f.wait <= 0:
			f.wait += int(f.attack_ms)
			var amount := _power(f, angry) * int(f.structure) / 100
			hits.append([stand, true, amount])
			events.append({"kind": "attack", "uid": f.uid, "x": stand.x, "y": stand.y, "ranged": f.reach >= 2000})
			_brew(f)
	else:
		_walk(f, stand.x, stand.y, pace)

## Someone within sight, nearest first; the Repartidor looks for the weakest.
func _pick(f: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var score := 0
	var sight := maxi(int(content().sight), int(f.reach))
	for o in people:
		if o.side == f.side or o.health <= 0 or absi(o.x - f.x) > sight or absi(o.y - f.y) > sight:
			continue
		var away := _away(f.x, f.y, o.x, o.y)
		if away > sight:
			continue
		var value: int = o.health if f.ability.id == "hunt_weakest" else away
		if o.uid == f.target:
			value = value * 3 / 4 # don't change your mind every step
		if best.is_empty() or value < score:
			best = o
			score = value
	return best

## The stand in your lane, then Cibeles.
func _goal(f: Dictionary) -> int:
	for i in stands.size():
		var stand: Dictionary = stands[i]
		if stand.side != f.side and not stand.king and stand.lane_x == f.lane and stand.health > 0:
			return i
	return 5 if f.side == 0 else 2

func _power(f: Dictionary, angry: bool) -> int:
	var amount: int = f.damage
	for ally in people:
		if ally.side == f.side and ally.uid != f.uid and ally.ability.id == "live" and ally.health > 0 and _away(f.x, f.y, ally.x, ally.y) <= 3000:
			amount = amount * int(ally.ability.percent) / 100
			break
	return amount * 3 / 2 if angry else amount

func _strike(f: Dictionary, foe: Dictionary, angry: bool, hits: Array) -> void:
	f.wait += int(f.attack_ms)
	var amount := _power(f, angry)
	hits.append([foe, false, amount])
	events.append({"kind": "attack", "uid": f.uid, "x": foe.x, "y": foe.y, "ranged": f.reach >= 2000})
	if f.ability.id == "opening_stun" and f.first:
		foe.stun = maxi(int(foe.stun), int(f.ability.ms))
		events.append({"kind": "stun", "uid": foe.uid, "by": f.uid})
	elif f.ability.id == "splash":
		for o in people:
			if o.side != f.side and o.uid != foe.uid and _away(o.x, o.y, foe.x, foe.y) <= int(f.ability.radius):
				hits.append([o, false, amount * int(f.ability.percent) / 100])
	f.first = false
	_brew(f)

func _brew(f: Dictionary) -> void:
	if f.ability.id != "brew":
		return
	var hurt: Dictionary = {}
	for ally in people:
		if ally.side == f.side and ally.health > 0 and ally.health < ally.max and _away(f.x, f.y, ally.x, ally.y) <= 3500 and (hurt.is_empty() or int(ally.health) * int(hurt.max) < int(hurt.health) * int(ally.max)):
			hurt = ally
	if not hurt.is_empty():
		var before: int = hurt.health
		hurt.health = mini(int(hurt.max), before + int(f.ability.heal) * 3 / 2)
		events.append({"kind": "heal", "uid": hurt.uid, "amount": hurt.health - before})

func _walk(f: Dictionary, x: int, y: int, pace: int) -> void:
	var away := maxi(1, _away(f.x, f.y, x, y))
	var reach := int(f.move) * pace / 100 * TICK_MS / 1000
	f.x += (x - int(f.x)) * reach / away
	f.y += (y - int(f.y)) * reach / away

func _guard(stand: Dictionary, hits: Array) -> void:
	if stand.health <= 0 or not stand.awake:
		return
	stand.wait = maxi(0, int(stand.wait) - TICK_MS)
	var best: Dictionary = {}
	var score := 0
	for o in people:
		if o.side == stand.side or o.health <= 0:
			continue
		var away := _away(stand.x, stand.y, o.x, o.y)
		if away <= int(stand.range) and (best.is_empty() or away < score):
			best = o
			score = away
	stand.target = best.uid if not best.is_empty() else -1
	if not best.is_empty() and stand.wait <= 0:
		stand.wait += int(stand.attack_ms)
		hits.append([best, false, int(stand.damage)])
		events.append({"kind": "shot", "from_x": stand.x, "from_y": stand.y, "x": best.x, "y": best.y, "side": stand.side})

func _hurt(f: Dictionary, damage: int) -> void:
	var amount := maxi(MIN_DAMAGE, damage - int(f.armor))
	f.health -= amount
	events.append({"kind": "hurt", "uid": f.uid, "amount": amount, "x": f.x, "y": f.y})
	if f.health <= 0:
		events.append({"kind": "fall", "uid": f.uid, "id": f.id, "side": f.side, "x": f.x, "y": f.y})

func _hurt_stand(stand: Dictionary, damage: int) -> void:
	if stand.health <= 0:
		return
	stand.health = maxi(0, int(stand.health) - damage)
	if stand.king:
		stand.awake = true
	events.append({"kind": "stand_hurt", "side": stand.side, "x": stand.x, "y": stand.y, "amount": damage})
	if stand.health <= 0:
		events.append({"kind": "stand_fall", "side": stand.side, "king": stand.king, "x": stand.x, "y": stand.y})
		stands[2 if stand.side == 0 else 5].awake = true

func _make_room() -> void:
	for i in people.size():
		var a: Dictionary = people[i]
		for j in range(i + 1, people.size()):
			var b: Dictionary = people[j]
			var dx: int = a.x - b.x
			var dy: int = a.y - b.y
			if absi(dx) >= SPACE or absi(dy) >= SPACE:
				continue
			var gap := isqrt(dx * dx + dy * dy)
			if gap >= SPACE:
				continue
			if gap < 40:
				# On the same spot: step apart sideways, the same way seen from either end.
				dx = 40 if a.side == 0 else -40
				gap = 40
			var push := (SPACE - gap) / 2
			a.x += dx * push / gap
			a.y += dy * push / gap
			b.x -= dx * push / gap
			b.y -= dy * push / gap
	for f in people:
		f.x = clampi(f.x, 300, W - 300)
		f.y = clampi(f.y, 300, H - 300)

func _check_end() -> void:
	var mine := crowns(0)
	var theirs := crowns(1)
	if mine == 3 or theirs == 3:
		winner = 2 if mine == theirs else 0 if mine == 3 else 1
	elif overtime() and mine != theirs:
		winner = 0 if mine > theirs else 1
	elif tick >= last_tick():
		# Nobody broke anything in overtime: the most battered building loses.
		var left := [_worst(0), _worst(1)]
		winner = 2 if left[0] == left[1] else 0 if left[0] > left[1] else 1

func _worst(side: int) -> int:
	var low := 1000
	for stand in stands:
		if stand.side == side and stand.health > 0:
			low = mini(low, int(stand.health) * 1000 / int(stand.max))
	return low

## Someone left for good: the other side wins where it stands.
func give_up(side: int) -> void:
	if winner == -1:
		forfeit = side
		winner = 1 - side

## What the match was worth to `side`, for the leaderboard.
func score(side: int) -> int:
	var health := 0
	for stand in stands:
		if stand.side == side:
			health += int(stand.health) * 100 / int(stand.max)
	var total := crowns(side) * 100 + health / 3
	if winner == side:
		total += 300 + (last_tick() - tick) / 10
	elif winner == 2:
		total += 100
	return total

func recording() -> Dictionary:
	return {"mode": "bronca", "rules": content().rules, "canon": Canon.data().canon_id, "seed": seed, "decks": decks.duplicate(true), "bot": bot,
		"actions": actions.duplicate(true), "forfeit": forfeit, "ticks": tick, "result": {"winner": winner, "score": score(0), "hash": state_hash()}}

static func _count(value: Variant, least: int, most: int) -> bool:
	return (value is int or value is float) and float(value) == floorf(float(value)) and value >= least and value <= most

## Empty when a recording is well formed.
static func problem(record: Dictionary) -> String:
	if record.get("rules") != content().rules or record.get("canon") != Canon.data().canon_id:
		return "version"
	if not _count(record.get("seed"), 1, 2147483646) or not _count(record.get("bot"), -1, content().bots.size() - 1) or not _count(record.get("ticks"), 0, last_tick()) or not _count(record.get("forfeit", -1), -1, 1):
		return "recording_invalid"
	if not record.get("decks") is Array or record.decks.size() != 2 or not deck_ok(record.decks[0]) or not deck_ok(record.decks[1]):
		return "deck_invalid"
	if not record.get("actions") is Array or record.actions.size() > 1200:
		return "recording_invalid"
	var last := 0
	for entry in record.actions:
		if not entry is Array or entry.size() != 5 or not _count(entry[0], last, last_tick()) or not _count(entry[1], 0, 1) or not entry[2] is String or not _count(entry[3], 0, W) or not _count(entry[4], 0, H):
			return "recording_invalid"
		if int(record.bot) >= 0 and int(entry[1]) != 0:
			return "recording_invalid"
		last = int(entry[0])
	return ""

## Rebuilds a duel up to its recorded end. Plays the rules refuse change nothing.
static func replay(record: Dictionary) -> RefCounted:
	var duel = load("res://pocket/bronca/duel.gd").new(int(record.seed), record.decks, int(record.bot))
	var at := 0
	while duel.winner == -1 and duel.tick < int(record.ticks):
		while at < record.actions.size() and int(record.actions[at][0]) == duel.tick:
			var entry: Array = record.actions[at]
			duel.act(int(entry[1]), entry[2], int(entry[3]), int(entry[4]))
			at += 1
		duel.step()
		duel.events.clear()
	if duel.winner == -1 and int(record.get("forfeit", -1)) >= 0:
		duel.give_up(int(record.forfeit))
	return duel

## A finished solo match, checked for the leaderboard.
static func verify(record: Dictionary) -> Dictionary:
	var why := problem(record)
	if why.is_empty() and (int(record.bot) < 0 or int(record.get("forfeit", -1)) >= 0 or not record.get("result") is Dictionary):
		why = "recording_invalid"
	if not why.is_empty():
		return {"ok": false, "reason": why}
	# The computer's cards come from the seed, so nobody can hand it eight weak ones.
	if record.decks[1] != bot_deck(int(record.seed)):
		return {"ok": false, "reason": "deck_invalid"}
	var duel := replay(record)
	# A solo recording only holds plays that happened: padding it can't pass off one match as two.
	if duel.actions.size() != record.actions.size():
		return {"ok": false, "reason": "illegal_action"}
	if duel.winner == -1 or duel.tick != int(record.ticks):
		return {"ok": false, "reason": "unfinished"}
	if int(record.result.get("winner", -9)) != duel.winner or int(record.result.get("score", -1)) != duel.score(0) or str(record.result.get("hash", "")) != duel.state_hash():
		return {"ok": false, "reason": "result_mismatch"}
	return {"ok": true, "won": duel.winner == 0, "score": duel.score(0), "crowns": [duel.crowns(0), duel.crowns(1)]}

## A live match between two people: the host has every play and asks where it stands.
static func settle(record: Dictionary) -> Dictionary:
	var why := problem(record)
	if not why.is_empty() or int(record.bot) >= 0:
		return {"ok": false, "reason": why if not why.is_empty() else "recording_invalid"}
	var duel := replay(record)
	return {"ok": true, "over": duel.winner != -1, "winner": duel.winner, "ticks": duel.tick, "scores": [duel.score(0), duel.score(1)],
		"crowns": [duel.crowns(0), duel.crowns(1)], "hash": duel.state_hash(), "left": duel.forfeit}

func state_hash() -> String:
	var rows: Array = people.map(func(f: Dictionary) -> Array: return [f.uid, f.x, f.y, f.health, f.stun, f.wait])
	var walls: Array = stands.map(func(stand: Dictionary) -> int: return stand.health)
	return JSON.stringify([tick, winner, rng, varos, hands, rows, walls]).sha256_text()

static func _away(ax: int, ay: int, bx: int, by: int) -> int:
	return isqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by))

static func isqrt(value: int) -> int:
	var root := int(sqrt(float(value)))
	while root * root > value:
		root -= 1
	while (root + 1) * (root + 1) <= value:
		root += 1
	return root

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)
