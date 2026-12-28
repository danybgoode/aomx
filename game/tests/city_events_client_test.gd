extends SceneTree
## What the player sees when the city gets in the way: the warning, the clock, the hold and the blocks.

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

func see(client: Node2D) -> String:
	client._observe_events()
	client._update_hud()
	return client.hud_ui.notification_label.text.trim_prefix("! ")

func _run() -> void:
	create_timer(60).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(1280, 800)
	var settings := "user://city-events-settings-%d.json" % Time.get_ticks_usec()
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://city-events-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = settings
	root.add_child(client)
	await process_frame
	check(client.home.surprises.selected == 0, "surprises come on by default")
	client.home.surprises.item_selected.emit(1)
	client._choose_faction(Skirmish.REGIOS)
	check(not client.sim.events_on and JSON.parse_string(FileAccess.get_file_as_string(settings)).city_events == false, "the switch turns them off and is remembered")
	client.home.surprises.item_selected.emit(0)
	client._start_match(Skirmish.REGIOS)
	var sim = client.sim
	check(sim.events_on, "and back on")
	sim.ai_enabled = false
	client.set_process(false)
	_events(client, sim)
	_cibeles(client, sim)
	_blocks(client, sim)
	_words(sim)
	if failures == 0:
		print("City events client checks passed.")
	quit(1 if failures else 0)

func _events(client: Node2D, sim: RefCounted) -> void:
	var rule: Dictionary = sim.content.events
	for turn in 4:
		var starts := int(rule.first) + turn * int(rule.every)
		sim.tick_number = starts - int(rule.notice)
		var id: String = sim.city_event().id
		var words: Dictionary = Canon.city(id)
		check(see(client) == "In 20 seconds: %s. %s" % [words.name, words.plain], "%s is announced: %s" % [id, client.hud_ui.notification_label.text])
		check(client.hud_ui.payday_label.text == "0:20" and client.hud_ui.payday_badge.visible, "with a countdown by the clock: %s" % client.hud_ui.payday_label.text)
		sim.tick_number = starts
		check(see(client).begins_with("%s: 30 seconds." % words.name), "%s starts: %s" % [id, client.hud_ui.notification_label.text])
		check(client.hud_ui.payday_icon.texture == client.HudSkin.ICONS[id], "%s has its own sign" % id)
		sim.tick_number = starts + int(rule.ticks)
		see(client)
		check(client.hud_ui.payday_icon.texture != client.HudSkin.ICONS[id], "%s leaves the clock" % id)

func _cibeles(client: Node2D, sim: RefCounted) -> void:
	var goals: Dictionary = sim.content.objectives
	sim.tick_number = 6900
	sim.district_side = 0
	sim.district_state = "human_hold"
	sim.district_progress = 100
	see(client)
	check(client._objective_brief().contains("0:20 to see around it"), "the hold names its next prize: %s" % client._objective_brief())
	sim.district_progress = int(goals.district_vision_ticks)
	check(see(client) == "From Cibeles you can see who is coming.", "first prize: %s" % client.hud_ui.notification_label.text)
	check(client._objective_brief().contains("0:30 to get paid"), "then the next: %s" % client._objective_brief())
	sim.district_progress = int(goals.district_varos_ticks)
	check(see(client).begins_with("Cibeles pays"), "second prize")
	check(client._objective_brief().contains("1:00 to win"), "then the match: %s" % client._objective_brief())
	sim.district_state = "draining"
	check(client._objective_brief().begins_with("Losing"), "leaving is a warning")
	sim.district_side = -1
	sim.district_state = "neutral"
	sim.district_progress = 0

func _blocks(client: Node2D, sim: RefCounted) -> void:
	var lot: Dictionary = sim.lots[0]
	for tile in sim._sight_for(lot.pos, 8):
		sim.explored_tiles[0][tile] = true
	sim._add_entity(0, "depot", lot.pos + Vector2i(-4, 0))
	sim._add_entity(0, "depot", lot.pos + Vector2i(-4, 2))
	while int(lot.claim) < 300:
		sim.tick()
	check(client._lot_status(lot) == "Your block: 50% of the way", "the card says how far along: %s" % client._lot_status(lot))
	while int(lot.claim) < int(sim.content.city.value_ticks) - 10:
		sim.tick()
	see(client)
	while lot.building == -1:
		sim.tick()
	check(see(client).begins_with("The block is yours"), "and it says why it is yours: %s" % client.hud_ui.notification_label.text)
	var room: int = sim._add_entity(0, "housing", Vector2i(24, 26))
	for at in [Vector2i(22, 27), Vector2i(26, 27), Vector2i(24, 29)]:
		sim._add_entity(1, "depot", at)
	client.selected_ids = [room] as Array[int]
	client.selected_id = room
	client._update_hud()
	check(client.hud_ui.selection_details.text == "Rival block: room for 2, not 4", "a room in their block says so: %s" % client.hud_ui.selection_details.text)

## The words quote the numbers in the content; if a number moves, its line has to move too.
func _words(sim: RefCounted) -> void:
	var goals: Dictionary = sim.content.objectives
	var line: String = Canon.city("cibeles").plain
	for key in ["district_vision_ticks", "district_varos_ticks", "district_hold_ticks"]:
		check(line.contains("at %d" % (int(goals[key]) / 10)), "Cibeles: %s" % key)
	check(line.contains("every %d seconds" % (int(goals.district_varos_every) / 10)) and int(goals.district_drain) == 3, "Cibeles: pay and drain")
	var value: String = Canon.city("value").plain
	var city: Dictionary = sim.content.city
	check(value.contains("%d more buildings" % int(city.value_lead)) and value.contains("%d tiles" % int(city.value_radius)) and value.contains("%d seconds" % (int(city.value_ticks) / 10)) and value.contains("%d people, not %d" % [int(city.value_housing), int(sim.content.population.housing_bonus)]), "property value: numbers")
	var events: Dictionary = sim.content.events
	check(Canon.city("obra_eterna").plain.contains("%d%% slower" % (100 - int(events.obra_speed))) and Canon.city("obra_eterna").plain.contains("%d less" % int(events.obra_armor)), "roadworks: numbers")
	check(Canon.city("marcha").plain.contains("%d%% harder" % (int(events.marcha_damage) - 100)) and int(events.luz_damage) == 50 and int(events.lluvia_range) == 1, "march, blackout and rain: numbers")
