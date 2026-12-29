extends SceneTree
# The Chapultepec Castle map: a castle on a hill, six columns you can walk between, a fair board, and a drawing for everything that stands on it.
const Scene = preload("res://skirmish_main.tscn")
const RulesContent = preload("res://rules_content.gd")
const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
const STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func _run() -> void:
	var loaded := RulesContent.load_map("castillo")
	check(loaded.ok, "the map validates: " + str(loaded.get("reason", "ok")))
	if not loaded.ok:
		quit(1)
		return
	_check_rules()
	_check_fairness()
	await _check_drawing()
	if failures == 0:
		print("Castle map checks: PASS")
	quit(1 if failures else 0)

func _new(seed: int = 5) -> Skirmish:
	return Skirmish.new(Skirmish.REGIOS, {}, seed, "standard", "castillo")

func _check_rules() -> void:
	var game := _new()
	game.ai_enabled = false
	check(game.map_width == 64 and game.map_height == 48, "the board is 64 by 48")
	check(game.is_avenue(Vector2i(28, 30)) and game.is_avenue(Vector2i(50, 13)), "Circuito Interior and Reforma are avenues")
	check(game.ground[33][2] == "r" and not game.is_avenue(Vector2i(2, 33)), "a street of Condesa is asphalt and never jams")
	check(not game.is_avenue(Vector2i(-1, 0)) and not game.is_avenue(Vector2i(64, 0)), "nothing outside the board is an avenue")
	check(game._in_district(Vector2i(31, 25)) and not game._wall(Vector2i(31, 25)) and game._wall(Vector2i(31, 23)), "the six columns are the place to hold, around the statue")
	for between: Vector2i in [Vector2i(29, 20), Vector2i(29, 22), Vector2i(31, 20), Vector2i(34, 20), Vector2i(34, 22)]:
		check(not game._wall(between), "you can walk between the columns at %s" % between)
	check(game._wall(Vector2i(30, 8)) and game._wall(Vector2i(30, 13)), "nobody climbs the hill")
	var bad: Dictionary = loaded_copy()
	bad.map.ground[3] = bad.map.ground[3].substr(1)
	check(RulesContent.validate(bad).get("reason", "") == "map_ground_invalid", "a short row of ground is refused")
	bad = loaded_copy()
	bad.map.ground[3] = "?" + bad.map.ground[3].substr(1)
	check(RulesContent.validate(bad).get("reason", "") == "map_ground_invalid", "an unknown kind of ground is refused")
	bad = loaded_copy()
	bad.map.scenery.append(["tree", 32, 20])
	check(RulesContent.validate(bad).get("reason", "") == "map_scenery_invalid", "a tree nobody can bump into is refused")
	game._add_entity(Skirmish.HUMAN, "melee", Vector2i(31, 25))
	for i in game.hold_unlock_tick() + int(game.content.objectives.district_hold_ticks) + 5:
		game.tick()
	check(game.result == "win" and game.result_reason == "district", "holding the six columns wins")
	var played := _new(9)
	for i in 900:
		played.tick()
	var saved: Dictionary = Save.restore(Save.capture(played, "solo_0123456789abcdef0123456789abcdef"))
	check(saved.ok and saved.game.state_hash() == played.state_hash(), "a match survives save and resume")
	var replayed: Dictionary = Replay.verify(Replay.record(played))
	check(replayed.ok and replayed.hash == played.state_hash(), "a match replays to the same state")

func loaded_copy() -> Dictionary:
	return RulesContent.load_map("castillo").data.duplicate(true)

func _check_fairness() -> void:
	var game := _new()
	var solid := {}
	for y in game.map_height:
		for x in game.map_width:
			if game._wall(Vector2i(x, y)) or game.source_tiles.has(Vector2i(x, y)):
				solid[Vector2i(x, y)] = true
	var map: Dictionary = game.content.map
	var routes := [_walk(_at(map.workers[0]), solid), _walk(_at(map.workers[1]), solid)]
	for group: Dictionary in [game.resource_sources, game.expansion_sources]:
		for resource_id in Skirmish.RESOURCE_IDS:
			var steps := [_beside(routes[0], group[0][resource_id].pos), _beside(routes[1], group[1][resource_id].pos)]
			check(steps[0] < 70 and absi(steps[0] - steps[1]) <= 1, "%s is as far from one home as from the other: %s" % [resource_id, steps])
	var plaza := [_beside(routes[0], Vector2i(31, 26)), _beside(routes[1], Vector2i(32, 26))]
	check(absi(plaza[0] - plaza[1]) <= 1, "both clubs reach the monument together: %s" % [plaza])
	check(routes[0].size() == game.map_width * game.map_height - solid.size(), "nobody can be walled in")

func _walk(from: Vector2i, solid: Dictionary) -> Dictionary:
	var steps := {from: 0}
	var line: Array[Vector2i] = [from]
	var index := 0
	while index < line.size():
		var tile := line[index]
		index += 1
		for way in STEPS:
			var next := tile + way
			if next.x >= 0 and next.y >= 0 and next.x < 64 and next.y < 48 and not solid.has(next) and not steps.has(next):
				steps[next] = int(steps[tile]) + 1
				line.append(next)
	return steps

func _beside(steps: Dictionary, tile: Vector2i) -> int:
	var least := 999
	for way in STEPS:
		least = mini(least, int(steps.get(tile + way, 999)))
	return least

func _at(raw: Array) -> Vector2i:
	return Vector2i(int(raw[0]), int(raw[1]))

func _check_drawing() -> void:
	root.size = Vector2i(1280, 800)
	var client = Scene.instantiate()
	root.add_child(client)
	await process_frame
	client.selected_objective = "la_roma"
	client._choose_map(Skirmish.MAP_IDS.find("castillo"))
	check("Castle" in client._goal_text(), "the setup names the Castle")
	client._start_match("regios")
	await process_frame
	check(client.sim.map_id == "castillo" and client._center_name() == "the six columns", "the match is about the six columns")
	client._read_scenery()
	var drawn := {}
	for thing: Dictionary in client.scenery:
		check(client.art.textures.has(thing.art), "%s has a drawing" % thing.art)
		drawn[thing.tile] = thing
		if thing.art in ["px_prop_tree", "px_prop_jacaranda", "px_prop_columna", "px_prop_leon", "px_prop_estela", "px_prop_ahuehuete"] or thing.art.begins_with("px_prop_castillo/") or thing.art.begins_with("px_prop_lancha"):
			continue
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			drawn[thing.tile + way] = thing
	for tile: Array in client.sim.content.map.blocked_tiles:
		check(drawn.has(_at(tile)) or client.sim.ground[int(tile[1])][int(tile[0])] == "w", "the wall at %s is something you can see" % [tile])
	check(not client.halves.is_empty(), "slanted avenues have half tiles")
	for half: Vector2i in client.halves:
		check(client.sim.ground[half.y][half.x] not in ["a", "r"], "half a street never lies on a whole one")
	check(client._terrain_id(Vector2i(46, 8)).contains("water") and client._terrain_id(Vector2i(31, 25)).contains("plaza"), "the lake and the esplanade are drawn as what they are")
	client._set_art_style(true)
	check(client.art.textures.has(client._terrain_id(Vector2i(46, 8))), "Maqueta has a lake to draw")
	client._set_art_style(false)
	client.queue_free()
	await process_frame
