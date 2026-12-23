extends SceneTree

# A scripted newcomer: one order every three seconds, the obvious purchase each
# time, nobody held back. It stands in for the pacing promises of epic #25 and
# does not replace the uncoached human read.
const Skirmish = preload("res://skirmish.gd")
const RulesContent = preload("res://rules_content.gd")
const THINK_TICKS := 30
const TWO_MINUTES := 1200
const FOUR_MINUTES := 2400
const SHOPPING := ["worker", "housing", "barracks", "melee", "depot", "worker", "ranged", "universitaria", "melee", "ranged", "housing", "worker", "armored", "ranged", "melee"]

var failures := 0

func _initialize() -> void:
	_check_start()
	_check_hold_lock()
	for easy_map in ["la_roma", "narvarte", "copilco"]:
		_check_easy_win(easy_map)
	_check_fighters_defend_themselves()
	for map_id in ["la_roma", "narvarte", "copilco"]:
		for level in Skirmish.AI_LEVELS:
			_play(map_id, level)
	print("Newcomer opening checks finished with %d failures." % failures)
	quit(1 if failures > 0 else 0)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _check_start() -> void:
	for map_id in RulesContent.MAP_IDS:
		var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		for side in game._sides():
			var kinds := {}
			var tiles := {}
			for unit in game.entities.values():
				if unit.side == side and unit.kind in game.content.units:
					kinds[unit.kind] = int(kinds.get(unit.kind, 0)) + 1
					check(not tiles.has(unit.pos) and game._walkable(unit.pos), "%s start tiles are free and distinct" % map_id)
					tiles[unit.pos] = true
			check(kinds == {"worker": 3, "bicitaxi": 1}, "%s side %d starts with three workers and a scout: %s" % [map_id, side, kinds])
			check(game._population_cap(side) == 6, "base population is six")
			check(game.balance(side, "materiales") > 0 and game.balance(side, "varos") > 0, "the opening stockpile allows a first choice")
		for kind in ["worker", "melee", "ranged", "barracks", "depot", "housing"]:
			var total := 0
			for amount in game._costs(0, kind).values():
				total += int(amount)
			check(total > 0, "%s costs something" % kind)

## A beginner who sends the crew when the banner says the center is open beats the easy rival, everywhere.
func _check_easy_win(map_id: String) -> void:
	var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", map_id, Skirmish.POBLANOS)
	var low: Vector2i = game._point(game.content.map.district_min)
	var bought := 0
	while game.result == "" and game.tick_number < Skirmish.DRAW_TICK:
		if game.tick_number % THINK_TICKS == 0:
			bought += _think(game, bought)
			for id in game.entities:
				var e: Dictionary = game.entities[id]
				if game.tick_number < game.hold_unlock_tick() or e.side != Skirmish.HUMAN or e.kind not in Skirmish.COMBAT_KINDS or e.job != "idle" or game._in_district(e.pos):
					continue
				var spot := low + Vector2i(id % 4, id / 4 % 4)
				if game._unit_at(spot) == -1 and game.issue(Skirmish.HUMAN, "attack_move", id, spot).ok:
					break
		game.tick()
	check(game.result == "win", "%s: a beginner who takes the center beats the easy rival: %s %s at %d" % [map_id, game.result, game.result_reason, game.tick_number])

func _check_hold_lock() -> void:
	for level in Skirmish.AI_LEVELS:
		var game = Skirmish.new(Skirmish.REGIOS, {}, 1, level)
		game.ai_enabled = false
		game._add_entity(Skirmish.COMPUTER, "melee", Vector2i(19, 20))
		var unlock: int = game.hold_unlock_tick()
		check(unlock >= 2700 and (level != "learner" or unlock == 3600), "hold unlock time for " + level)
		while game.tick_number < unlock - 1:
			game.tick()
		check(game.result == "" and game.district_progress == 0 and game.district_state == "locked", "no hold counts before the center opens")
		game.tick()
		check(game.district_state == "computer_hold" and game.district_progress == 1, "the hold starts when the center opens")
		game.entities[game._find(Skirmish.COMPUTER, "melee")].pos = Vector2i(14, 12)
		game.entities[game._find(Skirmish.HUMAN, "worker")].pos = Vector2i(9, 10)
		game.tick()
		check(game.district_side == -1, "a worker never holds the center")

func _check_fighters_defend_themselves() -> void:
	var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard")
	game.ai_enabled = false
	var guard: int = game._add_entity(Skirmish.HUMAN, "melee", Vector2i(6, 5))
	var raider: int = game._add_entity(Skirmish.COMPUTER, "melee", Vector2i(9, 5))
	var before: int = game.entities[raider].hp
	for i in 60:
		game.tick()
	check(game.entities.has(guard) and (not game.entities.has(raider) or game.entities[raider].hp < before), "an idle fighter engages a visible enemy nearby")

