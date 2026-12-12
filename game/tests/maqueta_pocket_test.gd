extends SceneTree

# Maqueta art in La Roma Pocket: every canon id Pocket draws has a Maqueta version at the
# classic size (so no layout moves), stars pick the tier looks, and the profile switch works.
const ArtCatalog = preload("res://art_catalog.gd")
const Profile = preload("res://pocket/profile.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var classic = ArtCatalog.new()
	classic.load_manifest()
	var maqueta = ArtCatalog.new()
	maqueta.load_manifest()
	maqueta.style = "maqueta"
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maqueta-pack.json"))
	for record in pack.assets:
		check(maqueta.textures.has(record.id), "%s is imported and loads" % record.id)
	for id in ["actor_gas", "actor_tamalero", "actor_perro", "actor_pesero"]:
		check(maqueta.is_maqueta(id) and maqueta.facing(id, Vector2(0, 1)).id == "mq_%s_front" % id, "%s has a sprite and turns" % id)
	check(maqueta.facing(maqueta.tiered("unit_canon_godin_club", 2), Vector2(0, -1)).id == "mq_unit_canon_godin_club_t2_back", "a ★★ crew member faces a street above")
	check(maqueta.is_maqueta("unit_canon_mirrey_suit_front"), "gentrifiers wear suits")
	var hora_pico: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/hora_pico.v1.json"))
	for street in hora_pico.maps:
		check(maqueta.is_maqueta("landmark_" + str(street.id)), "%s has its landmark" % street.id)
	var canon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/canon-pack.json"))
	for record in canon.assets:
		var id: String = record.id
		check(maqueta.is_maqueta(id), "%s has a Maqueta version" % id)
		check(maqueta.texture(id).get_size() == classic.texture(id).get_size(), "%s keeps its size" % id)
		check(maqueta.pivot(id) == classic.pivot(id), "%s keeps its pivot" % id)
		if record.has("frames"):
			for pose in record.frames:
				check(maqueta.frame(id, pose).get_size() == classic.frame(id, pose).get_size(), "%s/%s keeps its size" % [id, pose])
	for id in ["prop_cdmx_resource_comida", "prop_cdmx_resource_varos", "prop_gold_cart", "prop_jacaranda", "prop_barricade", "prop_plaza_medallion", "building_cdmx_housing", "prop_block_tepito"]:
		check(maqueta.is_maqueta(id), "%s has a Maqueta version" % id)
	check(maqueta.tiered("unit_canon_taquero_blue", 1) == "unit_canon_taquero_blue", "a ★ unit uses the base look")
	check(maqueta.tiered("unit_canon_taquero_blue", 2) == "mq_unit_canon_taquero_blue_t2", "★★ picks the upgraded look")
	check(maqueta.tiered("unit_canon_taquero_red", 3) == "mq_unit_canon_taquero_red_t3", "★★★ picks the final form")
	check(classic.tiered("unit_canon_taquero_blue", 3) == "unit_canon_taquero_blue", "Classic has one look per unit")
	check(maqueta.facing("unit_canon_influencer_red", Vector2(0, 1)).id == "mq_unit_canon_influencer_red_front", "walking down shows the front")
	check(maqueta.facing("unit_canon_influencer_red", Vector2(0.2, -1)).id == "mq_unit_canon_influencer_red_back", "walking up shows the back")
	check(maqueta.facing("unit_canon_influencer_red", Vector2(-1, 0)).flip, "walking left mirrors the side view")
	check(not maqueta.facing("unit_canon_influencer_red", Vector2(1, 0.1)).flip, "walking right uses the side view")
	check(maqueta.frame("mq_unit_canon_mirrey_red_back", "walk_a").get_size() == classic.frame("unit_canon_mirrey_red", "walk_a").get_size(), "turned views keep the frame size")
	check(classic.facing("unit_canon_influencer_red", Vector2(0, 1)).id == "unit_canon_influencer_red", "Classic has no turned views")
	check(maqueta.texture("card_taquero").has_meta("maqueta") and not classic.texture("card_taquero").has_meta("maqueta"), "Maqueta textures are tagged for smooth filtering")

	var stamp := Time.get_ticks_usec()
	var hub = load("res://pocket/pocket.tscn").instantiate()
	hub.profile = Profile.new("user://pocket-maqueta-%d.json" % stamp)
	root.add_child(hub)
	await process_frame
	check(hub.profile.data.settings.maqueta and hub.art.style == "maqueta", "Pocket opens in Maqueta")
	check(hub.get_viewport().canvas_item_default_texture_filter == Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Maqueta filters smoothly")
	hub.profile.set_setting("maqueta", false)
	hub.apply_art_style()
	check(hub.art.style == "classic" and not hub.art.is_maqueta("card_taquero"), "the switch brings back Classic")
	check(Profile.check(hub.profile.data).data.settings.maqueta == false, "the choice survives a save")
	hub.profile.set_setting("maqueta", true)
	hub.apply_art_style()
	check(hub.art.is_maqueta("card_taquero"), "and Maqueta again")
	await _check_ilustrado(hub)
	hub.queue_free()
	print("Maqueta in Pocket: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
		print("FAIL: ", label)

## Slice 28: Hora Pico's Ilustrado style key. The switch starts off, Hora Pico turns the art on only
## while it's open, and every Ilustrado sprite stands in for a Maqueta one with its tiers and views.
## Slice 29: everyone Hora Pico draws is Ilustrado: the crew in every tier and view with its portrait,
## and every gentrifier, mid-boss, boss and final by the sprite id the field picks for it.
func _check_whole_cast(art) -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/hora_pico.v1.json"))
	for defender in content.defenders:
		var who: Dictionary = Canon.archetype(str(defender.id))
		check(art.resolve(str(who.art.portrait)) == "il_" + str(who.art.portrait), "%s has an Ilustrado portrait" % defender.id)
		for star in [1, 2, 3]:
			for ahead in [Vector2(1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var look: Dictionary = art.facing(art.tiered(str(who.art.sprite) + "_club", star), ahead)
				check(art.resolve(str(look.id)).begins_with("il_") and art.frame(str(look.id), "attack") != null, "%s ★%d is Ilustrado facing %s" % [defender.id, star, ahead])
	var walkers: Array = content.enemies + content.bosses + content.mid_bosses.pool + content.finals
	for e in walkers:
		var sprite: String = str(e.sprite) + ("_suit" if art.is_maqueta(str(e.sprite) + "_suit") else "_red")
		for ahead in [Vector2(1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var look: Dictionary = art.facing(sprite, ahead)
			check(art.resolve(str(look.id)).begins_with("il_") and art.frame(str(look.id), "walk_a") != null, "%s walks in Ilustrado facing %s" % [e.id, ahead])

func _check_ilustrado(hub: Node) -> void:
	check(hub.profile.data.settings.ilustrado == false and not hub.art.ilustrado, "Ilustrado starts off")
	var art = ArtCatalog.new()
	art.load_manifest()
	art.style = "maqueta"
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ilustrado-pack.json"))
	for record in pack.assets:
		check(art.textures.has(record.id), "%s is imported and loads" % record.id)
	check(art.resolve("unit_canon_taquero_club") == "mq_unit_canon_taquero_club", "off, the Taquero is Maqueta")
	art.ilustrado = true
	check(art.resolve("unit_canon_taquero_club") == "il_unit_canon_taquero_club", "on, the Taquero is Ilustrado")
	check(art.facing(art.tiered("unit_canon_taquero_club", 3), Vector2(0, -1)).id == "il_unit_canon_taquero_club_t3_back", "a ★★★ Ilustrado Taquero faces a street above")
	check(art.facing("unit_canon_mirrey_suit", Vector2(0, 1)).id == "il_unit_canon_mirrey_suit_front", "an Ilustrado gentrifier walks down facing us")
	check(art.facing("unit_canon_influencer_suit", Vector2(-1, 0)).flip, "and mirrors walking left")
	_check_whole_cast(art)
	check(art.resolve("unit_canon_ciclista_red") == "mq_unit_canon_ciclista_red", "archetypes Hora Pico doesn't use stay Maqueta")
	check(art.frame("il_unit_canon_mirrey_suit_bare", "walk_a") != null and art.frame("il_unit_canon_mirrey_suit_bare_front", "walk_b") != null, "slice 31: the Mirrey without his aviators walks in Ilustrado")
	check(art.resolve("card_taquero") == "il_card_taquero" and art.texture("card_taquero").has_meta("maqueta"), "the Ilustrado portrait, smoothly filtered")
	check(art.frame("unit_canon_mirrey_suit", "walk_b") != null and art.pivot("unit_canon_mirrey_suit") == Vector2(32, 77), "frames and the foot pivot load")
	hub.profile.set_setting("ilustrado", true)
	check(Profile.check(hub.profile.data).data.settings.ilustrado == true, "the Ilustrado choice survives a save")
	hub.open_mode("hora_pico")
	await process_frame
	check(hub.art.ilustrado and hub.art.resolve("unit_canon_taquero_club") == "il_unit_canon_taquero_club", "Hora Pico draws Ilustrado when it's on")
	hub.show_home()
	await process_frame
	await process_frame
	check(not hub.art.ilustrado and hub.art.resolve("card_taquero") == "mq_card_taquero", "the rest of Pocket stays Maqueta")
	hub.profile.set_setting("ilustrado", false)
