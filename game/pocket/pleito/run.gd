extends RefCounted
## A whole Pleito de Vecindad run: market, bench, street, economy and six rounds.
##
## Every change goes through act(), which records it. The same seed and the same
## actions rebuild the same run anywhere, which is how results get checked.

const Battle = preload("res://pocket/pleito/battle.gd")
const RULES_VERSION := "pleito-1"
const ROUNDS := 6
const BENCH := 6
const SHOP := 5
const START_LIVES := 10
const START_VAROS := 6
const BASE_INCOME := 5
const MAX_ACTIONS := 1200
const COST_WEIGHT := {1: 5, 2: 4, 3: 2, 4: 1}
const SELL_STAR := {1: 1, 2: 3, 3: 9}
# Preset rivals by round: [archetype, star, col, row]. One is picked per run and round.
const RIVALS := [
	[[["foraneo", 1, 3, 2], ["bicitaxista", 1, 1, 1]], [["ciclista", 1, 2, 2], ["foraneo", 1, 4, 2]], [["repartidor", 1, 3, 2], ["ciclista", 1, 5, 2]]],
	[[["foraneo", 1, 2, 2], ["asambleista", 1, 4, 2], ["taquero", 1, 3, 1]], [["foraneo", 1, 3, 2], ["godin", 1, 2, 0], ["godin", 1, 4, 0]], [["ciclista", 1, 1, 2], ["asambleista", 1, 3, 2], ["barista", 1, 3, 0]]],
	[[["asambleista", 1, 2, 2], ["ciclista", 1, 4, 2], ["foraneo", 2, 3, 2], ["godin", 1, 3, 0]], [["taquero", 1, 2, 2], ["foraneo", 1, 4, 2], ["repartidor", 1, 5, 1], ["barista", 2, 3, 0]], [["mirrey", 1, 3, 2], ["godin", 1, 2, 0], ["godin", 1, 4, 0], ["ciclista", 1, 1, 2]]],
	[[["mirrey", 1, 3, 2, "casero"], ["contadora", 1, 2, 0], ["godin", 1, 4, 0], ["ciclista", 1, 5, 2]]],
	[[["barista", 1, 3, 0], ["influencer", 1, 5, 0], ["bicitaxista", 2, 1, 1], ["taquero", 2, 3, 2], ["godin", 2, 2, 0], ["foraneo", 2, 4, 2]], [["mirrey", 2, 3, 2], ["asambleista", 2, 2, 2], ["ciclista", 2, 5, 2], ["contadora", 1, 3, 0], ["godin", 2, 4, 0], ["barista", 1, 1, 0]]],
	[[["broker", 2, 3, 1, "desarrollador"], ["mirrey", 2, 2, 2], ["mirrey", 1, 4, 2], ["influencer", 1, 5, 0], ["godin", 1, 1, 0], ["barista", 1, 6, 1]]]
]

var seed := 1
var rng := 1
var round := 1
var lives := START_LIVES
var varos := START_VAROS
var wins := 0
var bench: Array = []
var street: Dictionary = {} # "col,row" -> {"id", "star"}
var shop: Array = []
var event_id := ""
var free_rerolls := 0
var rival: Dictionary = {}
var ghosts: Dictionary = {} # round -> {"name", "board"} from the server, part of the recording
## Archetypes the player's apartment hasn't met yet; they never come to the market.
## Part of the recording. Only people the canon unlocks after the first age can be locked.
var locked: Array = []
var phase := "shop" # shop, report, over
var won := false
var report: Dictionary = {}
var actions: Array = []
var battle_boards: Array = []
var last_events: Array = []

func _init(run_seed: int, rival_ghosts: Dictionary = {}, locked_ids: Array = []) -> void:
	seed = maxi(1, posmod(run_seed, 2147483647))
	rng = seed
	ghosts = rival_ghosts.duplicate(true)
	locked = locked_ids.duplicate()
	locked.sort()
	bench.resize(BENCH)
	_open_round()

func age() -> Dictionary:
	for entry in Canon.data().ages:
		if entry.rounds.any(func(value: Variant) -> bool: return int(value) == round):
			return entry
	return Canon.data().ages[-1]

func street_cap() -> int:
	return mini(2 + round, 7)

func rent() -> int:
	var due := int(age().rent)
	for effect in Canon.event(event_id).modes.pleito:
		if effect.kind == "rent":
			due += int(effect.amount)
	return due

