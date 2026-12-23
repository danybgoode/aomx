extends SceneTree
# The board says each thing once: your starting sources are known, no worker is
# lost, fields renew with one click and an order leaves one fading mark.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const RulesContent = preload("res://rules_content.gd")
const Minimap = preload("res://ui/minimap_panel.gd")
const State = preload("res://multiplayer_state.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _right_click(client, tile: Vector2i, lift: float = 0.0) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = client._board_to_screen(client._tile_to_screen(tile) + Vector2(0, -lift))
	client._unhandled_input(click)

func _pick(client, id: int) -> void:
	client.selected_ids = [id] as Array[int]
	client.selected_id = id

func _run() -> void:
	root.size = Vector2i(1280, 800)
	for map_id in RulesContent.MAP_IDS:
		var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		for source in game.resource_sources[Skirmish.HUMAN].values():
			check(Minimap.knows_source(game, source.pos), "%s starting sources are known" % map_id)
		for source in game.resource_sources[Skirmish.COMPUTER].values() + game.map_sites + game.expansion_sources[Skirmish.HUMAN].values():
			check(Minimap.knows_source(game, source.pos) == game.is_explored(Skirmish.HUMAN, source.pos), "%s other sources still need scouting" % map_id)
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://readable-board-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	client._set_reduced_effects(false)
	client._choose_faction(Skirmish.REGIOS)
	client.set_process(false)
	var sim = client.sim
	sim.ai_enabled = false
	for resource_id in Skirmish.RESOURCE_IDS:
		sim._add_balance(Skirmish.HUMAN, resource_id, 100)
	var hq: Dictionary = sim.entities[sim._find(Skirmish.HUMAN, "command_post")]
	# Idle workers: counted, cycled and gone once they work.
	client._update_hud()
	var idle: Array = client._idle_workers()
	check(idle.size() == 3 and client.hud_ui.idle_button.visible, "the opening crew is offered as idle")
	client._select_next_idle()
	var first: int = client.selected_id
	client._select_next_idle()
	check(first in idle and client.selected_id in idle and client.selected_id != first, "idle workers cycle")
	# An unexplored starting source takes a gather order.
	var land: Vector2i = sim.resource_sources[Skirmish.HUMAN].terrenos.pos
	# Round sight can reach it from the first tile, so forget it on purpose.
	sim.explored_tiles[Skirmish.HUMAN].erase(land)
	sim.visible_tiles[Skirmish.HUMAN].erase(land)
	check(not sim.is_explored(Skirmish.HUMAN, land), "land starts out of sight")
	_pick(client, idle[0])
	client._navigate_minimap(land)
	_right_click(client, land)
	check(sim.entities[idle[0]].job == "gather" and sim.entities[idle[0]].source_resource == "terrenos", "right-click gathers from a known source in fog")
	check(client.marker == land and client.marker_seconds > 0.0 and client.order_flash_seconds == 0.0, "an accepted order leaves the marker and no text")
	client.set_process(true)
	client._process(1.1)
	check(client.marker == Vector2i(-1, -1), "the marker fades away")
	client.set_process(false)
	# Fields: with replanting off, one right-click plants again.
	check(sim.issue(Skirmish.HUMAN, "auto_renew", hq.id, "off").ok, "replanting can be turned off")
	var spot := Vector2i(-1, -1)
	for offset in [Vector2i(3, 0), Vector2i(3, 1), Vector2i(0, 3), Vector2i(1, 3), Vector2i(3, 3)]:
		if sim._walkable(hq.pos + offset) and sim._unit_at(hq.pos + offset) == -1:
			spot = hq.pos + offset
			break
	var farmer: int = idle[1]
	check(sim.issue(Skirmish.HUMAN, "plant", farmer, spot).ok, "field planted")
	var noticed := false
	for i in 2500:
		sim.tick()
		client._observe_events()
		noticed = noticed or client.hud_ui.event_log.has(tr("A field ran out. Send a worker to it to plant again."))
		if noticed:
			break
	check(noticed and sim._field_at(Skirmish.HUMAN, spot).amount == 0, "an empty field is announced")
	_pick(client, farmer)
	client._navigate_minimap(spot)
	_right_click(client, spot, 6.0)
	check(sim.entities[farmer].job == "plant" and sim._field_at(Skirmish.HUMAN, spot).progress == 0, "right-click renews an empty field")
	# Hidden units: fully behind the post is outlined, in front is not.
	client._set_art_style(true)
	for id in sim.entities.keys():
		if sim.entities[id].kind in sim.content.units:
			sim.entities.erase(id)
	for entry in [[Vector2i(-1, 0), true], [Vector2i(0, -1), true], [Vector2i(2, 1), false], [Vector2i(1, 2), false]]:
		var id: int = sim._add_entity(Skirmish.HUMAN, "worker", hq.pos + entry[0])
		var e: Dictionary = sim.entities[id]
		var art_id: String = client._actor_art_id(e)
		var rect := Rect2(client._actor_ground(e) - client.art.pivot(art_id) * client.UNIT_ART_SCALE, client.art.texture(art_id).get_size() * client.UNIT_ART_SCALE)
		check(client._is_covered(e, art_id, rect, client._building_covers()) == entry[1], "worker at %s covered = %s" % entry)
	# The invited player owns the second list of fields.
	var match_game = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", "la_roma")
	match_game.food_fields[Skirmish.COMPUTER].append({"pos": Vector2i(20, 20), "amount": 5, "progress": Skirmish.FIELD_BUILD_TICKS})
	match_game.source_tiles[Vector2i(20, 20)] = true
	var restored: Dictionary = State.restore_for_side(JSON.parse_string(JSON.stringify(match_game.snapshot())), "online_" + "a".repeat(32), 1)
	check(restored.ok and restored.game.food_fields[Skirmish.HUMAN].size() == 1 and restored.game.food_fields[Skirmish.COMPUTER].is_empty(), "the second player sees their own fields: %s" % restored.get("reason", ""))
	print("Readable board checks finished with %d failures." % failures)
	quit(1 if failures > 0 else 0)
