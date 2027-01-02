extends SceneTree
## Match day at the stadium and the school visit at the castle: when they come, what they change, and that nobody is left stuck.

const Skirmish = preload("res://skirmish.gd")
const RulesContent = preload("res://rules_content.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")

var failures := 0

func _initialize() -> void:
	_calendar()
	_match_day()
	_school_visit()
	_emos_punks()
	_axolotl()
	_long_match()
	if failures == 0:
		print("Map events checks: PASS")
	quit(1 if failures else 0)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message)

func _new(map_id: String, events := true, seed := 5) -> Skirmish:
	var game := Skirmish.new(Skirmish.REGIOS, {}, seed, "standard", map_id, "", "", "la_roma", false, events)
	game.ai_enabled = false
	return game

func _calendar() -> void:
	for map_id: String in RulesContent.HAPPENINGS:
		var game := _new(map_id)
		var id: String = RulesContent.HAPPENINGS[map_id]
		var rule: Dictionary = game.content.map.happening
		for turn in 3:
			var starts := int(rule.first) + turn * int(rule.every)
			game.tick_number = starts - int(rule.notice) - 1
			check(game.city_event().get("id", "") != id, "%s: nothing before the warning" % id)
			game.tick_number += 1
			check(game.city_event() == {"id": id, "starts_in": int(rule.notice), "left": 0} and not game.event_on(id), "%s: said ahead" % id)
			game.tick_number = starts
			check(game.city_event() == {"id": id, "starts_in": 0, "left": int(rule.ticks)} and game.event_on(id), "%s: on for as long as it says" % id)
			game.tick_number = starts + int(rule.ticks)
			check(not game.event_on(id) and game.city_event().is_empty(), "%s: and over" % id)
		var seen := {}
		for tick in range(0, 9000, 10):
			game.tick_number = tick
			seen[game.city_event().get("id", "")] = true
		check(Skirmish.EVENT_IDS.all(func(city: String) -> bool: return seen.has(city)), "%s: the city keeps its own surprises" % id)
		var quiet := _new(map_id, false)
		quiet.tick_number = int(rule.first)
		check(quiet.city_event().is_empty() and (map_id != "estadio" or quiet._walkable(Vector2i(31, 15))) and not quiet.in_truce(Vector2i(31, 22)), "%s: nothing with surprises off" % id)
		var bad: Dictionary = RulesContent.load_map(map_id).data.duplicate(true)
		bad.map.happening.first = 2100
		check(RulesContent.validate(bad).get("reason", "") == "map_happening_invalid", "%s: two events at once are refused" % id)
		bad.map.happening.first = rule.first
		bad.map.happening.id = "marcha"
		check(RulesContent.validate(bad).get("reason", "") == "map_happening_invalid", "%s: somebody else's event is refused" % id)
	check(_new("narvarte")._happening().is_empty(), "other maps have none")

func _match_day() -> void:
	var game := _new("estadio")
	var first := int(game.content.map.happening.first)
	check(game.pitch.size() > 40 and game.pitch.size() < 90 and not game.pitch.has(Vector2i(31, 17)), "behind the fans there is a pitch and nothing else: %d" % game.pitch.size())
	game.tick_number = first - 5
	var inside := game._add_entity(Skirmish.HUMAN, "melee", Vector2i(31, 10))
	var late := game._add_entity(Skirmish.HUMAN, "melee", Vector2i(31, 21))
	var caught := game._add_entity(Skirmish.HUMAN, "melee", Vector2i(32, 15))
	game.district_side = Skirmish.HUMAN
	game.district_progress = 1100
	check(game.issue(Skirmish.HUMAN, "move", late, Vector2i(33, 9)).ok, "before kick-off you can still walk in")
	while game.tick_number < first:
		game.tick()
	var progress := game.district_progress
	var money := game.balance(Skirmish.HUMAN, "varos")
	check(game.district_state == "match_day", "the referee stops the clock")
	check(game.issue(Skirmish.HUMAN, "move", late, Vector2i(33, 9)).reason == "tunnels_packed" and game.issue(Skirmish.HUMAN, "attack_move", inside, Vector2i(31, 21)).reason == "tunnels_packed", "nobody goes in or out")
	game.entities[late].merge({"job": "move", "order_pos": Vector2i(33, 9), "path": game._route_until(Vector2i(31, 21), func(tile: Vector2i) -> bool: return tile == Vector2i(31, 16))}, true)
	game.entities[late].path.append_array([Vector2i(31, 15), Vector2i(31, 14)])
	check(game.issue(Skirmish.HUMAN, "move", caught, Vector2i(33, 11)).ok, "whoever is in the tunnel can step off it")
	for i in 440:
		game.tick()
	check(game.district_progress == progress and game.result == "", "a hold neither grows nor runs out: %d" % game.district_progress)
	check(game.balance(Skirmish.HUMAN, "varos") - money in [21, 22], "the stands pay 1 every 2 seconds: %d" % (game.balance(Skirmish.HUMAN, "varos") - money))
	check(game.entities[late].pos.y >= 16 and game.entities[late].job == "move", "the late one waits at the tunnel: %s %s" % [game.entities[late].pos, game.entities[late].job])
	for i in 60:
		game.tick()
	check(game.pitch.has(game.entities[late].pos) and game.district_state == "human_hold", "and goes in after the whistle: %s" % game.entities[late].pos)
	check(game.district_progress > progress + 40, "the hold goes on where it was")
	game = _new("estadio")
	game.tick_number = first
	money = game.balance(Skirmish.HUMAN, "varos")
	var rival := game._add_entity(Skirmish.COMPUTER, "armored", Vector2i(34, 8))
	var ours := game._add_entity(Skirmish.HUMAN, "armored", Vector2i(29, 11))
	game.issue(Skirmish.HUMAN, "hold", ours)
	game.issue(Skirmish.COMPUTER, "hold", rival)
	for i in 40:
		game.tick()
	check(game.balance(Skirmish.HUMAN, "varos") == money, "with a rival on the pitch nobody is paid")
	var worker: int = game._find(Skirmish.HUMAN, "worker")
	game.entities[worker].pos = Vector2i(33, 11)
	game.tick()
	check(game._build_preserves_worker_routes(Skirmish.HUMAN) and game._ai_sites_stay_reachable(Skirmish.HUMAN), "a worker who stayed to watch does not stop you building")
	var saved: Dictionary = Save.restore(Save.capture(game, "solo_0123456789abcdef0123456789abcdef"), false)
	check(saved.ok and saved.game.gates_shut() and saved.game.pitch == game.pitch and saved.game.state_hash() == game.state_hash(), "a save made during the match comes back during the match: %s" % saved.get("reason", ""))

