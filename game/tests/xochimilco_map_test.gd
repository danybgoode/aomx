extends SceneTree
# The Xochimilco map: canals everybody crosses by the bridges and one boat that does not need them, a fair board, and a drawing for everything on it.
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
	var loaded := RulesContent.load_map("xochimilco")
	check(loaded.ok, "the map validates: " + str(loaded.get("reason", "ok")))
	if not loaded.ok:
		quit(1)
		return
	_check_rules()
	_check_fairness()
	await _check_drawing()
	if failures == 0:
		print("Xochimilco map checks: PASS")
	quit(1 if failures else 0)

func _new(seed: int = 5) -> Skirmish:
	return Skirmish.new(Skirmish.REGIOS, {}, seed, "standard", "xochimilco")

func _check_rules() -> void:
	var game := _new()
	game.ai_enabled = false
	check(game.map_width == 64 and game.map_height == 48, "the board is 64 by 48")
	check(game.is_avenue(Vector2i(28, 44)) and not game.is_avenue(Vector2i(10, 31)), "the avenue jams, the streets do not")
	check(game._in_district(Vector2i(31, 30)) and game._walkable(Vector2i(31, 30)), "the dock is the place to hold")
	for bridge: Vector2i in [Vector2i(8, 17), Vector2i(18, 20), Vector2i(23, 7), Vector2i(24, 31), Vector2i(31, 25), Vector2i(38, 32), Vector2i(55, 17)]:
		check(game.ground[bridge.y][bridge.x] == "b" and game._walkable(bridge), "you can cross at %s" % bridge)
	check(game.canal_tiles.size() > 100, "there is water to sail")
	for tile: Vector2i in game.canal_tiles:
		check(game._wall(tile) and game.ground[tile.y][tile.x] == "w", "a canal is water and nobody walks on it: %s" % tile)
		check(STEPS.any(func(way: Vector2i) -> bool: return game._walkable(tile + way)), "whoever floats at %s can be reached from land" % tile)
	_check_boat()
	var bad: Dictionary = loaded_copy()
	bad.map.ground[3] = bad.map.ground[3].substr(1)
	check(RulesContent.validate(bad).get("reason", "") == "map_ground_invalid", "a short row of ground is refused")
	bad = loaded_copy()
	bad.map.ground[3] = "?" + bad.map.ground[3].substr(1)
	check(RulesContent.validate(bad).get("reason", "") == "map_ground_invalid", "an unknown kind of ground is refused")
	bad = loaded_copy()
	bad.map.scenery.append(["tree", 32, 20])
	check(RulesContent.validate(bad).get("reason", "") == "map_scenery_invalid", "a tree nobody can bump into is refused")
	bad = loaded_copy()
	bad.map.canal_tiles.append([31, 31])
	check(RulesContent.validate(bad).get("reason", "") == "map_canal_tiles_invalid", "a canal you can walk on is refused")
	game._add_entity(Skirmish.HUMAN, "melee", Vector2i(31, 30))
	for i in game.hold_unlock_tick() + int(game.content.objectives.district_hold_ticks) + 5:
		game.tick()
	check(game.result == "win" and game.result_reason == "district", "holding the dock wins")
	var played := _new(9)
	for i in 900:
		played.tick()
	var saved: Dictionary = Save.restore(Save.capture(played, "solo_0123456789abcdef0123456789abcdef"))
	check(saved.ok and saved.game.state_hash() == played.state_hash(), "a match survives save and resume")
	var replayed: Dictionary = Replay.verify(Replay.record(played))
	check(replayed.ok and replayed.hash == played.state_hash(), "a match replays to the same state")

