extends SceneTree
const StreetLife = preload("res://ui/street_life.gd")
const Skirmish = preload("res://skirmish.gd")
const Outbox = preload("res://funnel_outbox.gd")
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)
		print("FAIL: ", what)

func _initialize() -> void:
	call_deferred("_run")

func _roads(sim) -> Array:
	var open: Array = []
	for y in sim.map_height:
		for x in sim.map_width:
			var tile := Vector2i(x, y)
			if sim.is_avenue(tile) and not sim._wall(tile) and not sim._in_district(tile):
				open.append(tile)
	return open

func _run() -> void:
	var first = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", "la_roma")
	var block := StreetLife.new(Vector2i(first.map_width, first.map_height), _roads(first), first.entities[first._find(0, "command_post")].pos)
	var heard: Array = []
	for step in 9100:
		for index in StreetLife.DAY.size():
			if block.is_said(index, step * 0.1, (step + 1) * 0.1):
				heard.append(StreetLife.DAY[index].id)
	check(heard == ["basura", "gas", "ella", "fierro", "tortas", "el", "quesas"], "each one is heard once, in order: %s" % [heard])
	check(not range(StreetLife.DAY.size()).any(func(index: int) -> bool: return block.is_said(index, 10.0, 400.0)), "loading a match does not play the whole morning")
	for friend in [false, true]:
		var scenes := {}
		for tenth in int(StreetLife.SHOOT_SECONDS * 10):
			scenes[StreetLife.shoot(tenth * 0.1, friend)[0]] = true
		check(scenes.size() == 3 and scenes.has("pose") and scenes.has("film") and scenes.has("check"), "they pose, film and check: %s" % [scenes.keys()])
	for who in StreetLife.DAY:
		check(load("res://assets/audio/street/%s.mp3" % who.sound) is AudioStream, "%s has a voice" % who.id)

	for map_id in ["la_roma", "la_roma_medium", "la_roma_large", "narvarte", "copilco", "insurgentes", "estadio", "castillo", "xochimilco"]:
		var sim = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		var size := Vector2i(sim.map_width, sim.map_height)
		for side in [0, 1]:
			var life := StreetLife.new(size, _roads(sim), sim.entities[sim._find(side, "command_post")].pos)
			for index in range(StreetLife.DAY.size()).filter(func(i: int) -> bool: return StreetLife.DAY[i].has("speed")):
				var tiles: Array = life.route(index).get("tiles", [])
				var where := "%s, side %d, %s" % [map_id, side, StreetLife.DAY[index].id]
				check(tiles.size() > 8, "there is a way through: " + where)
				if tiles.is_empty():
					continue
				var seen := {}
				for step in tiles.size():
					check(life.roads.has(tiles[step]) and not seen.has(tiles[step]), "only open streets, once each: " + where)
					check(step == 0 or tiles[step].distance_squared_to(tiles[step - 1]) == 1, "no jumps: " + where)
					seen[tiles[step]] = true
				for door: Vector2i in [tiles[0], tiles[-1]]:
					check(door.x == 0 or door.y == 0 or door.x == size.x - 1 or door.y == size.y - 1, "in and out by the edge: " + where)
				var last := Vector2(-1, -1)
				var second := 0.0
				while true:
					var truck: Dictionary = life.drive(index, second)
					if truck.is_empty():
						break
					check(last.x < 0 or last.distance_to(truck.tile) < 0.3, "it drives, never jumps: " + where)
					last = truck.tile
					second += 0.1
				check(second > 8.0 and second < (160.0 if StreetLife.DAY[index].has("with") else 110.0), "it comes and it goes (%.0f s): %s" % [second, where])

	var client = load("res://skirmish_main.tscn").instantiate()
	client.outbox = Outbox.new("user://street-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = "user://street-ui-%d.json" % Time.get_ticks_usec()
	client.audio_settings_path = "user://street-audio-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	client._choose_faction(Skirmish.REGIOS)
	client.set_process(false)
	var sim = client.sim
	sim.ai_enabled = false
	client.hud_ui.sound_mute.button_pressed = false
	client.hud_ui.sound_volume.value = 80
	client._step_street_life()
	for index in StreetLife.DAY.size():
		if StreetLife.DAY[index].has("with"):
			var way: Dictionary = client.street_life.route(index)
			var at: Vector2i = way.tiles[int(way.stop)]
			for thing: Vector2i in sim.source_tiles:
				check(thing.distance_to(at) >= 2.0, "%s has room for a picture: %s is at %s" % [StreetLife.DAY[index].id, thing, at])
	var before: String = sim.state_hash()
	var shown := {}
	for tick in range(0, 9000, 2):
		sim.tick_number = tick
		client._step_street_life()
		for passing in client.street_passing:
			shown[passing.art] = true
			var near := false
			for x in range(-1, 2):
				for y in range(-1, 2):
					near = near or sim.is_visible(Skirmish.HUMAN, Vector2i(passing.tile.round()) + Vector2i(x, y))
			check(near, "nobody shows where you can't see: %s" % passing.art)
	sim.tick_number = 0
	check(sim.state_hash() == before, "the street never touches the match")
	for part in ["truck_basura", "truck_gas", "truck_fierro", "bellman", "stand_tortas", "stand_quesas", "ella", "el"]:
		check(shown.keys().any(func(id: String) -> bool: return id.contains(part) if part.length() > 4 else id == part), "%s passes by home" % part)
	for spot: Vector2i in client.street_spots.values():
		check(sim._walkable(spot) and client._terrain_id(spot).contains("sidewalk"), "a stand stands on the pavement")
	client._step_maqueta_life(0.1)
	check(client.critters.filter(func(critter: Dictionary) -> bool: return critter.kind == "firulais").size() >= 3, "dogs live here")

	sim.tick_number = 1019
	client._step_street_life()
	sim.tick_number = 1021
	client._step_street_life()
	check(client.street_voice.stream != null and client.street_voice.stream.resource_path.ends_with("gas.mp3"), "you hear the gas truck")
	sim.city_busy = true  # Rush hour waits until somebody's city has grown
	sim.tick_number = int(sim.content.city.payday_tick) - 1
	client._step_street_life()
	sim.tick_number += 2
	client._step_street_life()
	check(sim.rush_ticks_left() > 0 and client.street_voice.stream.resource_path.ends_with("pesero.mp3"), "Rush hour honks")
	client.street_voice.stream = null
	client.hud_ui.sound_mute.button_pressed = true
	sim.tick_number = 1019
	client._step_street_life()
	sim.tick_number = 1021
	client._step_street_life()
	check(client.street_voice.stream == null, "mute is mute")
	client.reduced_motion = true
	client._step_street_life()
	check(not client.street_passing.is_empty(), "less motion still shows who passes")
	client._set_art_style(true)
	client._step_street_life()
	check(client.street_passing.is_empty(), "Maqueta keeps its own street")
	client._set_art_style(false)
	for map_id in ["la_roma_medium", "la_roma_large", "narvarte", "copilco", "insurgentes", "estadio", "castillo", "xochimilco"]:
		client.sim = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		for tick in [2300, 2310, 4900, 4910]:
			client.sim.tick_number = tick
			client._step_street_life()
		check(client.street_spots.size() == 2, "both stands find their corner in %s" % map_id)
	print("Street life test: %d failures" % failures)
	quit(1 if failures else 0)