func _school_visit() -> void:
	var game := _new("castillo")
	var first := int(game.content.map.happening.first)
	game.tick_number = first - 21
	var mine := game._add_entity(Skirmish.HUMAN, "armored", Vector2i(30, 22))
	var theirs := game._add_entity(Skirmish.COMPUTER, "armored", Vector2i(30, 21))
	var far := game._add_entity(Skirmish.COMPUTER, "ranged", Vector2i(27, 22))
	for i in 20:
		game.tick()
	check(game.entities[mine].hp < game.max_health(game.entities[mine]), "they fight until the bus stops")
	game.projectiles.clear()
	game.tick()
	var health := [game.entities[mine].hp, game.entities[theirs].hp, game.entities[far].hp]
	var food := [game.balance(Skirmish.HUMAN, "comida"), game.balance(Skirmish.COMPUTER, "comida")]
	for i in 445:
		game.tick()
	check([game.entities[mine].hp, game.entities[theirs].hp, game.entities[far].hp] == health, "nobody is hit in front of the children")
	check(game.balance(Skirmish.HUMAN, "comida") - food[0] == 22 and game.balance(Skirmish.COMPUTER, "comida") - food[1] == 22, "both clubs get lunch: %s" % [[game.balance(Skirmish.HUMAN, "comida") - food[0], game.balance(Skirmish.COMPUTER, "comida") - food[1]]])
	check(game.district_state == "contested", "standing there still counts")
	for i in 40:
		game.tick()
	check(not game.entities.has(mine) or not game.entities.has(theirs) or [game.entities[mine].hp, game.entities[theirs].hp] != health.slice(0, 2), "and the fight goes on when they leave")
	var outside := game._add_entity(Skirmish.COMPUTER, "melee", Vector2i(26, 28))
	var guard := game._add_entity(Skirmish.HUMAN, "melee", Vector2i(26, 27))
	game.tick_number = first
	for i in 30:
		game.tick()
	check(not game.entities.has(outside) or not game.entities.has(guard) or game.entities[outside].hp < game.max_health(game.entities[outside]), "one street away nobody saw any children")

func _emos_punks() -> void:
	for event in [true, false]:
		for side in [Skirmish.HUMAN, Skirmish.COMPUTER]:
			var game := _new("insurgentes", event)
			game.tick_number = int(game.content.map.happening.first)
			game._add_entity(side, "melee", Vector2i(30, 15))
			for i in 100:
				game.tick()
			check(game.district_progress in ([198, 199, 200, 201] if event else [99, 100, 101]), "the clock runs %s: %d" % ["double" if event else "as always", game.district_progress])
	var game := _new("insurgentes")
	game.tick_number = int(game.content.map.happening.first)
	var ours := game._add_entity(Skirmish.HUMAN, "armored", Vector2i(30, 15))
	game.district_side = Skirmish.HUMAN
	game.district_progress = 1000
	var money := game.balance(Skirmish.HUMAN, "varos")
	var food := game.balance(Skirmish.HUMAN, "comida")
	for i in 80:
		game.tick()
	check(game.balance(Skirmish.HUMAN, "varos") - money == 8 and game.balance(Skirmish.HUMAN, "comida") == food, "the hold's own pay doubles with it, and nobody else pays: %d" % (game.balance(Skirmish.HUMAN, "varos") - money))
	game.entities[ours].hp = 0
	game._add_entity(Skirmish.HUMAN, "armored", Vector2i(30, 16))
	game._add_entity(Skirmish.COMPUTER, "armored", Vector2i(33, 12))
	var before := game.district_progress
	for i in 10:
		game.tick()
	check(game.district_state == "contested" and game.district_progress <= before + 2, "with both clubs there nothing runs")
	game = _new("insurgentes")
	game.tick_number = int(game.content.map.happening.first)
	game._add_entity(Skirmish.HUMAN, "melee", Vector2i(30, 15))
	game.district_side = Skirmish.HUMAN
	game.district_progress = int(game.content.objectives.district_hold_ticks) - 3
	for i in 4:
		game.tick()
	check(game.result == "win" and game.district_progress == int(game.content.objectives.district_hold_ticks), "and an odd tick still wins, exactly: %s %d" % [game.result, game.district_progress])

