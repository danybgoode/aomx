extends SceneTree
## What the player sees of the city economy: the age cards, the clock, rent and payday, and the Metro.

const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const HudSkin = preload("res://ui/hud_skin.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message)

func _run() -> void:
	create_timer(60).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(1280, 800)
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://city-client-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	await process_frame
	client._choose_faction(Skirmish.REGIOS)
	client.sim.ai_enabled = false
	client.set_process(false)
	var sim = client.sim
	var hud = client.hud_ui
	var post: int = sim._find(0, "command_post")
	client._update_hud()
	check(not hud.city_badge.visible, "no city clock before the first rent")
	for id in Skirmish.RESOURCE_IDS:
		sim._add_balance(0, id, 60)
	sim._add_entity(0, "depot", Vector2i(7, 1))
	sim._add_entity(0, "housing", Vector2i(1, 6))
	client.selected_ids = [post] as Array[int]
	client.selected_id = post
	client._activate_command("advance")
	check(hud.choice_panel.visible and hud.choice_grid.get_child_count() == 2, "an age opens as two cards")
	check(sim.entities[post].queue.is_empty(), "nothing is paid until a card is picked")
	for card in hud.choice_grid.get_children():
		check(not card.card_text.is_empty() and not card.card_joke.is_empty(), "every card has its rule beside its joke")
	hud._choose_entry("age_aguas_locas")
	check(not hud.choice_panel.visible and sim.entities[post].queue.size() == 1 and sim.entities[post].queue[0].role == "aguas_locas", "picking a card starts the age")
	for i in 90:
		sim.tick()
	client._update_hud()
	check(sim.age_cards[0] == ["aguas_locas"] and hud.city_badge.visible and hud.rent_label.text.contains("0"), "the clock appears with the first rent")
	check(not client._command_state("metro").visible, "a building has no Metro order")
	sim.age_index[0] = 2
	sim.age_cards[0] = ["aguas_locas", "horas_extra"]
	sim.city_busy = true
	sim.other_stockpiles[0].terrenos = 0
	sim.tick_number = 1349
	client._baseline_presentation()
	var varos: int = sim.balance(0, "varos")
	sim.tick()
	client._observe_events()
	client._update_hud()
	check(sim.balance(0, "varos") == varos + 6 and client.income_floats.any(func(f: Dictionary) -> bool: return f.text == "+6"), "payday floats over the Vecindad")
	check(hud.payday_label.text.contains("0:20"), "the rush hour timer shows: " + hud.payday_label.text)
	# Two people take the Metro with one click and stay selected on the other side.
	var station: Vector2i = sim.metro_stations[0]
	var crew: Array[int] = [sim._add_entity(0, "melee", station + Vector2i(0, 2)), sim._add_entity(0, "ranged", station + Vector2i(0, 3))]
	client._baseline_presentation()
	client.selected_ids = crew.duplicate()
	client.selected_id = crew[0]
	client._navigate_minimap(station)
	client._activate_command("metro")
	check(sim.entities[crew[0]].job == "metro" and sim.entities[crew[1]].job == "metro", "one order sends the whole crew")
	client.set_process(true)
	var lost := false
	for i in 120:
		client._process(0.1)
		lost = lost or hud.notification_label.text.contains(tr("Lost: %s").split("%")[0])
	client.set_process(false)
	check(sim.metro_riders.is_empty() and crew.all(func(id: int) -> bool: return sim.entities.has(id) and sim._distance(sim.entities[id].pos, sim.metro_stations[1]) <= 2), "the crew comes out at the other station")
	check(not lost, "riding is not dying")
	var still: Array = client.selected_ids.duplicate()
	still.sort()
	check(still == crew, "the crew is still selected: " + str(client.selected_ids))
	# A click on a station explains it.
	client.selected_ids.clear()
	client.selected_id = -1
	check(client._station_at(client._tile_to_screen(station) + Vector2(-9999, 0), station) == station, "a station can be picked")
	client.selected_source_tile = station
	client._update_hud()
	check(hud.selection_title.text == tr("Metro"), "a picked station names itself")
	sim.stockpile[0] = 0
	sim.tick_number = 1799
	client._baseline_presentation()
	sim.tick()
	client._observe_events()
	client._update_hud()
	check(sim.rent_late[0] and hud.rent_label.get_theme_color("font_color") == HudSkin.RED, "missing rent turns the clock red")
	print("city client: %d failures" % failures)
	quit(1 if failures else 0)