func reroll_cost() -> int:
	return 0 if free_rerolls > 0 else 1

func board() -> Array:
	var units: Array = []
	var cells: Array = street.keys()
	cells.sort()
	for cell in cells:
		var at: PackedStringArray = cell.split(",")
		units.append({"id": street[cell].id, "star": street[cell].star, "col": int(at[0]), "row": int(at[1])})
	return units

func traits() -> Dictionary:
	return Battle.count_traits(board())

## Actions: {"a": "buy", "i"}, {"a": "move", "from", "to"}, {"a": "sell", "at"},
## {"a": "reroll"}, {"a": "fight"}, {"a": "next"}. Places are "b0".."b5" on the bench
## and "col,row" on the street. Returns "" or why not.
func act(action: Dictionary) -> String:
	if actions.size() >= MAX_ACTIONS:
		return "Too many moves in one run."
	var problem := _apply(action)
	if problem.is_empty():
		actions.append(action.duplicate(true))
	return problem

func _apply(action: Dictionary) -> String:
	var kind := str(action.get("a", ""))
	if phase == "over":
		return "This run is over."
	if kind == "next":
		if phase != "report":
			return "Fight first."
		varos = maxi(0, varos + int(report.total))
		round += 1
		phase = "shop"
		_open_round()
		return ""
	if phase != "shop":
		return "Wait for the next round."
	match kind:
		"buy": return _buy(int(action.get("i", -1)))
		"move": return _move(str(action.get("from", "")), str(action.get("to", "")))
		"sell": return _sell(str(action.get("at", "")))
		"reroll":
			if varos < reroll_cost():
				return "You need 1 Varo to change the stalls."
			varos -= reroll_cost()
			free_rerolls = maxi(0, free_rerolls - 1)
			_fill_shop()
			return ""
		"fight":
			if street.is_empty():
				return "Put at least one person on the street."
			_fight()
			return ""
	return "Unknown move."

func at(place: String) -> Dictionary:
	if place.begins_with("b"):
		var slot := int(place.trim_prefix("b"))
		return bench[slot] if slot >= 0 and slot < BENCH and bench[slot] != null else {}
	return street.get(place, {})

func _put(place: String, unit: Variant) -> void:
	if place.begins_with("b"):
		bench[int(place.trim_prefix("b"))] = unit
	elif unit == null:
		street.erase(place)
	else:
		street[place] = unit

static func is_place(place: String) -> bool:
	if place.length() == 2 and place.begins_with("b"):
		return place[1].is_valid_int() and int(place[1]) < BENCH
	var parts := place.split(",")
	return parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int() and place == "%d,%d" % [int(parts[0]), int(parts[1])] and int(parts[0]) >= 0 and int(parts[0]) < Battle.COLS and int(parts[1]) >= 3 and int(parts[1]) < Battle.ROWS

func _buy(index: int) -> String:
	if index < 0 or index >= shop.size() or str(shop[index]).is_empty():
		return "That stall is empty."
	var id: String = shop[index]
	var cost := int(Canon.archetype(id).cost)
	if varos < cost:
		return "Not enough Varos. Save up or sell someone."
	var free := bench.find(null)
	if free == -1 and _places_with(id, 1).size() < 2:
		return "The bench is full. Place or sell someone."
	varos -= cost
	shop[index] = ""
	if free == -1:
		# A third copy merges on the spot, so it never needs the empty seat.
		var twins := _places_with(id, 1)
		_put(twins[0], {"id": id, "star": 2})
		_put(twins[1], null)
		_merge(id, 2)
	else:
		bench[free] = {"id": id, "star": 1}
		_merge(id, 1)
	return ""

func _places_with(id: String, star: int) -> Array[String]:
	var found: Array[String] = []
	var cells: Array = street.keys()
	cells.sort()
	for cell in cells:
		if street[cell].id == id and street[cell].star == star:
			found.append(cell)
	for slot in BENCH:
		if bench[slot] != null and bench[slot].id == id and bench[slot].star == star:
			found.append("b%d" % slot)
	return found

func _merge(id: String, star: int) -> void:
	if star >= 3:
		return
	var copies := _places_with(id, star)
	if copies.size() < 3:
		return
	for place in copies.slice(0, 3):
		_put(place, null)
	_put(copies[0], {"id": id, "star": star + 1})
	last_events.append({"kind": "merge", "id": id, "star": star + 1, "at": copies[0]})
	_merge(id, star + 1)

