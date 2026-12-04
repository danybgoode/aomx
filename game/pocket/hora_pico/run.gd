extends RefCounted
## A whole Hora Pico run: a street, ten waves of gentrifiers, the neighbors who hold
## the corners and one card after every wave.
##
## Every change goes through act(), which records it. The same seed, street and
## actions rebuild the same run anywhere, which is how results get checked.

const Wave = preload("res://pocket/hora_pico/wave.gd")
const MAX_ACTIONS := 600
const CARD_CHOICES := 3

static var _content: Dictionary = {}

var seed := 1
var rng := 1
var map_id := ""
var wave := 1
var lives := 0
var varos := 0
var towers: Dictionary = {} # slot index -> {"id", "star", "spent"}
var mods: Array = [] # effects from cards, for the rest of the run
var event_id := "" # what the coming wave brings
var forced_event := ""
var offer: Array = [] # card ids
var phase := "pick" # pick (a chachivache), build, card, over
var kit: Array = [] # the chachivaches on offer at the start
var chachivache := ""
var won := false
var report: Dictionary = {}
var actions: Array = []
var cleared := 0

static func content() -> Dictionary:
	if _content.is_empty():
		_content = JSON.parse_string(FileAccess.get_file_as_string("res://content/hora_pico.v1.json"))
	return _content

static func rules() -> String:
	return str(content().rules)

static func map_of(id: String) -> Dictionary:
	for entry in content().maps:
		if entry.id == id:
			return entry
	return {}

static func defender(id: String) -> Dictionary:
	for entry in content().defenders:
		if entry.id == id:
			return entry
	return {}

static func enemy(id: String) -> Dictionary:
	for entry in content().enemies:
		if entry.id == id:
			return entry
	for entry in content().bosses:
		if entry.id == id:
			return entry
	return {}

static func card(id: String) -> Dictionary:
	for entry in content().cards + content().chachivaches:
		if entry.id == id:
			return entry
	return {}

## How hard a street is: 1, 2 or 3, with its extra health and budget.
static func tier_of(map_id: String) -> Dictionary:
	var tier := int(map_of(map_id).get("tier", 1))
	for entry in content().tiers:
		if int(entry.tier) == tier:
			return entry
	return content().tiers[0]

func _init(run_seed: int, street: String) -> void:
	seed = maxi(1, posmod(run_seed, 2147483647))
	rng = seed
	map_id = street if not map_of(street).is_empty() else str(content().maps[0].id)
	lives = int(content().start.lives)
	varos = int(content().start.varos)
	# Two chachivaches to choose from before the first wave, the same two for the same seed.
	var pool: Array = content().chachivaches.map(func(entry: Dictionary) -> String: return str(entry.id))
	while kit.size() < 2:
		var pick: String = pool[_roll(pool.size())]
		if pick not in kit:
			kit.append(pick)
	_roll_event()

func street() -> Dictionary:
	return map_of(map_id)

func waves() -> int:
	return int(content().waves)

func price(id: String) -> int:
	return int(defender(id).price)

## What the next star costs: the price again for ★2, twice it for ★3.
func upgrade_cost(slot: int) -> int:
	var tower: Dictionary = towers[slot]
	return price(tower.id) * int(tower.star)

func refund(slot: int) -> int:
	return int(towers[slot].spent) / 2

func act(action: Dictionary) -> String:
	var problem := _apply(action)
	if problem.is_empty():
		actions.append(action.duplicate(true))
	return problem

func _apply(action: Dictionary) -> String:
	if actions.size() >= MAX_ACTIONS:
		return "That's enough moves for one run."
	match str(action.get("a", "")):
		"build":
			var slot := int(action.get("slot", -1))
			var id := str(action.get("id", ""))
			if phase != "build" or slot < 0 or slot >= street().slots.size() or towers.has(slot) or defender(id).is_empty():
				return "Nobody can stand there."
			if varos < price(id):
				return "Not enough Varos."
			varos -= price(id)
			towers[slot] = {"id": id, "star": 1, "spent": price(id)}
		"up":
			var slot := int(action.get("slot", -1))
			if phase != "build" or not towers.has(slot) or int(towers[slot].star) >= 3:
				return "They can't get any better."
			var cost := upgrade_cost(slot)
			if varos < cost:
				return "Not enough Varos."
			varos -= cost
			towers[slot].star = int(towers[slot].star) + 1
			towers[slot].spent = int(towers[slot].spent) + cost
		"sell":
			var slot := int(action.get("slot", -1))
			if phase != "build" or not towers.has(slot):
				return "Nobody's there."
			varos += refund(slot)
			towers.erase(slot)
		"pick":
			var i := int(action.get("i", -1))
			if phase != "pick" or i < 0 or i >= kit.size():
				return "Pick one of the two."
			chachivache = kit[i]
			_take(card(chachivache))
			phase = "build"
		"wave":
			if phase != "build":
				return "Not now."
			_play_wave()
		"card":
			var i := int(action.get("i", -1))
			if phase != "card" or i < 0 or i >= offer.size():
				return "Pick one of the cards."
			_take(card(offer[i]))
			wave += 1
			phase = "build"
			_roll_event()
		_:
			return "Unknown move."
	return ""

func placed() -> Array:
	var out: Array = []
	var slots: Array = towers.keys()
	slots.sort()
	for slot in slots:
		var at: Array = street().slots[slot]
		out.append({"slot": slot, "col": int(at[0]), "row": int(at[1]), "id": towers[slot].id, "star": int(towers[slot].star)})
	return out

