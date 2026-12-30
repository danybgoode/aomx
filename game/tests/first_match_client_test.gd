extends SceneTree

# The promises of epic #25 that live in the client: alerts you can act on,
# generous clicks, group building, cards that pause, and a city around the map.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
var failed := false
var client

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1440, 900)
	client = Scene.instantiate()
	client.outbox = Outbox.new("user://first-match-%d.json" % Time.get_ticks_usec())
	root.add_child(client)
	client._set_locale("en")
	client._choose_faction(Skirmish.REGIOS)
	client.sim.ai_enabled = false
	await process_frame
	var view := Rect2(Vector2(0, client.hud_ui.top.size.y), Vector2(1440, client.hud_ui.play_bottom() - client.hud_ui.top.size.y))
	var post: int = client.sim._find(Skirmish.HUMAN, "command_post")
	check(view.has_point(client._board_to_screen(client._actor_ground(client.sim.entities[post]))), "the match opens with the base in frame")
	check(client._board_to_screen(client._actor_ground(client.sim.entities[post]) - Vector2(0, client.art.pivot(client._actor_art_id(client.sim.entities[post])).y)).y >= view.position.y, "the match opens with the roof of the Vecindad below the bar")
	check(not client.hud_ui.bottom.visible and client.hud_ui.battlefield_share() >= 0.9, "without a selection the city fills the window")
	check(client.hud_ui.objective_brief.contains("opens in 4:45"), "the goal line says when the center opens")

	var workers: Array = client.sim.entities.keys().filter(func(id: int) -> bool: return client.sim.entities[id].side == Skirmish.HUMAN and client.sim.entities[id].kind == "worker")
	click(client._board_to_screen(client._actor_ground(client.sim.entities[workers[0]]) + Vector2(0, -16)), true)
	check(client.selected_ids.size() == 3, "double-click selects every visible worker")
	var site: Vector2i = client.sim.resource_sources[Skirmish.HUMAN].varos.pos
	check(client._source_at(client._board_to_screen(client._tile_to_screen(site) + Vector2(20, -8)), Vector2i(-1, -1)) == "varos", "a near miss still picks the cash machine")
	check(client._command_state("build").enabled, "build stays available with several workers selected")
	client._activate_command("build")
	check(client.hud_ui.choice_grid.get_child_count() == 4 and client.hud_ui.choice_panel.visible, "the build menu is a row of art cards")
	var tick: int = client.sim.tick_number
	client._process(1.0)
	check(client.sim.tick_number == tick, "solo play waits while the cards are open")
	client.hud_ui._choose_entry("build_housing")
	client._process(0.1)
	check(client.sim.tick_number > tick, "play resumes after the choice")
	client._issue_order("build", {"kind": "housing", "pos": Vector2i(2, 5)}, Vector2i(2, 5))
	var house: int = client.sim._find(Skirmish.HUMAN, "housing")
	check(house != -1 and workers.all(func(id: int) -> bool: return client.sim.entities[id].job == "build" and client.sim.entities[id].target_id == house), "the whole crew builds together")

	client.sim.tick_number = client.sim.hold_unlock_tick() - 1
	client.sim.district_state = "locked"
	client.last_district_state = "locked"
	client._process(0.1)
	check(client.hud_ui.notification_label.text.contains("Cibeles is open"), "opening the center is announced")
	client.hud_ui.notification_age = 0.0
	client.sim._add_entity(Skirmish.COMPUTER, "melee", Vector2i(19, 20))
	client._process(0.1)
	check(client.hud_ui.notification_label.text.contains("holding Cibeles") and client.hud_ui.notification_look.visible, "an enemy hold raises an alert with a camera jump")
	check(client.hud_ui.minimap.ping_seconds > 0.0 and client.hud_ui.minimap.ping_tile == client._center_tile(), "an enemy hold pings the minimap")
	client._process(0.001)  # the panels follow one frame behind the match
	check(client.hud_ui.objective_brief.contains("left"), "the goal line counts the enemy hold down")
	client._navigate_minimap(Vector2i(25, 25))
	client.hud_ui.notification_look.pressed.emit()
	check(client.hud_ui.minimap.camera_tile == client._center_tile(), "one tap on the alert moves the camera to the center")
	var notice: Rect2 = client.hud_ui.notification_panel.get_global_rect()
	check(notice.end.y < 130.0, "alerts stay in the top region")
	client.sim.district_progress = int(client.sim.content.objectives.district_hold_ticks) - 1
	client._process(0.1)
	check(client.sim.result == "loss" and client.hud_ui.result_reason.text.contains("held the center") and client.hud_ui.result_tip.text.contains("resets their count"), "the result names the cause and gives one tip")
	for id in ["comida", "materiales", "varos", "terrenos"]:
		check(client.art.records.has("prop_site_" + id), "site art exists for " + id)
	if not failed:
		print("First match client checks passed")
	quit(1 if failed else 0)

func click(at: Vector2, double: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = true
	event.double_click = double
	client._unhandled_input(event)
	event.pressed = false
	client._unhandled_input(event)

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failed = true
