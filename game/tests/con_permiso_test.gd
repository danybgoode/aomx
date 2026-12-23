extends SceneTree

# Friends give way, workers take the free side of a source, and sight is round.
const Skirmish = preload("res://skirmish.gd")
const Replay = preload("res://skirmish_replay.gd")
const Newcomer = preload("res://tests/newcomer_opening_test.gd")
const SMALL_MAPS := ["la_roma", "narvarte", "copilco"]
const HELD_LIMIT := 0.17
var failures := 0

func _initialize() -> void:
	_check_passing()
	_check_who_stays()
	_check_working_friend()
	_check_free_side()
	_check_line_keeps_turns()
	_check_settles_beside_friend()
	_check_building_site()
	_check_plugged_gap()
	_check_round_sight()
	for map_id in SMALL_MAPS:
		_check_flow(map_id)
	print("Con permiso checks finished with %d failures." % failures)
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _quiet() -> RefCounted:
	var game = Skirmish.new()
	game.ai_enabled = false
	return game

func _walk(game: RefCounted, id: int, to: Vector2i, limit: int) -> int:
	check(game.issue(Skirmish.HUMAN, "move", id, to).ok, "move order accepted")
	for n in limit:
		game.tick()
		if game.entities[id].pos == to:
			return n + 1
	return -1

func _check_passing() -> void:
	var alone := _quiet()
	var free_time := _walk(alone, alone._add_entity(Skirmish.HUMAN, "melee", Vector2i(3, 10)), Vector2i(6, 10), 60)
	var game := _quiet()
	var walker: int = game._add_entity(Skirmish.HUMAN, "melee", Vector2i(3, 10))
	var parked: int = game._add_entity(Skirmish.HUMAN, "melee", Vector2i(4, 10))
	check(free_time > 0 and _walk(game, walker, Vector2i(6, 10), 60) == free_time, "a parked friend costs the walker no time")
	for n in 9:
		game.tick()
	check(game.entities[parked].pos == Vector2i(4, 10) and game.entities[parked].path.is_empty() and game.entities[parked].job == "idle", "the parked friend goes back to where it was left")

func _check_who_stays() -> void:
	for who in ["enemy", "hold", "fighting"]:
		var game := _quiet()
		var walker: Dictionary = game.entities[game._add_entity(Skirmish.HUMAN, "melee", Vector2i(3, 10))]
		var other: Dictionary = game.entities[game._add_entity(Skirmish.COMPUTER if who == "enemy" else Skirmish.HUMAN, "melee", Vector2i(4, 10))]
		if who == "hold":
			other.job = "hold"
		elif who == "fighting":
			other.cooldown = 5
		walker.path.assign([Vector2i(4, 10), Vector2i(5, 10)])
		check(not game._can_trade_places(walker, other) or who == "enemy", who + " keeps its tile")
		walker.job = "move"
		walker.order_pos = Vector2i(5, 10)
		for n in 3:
			game.tick()
		check(other.pos == Vector2i(4, 10), who + " was not pushed")

func _check_working_friend() -> void:
	var game := _quiet()
	var source: Dictionary = game.resource_sources[Skirmish.HUMAN].comida
	var spot := Vector2i(-1, -1)
	for step in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		var tile: Vector2i = source.pos + step
		if game._walkable(tile) and game._walkable(tile + Vector2i(step.y, step.x)) and game._walkable(tile - Vector2i(step.y, step.x)) and game._unit_at(tile) == -1:
			spot = tile
			break
	check(spot.x >= 0, "the source has an open side")
	var side_step := Vector2i((spot - source.pos).y, (spot - source.pos).x)
	var worker: int = game._add_entity(Skirmish.HUMAN, "worker", spot)
	check(game.issue(Skirmish.HUMAN, "gather", worker, source.pos).ok, "gather order accepted")
	var walker: Dictionary = game.entities[game._add_entity(Skirmish.HUMAN, "melee", spot - side_step)]
	walker.job = "move"
	walker.order_pos = spot + side_step
	walker.path.assign([spot, spot + side_step])
	var stepped := false
	for n in 30:
		game.tick()
		stepped = stepped or game.entities[worker].pos != spot
	check(stepped and walker.pos == spot + side_step, "a working friend lets the walker through")
	check(game.entities[worker].pos == spot and game.entities[worker].job == "gather", "and goes back to the same work")

func _check_free_side() -> void:
	var game := _quiet()
	var source: Dictionary = game.resource_sources[Skirmish.HUMAN].comida
	var crew: Array[int] = []
	for y in range(5, 12):
		for x in range(3, 6):
			if crew.size() < 3 and game._walkable(Vector2i(x, y)) and game._unit_at(Vector2i(x, y)) == -1:
				crew.append(game._add_entity(Skirmish.HUMAN, "worker", Vector2i(x, y)))
	for id in crew:
		check(game.issue(Skirmish.HUMAN, "gather", id, source.pos).ok, "crew takes the order")
	var together := false
	for n in 90:
		game.tick()
		together = together or crew.all(func(id: int) -> bool: return game._distance(game.entities[id].pos, source.pos) == 1)
	check(together, "three workers use three sides of a source at once")

func _check_line_keeps_turns() -> void:
	var game := _quiet()
	var first: Dictionary = game.entities[game._add_entity(Skirmish.HUMAN, "worker", Vector2i(4, 10))]
	var second: Dictionary = game.entities[game._add_entity(Skirmish.HUMAN, "worker", Vector2i(3, 10))]
	first.path.assign([Vector2i(5, 10)])
	first.blocked_ticks = 6
	second.path.assign([Vector2i(4, 10), Vector2i(5, 10)])
	check(not game._can_trade_places(second, first), "nobody jumps the line")
	second.path.assign([Vector2i(4, 10), Vector2i(4, 11)])
	check(game._can_trade_places(second, first), "someone with other business gets through")

