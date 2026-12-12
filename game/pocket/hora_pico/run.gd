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
var phase := "pick" # pick (a trique), build, card, over
var kit: Array = [] # the triques on offer at the start
var trique := ""
var won := false
var report: Dictionary = {}
var actions: Array = []
var cleared := 0
var level := 1 # 0 Tranqui, 1 Normal, 2 Chilango, 3 Pesadilla de Renta
var twist := "" # what the barrio director throws at the coming wave
var used: Array = [] # twists already played this run
var clean := 0 # waves in a row without a leak
var streak := 0 # waves called early
var actor := "" # who shows up on the street during the coming wave
var actor_tick := 0
var deal := false # took the visitor's offer for the coming wave (tamales, a honk)
var critter := "" # a critter on the street during the coming wave
var critter_tick := 0
var critters_used: Array = [] # once-a-run critters that already came

static func content() -> Dictionary:
	if _content.is_empty():
		_content = JSON.parse_string(FileAccess.get_file_as_string("res://content/hora_pico.v1.json"))
	return _content

## The street's time of day, from the seed: 0 morning, 1 rush hour, 2 night, 3 rain.
static func daytime_of(run_seed: int) -> int:
	return posmod(run_seed, 4)

static func critter_of(id: String) -> Dictionary:
	for entry in content().critters:
		if entry.id == id:
			return entry
	return {}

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
	for entry in content().cards + content().triques:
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

## A level of difficulty: its health, budget, patience and score multiplier.
static func level_of(index: int) -> Dictionary:
	return content().levels[clampi(index, 0, content().levels.size() - 1)]

func _init(run_seed: int, street: String, run_level: int = 1) -> void:
	seed = maxi(1, posmod(run_seed, 2147483647))
	rng = seed
	map_id = street if not map_of(street).is_empty() else str(content().maps[0].id)
	level = clampi(run_level, 0, content().levels.size() - 1)
	lives = int(level_of(level).lives)
	varos = int(content().start.varos)
	# Two triques to choose from before the first wave, the same two for the same seed.
	var pool: Array = content().triques.map(func(entry: Dictionary) -> String: return str(entry.id))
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
			trique = kit[i]
			_take(card(trique))
			phase = "build"
		"deal":
			var offer_of: Dictionary = actor_of(actor).get("offer", {})
			if phase != "build" or offer_of.is_empty() or deal:
				return "Nobody's offering anything."
			if varos < int(offer_of.cost):
				return "Not enough Varos."
			varos -= int(offer_of.cost)
			deal = true
		"wave":
			if phase != "build":
				return "Not now."
			var early := bool(action.get("early", false))
			if early and not can_call_early():
				return "Not this wave: a boss is coming."
			var hires: Variant = action.get("hires", [])
			if not hires is Array or hires.size() > street().slots.size():
				return "Unknown move."
			return _play_wave(early, hires)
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
	if not twist.is_empty():
		out.append_array(twist_of(twist).effects.filter(func(effect: Dictionary) -> bool: return effect.kind != "lives"))
	elif not event_id.is_empty():
		out.append_array(Canon.event(event_id).modes.hora_pico)
	out.append_array(mods)
	if not actor.is_empty():
		var who := actor_of(actor)
		var offer_of: Dictionary = who.get("offer", {})
		out.append({"kind": "actor", "actor": actor, "does": str(who.kind), "tick": actor_tick, "ticks": int(who.get("ticks", 0)),
			"target": str(who.get("target", "")), "percent": int(who.get("percent", 0)), "amount": int(who.get("amount", 0)),
			"lead": int(who.get("lead", 0)), "deal": str(offer_of.get("id", "")) if deal else "",
			"push": int(offer_of.get("push", 0)), "attack_speed": int(offer_of.get("attack_speed", 100))})
	if not critter.is_empty():
		var bicho := critter_of(critter)
		out.append({"kind": "critter", "critter": critter, "does": str(bicho.does), "tick": critter_tick,
			"ticks": int(bicho.get("ticks", 0)), "amount": int(bicho.get("amount", 0))})
	return out

