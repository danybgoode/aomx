extends SceneTree
## What the player sees of the club verbs, the street tricks and the empty buildings.

const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message)

func open(club: String, age: int) -> Node2D:
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://verbs-client-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	client._choose_faction(club)
	client.sim.ai_enabled = false
	client.set_process(false)
	for side in [0, 1]:
		client.sim.age_index[side] = age
		client.sim.age_cards[side] = ["fotocopias", "vales", "caseta"].slice(0, age)
		for id in Skirmish.RESOURCE_IDS:
			client.sim._add_balance(side, id, 200)
	return client

func pick(client: Node2D, id: int) -> void:
	client.selected_ids = [id] as Array[int]
	client.selected_id = id
	client.target_mode = ""
	client._update_hud()

func press(client: Node2D, at: Vector2, button: MouseButton) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.position = at
	click.pressed = true
	client._unhandled_input(click)

func _run() -> void:
	create_timer(90).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(1280, 800)
	await _clubs()
	await _tricks()
	_words()
	if failures == 0:
		print("Verbs, tricks and empty buildings: client checks passed.")
	quit(1 if failures else 0)

func _clubs() -> void:
	for club in Skirmish.FACTION_IDS:
		var client := open(club, 0)
		await process_frame
		var sim = client.sim
		var post: int = sim._find(0, "command_post")
		var worker: int = sim._find(0, "worker")
		pick(client, post)
		check(client._command_state("mole").visible == (club == "poblanos") and client._command_state("bank").visible == (club == "regios") and client._command_state("convert").visible == (club == "regios"), "%s sees only its own verb" % club)
		if club in ["poblanos", "regios"]:
			check(not client._command_state("mole" if club == "poblanos" else "bank").enabled, "%s waits for the second age" % club)
		sim.age_index[0] = 1
		sim.age_cards[0] = ["fotocopias"]
		client._update_hud()
		if club == "poblanos":
			sim.tick()
			client._activate_command("mole")
			check(sim.mole_lit[0] > 0 and not client._command_state("mole").enabled, "one press lights the stove")
			check(client.hud_ui.command_buttons["mole"].caption.contains("0:59") or client.hud_ui.command_buttons["mole"].caption.contains("1:00"), "and the button counts down: %s" % client.hud_ui.command_buttons["mole"].caption)
		if club == "regios":
			var before: int = sim.balance(0, "varos")
			client._activate_command("bank")
			check(sim.dollars[0] > 0 and sim.balance(0, "varos") < before, "one press buys dollars")
			check(client._command_state("convert").caption.contains(str(sim.dollars[0])), "the sell button says how many")
			client._activate_command("convert")
			check(sim.dollars[0] == 0, "one press sells them")
		pick(client, worker)
		check(client._command_state("build_talavera").visible == (club == "poblanos") and client._command_state("build_bocina").visible == (club == "veracruzanos"), "%s builds only its own" % club)
		check(client._build_choices().size() == (5 if club in ["poblanos", "veracruzanos"] else 4), "%s build menu" % club)
		client.free()