func _check_settles_beside_friend() -> void:
	var game := _quiet()
	var walker: int = game._add_entity(Skirmish.HUMAN, "melee", Vector2i(3, 10))
	check(game.issue(Skirmish.HUMAN, "move", walker, Vector2i(6, 10)).ok, "move order accepted")
	var late: Dictionary = game.entities[game._add_entity(Skirmish.HUMAN, "melee", Vector2i(6, 10))]
	late.job = "hold"
	for n in 30:
		game.tick()
	check(game.entities[walker].job == "idle" and game._distance(game.entities[walker].pos, Vector2i(6, 10)) == 1, "a taken destination ends right beside it")

func _check_building_site() -> void:
	var game := _quiet()
	for resource_id in Skirmish.RESOURCE_IDS:
		game._add_balance(Skirmish.HUMAN, resource_id, 100)
	var at := Vector2i(4, 12)
	var crew: Array[int] = []
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
		crew.append(game._add_entity(Skirmish.HUMAN, "melee", at + offset))
	var builder: int = game._add_entity(Skirmish.HUMAN, "worker", Vector2i(2, 11))
	check(not game._clear_footprint(at), "people stand on the site")
	check(game.issue(Skirmish.HUMAN, "build", builder, {"kind": "housing", "pos": at}).ok, "a building can start where your own people idle")
	for n in 40:
		game.tick()
	var places := {}
	for id in crew:
		places[game.entities[id].pos] = true
		check(not game._contains(at, game.entities[id].pos), "everybody stepped off the site")
	check(places.size() == 4, "each to a tile of their own")
	var other := _quiet()
	for resource_id in Skirmish.RESOURCE_IDS:
		other._add_balance(Skirmish.HUMAN, resource_id, 100)
	other._add_entity(Skirmish.COMPUTER, "melee", at)
	check(not other._clear_footprint(at, Skirmish.HUMAN), "an enemy still blocks the site")

func _check_plugged_gap() -> void:
	var game := _quiet()
	for x in game.map_width:
		for y in [9, 11]:
			game.blocked_tiles[Vector2i(x, y)] = true
	var fighter: Dictionary = game.entities[game._add_entity(Skirmish.HUMAN, "melee", Vector2i(2, 10))]
	var plug: int = game._add_entity(Skirmish.COMPUTER, "melee", Vector2i(3, 10))
	var beyond: int = game._add_entity(Skirmish.COMPUTER, "melee", Vector2i(5, 10))
	game.entities[plug].job = "hold"
	game.rebuild_navigation()
	check(game.issue(Skirmish.HUMAN, "attack", fighter.id, beyond).ok, "attack order accepted")
	var health: int = game.entities[plug].hp
	for n in 60:
		game.tick()
	check(not game.entities.has(plug) or game.entities[plug].hp < health, "a fighter hits the enemy who plugs the way")

func _check_round_sight() -> void:
	var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", "la_roma_large")
	game.blocked_tiles.clear()
	game.cliff_tiles.clear()
	game.elevated_tiles.clear()
	game.sight_cache.clear()
	var center := Vector2i(30, 30)
	for radius in [5, 6, 7]:
		var seen: Dictionary = game._sight_for(center, radius)
		var before: int = 2 * radius * radius + 2 * radius + 1
		check(absi(seen.size() - before) * 20 <= before, "radius %d lights about the same ground: %d against %d" % [radius, seen.size(), before])
		for tile in seen:
			var d: Vector2i = tile - center
			check(seen.has(center + Vector2i(-d.y, d.x)) and seen.has(center + Vector2i(-d.x, d.y)), "sight is the same on every side")
	var five: Dictionary = game._sight_for(center, 5)
	check(five.has(center + Vector2i(3, 3)) and five.has(center + Vector2i(4, 0)) and not five.has(center + Vector2i(5, 0)), "sight has round corners, not points")

## The promise of the sprint: people out of each other's way (it was 46-51% held up), every faction, with a match that replays exactly.
func _check_flow(map_id: String) -> void:
	var pilot = Newcomer.new()
	var walking := 0
	var held := 0
	var in_line := 0
	for index in Skirmish.FACTION_IDS.size():
		var rival: String = Skirmish.FACTION_IDS[(index * 3 + 1) % Skirmish.FACTION_IDS.size()]
		var game = Skirmish.new(Skirmish.FACTION_IDS[index], {}, 1, "standard", map_id, rival)
		var bought := 0
		while game.tick_number < 4500 and game.result == "":
			if game.tick_number % 30 == index * 7:
				bought += pilot._think(game, bought)
			game.tick()
			for unit in game.entities.values():
				if unit.hp > 0 and unit.kind in game.content.units and not unit.path.is_empty():
					walking += 1
					if unit.blocked_ticks == 0:
						continue
					# All four sides of the source are taken: that is a line, not a jam.
					if unit.job in ["gather", "plant"] and unit.path.size() <= 2 and not game._has_free_approach(unit.order_pos, false):
						in_line += 1
					else:
						held += 1
		if index == 0:
			check(Replay.verify(Replay.record(game)).ok, map_id + " replays exactly")
	var share := float(held) / float(maxi(1, walking))
	print("%s: %.1f%% of walking time held up by others, %.1f%% in line at a full source" % [map_id, share * 100.0, 100.0 * in_line / maxi(1, walking)])
	check(share < HELD_LIMIT, "%s keeps people moving: %.1f%%" % [map_id, share * 100.0])
	pilot.free()
