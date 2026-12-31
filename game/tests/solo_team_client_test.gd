extends SceneTree

const Scene = preload("res://skirmish_main.tscn")
const Skirmish = preload("res://skirmish.gd")
const Outbox = preload("res://funnel_outbox.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://solo-team-client-%d.json" % Time.get_ticks_usec())
	client.audio_settings_path = "user://solo-team-audio-%d.json" % Time.get_ticks_usec()
	client.ui_settings_path = "user://solo-team-ui-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	await process_frame
	client._choose_mode(2)
	check(client.team_mode and client.selected_map == "la_roma_large" and client.selected_objective == "conquest",
		"2v2 setup pins the large Conquest battlefield")
	check(client.setup_map.is_item_disabled(Skirmish.MAP_IDS.find("narvarte")) and not client.setup_map.is_item_disabled(Skirmish.MAP_IDS.find("castillo")) and not client.setup_objective.is_visible_in_tree() and client.setup_goal.text.contains("both opposing command posts"),
		"2v2 setup explains team victory")
	client._choose_faction(Skirmish.REGIOS)
	check(client.sim.team_mode and client.sim._sides().size() == 4 and not client.choosing_faction,
		"faction choice starts a four-side match")
	client._update_hud()
	check(client.hud_ui.objective_alternative.text.contains("Our Vecindades") and client.hud_ui.objective_alternative.text.contains("Enemy Vecindades"),
		"HUD reports both team posts")
	client._show_setup()
	check(client.choosing_faction and client.match_id.is_empty() and client.setup_panel.visible,
		"MENU returns from 2v2 to the home setup")
	for map_id in ["insurgentes", "estadio", "castillo", "xochimilco"]:
		client._choose_mode(0)
		client._choose_map(Skirmish.MAP_IDS.find(map_id))
		client._choose_mode(2)
		check(client.selected_map == map_id, "2 v 2 stays on %s" % map_id)
		client._choose_map(Skirmish.MAP_IDS.find("copilco"))
		check(client.selected_map == map_id, "a map with two homes is not offered")
		client._choose_faction(Skirmish.POBLANOS)
		client._update_hud()
		check(client.sim.map_id == map_id and client.sim._sides().size() == 4 and client.scenery.size() >= 0, "2 v 2 starts on %s" % map_id)
		client._show_setup()
	print("Solo 2v2 client checks: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failures += 1