func _tricks() -> void:
	var client := open(Skirmish.REGIOS, 2)
	await process_frame
	var sim = client.sim
	var lot: Dictionary = sim.lots[0]
	for side in [0, 1]:
		for tile in sim.map_width * sim.map_height:
			sim.explored_tiles[side][Vector2i(tile % sim.map_width, tile / sim.map_width)] = true
	var fighters := {}
	var at := Vector2i(12, 26)
	for kind in ["melee", "ranged", "armored", "siege"]:
		fighters[kind] = sim._add_entity(0, kind, at)
		at += Vector2i(0, 2)
	sim._refresh_visibility()
	var captions := {}
	for kind in fighters:
		pick(client, fighters[kind])
		var state: Dictionary = client._command_state("trick")
		check(state.visible and state.enabled, "%s has a trick ready: %s" % [kind, state.reason])
		captions[state.caption] = state.glyph
		client._activate_command("trick")
		check(client.target_mode == "trick" and not client._target_prompt().is_empty(), "%s asks where" % kind)
	check(captions.size() == 4, "four fighters, four different tricks: %s" % captions)
	pick(client, sim._find(0, "worker"))
	check(not client._command_state("trick").visible, "workers have none")
	# The Mirrey buys with a right-click on the picture of the building.
	client._navigate_minimap(lot.pos)
	pick(client, fighters.armored)
	press(client, client._board_to_screen(client._lot_ground(lot) + Vector2(0, -40)), MOUSE_BUTTON_RIGHT)
	check(sim.entities[fighters.armored].job == "trick" and sim.entities[fighters.armored].order_pos == lot.pos, "right-click on an empty building sends the Mirrey to the valet")
	# With nobody selected, a click on it says what it is.
	client.selected_ids.clear()
	client.selected_id = -1
	press(client, client._board_to_screen(client._lot_ground(lot) + Vector2(0, -40)), MOUSE_BUTTON_LEFT)
	check(client.selected_source_tile == lot.pos, "a click on it opens its card")
	sim._claim_lot(lot, 0)
	client._observe_events()
	client._update_hud()
	check(client.selected_source_tile.x < 0 and client.hud_ui.notification_label.text.contains("4"), "bought: %s" % client.hud_ui.notification_label.text)
	# Losing a building to a Broker lets go of it and says so.
	var cantina: int = sim._add_entity(0, "barracks", Vector2i(16, 26))
	client._observe_events()
	pick(client, cantina)
	sim._convert_building(sim.entities[cantina], 1)
	client._observe_events()
	client._update_hud()
	check(client.selected_id != cantina, "a rezoned building is no longer mine to command")
	# A trick on its way out rests, and the button says how long.
	sim.entities[fighters.ranged].trick_wait = 120
	pick(client, fighters.ranged)
	check(not client._command_state("trick").enabled and client._command_state("trick").reason.contains("0:12"), "resting trick shows its wait")
	client.free()
	# The Wonder and a club's own building share a place, never at the same time.
	for club in ["veracruzanos", "poblanos"]:
		var other := open(club, 2)
		await process_frame
		other.sim = Skirmish.new(club, {}, 1, "standard", "la_roma", "", "", "wonder")
		pick(other, other.sim._find(0, "worker"))
		check(other._command_state("build_wonder").visible and not other._command_state("build_" + other._club_building()).visible, "%s: first the Wonder" % club)
		other.sim._add_entity(0, "wonder", Vector2i(10, 26))
		pick(other, other.sim._find(0, "worker"))
		check(not other._command_state("build_wonder").visible and other._command_state("build_" + other._club_building()).visible, "%s: then what protects it" % club)
		other.free()

## The words quote the numbers in the content; if a number moves, its line has to move too.
func _words() -> void:
	var content: Dictionary = Skirmish.new().content
	for role in content.tricks:
		var rule: Dictionary = content.tricks[role]
		var plain: String = Canon.trick(rule.id).plain
		check(plain.contains("%d seconds" % (int(rule.cooldown_ticks) / 10)), "%s: rest" % rule.id)
		check(int(rule.varos) == 0 or plain.contains("%d Varos" % int(rule.varos)), "%s: price" % rule.id)
		check(role == "armored" or plain.contains("%d seconds" % (int(rule.ticks) / 10)), "%s: length" % rule.id)
	var verbs: Dictionary = content.verbs
	check(Canon.verb("mole").plain.contains("%d seconds" % (int(verbs.mole.cook_ticks) / 10)) and Canon.verb("mole").plain.contains("%d seconds" % (int(verbs.mole.buff_ticks) / 10)), "mole: times")
	check(Canon.verb("exchange").plain.contains("%d seconds" % (int(verbs.dollars.step_ticks) / 10)) and Canon.verb("exchange").plain.contains("hold %d" % int(verbs.dollars.max)), "dollars: numbers")
	check(Canon.rts("talavera").plain.contains("up to %d" % int(content.buildings.talavera.limit)) and Canon.rts("talavera").plain.contains("%d tiles" % int(verbs.talavera.radius)), "talavera: numbers")
	check(Canon.rts("bocina").plain.contains("up to %d" % int(content.buildings.bocina.limit)), "speakers: limit")
	check(Canon.trait_of("veracruzanos").rts.plain.contains("%d more Varos" % int(content.factions.veracruzanos.combat_cost_extra)), "Veracruzanos: price of a fighter")
	check(int(content.factions.regios.combat_cost_extra) == 0, "Regios pay the normal price, as their line implies")