func _play(map_id: String, level: String) -> void:
	var game = Skirmish.new(Skirmish.REGIOS, {}, 1, level, map_id)
	var start_total := _total(game)
	var bought := 0
	var spent := 0
	var income := 0
	var first_fight := -1
	var last_total := start_total
	var share := 0.0
	while game.result == "" and game.tick_number < 5400:
		var paid := 0
		if game.tick_number % THINK_TICKS == 0:
			var before := _total(game)
			if OS.get_environment("NEWCOMER_TRACE") == "1" and game.tick_number % 90 == 0 and game.tick_number <= 1800:
				print(game.tick_number, " want ", SHOPPING[bought % SHOPPING.size()], " pop ", game._population_used(0), "/", game._population_cap(0), " ", Skirmish.RESOURCE_IDS.map(func(r: String) -> int: return game.balance(0, r)), " spent ", spent)
			bought += _think(game, bought)
			paid = before - _total(game)
			spent += paid
			last_total = _total(game)
		var hurt := _hurt(game)
		game.tick()
		income += maxi(0, _total(game) - last_total)
		last_total = _total(game)
		if first_fight == -1 and _hurt(game) > hurt:
			first_fight = game.tick_number
		# Saving for an age is a decision too, so look for a drained stockpile
		# at any point in the twenty seconds up to 2:00, not on one exact tick.
		if game.tick_number >= TWO_MINUTES - 200 and game.tick_number <= TWO_MINUTES:
			share = maxf(share, float(spent) / float(start_total + income))
	var label := "%s/%s" % [map_id, level]
	print("%s: spent %d%% of %d by 2:00, %d purchases, first fight %d, end %d %s %s" % [label, roundi(share * 100), start_total + income, bought, first_fight, game.tick_number, game.result, game.result_reason])
	check(share >= 0.8, label + " newcomer spends at least 80% of income by 2:00")
	check(first_fight > 600 and first_fight < FOUR_MINUTES, label + " first fight lands between 1:00 and 4:00")
	check(game.result == "" or game.tick_number > game.hold_unlock_tick(), label + " lasts past the center opening")

func _total(game: RefCounted) -> int:
	var sum := 0
	for id in Skirmish.RESOURCE_IDS:
		sum += game.balance(Skirmish.HUMAN, id)
	return sum

func _hurt(game: RefCounted) -> int:
	var sum := 0
	for e in game.entities.values():
		if e.kind in game.content.units:
			sum += maxi(0, game._starting_health(e.side, e.kind) - e.hp)
	return sum

func _think(game: RefCounted, bought: int) -> int:
	var want: String = SHOPPING[bought] if bought < SHOPPING.size() else "melee"
	var costs: Dictionary = game.content.ages.transitions[want].costs if want in game.content.ages.transitions else game._costs(Skirmish.HUMAN, want)
	var ids: Array = game.entities.keys()
	ids.sort()
	var load := {}
	for id in ids:
		var e: Dictionary = game.entities[id]
		if e.side == Skirmish.HUMAN and e.kind == "worker" and e.job in ["gather", "deliver"]:
			load[e.source_resource] = int(load.get(e.source_resource, 0)) + 1
	# Work on what the next purchase is short of; move one hand at a time.
	# A loaded worker drops its cargo off first, as a click in the match does.
	var short := ""
	for resource_id in Skirmish.RESOURCE_IDS:
		var missing: int = int(costs.get(resource_id, 0)) - game.balance(Skirmish.HUMAN, resource_id)
		if missing > 0 and (short.is_empty() or int(load.get(resource_id, 0)) < int(load.get(short, 0))):
			short = resource_id
	var moved := false
	for id in ids:
		var e: Dictionary = game.entities[id]
		if e.side != Skirmish.HUMAN or e.kind != "worker":
			continue
		var idle: bool = e.job == "idle"
		var spare: bool = e.job == "gather" and not moved and not short.is_empty() and int(costs.get(e.source_resource, 0)) <= game.balance(Skirmish.HUMAN, e.source_resource)
		if idle or spare:
			var best: String = short if not short.is_empty() else "varos"
			if game.issue(Skirmish.HUMAN, "gather", id, game.resource_sources[Skirmish.HUMAN][best].pos).ok:
				load[best] = int(load.get(best, 0)) + 1
				moved = true
	if not game._can_pay(Skirmish.HUMAN, costs):
		return 0
	if want in game.content.ages.transitions:
		return 1 if game.issue(Skirmish.HUMAN, "advance", game._find(Skirmish.HUMAN, "command_post"), game.cards_for(want)[0]).ok else 0
	if want in game.content.units:
		var maker: int = game._find(Skirmish.HUMAN, "command_post" if want == "worker" else "barracks")
		return 1 if maker != -1 and game.issue(Skirmish.HUMAN, "train", maker, want).ok else 0
	for at in [Vector2i(5, 6), Vector2i(2, 5), Vector2i(5, 9), Vector2i(1, 10), Vector2i(4, 12)]:
		for id in ids:
			if game.entities[id].side == Skirmish.HUMAN and game.entities[id].kind == "worker" and game.entities[id].job != "build":
				if game.issue(Skirmish.HUMAN, "build", id, {"kind": want, "pos": at}).ok:
					return 1
				break
	return 0