func _move(from: String, to: String) -> String:
	if not is_place(from) or not is_place(to) or from == to or at(from).is_empty():
		return "Pick someone first."
	var mover := at(from)
	var other := at(to)
	if not to.begins_with("b") and from.begins_with("b") and other.is_empty() and street.size() >= street_cap():
		return "The street is full this round."
	_put(from, null)
	_put(to, mover)
	if not other.is_empty():
		_put(from, other)
	return ""

func _sell(place: String) -> String:
	if not is_place(place) or at(place).is_empty():
		return "Pick someone to sell."
	varos += sell_value(at(place))
	_put(place, null)
	return ""

static func sell_value(unit: Dictionary) -> int:
	return int(Canon.archetype(unit.id).cost) * int(SELL_STAR[int(unit.star)])

func _open_round() -> void:
	last_events.clear()
	report = {}
	var total := 0
	for entry in Canon.data().events:
		total += int(entry.weight)
	var pick := _roll(total)
	for entry in Canon.data().events:
		pick -= int(entry.weight)
		if pick < 0:
			event_id = entry.id
			break
	free_rerolls = 0
	for effect in Canon.event(event_id).modes.pleito:
		if effect.kind == "varos":
			varos += int(effect.amount)
		elif effect.kind == "free_reroll":
			free_rerolls += int(effect.amount)
	_choose_rival()
	_fill_shop()

func _choose_rival() -> void:
	var options: Array = RIVALS[round - 1]
	var lineup: Array = options[_roll(options.size())]
	var names: Array[String] = Canon.ids("rivals")
	# One name per round without repeats: step through the list from a seeded start.
	var name_id: String = names[posmod(seed + round * 7, names.size())]
	var units: Array = []
	var boss := ""
	for row in lineup:
		var unit := {"id": row[0], "star": row[1], "col": row[2], "row": row[3]}
		if row.size() > 4:
			unit.boss = row[4]
			boss = row[4]
		units.append(unit)
	rival = {"name": str(Canon.boss(boss).name if not boss.is_empty() else Canon.rival(name_id).name), "boss": boss, "board": units, "ghost": false}
	if boss.is_empty() and ghosts.has(str(round)):
		var ghost: Dictionary = ghosts[str(round)]
		rival = {"name": str(ghost.name), "boss": "", "ghost": true, "board": ghost.board.map(func(unit: Dictionary) -> Dictionary:
			# A neighbour's board faces us from the other side of the street.
			return {"id": unit.id, "star": int(unit.star), "col": Battle.COLS - 1 - int(unit.col), "row": Battle.ROWS - 1 - int(unit.row)})}

func _fill_shop() -> void:
	var pool: Array = []
	for who in Canon.data().archetypes:
		if int(who.cost) <= int(age().max_cost) and who.id not in locked:
			for i in int(COST_WEIGHT[int(who.cost)]):
				pool.append(who.id)
	shop.clear()
	for i in SHOP:
		shop.append(pool[_roll(pool.size())])

func battle_seed() -> int:
	return posmod(seed * 31 + round * 7919, 2147483646) + 1

func make_battle() -> RefCounted:
	return Battle.new(board(), rival.board, event_id, battle_seed())

func _fight() -> void:
	# What each round looked like, for ghosts and the shared run page. Not part of the state hash.
	battle_boards.append({"round": round, "board": board(), "event": event_id,
		"rival": {"name": rival.name, "boss": rival.boss, "ghost": rival.ghost, "board": rival.board}})
	var battle := make_battle()
	var victory: bool = battle.run() == 0
	battle_boards[-1].won = victory
	var standing: int = battle.survivors(1)
	var lost := 0 if victory else mini(6, 1 + standing)
	lives -= lost
	if victory:
		wins += 1
	var rows: Array = []
	if lives > 0 and round < ROUNDS:
		rows.append(["Base pay", BASE_INCOME])
		if victory:
			rows.append(["You won the round", 1])
		var saved := mini(2, varos / 5)
		if saved > 0:
			rows.append(["Tanda: 1 for every 5 saved", saved])
		var payday := 0
		for unit in street.values():
			var ability: Dictionary = Canon.archetype(unit.id).ability
			if ability.id == "payday":
				payday += int(ability.varos) * int(unit.star)
		if payday > 0:
			rows.append(["Contadora's payday", payday])
		for group in traits():
			if victory and int(traits()[group]) >= int(Canon.trait_of(group).needs):
				for effect in Canon.trait_of(group).effects:
					if effect.kind == "win_varos":
						rows.append(["Mirreyes put it on the card", int(effect.varos)])
		# Rent belongs to the age you are walking into.
		var due := _next_rent()
		if due > 0:
			rows.append(["Rent", -due])
	report = {"won": victory, "lost": lost, "standing": standing, "ticks": battle.tick, "rows": rows,
		"total": rows.reduce(func(sum: int, row: Array) -> int: return sum + int(row[1]), 0)}
	if lives <= 0 or round == ROUNDS:
		lives = maxi(0, lives)
		won = lives > 0 and victory
		phase = "over"
	else:
		phase = "report"

