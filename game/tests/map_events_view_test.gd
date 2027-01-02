extends SceneTree
## The people of match day and the school visit: same second, same scene; nobody jumps, and everybody goes home.

const MapEvents = preload("res://ui/map_events.gd")
const Skirmish = preload("res://skirmish.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + text)

func _run() -> void:
	var corner := Vector2(28, 7)
	check(MapEvents.players(-9.5, corner).is_empty() and MapEvents.players(60.0, corner).is_empty(), "the pitch is empty before and after")
	check(MapEvents.players(12.3, corner) == MapEvents.players(12.3, corner), "the same second is the same scene")
	check(MapEvents.players(12.0, corner).size() == 12, "ten players, a referee and a ball")
	var last := MapEvents.players(0.5, corner)
	var fastest := 0.0
	for step in range(1, 440):
		var now := MapEvents.players(0.5 + step * 0.1, corner)
		for index in 11:
			fastest = maxf(fastest, now[index].tile.distance_to(last[index].tile))
			check(Rect2(corner - Vector2(1.6, 0.5), Vector2(10, 7)).has_point(now[index].tile), "%s stays on the grass at %.1f" % [now[index].who, step * 0.1])
		last = now
	check(fastest < 0.75, "nobody jumps across the pitch (%.2f tiles in a tenth)" % fastest)
	check(MapEvents.ball(MapEvents.goal_second() + 0.6).x > 7.0, "the goal is a goal")
	check(MapEvents.stand_state(Vector2(5, 5), -20.0, false) == -1 and MapEvents.stand_state(Vector2(5, 5), 10.0, true) == 1, "an empty stadium first, and still stands with reduced motion")
	var states := {}
	for angle in 24:
		states[MapEvents.stand_state(Vector2.from_angle(angle * TAU / 24.0) * 8.0, 10.0, false)] = true
	check(states.has(1) and states.has(3), "the wave: some are up while others sit")
	# The roundabout: nobody touches anybody until the music starts, nobody jumps, everybody takes the Metro home.
	check(MapEvents.roundabout(-16.5).is_empty() and MapEvents.roundabout(58.9).is_empty(), "the roundabout is empty before and after")
	check(MapEvents.roundabout(8.0).size() == 12 and MapEvents.roundabout(30.0).size() == 16, "two crowds of six, then four singers")
	var where := {}
	for step in range(-160, 590):
		var now := {}
		var standing := MapEvents.roundabout(step * 0.1)
		for person: Dictionary in standing:
			now[person.order] = person.tile
			check(not where.has(person.order) or where[person.order].distance_to(person.tile) < 0.45, "%s walks, never jumps, at %.1f" % [person.who, step * 0.1])
			for other: Dictionary in standing:
				if step > 0 and step < 240 and person.who.begins_with("emo") and other.who.begins_with("punk"):
					check(person.tile.distance_to(other.tile) > 1.0, "they keep their hands to themselves at %.1f" % (step * 0.1))
		where = now
	# In a real match: the client plans the trip on the castle's own streets.
	var client = load("res://skirmish_main.tscn").instantiate()
	client.ui_settings_path = "user://test-map-events-view-ui.json"
	client.audio_settings_path = "user://test-map-events-view-audio.json"
	root.add_child(client)
	client.selected_objective = "la_roma"
	client._choose_map(Skirmish.MAP_IDS.find("castillo"))
	client._start_match("poblanos")
	client._set_art_style(false)
	client._step_street_life()
	var plan: Dictionary = client._plan_visit()
	# An online match knows its id before its map: what the menu's board looked like must not stay on the new one.
	var castle = client.sim
	client.online = true
	client.match_id = "online_0123456789abcdef0123456789abcdef"
	client.choosing_faction = true
	client.sim = Skirmish.new()
	client._read_scenery()
	client.choosing_faction = false
	client.sim = castle
	client._read_scenery()
	check(client.scenery.size() > 20, "the online board has its own houses and trees: %d" % client.scenery.size())
	var kept: int = client._board_id()
	client.sim = load("res://skirmish_persistence.gd").restore(load("res://skirmish_persistence.gd").capture(castle, "solo_0123456789abcdef0123456789abcdef"), false).game
	check(client._board_id() == kept, "and the next message does not start the pictures again")
	client.online = false
	check(not plan.bus.is_empty() and plan.bus.stop > 5 and plan.bus.tiles.size() > plan.bus.stop + 5, "the bus drives in and out")
	check(plan.paths.size() == MapEvents.CHILDREN + 1, "a way for the teacher and the twelve (%d)" % plan.paths.size())
	for path: Array in plan.paths:
		for tile: Vector2i in path:
			check(client.sim._walkable(tile), "they walk where one can walk")
	check(MapEvents.class_out(-8.0, plan.paths, plan.spots).is_empty(), "nobody is out before the bus stops")
	check(MapEvents.class_out(20.0, plan.paths, plan.spots).size() == MapEvents.CHILDREN + 1, "all of them at the monument")
	check(MapEvents.class_out(MapEvents.LASTS, plan.paths, plan.spots).is_empty(), "nobody is left behind (%d)" % MapEvents.class_out(MapEvents.LASTS, plan.paths, plan.spots).size())
	# The axolotl: in the short match and on its own canals, in both looks, where the paint says it is.
	for map_id: String in ["romita", "xochimilco"]:
		client.sim = Skirmish.new(Skirmish.REGIOS, {}, 5, "standard", map_id, "", "", "la_roma", false, true)
		var rule: Dictionary = client.sim.content.map.happening
		for pixel in [true, false]:
			client._set_art_style(not pixel)
			var before := Vector2.INF
			for tick in range(int(rule.first) - 40, int(rule.first) + int(rule.ticks) + 60, 5):
				client.sim.tick_number = tick
				client._step_street_life()
				var giants: Array = client.street_passing.filter(func(one: Dictionary) -> bool: return str(one.art).begins_with("px_prop_ajolote"))
				var inside: bool = tick >= int(rule.first) and tick < int(rule.first) + client.sim.axolotl_walk().size() * int(rule.step_ticks)
				check(giants.size() == 1 if inside else giants.size() <= 1, "%s: one axolotl at %d, %d there" % [map_id, tick, giants.size()])
				if inside:
					check(before == Vector2.INF or before.distance_to(giants[0].tile) < 0.9, "%s: it walks, never jumps" % map_id)
					before = giants[0].tile
					var wet: Dictionary = client.sim.wet_tiles()
					check(wet.keys().any(func(tile: Vector2i) -> bool: return Vector2(tile).distance_to(before) < 1.6), "%s: the paint comes out from under it at %d" % [map_id, tick])
				elif tick > int(rule.first) + int(rule.ticks) + 20:
					check(giants.is_empty(), "%s: and it is gone" % map_id)
	client.queue_free()
	await process_frame
	print("map events view: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures else 0)
