extends SceneTree

# Pixel art in the RTS (owner call 2026-12-28): the Taquero is the Poblanos' close fighter. He keeps the
# role's numbers, brings his own name, words and look, and turns to eight directions.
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
		for act in actor.actors.taquero.acts:
			for color in ["blue", "red"]:
				var pose := actor.pose("taquero", color, act, heading, actor.length("taquero", act) * 0.5)
				check(pose.texture.get_size().x > 8 and pose.flip == (heading.x < 0.0), "%s %s draws facing %s" % [color, act, heading])

	root.size = Vector2i(1440, 900)
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://pixel-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = "user://pixel-settings-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	client._set_locale("es")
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
	check(client._actor_art_id(sim.entities[theirs]).begins_with("unit_canon_asambleista"), "every other club keeps the Asambleísta")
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
	client.queue_free()
	await process_frame
	print("PASS: pixel art" if not failed else "FAIL: pixel art")
	quit(1 if failed else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: " + what)