static func twist_of(id: String) -> Dictionary:
	for entry in content().twists:
		if entry.id == id:
			return entry
	return {}

static func actor_of(id: String) -> Dictionary:
	for entry in content().actors:
		if entry.id == id:
			return entry
	return {}

## A boss of this street and wave, or {}: El Casero at 5, a rotating one at 3 and 8,
## the street's own final boss at 10.
func boss_for(w: int) -> Dictionary:
	for boss in content().bosses:
		if int(boss.wave) == w:
			var final := str(street().get("final", ""))
			if w == waves() and not final.is_empty():
				for entry in content().finals:
					if entry.id == final:
						return entry
			return boss
	if w in content().mid_bosses.waves.map(func(n: Variant) -> int: return int(n)):
		var pool: Array = content().mid_bosses.pool
		return pool[posmod(seed + w, pool.size())]
	return {}

## Two waves at once for a bonus, never into a boss.
func can_call_early() -> bool:
	return phase == "build" and wave < waves() and boss_for(wave).is_empty() and boss_for(wave + 1).is_empty()

## Who's coming this wave: a budget of gentrifiers that grows every wave, then a boss.
func spawns() -> Array:
	return spawns_for(wave)

func spawns_for(w: int) -> Array:
	var out: Array = []
	var tier := tier_of(map_id)
	var hard := level_of(level)
	var budget := maxi(2, int(content().budget.base) + w * int(content().budget.per_wave) + int(tier.budget) + int(hard.budget))
	var tougher := (100 + (w - 1) * int(content().health_per_wave)) * int(tier.health) / 100 * int(hard.health) / 100
	var pool: Array = content().enemies.filter(func(e: Dictionary) -> bool: return int(e.from_wave) <= w)
	var picker := posmod(seed * 131 + w * 977, 2147483646) + 1
	while budget > 0:
		picker = picker * 48271 % 2147483647
		var e: Dictionary = pool[picker % pool.size()]
		if int(e.cost) > budget:
			e = pool[0]
		budget -= int(e.cost)
		out.append({"id": e.id, "sprite": e.sprite, "health": int(e.health) * tougher / 100, "move": int(e.move), "armor": int(e.armor), "reward": int(e.reward), "lives": int(e.lives)})
	var boss := boss_for(w)
	if not boss.is_empty():
		out.append({"id": boss.id, "sprite": boss.sprite, "health": int(boss.health) * int(hard.health) / 100, "move": int(boss.move), "armor": int(boss.armor), "reward": int(boss.reward), "lives": int(boss.lives), "boss": true})
	return out

func make_wave(early: bool = false) -> RefCounted:
	return Wave.new(street().path, placed(), spawns_for(wave) + (spawns_for(wave + 1) if early else []), effects(), street().slots)

## The Varos you have when the wave starts, after its event pays or charges you.
func wave_funds() -> int:
	var funds := varos
	for effect in effects():
		if effect.kind == "varos":
			funds += int(effect.amount)
		elif effect.kind == "rent":
			funds = maxi(0, funds - int(effect.amount))
		elif effect.kind == "tax":
			funds -= funds * int(effect.percent) / 100
	return funds