## The Veracruzanos' boat goes by water; the same order sends anybody else to the bridge.
func _check_boat() -> void:
	var game := Skirmish.new(Skirmish.VERACRUZANOS, {}, 5, "standard", "xochimilco", Skirmish.OAXAQUENOS)
	game.ai_enabled = false
	var bank := Vector2i(23, 36)
	var dock := Vector2i(28, 34)
	var boat: int = game._add_entity(Skirmish.HUMAN, "siege", bank)
	var broker: int = game._add_entity(Skirmish.COMPUTER, "siege", Vector2i(23, 34))
	var walker: int = game._add_entity(Skirmish.HUMAN, "melee", Vector2i(22, 36))
	var by_water: Array[Vector2i] = game._route_to(bank, dock)
	var on_foot: Array[Vector2i] = game._route_to(Vector2i(22, 36), dock)
	check(by_water.any(func(tile: Vector2i) -> bool: return game.canal_tiles.has(tile)), "she takes the canal")
	check(by_water.size() == game._distance(bank, dock) and on_foot.size() > by_water.size(), "and it is a shortcut: %d steps, %d on foot" % [by_water.size(), on_foot.size()])
	check(on_foot.all(game._walkable), "everybody else goes round by the bridge")
	check(game._route_to(Vector2i(23, 34), dock).all(game._walkable), "a Broker does too")
	check(game._line_visible(bank, dock), "nobody loses sight across the water")
	var water := Vector2i(24, 36)
	check(not game.issue(Skirmish.HUMAN, "move", walker, water).ok, "a person will not walk into the canal")
	check(game.issue(Skirmish.HUMAN, "move", boat, water).ok, "she can wait on the water")
	for i in 60:
		game.tick()
	check(game.entities[boat].pos == water, "and she does: %s" % game.entities[boat].pos)
	var saved: Dictionary = Save.restore(Save.capture(game, "solo_0123456789abcdef0123456789abcdef"))
	check(saved.ok and saved.game.state_hash() == game.state_hash(), "a boat on the water survives save and resume: " + str(saved.get("reason", "")))
	# A friend on the bank is in her way: he stays dry.
	game.entities[walker].pos = bank
	check(not game._can_trade_places(game.entities[boat], game.entities[walker]), "nobody steps into the water to let her land")
	game.entities.erase(broker)
	broker = game._add_entity(Skirmish.COMPUTER, "siege", Vector2i(28, 36))
	var foe: int = game._add_entity(Skirmish.COMPUTER, "melee", Vector2i(27, 34))
	game._refresh_visibility()
	for enemy: int in [broker, foe]:
		var shot: Dictionary = game.issue(Skirmish.COMPUTER, "attack", enemy, boat)
		check(shot.ok, "she can be hit there: " + str(shot.reason))
	check(not game.entities[foe].path.is_empty() and game._walkable(game.entities[foe].path[-1]), "from the bank, with dry feet")
	game.entities.erase(foe)
	game.entities.erase(broker)
	check(game.issue(Skirmish.HUMAN, "move", boat, dock).ok, "she lands on the other side")
	for i in 200:
		game.tick()
	check(game.entities.has(boat) and game.entities[boat].pos == dock, "and gets there")
	var plain := Skirmish.new(Skirmish.VERACRUZANOS, {}, 5, "standard", "castillo", Skirmish.OAXAQUENOS)
	check(plain.canal_tiles.is_empty(), "the lake at Chapultepec is for rowing")

func loaded_copy() -> Dictionary:
	return RulesContent.load_map("xochimilco").data.duplicate(true)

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
	var plaza := [_beside(routes[0], Vector2i(31, 30)), _beside(routes[1], Vector2i(32, 30))]
	check(absi(plaza[0] - plaza[1]) <= 1, "both clubs reach the dock together: %s" % [plaza])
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
	client._choose_map(Skirmish.MAP_IDS.find("xochimilco"))
	check("dock" in client._goal_text(), "the setup names the dock")
	client._start_match("regios")
	await process_frame
	check(client.sim.map_id == "xochimilco" and client._center_name() == "the dock", "the match is about the dock")
	client._read_scenery()
	var drawn := {}
	for thing: Dictionary in client.scenery:
		check(client.art.textures.has(thing.art), "%s has a drawing" % thing.art)
		drawn[thing.tile] = thing
		if thing.art in ["px_prop_tree", "px_prop_jacaranda", "px_prop_columna", "px_prop_leon", "px_prop_estela", "px_prop_ahuejote"] or thing.art.begins_with("px_prop_trajinera") or thing.art.begins_with("px_prop_lirio"):
			continue
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			drawn[thing.tile + way] = thing
	for tile: Array in client.sim.content.map.blocked_tiles:
		check(drawn.has(_at(tile)) or client.sim.ground[int(tile[1])][int(tile[0])] == "w", "the wall at %s is something you can see" % [tile])
	for spot: Array in [[Vector2i(24, 36), "water"], [Vector2i(31, 30), "plaza"], [Vector2i(24, 31), "bridge_0"], [Vector2i(8, 17), "bridge_1"], [Vector2i(1, 1), "chinampa"]]:
		check(client._terrain_id(spot[0]).contains(spot[1]) and client.art.textures.has(client.art.resolve(client._terrain_id(spot[0]))), "%s is drawn as %s: %s" % [spot[0], spot[1], client._terrain_id(spot[0])])
	client._set_art_style(false)
	var boat: Dictionary = client.sim.entities[client.sim._add_entity(Skirmish.COMPUTER, "siege", Vector2i(24, 36))]
	client.sim.factions[Skirmish.COMPUTER] = Skirmish.VERACRUZANOS
	client.looks.clear()
	await process_frame
	var afloat: Array = [0.0, 210.0, 420.0, 630.0].map(func(ms: float) -> Texture2D: return client.pixel_actor.pose("trajinera", "red", "sail", client.unit_heading.get(boat.id, Vector2(1, 0.5)), ms).texture)
	check(client._pixel_pose(boat, client._actor_art_id(boat)).texture in afloat, "on the water she loses the wheels")
	client._set_art_style(true)
	check(client.art.textures.has(client._terrain_id(Vector2i(24, 36))) and client.art.textures.has(client._terrain_id(Vector2i(24, 31))), "Maqueta has canals and bridges to draw")
	client._set_art_style(false)
	client.queue_free()
	await process_frame