func effects() -> Array:
	var out: Array = []
	if not event_id.is_empty():
		out.append_array(Canon.event(event_id).modes.hora_pico)
	out.append_array(mods)
	return out

## Who's coming this wave: a budget of gentrifiers that grows every wave, then a boss.
func spawns() -> Array:
	var out: Array = []
	var tier := tier_of(map_id)
	var budget := int(content().budget.base) + wave * int(content().budget.per_wave) + int(tier.budget)
	var tougher := (100 + (wave - 1) * int(content().health_per_wave)) * int(tier.health) / 100
	var pool: Array = content().enemies.filter(func(e: Dictionary) -> bool: return int(e.from_wave) <= wave)
	var picker := posmod(seed * 131 + wave * 977, 2147483646) + 1
	while budget > 0:
		picker = picker * 48271 % 2147483647
		var e: Dictionary = pool[picker % pool.size()]
		if int(e.cost) > budget:
			e = pool[0]
		budget -= int(e.cost)
		out.append({"id": e.id, "sprite": e.sprite, "health": int(e.health) * tougher / 100, "move": int(e.move), "armor": int(e.armor), "reward": int(e.reward), "lives": int(e.lives)})
	for boss in content().bosses:
		if int(boss.wave) == wave:
			out.append({"id": boss.id, "sprite": boss.sprite, "health": int(boss.health), "move": int(boss.move), "armor": int(boss.armor), "reward": int(boss.reward), "lives": int(boss.lives), "boss": true})
	return out

func make_wave() -> RefCounted:
	return Wave.new(street().path, placed(), spawns(), effects())

func _play_wave() -> void:
	var start_varos := varos
	for effect in effects():
		if effect.kind == "varos":
			varos += int(effect.amount)
		elif effect.kind == "rent":
			varos = maxi(0, varos - int(effect.amount))
	var fight := make_wave()
	fight.run()
	lives -= fight.leaked
	varos += fight.earned
	var held: bool = lives > 0
	if held:
		cleared += 1
		varos += int(content().wave_bonus)
	report = {"wave": wave, "evicted": fight.evicted, "leaked": fight.leaked, "earned": varos - start_varos, "ticks": fight.tick}
	if not held or wave >= waves():
		lives = maxi(0, lives)
		won = held
		phase = "over"
	else:
		phase = "card"
		_deal()

func _deal() -> void:
	var pool: Array = content().cards.map(func(entry: Dictionary) -> String: return str(entry.id))
	offer.clear()
	while offer.size() < CARD_CHOICES:
		var pick: String = pool[_roll(pool.size())]
		if pick not in offer:
			offer.append(pick)

func _take(chosen: Dictionary) -> void:
	for effect in chosen.effects:
		match str(effect.kind):
			"varos":
				varos += int(effect.amount)
			"lives":
				lives += int(effect.amount)
			"event":
				forced_event = str(effect.event)
			_:
				mods.append(effect)

func _roll_event() -> void:
	if not forced_event.is_empty():
		event_id = forced_event
		forced_event = ""
		return
	event_id = ""
	if wave == 1:
		return
	var total := 0
	var events: Array = Canon.data().events.filter(func(entry: Dictionary) -> bool: return matters(entry))
	for entry in events:
		total += int(entry.weight)
	var pick := _roll(total)
	for entry in events:
		pick -= int(entry.weight)
		if pick < 0:
			event_id = str(entry.id)
			return

## Only city events that change something on this street come up here.
static func matters(entry: Dictionary) -> bool:
	return entry.modes.get("hora_pico", []).any(func(effect: Dictionary) -> bool:
		return (effect.kind == "scale" and effect.stat in ["move", "health", "damage", "attack_speed"]) or (effect.kind == "add" and effect.stat == "range") or effect.kind in ["armor", "varos", "rent", "opening_hold"])

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)

func score() -> int:
	return cleared * 100 + lives * 20 + varos + (300 if won else 0)

func recording() -> Dictionary:
	return {"mode": "hora_pico", "rules": rules(), "canon": Canon.data().canon_id, "seed": seed, "map": map_id,
		"actions": actions.duplicate(true), "result": {"won": won, "wave": wave, "score": score(), "hash": state_hash()}}

func state_hash() -> String:
	return JSON.stringify([seed, rng, map_id, wave, lives, varos, placed(), mods, event_id, offer, phase, won, cleared, chachivache]).sha256_text()

## Rebuilds a recorded run and says whether its claimed result is true.
static func verify(record: Variant) -> Dictionary:
	if not record is Dictionary or record.get("rules") != rules() or record.get("canon") != Canon.data().canon_id:
		return {"ok": false, "reason": "version_mismatch"}
	if not (record.get("seed") is int or record.get("seed") is float) or not record.get("map") is String or map_of(record.map).is_empty() or not record.get("actions") is Array or record.actions.size() > MAX_ACTIONS or not record.get("result") is Dictionary:
		return {"ok": false, "reason": "recording_invalid"}
	var run = new(int(record.seed), record.map)
	for i in record.actions.size():
		if not record.actions[i] is Dictionary or not run.act(record.actions[i]).is_empty():
			return {"ok": false, "reason": "illegal_action", "index": i}
	if run.phase != "over":
		return {"ok": false, "reason": "unfinished"}
	if run.state_hash() != record.result.get("hash") or run.score() != int(record.result.get("score", -1)):
		return {"ok": false, "reason": "result_mismatch"}
	return {"ok": true, "won": run.won, "score": run.score(), "wave": run.wave}