## hires (slice 25, hora-pico-5): neighbors hired while the wave is on, each
## {"tick", "slot", "id"} in tick order. A hire at tick T joins after T ticks have
## played, paid from what you had at the start plus what the wave has paid so far.
## Nothing changes unless every hire was legal.
func _play_wave(early: bool, hires: Array) -> String:
	var start_varos := varos
	var funds := wave_funds()
	var fight := make_wave(early)
	var spent := 0
	var joined := {}
	var next := 0
	var last := 0
	while not fight.done:
		while next < hires.size() and _hire_tick(hires[next]) <= fight.tick:
			var hire: Variant = hires[next]
			if not hire is Dictionary or _hire_tick(hire) < last:
				return "Unknown move."
			var slot := int(hire.get("slot", -1))
			var id := str(hire.get("id", ""))
			if slot < 0 or slot >= street().slots.size() or towers.has(slot) or joined.has(slot) or defender(id).is_empty():
				return "Nobody can stand there."
			if fight.boards.has(slot):
				return "There's a FOR SALE board on that corner."
			if funds + fight.earned - spent < price(id):
				return "Not enough Varos."
			spent += price(id)
			joined[slot] = id
			var at: Array = street().slots[slot]
			fight.hire({"slot": slot, "col": int(at[0]), "row": int(at[1]), "id": id, "star": 1})
			last = _hire_tick(hire)
			next += 1
		fight.step()
	if next < hires.size():
		return "The wave was over by then."
	varos = funds - spent
	for slot in joined:
		towers[slot] = {"id": joined[slot], "star": 1, "spent": price(joined[slot])}
	lives += fight.healed - fight.leaked
	varos += fight.earned
	var held: bool = lives > 0
	clean = clean + 1 if fight.leaked == 0 else 0
	var first := wave
	if held:
		cleared += 2 if early else 1
		varos += int(content().wave_bonus) * (2 if early else 1)
		if early:
			varos += int(content().early.varos)
			streak += 1
			wave += 1
	report = {"wave": first, "to": wave, "early": early, "evicted": fight.evicted, "leaked": fight.leaked, "earned": varos - start_varos, "ticks": fight.tick}
	if not held or wave >= waves():
		lives = maxi(0, lives)
		won = held
		phase = "over"
	else:
		phase = "card"
		_deal()
	return ""

static func _hire_tick(hire: Variant) -> int:
	if not hire is Dictionary or not (hire.get("tick") is int or hire.get("tick") is float) or float(hire.tick) != floorf(float(hire.tick)) or int(hire.tick) < 0:
		return -1
	return int(hire.tick)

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
	twist = ""
	actor = ""
	deal = false
	# Surprise actors walk through from the second wave, four times in ten; each street's
	# regular comes by more often than the others.
	if wave >= 2 and _roll(100) < 40:
		var regular := str(street().get("regular", ""))
		var weights: Array = content().actors.map(func(entry: Dictionary) -> int: return int(content().get("regular_weight", 1)) if entry.id == regular else 1)
		var pick := _roll(weights.reduce(func(sum: int, w: int) -> int: return sum + w, 0))
		for i in weights.size():
			pick -= int(weights[i])
			if pick < 0:
				actor = str(content().actors[i].id)
				break
		actor_tick = 60 + _roll(120)
	_roll_critter()
	if not forced_event.is_empty():
		event_id = forced_event
		forced_event = ""
		return
	event_id = ""
	if wave == 1:
		return
	# The barrio director answers how you're playing, each twist once a run.
	var director := _director()
	if not director.is_empty():
		twist = director
		used.append(director)
		if director == "renta":
			clean = 0
		for effect in twist_of(director).effects:
			if effect.kind == "lives":
				lives += int(effect.amount)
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

## A critter on the street some waves: which ones can come depends on the time of day and,
## for the Xolo, on a boss having just been held; once-a-run critters come once.
func _roll_critter() -> void:
	critter = ""
	if _roll(100) >= int(content().get("critter_chance", 0)):
		return
	var daytime := daytime_of(seed)
	var able: Array = content().get("critters", []).filter(func(entry: Dictionary) -> bool:
		if entry.get("once", false) and entry.id in critters_used:
			return false
		match str(entry.when):
			"day": return daytime != 2
			"night_after_boss": return daytime == 2 and wave > 1 and not boss_for(wave - 1).is_empty()
			"rain": return daytime == 3
		return true)
	if able.is_empty():
		return
	var pick := _roll(able.reduce(func(sum: int, entry: Dictionary) -> int: return sum + int(entry.weight), 0))
	for entry in able:
		pick -= int(entry.weight)
		if pick < 0:
			critter = str(entry.id)
			break
	critter_tick = 20 + _roll(80)
	if critter_of(critter).get("once", false):
		critters_used.append(critter)

