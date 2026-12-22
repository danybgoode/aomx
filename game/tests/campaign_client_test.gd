extends SceneTree

const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Progress = preload("res://campaign_progress.gd")
const Skirmish = preload("res://skirmish.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var suffix := str(Time.get_ticks_usec())
	var progress_path := OS.get_user_data_dir().path_join("aomx-campaign-client-%s.json" % suffix)
	var outbox_path := OS.get_user_data_dir().path_join("aomx-campaign-outbox-%s.json" % suffix)
	var client = Scene.instantiate()
	client.outbox = Outbox.new(outbox_path)
	client.campaign_progress_path = progress_path
	root.add_child(client)
	client._choose_mode(1)
	check(client.campaign_mode and client.setup_mission.is_visible_in_tree() and not client.setup_map.disabled, "campaign exposes all map sizes")
	check(not client.setup_mission.is_item_disabled(0) and client.setup_mission.is_item_disabled(1) and "Finish act I" in client.setup_mission.get_item_text(1), "chapter shows locks")
	client._choose_mission(1)
	check("Locked" in client.setup_campaign_note.text, "mission explains prerequisite")
	client._choose_faction(Skirmish.REGIOS)
	check(client.choosing_faction and client.match_id.is_empty(), "locked mission cannot start")
	client._choose_mission(0)
	client._choose_map(4)
	client._choose_faction(Skirmish.REGIOS)
	check(client.sim.mission_id == "act_foranea" and client.sim.map_id == "la_roma_large" and not client.choosing_faction, "available mission starts on the player's chosen size")
	check(client.hud_ui.story_panel.visible, "the act opens on its story card")
	client._process(1.0)
	check(client.sim.tick_number == 0, "the match waits behind the story card")
	client.hud_ui.close_story()
	check(not client.hud_ui.story_panel.visible, "closing the card starts the act")
	check(client.outbox.state.events.size() == 1, "tutorial does not enter match funnel")
	client.sim.mission_steps = ["gather", "build", "recruit", "expand", "contest"]
	client.sim.mission_result = "win"
	client.sim.tick_number = 1
	client._process(0.1)
	check(Progress.read(progress_path).completed == ["act_foranea"], "verified result unlocks once")
	check(client.outbox.state.events.size() == 2 and client.outbox.state.events[1].event.type == "campaign_mission_completed", "first win queues one adoption event")
	check(client.hud_ui.result_panel.visible and client.hud_ui.result_next.visible, "act result renders with a way on")
	client.hud_ui.next_act_requested.emit()
	check(client.sim.mission_id == "act_universitaria" and client.sim.map_id == "narvarte" and client.hud_ui.story_panel.visible, "next act starts from the result")
	client.hud_ui.close_story()
	client._show_setup()
	client._choose_mode(1)
	check(not client.setup_mission.is_item_disabled(1), "new setup reads saved unlock")
	for entry in [["act_universitaria", ["enroll", "assembly", "occupy"]], ["act_godin", ["badge", "cushion", "terms"]]]:
		var won = Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", "narvarte", "", entry[0])
		won.mission_steps = entry[1]
		won.mission_result = "win"
		won.tick_number = 1
		check(Progress.record_verified(won, progress_path).ok, "verified win unlocks the act after " + entry[0])
	client._refresh_campaign_setup()
	client._choose_mission(3)
	check(client.selected_map == "la_roma_medium" and not client.setup_mission.is_item_disabled(3), "finale suggests the medium map")
	client._choose_map(0)
	client._choose_faction(Skirmish.REGIOS)
	client.hud_ui.close_story()
	check(client.sim.map_id == "la_roma", "finale can start on a small map")
	check(client.outbox.state.events[2].event.type == "match_started" and client.outbox.state.events[2].event.mode == "campaign", "finale queues an eligible candidate start")
	var enemy_post: int = client.sim._find(Skirmish.COMPUTER, "command_post")
	client.sim.entities[enemy_post].hp = 0
	client._process(0.1)
	check(client.sim.mission_result == "win" and Progress.read(progress_path).completed.size() == 4, "full final battle unlocks chapter completion")
	check(client.outbox.state.events[3].event.type == "match_completed" and client.outbox.state.events[4].event.type == "campaign_mission_completed", "finale queues terminal before adoption")
	client._show_setup()
	client._choose_mode(0)
	check(not client.setup_map.disabled and not client.setup_mission.is_visible_in_tree(), "skirmish map choice remains separate")
	check(client.outbox.state.events.size() == 5, "chapter did not queue tutorial match events")
	DirAccess.remove_absolute(progress_path)
	DirAccess.remove_absolute(outbox_path)
	client.queue_free()
	if not failed:
		print("Campaign client checks passed: locks, start, result, unlock and skirmish isolation")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
