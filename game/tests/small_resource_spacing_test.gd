extends SceneTree

const Skirmish = preload("res://skirmish.gd")
const RulesContent = preload("res://rules_content.gd")
var failures := 0

func _initialize() -> void:
	for map_id in ["la_roma", "narvarte", "copilco"]:
		var loaded := RulesContent.load_map(map_id)
		check(loaded.ok, "%s authored map validates" % map_id)
		if not loaded.ok:
			continue
		var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		game.ai_enabled = false
		_check_fair(map_id, game)
		for side in [Skirmish.HUMAN, Skirmish.COMPUTER]:
			var positions: Array[Vector2i] = []
			var worker: Dictionary = game.entities[game._find(side, "worker")]
			for resource_id in Skirmish.RESOURCE_IDS:
				var source: Dictionary = game.resource_sources[side][resource_id]
				positions.append(source.pos)
				var route: Array[Vector2i] = game._route_until(worker.pos, func(tile: Vector2i) -> bool: return game._distance(tile, source.pos) == 1)
				check(not game._wall(source.pos) and (not route.is_empty() or game._distance(worker.pos, source.pos) == 1),
					"%s side %d can reach %s" % [map_id, side, resource_id])
			for a in positions.size():
				for b in range(a + 1, positions.size()):
					check(game._distance(positions[a], positions[b]) >= 4,
						"%s side %d resource sites are spaced apart" % [map_id, side])
	print("Small resource spacing checks: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)

## Opposite corners of a 40 x 40 board, each the other's reflection, with nothing out of reach.
func _check_fair(map_id: String, game) -> void:
	var map: Dictionary = game.content.map
	var far := Vector2i(game.map_width - 1, game.map_height - 1)
	check(far == Vector2i(39, 39), "%s is 40 x 40" % map_id)
	for y in game.map_height:
		for x in game.map_width:
			var tile := Vector2i(x, y)
			check(game._wall(tile) == game._wall(far - tile) and game.elevated_tiles.has(tile) == game.elevated_tiles.has(far - tile)
				and game.is_avenue(tile) == game.is_avenue(far - tile) and game._in_district(tile) == game._in_district(far - tile), "%s is the same from both corners at %s" % [map_id, str(tile)])
	var posts: Array = map.command_posts
	check(game._point(posts[1]) == far - Vector2i(1, 1) - game._point(posts[0]), "%s homes sit in opposite corners" % map_id)
	for resource_id in Skirmish.RESOURCE_IDS:
		check(game.resource_sources[1][resource_id].pos == far - game.resource_sources[0][resource_id].pos, "%s mirrors %s" % [map_id, resource_id])
	check(game.metro_stations[1] == far - game.metro_stations[0], "%s mirrors the Metro" % map_id)
	var reached := {game._point(map.workers[0]): true}
	var queue: Array = reached.keys()
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step in Skirmish.ROUTE_STEPS:
			var next: Vector2i = at + step
			if not reached.has(next) and Rect2i(0, 0, game.map_width, game.map_height).has_point(next) and not game._wall(next):
				reached[next] = true
				queue.append(next)
	for y in game.map_height:
		for x in game.map_width:
			check(reached.has(Vector2i(x, y)) or game._wall(Vector2i(x, y)), "%s leaves no corner cut off: %d, %d" % [map_id, x, y])

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failures += 1