func _director() -> String:
	var count := func(id: String) -> int: return towers.values().filter(func(t: Dictionary) -> bool: return t.id == id).size()
	for entry in content().twists:
		if entry.id in used:
			continue
		var fits := false
		match str(entry.when):
			"stacked_taqueros": fits = count.call("taquero") >= 3
			"stacked_marches": fits = count.call("asambleista") >= 2
			"clean_streak": fits = clean >= 3
			"struggling": fits = lives * 3 <= int(level_of(level).lives)
			"hoarding": fits = varos >= 40
		if fits:
			return str(entry.id)
	return ""

## Only city events that change something on this street come up here.
static func matters(entry: Dictionary) -> bool:
	return entry.modes.get("hora_pico", []).any(func(effect: Dictionary) -> bool:
		return (effect.kind == "scale" and effect.stat in ["move", "health", "damage", "attack_speed"]) or (effect.kind == "add" and effect.stat == "range") or effect.kind in ["armor", "varos", "rent", "opening_hold"])

func _roll(sides: int) -> int:
	rng = rng * 48271 % 2147483647
	return rng % maxi(1, sides)

## Score: waves held, patience and Varos left, a bonus for winning; times the level's
## multiplier and the bonus for every wave called early.
func score() -> int:
	var base := cleared * 100 + lives * 20 + varos + (300 if won else 0)
	return base * int(level_of(level).score) / 100 * (100 + punctual()) / 100

func punctual() -> int:
	return mini(int(content().early.max_percent), streak * int(content().early.streak_percent))

func recording() -> Dictionary:
	return {"mode": "hora_pico", "rules": rules(), "canon": Canon.data().canon_id, "seed": seed, "map": map_id, "level": level,
		"actions": actions.duplicate(true), "result": {"won": won, "wave": wave, "score": score(), "hash": state_hash()}}

func state_hash() -> String:
	return JSON.stringify([seed, rng, map_id, wave, lives, varos, placed(), mods, event_id, offer, phase, won, cleared, trique, level, twist, used, clean, streak, actor, actor_tick, deal, critter, critter_tick, critters_used]).sha256_text()

## Rebuilds a recorded run and says whether its claimed result is true.
static func verify(record: Variant) -> Dictionary:
	if not record is Dictionary or record.get("rules") != rules() or record.get("canon") != Canon.data().canon_id:
		return {"ok": false, "reason": "version_mismatch"}
	if not (record.get("seed") is int or record.get("seed") is float) or not record.get("map") is String or map_of(record.map).is_empty() or not record.get("actions") is Array or record.actions.size() > MAX_ACTIONS or not record.get("result") is Dictionary:
		return {"ok": false, "reason": "recording_invalid"}
	var chosen: Variant = record.get("level", 1)
	if not (chosen is int or chosen is float) or int(chosen) < 0 or int(chosen) >= content().levels.size():
		return {"ok": false, "reason": "recording_invalid"}
	var run = new(int(record.seed), record.map, int(chosen))
	for i in record.actions.size():
		if not record.actions[i] is Dictionary or not run.act(record.actions[i]).is_empty():
			return {"ok": false, "reason": "illegal_action", "index": i}
	if run.phase != "over":
		return {"ok": false, "reason": "unfinished"}
	if run.state_hash() != record.result.get("hash") or run.score() != int(record.result.get("score", -1)):
		return {"ok": false, "reason": "result_mismatch"}
	return {"ok": true, "won": run.won, "score": run.score(), "wave": run.wave}
