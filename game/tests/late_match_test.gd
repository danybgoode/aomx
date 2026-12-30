extends SceneTree

# A crowded match on a slow computer (friend's report, 2026-12-29): between two steps of the match nobody is
# looked at again, lost time is not made up all at once, and a street cry is not started over in every frame.
const Scene = preload("res://skirmish_main.tscn")
const Outbox = preload("res://funnel_outbox.gd")
const Skirmish = preload("res://skirmish.gd")
const MatchSave = preload("res://skirmish_persistence.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1440, 900)
	var client = Scene.instantiate()
	client.outbox = Outbox.new("user://late-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = "user://late-settings-%d.json" % Time.get_ticks_usec()
	client.autosave_path = "user://late-save-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	client.quick_match = false
	client._start_match("regios", "standard")
	client.set_process(false)
	var sim = client.sim
	sim.ai_enabled = false

	client.accumulator = 0.0
	var began: int = sim.tick_number
	client._process(5.0)
	check(sim.tick_number - began == int(client.MAX_CATCH_UP), "five lost seconds are not made up in one frame, it played %d steps" % (sim.tick_number - began))
	began = sim.tick_number
	for frame in 60:
		client._process(1.0 / 60.0)
	check(absi(sim.tick_number - began - 10) <= 1, "a computer that keeps up plays ten steps a second, it played %d" % (sim.tick_number - began))
	began = sim.tick_number
	for frame in 5:
		client._process(0.2)
	check(absi(sim.tick_number - began - 10) <= 1, "and so does one at five frames a second, it played %d" % (sim.tick_number - began))

	# Somebody hurt between two frames still shows it, at the next step of the match.
	var id: int = sim._find(Skirmish.HUMAN, "worker")
	client.accumulator = 0.0
	client._process(0.1)
	client._process(0.001)
	check(client.last_looked[1] == sim.tick_number, "it knows which step it has looked at")
	var hurt_at: float = client.pixel_life[id].hurt
	sim.entities[id].hp -= 1
	client._process(0.001)
	check(client.pixel_life[id].hurt == hurt_at, "between steps nobody is looked at again")
	client._process(0.1)
	client._process(0.001)
	check(client.pixel_life[id].hurt > hurt_at, "the next step sees the blow")

	# When every frame brings a step of the match, the panels still get their turn.
	client.selected_ids.assign([id])
	client.selected_id = id
	client.hud_due = false
	client._process(0.1)
	check(client.hud_due, "the panels wait for the next frame")
	client._process(0.1)
	check(not client.hud_due, "and never longer than that")

	var real: String = sim.result
	sim.result = "victory"
	client.completion_queued = true
	client._process(0.1)
	check(not client.hud_due and client.hud_ui.result_reason.is_visible_in_tree(), "the end of the match shows at once")
	sim.result = real
	client._update_hud()

	# The pointer still finds everybody, at the feet and up at the head.
	for who: int in sim.entities:
		var e: Dictionary = sim.entities[who]
		if e.side != Skirmish.HUMAN or e.kind != "worker":
			continue
		var found: int = client._pick_visual_entity(client._board_to_screen(client._actor_ground(e) + Vector2(0, -12)), Skirmish.HUMAN)
		check(found >= 0 and sim.entities[found].kind == "worker", "the pointer finds the worker %d" % who)

	# Who a building hides is worked out once per step.
	client.queue_redraw()
	await process_frame
	await process_frame
	check(client.covered_now.size() > 0, "and kept until the next one")

	client.street_voice.stream = load("res://assets/audio/street/gas.mp3")
	client.street_voice.play()
	client._step_street_life()
	client.paused = true
	client._step_street_life()
	check(client.street_voice.stream_paused, "a pause hushes the street")
	client.paused = false
	client._step_street_life()
	check(not client.street_voice.stream_paused, "and going on brings it back")

	var kept: Dictionary = MatchSave.capture(sim, client.match_id)
	check(kept.state_hash == sim.state_hash(), "a save carries the match's own fingerprint")
	var path := "user://late-written-%d.json" % Time.get_ticks_usec()
	var wrote: Dictionary = MatchSave.write(sim, client.match_id, false, path)
	check(wrote.ok and wrote.state_hash == sim.state_hash(), "and so does the written one")
	client.queue_free()
	await process_frame
	print("PASS: late match" if not failed else "FAIL: late match")
	quit(1 if failed else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error(what)
		print("FAIL: " + what)
