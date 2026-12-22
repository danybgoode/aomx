extends SceneTree

# Maqueta art in the RTS (epic maqueta-art-in-the-rts): the catalog swaps every drawn id for its Maqueta
# version at 1x size, Classic stays as it was, and the match draws only Maqueta art on La Roma.
const ArtCatalog = preload("res://art_catalog.gd")
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog = ArtCatalog.new()
	catalog.load_manifest()
	check(catalog.style == "classic", "a fresh catalog draws Classic")
	check(catalog.resolve("building_cdmx_housing") == "building_cdmx_housing", "Classic ids resolve to themselves")
	check(catalog.texture("unit_cdmx_worker").get_size() == Vector2(40, 56), "Classic sprites keep their size")
	catalog.style = "maqueta"
	var pairs := {
		"terrain_cdmx_grass_2": "mq_terrain_grass_2", "terrain_asphalt_3": "mq_terrain_asphalt_3", "terrain_sidewalk_0": "mq_terrain_sidewalk_0",
		"terrain_cdmx_plaza_1": "mq_terrain_plaza_1", "building_cdmx_roma_command_post": "mq_building_roma_command_post",
		"building_cdmx_registry": "mq_building_registry", "building_barracks_blue": "mq_building_barracks", "prop_cdmx_cibeles": "mq_prop_cibeles",
		"prop_plaza_medallion": "mq_prop_plaza_medallion", "prop_site_varos": "mq_prop_site_varos", "prop_cdmx_food_field": "mq_prop_food_field",
		"prop_jacaranda": "mq_prop_jacaranda", "prop_barricade": "mq_prop_barricade", "unit_melee_red": "mq_unit_melee_red_t1", "unit_cdmx_siege": "mq_unit_siege_blue_t1"}
	for id in pairs:
		check(catalog.resolve(id) == pairs[id], "%s resolves to %s" % [id, pairs[id]])
	check(catalog.resolve("prop_block_centro").begins_with("mq_prop_block_"), "city blocks resolve to a Maqueta block")
	for id in catalog.records:
		if not str(id).begins_with("mq_"):
			continue
		var record: Dictionary = catalog.records[id]
		var size := Vector2(float(record.canvas[0]) / 2.0, float(record.canvas[1]) / 2.0)
		check(catalog.texture(id).get_size() == size, "%s draws at 1x" % id)
		check(catalog.texture(id).get_image().has_mipmaps(), "%s has mipmaps" % id)
		if record.has("frames"):
			for pose in record.frames:
				# The first pose is also the fallback, so only later poses must differ from it.
				check(catalog.frame(id, pose) != catalog.frame(id, "missing") or pose == record.frames[0], "%s has pose %s" % [id, pose])
	var pivot: Vector2 = catalog.pivot("mq_unit_worker_blue_t1")
	check(catalog.hit_test("mq_unit_worker_blue_t1", pivot + Vector2(0, -20)), "a Maqueta unit is picked on its body")
	check(not catalog.hit_test("mq_unit_worker_blue_t1", Vector2(1, 1), 0), "and not in its empty corner")

	root.size = Vector2i(1440, 900)
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://maqueta-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	client._set_locale("en")
	client._set_art_style(true)
	client._choose_faction(Skirmish.REGIOS)
	client.sim.ai_enabled = false
	await process_frame
	check(client.art.style == "maqueta" and client.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Maqueta draws with smooth filtering")
	for id in client.sim.entities:
		var art_id: String = client._actor_art_id(client.sim.entities[id])
		check(client.art.is_maqueta(art_id), "entity %s (%s) draws Maqueta art" % [id, client.sim.entities[id].kind])
	for y in range(4, 16):
		for x in range(4, 16):
			check(client.art.is_maqueta(client._terrain_id(Vector2i(x, y))), "terrain %d,%d draws Maqueta art" % [x, y])
	var worker: Dictionary = client.sim.entities[client.sim.entities.keys().filter(func(id: int) -> bool: return client.sim.entities[id].kind == "worker")[0]]
	check(client._actor_art_id(worker).ends_with("_t1"), "age 1 units wear the street tier")
	client.sim.age_index[worker.side] = 3
	check(client._actor_art_id(worker).ends_with("_t3"), "the last age shows the final form")
	client.sim.age_index[worker.side] = 0
	worker.job = "move"
	worker.path = [worker.pos + Vector2i(1, 0)] as Array[Vector2i]
	check(client._pose_texture(worker, client._actor_art_id(worker), false) != client.art.texture(client._actor_art_id(worker)) or client.reduced_motion, "moving units walk")
	# Sprint 2: damage, rubble, critters and the Rótulo HUD, all outside the simulation.
	var before := JSON.stringify(client.sim.entities)
	var post_id: int = client.sim._find(Skirmish.HUMAN, "command_post")
	var post: Dictionary = client.sim.entities[post_id]
	var full := int(post.hp)
	client._step_maqueta_life(0.016)
	check(client._actor_art_id(post) == "mq_building_roma_command_post", "a healthy building looks healthy")
	post.hp = int(full * 0.6)
	client._step_maqueta_life(0.016)
	check(client.fx_hit.has(post_id) and not client.fx_debris.is_empty(), "a hit flashes the building and throws debris")
	check(client._actor_art_id(post) == "mq_building_roma_command_post_d1", "below 70% the building cracks")
	post.hp = int(full * 0.3)
	check(client._actor_art_id(post) == "mq_building_roma_command_post_d2", "below 40% it shows scaffolding")
	var house: int = client.sim._add_entity(Skirmish.HUMAN, "housing", Vector2i(3, 9))
	client.sim.entities[house].complete = true
	client._step_maqueta_life(0.016)
	client.sim.entities.erase(house)
	client._step_maqueta_life(0.016)
	check(client.fx_rubble.size() == 1, "a fallen building leaves a SE VENDE lot")
	check(client.critters.size() == 3, "La Roma has three critters")
	for step in 200:
		client._step_maqueta_life(0.05)
	check(client.fx_debris.is_empty(), "debris settles and disappears")
	post.hp = full
	client.sim.entities[house] = {}
	client.sim.entities.erase(house)
	check(JSON.stringify(client.sim.entities) == before, "effects and critters never change the simulation")
	check(client.HudSkin.rotulo, "the HUD wears the Rótulo skin with Maqueta")
	var panel_box: StyleBoxFlat = client.HudSkin.panel()
	check(panel_box.get_corner_radius(CORNER_TOP_LEFT) >= 8 and panel_box.shadow_offset == Vector2(3, 3), "Rótulo panels have round corners and a hard shadow")
	client._set_art_style(false)
	check(not client.HudSkin.rotulo and client.HudSkin.panel().get_corner_radius(CORNER_TOP_LEFT) == 3, "Classic brings back the old HUD")
	check(client.art.style == "classic" and not client.art.is_maqueta(client._actor_art_id(worker)), "Classic brings back the old art")
	check(client.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Classic stays pixel-sharp")
	client._set_art_style(true)
	await process_frame
	client.queue_free()
	print("Maqueta art: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
		print("FAIL: ", label)