func _next_rent() -> int:
	var due := rent()
	for entry in Canon.data().ages:
		if entry.rounds.any(func(value: Variant) -> bool: return int(value) == round + 1):
			due = maxi(due, int(entry.rent) + due - int(age().rent))
	return due

func score() -> int:
	return wins * 100 + lives * 20 + varos + (300 if won else 0)

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)

func recording() -> Dictionary:
	var out := {"mode": "pleito", "rules": RULES_VERSION, "canon": Canon.data().canon_id, "seed": seed, "ghosts": ghosts.duplicate(true),
		"actions": actions.duplicate(true), "result": {"won": won, "round": round, "score": score(), "hash": state_hash()}}
	if not locked.is_empty():
		out.locked = locked.duplicate()
	return out

func state_hash() -> String:
	return JSON.stringify([seed, rng, round, lives, varos, wins, phase, won, bench, board(), shop, event_id]).sha256_text()

## Rebuilds a recorded run and says whether its claimed result is true.
static func verify(record: Variant) -> Dictionary:
	if not record is Dictionary or record.get("rules") != RULES_VERSION or record.get("canon") != Canon.data().canon_id:
		return {"ok": false, "reason": "version_mismatch"}
	if not (record.get("seed") is int or record.get("seed") is float) or not record.get("actions") is Array or record.actions.size() > MAX_ACTIONS or not record.get("ghosts") is Dictionary or not record.get("result") is Dictionary:
		return {"ok": false, "reason": "recording_invalid"}
	var ghost_problem := check_ghosts(record.ghosts)
	if not ghost_problem.is_empty():
		return {"ok": false, "reason": ghost_problem}
	var locked_ids: Variant = record.get("locked", [])
	if not check_locked(locked_ids):
		return {"ok": false, "reason": "recording_invalid"}
	var run = new(int(record.seed), record.ghosts, locked_ids)
	for i in record.actions.size():
		if not record.actions[i] is Dictionary or not run.act(record.actions[i]).is_empty():
			return {"ok": false, "reason": "illegal_action", "index": i}
	if run.phase != "over":
		return {"ok": false, "reason": "unfinished"}
	if run.state_hash() != record.result.get("hash") or run.score() != int(record.result.get("score", -1)):
		return {"ok": false, "reason": "result_mismatch"}
	return {"ok": true, "won": run.won, "score": run.score(), "round": run.round, "boards": run.battle_boards}

## A locked list names distinct people the canon unlocks after the first age, nothing else.
static func check_locked(value: Variant) -> bool:
	if not value is Array or value.size() > Canon.data().archetypes.size():
		return false
	var first: String = Canon.data().ages[0].id
	for i in value.size():
		var id: Variant = value[i]
		if not id is String or not Canon.has("archetypes", id) or Canon.archetype(id).unlock_age == first or value.find(id) != i:
			return false
	return true

static func check_ghosts(value: Dictionary) -> String:
	for key in value:
		var ghost: Variant = value[key]
		if not ghost is Dictionary or not ghost.get("name") is String or not ghost.get("board") is Array or ghost.board.is_empty() or ghost.board.size() > 7:
			return "ghost_invalid"
		for unit in ghost.board:
			if not unit is Dictionary or not Canon.has("archetypes", str(unit.get("id"))) or int(unit.get("star", 0)) not in [1, 2, 3] or not is_place("%d,%d" % [int(unit.get("col", -1)), int(unit.get("row", -1))]):
				return "ghost_invalid"
	return ""