func _axolotl() -> void:
	for map_id: String in ["romita", "xochimilco"]:
		var ways := {}
		for seed in [5, 6]:
			var game := _new(map_id, true, seed)
			var rule: Dictionary = game.content.map.happening
			game.tick_number = int(rule.first)
			var rows := game.axolotl_walk()
			ways[rows[0][0]] = true
			check(rows.size() == (28 if map_id == "romita" else 48), "%s: from one side of town to the other" % map_id)
			check(game.wet_tiles().size() == 2, "%s: the first row is wet" % map_id)
			game.tick_number += int(rule.every)
			check(game.axolotl_walk()[0] == rows[-1], "%s: the next time it goes back home" % map_id)
			game.tick_number = int(rule.first) + int(rule.ticks) - int(rule.step_ticks) - 1
			check(game.wet_tiles().size() == 2 and game.wet_tiles().has(rows[-1][0]), "%s: the last row dries last" % map_id)
			game.tick_number += 1
			check(game.wet_tiles().is_empty(), "%s: and then it is all dry" % map_id)
		check(ways.size() == 2, "%s: the seed picks which way it goes" % map_id)
		var calm := _new(map_id, false)
		calm.tick_number = 1400
		check(calm.axolotl_walk().is_empty() and calm.wet_tiles().is_empty(), "%s: with surprises off nobody paints anything" % map_id)
	var bad: Dictionary = RulesContent.load_map("romita").data.duplicate(true)
	bad.map.happening.lane = [[0, 13], [20, 14]]
	check(RulesContent.validate(bad).get("reason", "") == "map_happening_invalid", "a walk that stops halfway is refused")
	# One waits at the edge, one is caught inside, and both clubs get the same treatment.
	for side in [Skirmish.HUMAN, Skirmish.COMPUTER]:
		var game := _new("romita")
		var rule: Dictionary = game.content.map.happening
		var column := 8
		var rows := game.axolotl_walk()
		game.tick_number = int(rule.first)
		rows = game.axolotl_walk()
		var index := 0
		while rows[index][0].x != column:
			index += 1
		game.tick_number = int(rule.first) + index * 10 - 1
		var late := game._add_entity(side, "armored", Vector2i(column, 12))
		var caught := game._add_entity(side, "armored", Vector2i(column, 13))
		var order := game.issue(side, "move", late, Vector2i(column, 17))
		check(order.ok, "the order is taken: %s" % order.get("reason", ""))
		check(game.issue(side, "move", caught, Vector2i(column, 17)).ok, "and so is the other one's")
		for i in 100:
			game.tick()
		check(game.entities[late].pos == Vector2i(column, 12) and game.entities[late].job == "move", "nobody steps onto wet paint: %s" % game.entities[late].pos)
		check(game.entities[caught].pos.y > 14, "whoever was in it walks out: %s" % game.entities[caught].pos)
		if side == Skirmish.HUMAN:
			check(game.feedback == "Wet paint. They will cross when it dries.", "and it says why: %s" % game.feedback)
			var saved: Dictionary = Save.restore(Save.capture(game, "solo_0123456789abcdef0123456789abcdef"), false)
			check(saved.ok, "saved in the middle of it: %s" % saved.get("reason", ""))
			for i in 120:
				game.tick()
				saved.game.tick()
			check(saved.game.state_hash() == game.state_hash(), "and the paint dries the same after loading")
		else:
			for i in 120:
				game.tick()
		check(game.entities[late].pos.y > 14, "then it dries and they go on by themselves: %s" % game.entities[late].pos)

func _long_match() -> void:
	# Rival against nobody, through both visits and both matches: no refused orders, and the replay agrees.
	for map_id: String in RulesContent.HAPPENINGS:
		var game := Skirmish.new(Skirmish.POBLANOS, {}, 3, "challenger", map_id, Skirmish.VERACRUZANOS, "", "la_roma" if map_id == "romita" else "conquest", false, true)
		while game.result == "" and game.tick_number < 4300:
			game.tick()
		check(game.ai_rejections == 0, "%s: the rival gives no order the rules refuse: %s" % [map_id, game.ai_last_rejection])
		var replayed: Dictionary = Replay.verify(Replay.record(game))
		check(replayed.ok and replayed.hash == game.state_hash(), "%s: replays to the same state: %s" % [map_id, replayed.get("reason", "")])
