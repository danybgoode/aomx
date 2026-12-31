extends SceneTree

# Pixel art, the RTS default (owner call 2026-12-28): the whole crew turns to eight directions and nothing
# older is left in a match. The Taquero is the Poblanos' close fighter: same numbers, own name, words and look.
const ArtCatalog = preload("res://art_catalog.gd")
const PixelActor = preload("res://pixel_actor.gd")
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var actor := PixelActor.new()
	var ways := {Vector2(1, 0): 0, Vector2(1, 0.5): 1, Vector2(0, 1): 2, Vector2(-1, 0.5): 3, Vector2(-1, 0): 4, Vector2(-1, -0.5): 5, Vector2(0, -1): 6, Vector2(1, -0.5): 7}
	for heading in ways:
		check(PixelActor.turn(heading.normalized()) == ways[heading], "heading %s turns him to %d" % [heading, ways[heading]])
		for who in actor.actors:
			for act in actor.actors[who].acts:
				for color in ["blue", "red"]:
					var pose := actor.pose(who, color, act, heading, actor.length(who, act) * 0.5)
					check(pose.texture.get_size().x > 1 and pose.flip == (heading.x < 0.0), "%s %s %s draws facing %s" % [who, color, act, heading])

	root.size = Vector2i(1440, 900)
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://pixel-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = "user://pixel-settings-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	client._set_locale("es")
	check(client.art_style == "pixel" and client.hud_ui.art_style_choice.button_pressed, "pixel art is the default")
	client._set_art_style(true)
	client.art_style = "pixel"
	client._load_ui_settings()
	check(client.art_style == "maqueta", "choosing Maqueta is remembered")
	client._set_art_style(false)
	client.selected_opponent = Skirmish.REGIOS
	client._choose_faction(Skirmish.POBLANOS)
	client.reduced_motion = false
	client.sim.ai_enabled = false
	await process_frame
	check(client.art_style == "pixel", "the switch turns pixel art on")
	var sim = client.sim
	var ours: int = sim._add_entity(Skirmish.HUMAN, "melee", Vector2i(8, 9))
	var theirs: int = sim._add_entity(Skirmish.COMPUTER, "melee", Vector2i(9, 9))
	var him: Dictionary = sim.entities[ours]
	check(client._actor_art_id(him) == "px_unit_taquero_blue", "a Poblanos fighter is the pixel Taquero")
	check(client._actor_art_id(sim.entities[theirs]).begins_with("px_unit_asambleista"), "every other club keeps the Asambleísta")
	# Nothing older than the redraw is left on the board.
	for kind in sim.content.units:
		for side in [Skirmish.HUMAN, Skirmish.COMPUTER]:
			check(client._actor_art_id({"kind": kind, "side": side, "id": 1}).begins_with("px_unit_"), "%s is redrawn" % kind)
		check(client.art.resolve(client._canon_art_id(kind, "blue")).begins_with("px_"), "%s has a pixel card" % kind)
	for kind in sim.content.buildings.keys() + ["talavera", "bocina", "wonder"]:
		for share in [1.0, 0.5, 0.2]:
			if sim.content.buildings.has(kind):
				var worn := {"kind": kind, "side": 0, "complete": true, "hp": sim._starting_health(0, kind) * share}
				check(client.art.resolve(client._actor_art_id(worn)).begins_with("px_building_"), "%s at %s is redrawn" % [kind, share])
	for id in client.art.records:
		# Pocket's cards, the other landmarks and the gold cart are in the Maqueta pack, but no match draws them.
		if str(id).get_slice("_", 1) in ["building", "prop", "terrain", "critter"] and str(id).begins_with("mq_") and id != "mq_prop_gold_cart" or id == "mq_landmark_roma":
			check(client.art.resolve(id).begins_with("px_"), "%s is redrawn" % id)
	for name in client.CITY_BLOCKS:
		check(client.art.resolve("prop_block_" + name).begins_with("px_prop_block_"), "block %s is redrawn" % name)
	check(client._actor_texture(him) != null and client._card_art("melee") == client.art.texture("px_unit_taquero_blue"), "his card and portrait show him")
	check(GameText.name("melee", "poblanos") == "Taquero" and GameText.name("melee", "regios") == "Asambleísta", "names follow the club")
	for text in [Canon.rts("melee", "poblanos").plain, Canon.trick("planton", "poblanos").name, Canon.trick("planton", "poblanos").joke, Canon.trick("planton", "poblanos").plain]:
		check(tr(text) != text, "Spanish has: " + text)
	client.selected_id = ours
	client.selected_ids.assign([ours])
	client._update_hud()
	check(client.hud_ui.selection_title.text == "Taquero", "the panel calls him Taquero")
	client._say(ours, "select")
	check(not client.bark.is_empty() and client.bark.text in Canon.archetype("taquero").barks.select.map(func(line: String) -> String: return tr(line)), "and he speaks his own lines")
	client.selected_id = -1
	client.selected_ids.clear()

	# What he does, moment by moment. None of it touches the match.
	var before := JSON.stringify(sim.entities)
	client._step_pixel_life(0.001)
	check(client._pixel_act(him)[0] in ["idle", "flourish"], "left alone he waits")
	check(JSON.stringify(sim.entities) == before, "drawing him leaves the match alone")
	client._update_unit_facing()
	him.pos = Vector2i(8, 10)
	client._update_unit_facing()
	var from: Vector2 = client._tile_to_screen(Vector2i(8, 9))
	var to: Vector2 = client._tile_to_screen(Vector2i(8, 10))
	check(client._actor_ground(him).distance_to(from) < 1.0, "a step starts where he stood")
	client._step_pixel_life(0.15)
	check(client._pixel_act(him)[0] == "walk" and client._actor_ground(him).distance_to(from.lerp(to, 0.5)) < 1.5, "halfway through he is halfway there")
	client._step_pixel_life(0.6)
	check(client._actor_ground(him) == to, "and he arrives")
	him.job = "attack"
	him.cooldown = 10
	client._step_pixel_life(0.001)
	var swing: Array = client._pixel_act(him)
	check(swing[0] == "chop" and absf(swing[1] - 385.0) < 2.0, "the blade lands as the damage does")
	him.job = "idle"
	him.hp -= 5
	client._step_pixel_life(0.001)
	check(client._pixel_act(him)[0] == "hurt", "a hit hurts")
	him.job = "trick"
	check(client._pixel_act(him)[0] == "serve", "his stand closes the avenue")
	him.job = "idle"
	sim.result = "victory"
	check(client._pixel_act(him)[0] == "party", "winning is worth a party")
	sim.result = ""
	sim.entities.erase(ours)
	client._step_pixel_life(0.001)
	check(client.pixel_fallen.size() == 1, "he falls where he stood")
	client._step_pixel_life(5.0)
	check(client.pixel_fallen.is_empty(), "and the street clears")
	client._set_art_style(true)
	him = sim.entities[sim._add_entity(Skirmish.HUMAN, "melee", Vector2i(8, 9))]
	check(client._actor_art_id(him) == "mq_unit_canon_taquero_blue", "Maqueta fields its own Taquero")
	sim.age_index[Skirmish.HUMAN] = 3
	check(client._actor_art_id(him) == "mq_unit_canon_taquero_blue_t3", "with his last-age look")
	client._set_art_style(false)
	await _club_people(client)
	client.queue_free()
	await process_frame
	print("PASS: pixel art" if not failed else "FAIL: pixel art")
	quit(1 if failed else 0)

## The Battle Cook and the Alebrije Catapult: a Barista's and a Broker's numbers, their own everything else.
func _club_people(client: Node) -> void:
	client._choose_faction(Skirmish.POBLANOS)
	client.sim.ai_enabled = false
	client.sim.factions[Skirmish.COMPUTER] = Skirmish.OAXAQUENOS
	client.sim.age_index[Skirmish.HUMAN] = 0
	client.looks.clear()
	await process_frame
	var sim = client.sim
	check(client.pixel_actor.together != null and client.pixel_actor.together.get_height() <= 4096, "the whole cast fits on a sheet any phone can hold (%d)" % client.pixel_actor.together.get_height())
	var cook: Dictionary = sim.entities[sim._add_entity(Skirmish.HUMAN, "support", Vector2i(8, 9))]
	var beast: Dictionary = sim.entities[sim._add_entity(Skirmish.COMPUTER, "siege", Vector2i(12, 9))]
	check(client._actor_art_id(cook) == "px_unit_cocinera_blue" and client._actor_art_id(beast) == "px_unit_alebrije_red", "each club fields its own")
	check(client._actor_art_id({"kind": "siege", "side": Skirmish.HUMAN, "id": 1}) == "px_unit_broker_blue", "and nobody else's")
	check(client._card_art("support") == client.art.texture("px_unit_cocinera_blue"), "her card shows her")
	check(client._is_wide(beast, "px_unit_alebrije_red") and not client._is_wide(cook, "px_unit_cocinera_blue"), "the beast needs a cart's worth of pavement")
	for pair in [["support", "poblanos", "Cocinera de Batalla"], ["siege", "oaxaquenos", "Catapulta de Alebrije"], ["siege", "veracruzanos", "Trajinera de Asalto"]]:
		var words := Canon.rts(pair[0], pair[1])
		check(GameText.name(pair[0], pair[1]) == pair[2], "%s has a name" % pair[2])
		var said: Array = [words.name, words.plain, words.joke]
		for moment in Canon.BARKS:
			check(words.barks[moment].size() >= 4, "%s has something to say: %s" % [pair[2], moment])
			said.append_array(words.barks[moment])
			for line in words.barks[moment]:
				check(load(client.voice_path(tr(line))) is AudioStreamMP3, "recorded: " + line)
		for text in said:
			check(tr(text) != text, "Spanish has: " + text)
	check(Canon.trick("render", "oaxaquenos").name == "Community mural" and Canon.trick("render", "regios").name == "Mixed-use render", "the beast paints what the Broker rezones")
	client.hud_ui.set_selection(null, "Catapulta de Alebrije", 1, 1, "", "")
	var sign: Label = client.hud_ui.selection_title
	check(sign.get_theme_font("font").get_string_size(sign.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sign.get_theme_font_size("font_size")).x <= sign.size.x, "the longest name fits the panel")
	client.bark = {}
	client.bark_ready_msec = 0
	client._say(int(cook.id), "select")
	check(client.bark.get("text", "") in Canon.rts("support", "poblanos").barks.select.map(func(line: String) -> String: return tr(line)), "she speaks her own lines")
	client._step_pixel_life(0.001)
	cook.cooldown = 20
	client._step_pixel_life(0.001)
	check(client._pixel_act(cook)[0] == "chop", "a spoonful is a spoonful")
	# What flies depends on who threw it, and a shot keeps its look after the thrower walks on.
	var shot := {"origin": beast.pos, "launch": 7, "arrival": 12, "tile": Vector2i(8, 9), "target_id": cook.id, "damage": 1}
	check(client._slow_shot(shot) == "molcajete", "it throws a molcajete")
	beast.pos = Vector2i(13, 9)
	check(client._slow_shot(shot) == "molcajete", "which stays one in the air")
	check(client._slow_shot({"origin": Vector2i(2, 2), "launch": 9}) == "aviso", "a Broker still sends notices")
	sim.factions[Skirmish.COMPUTER] = Skirmish.VERACRUZANOS
	client.looks.clear()
	client.shot_looks.clear()
	check(client._actor_art_id(beast) == "px_unit_trajinera_red" and client._is_wide(beast, "px_unit_trajinera_red"), "the Veracruzanos bring the boat")
	check(client._slow_shot({"origin": beast.pos, "launch": 30}) == "nota", "and it throws the chorus")
	check(client._pixel_pose(beast, "px_unit_trajinera_red") != {}, "it rolls on the street")
	sim.factions[Skirmish.COMPUTER] = Skirmish.OAXAQUENOS
	client.looks.clear()
	sim.mission_boss = int(beast.id)
	check(client._actor_art_id(beast) == "px_unit_broker_red", "the Developer is nobody's folk art")
	sim.mission_boss = -1
	client._set_art_style(true)
	check(client._actor_art_id(cook) == "mq_unit_canon_cocinera_blue" and client._actor_art_id(beast) == "mq_unit_canon_alebrije_red", "Maqueta has both")
	client._set_art_style(false)

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: " + what)
