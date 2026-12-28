extends SceneTree
## One real phone in a live Bronca, run twice by scripts/bronca-integration.mjs against its own host.
## AOMX_DUEL_PLAYER: 1 or 2 (2 loses its connection on the way). Prints how it ended.

const Duel = preload("res://pocket/bronca/duel.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var player := int(OS.get_environment("AOMX_DUEL_PLAYER"))
	var stamp := "%d-%d" % [player, Time.get_ticks_usec()]
	var hub: Control = load("res://pocket/pocket.tscn").instantiate()
	hub.profile = load("res://pocket/profile.gd").new("user://live-profile-%s.json" % stamp)
	hub.outbox = load("res://funnel_outbox.gd").new("user://live-outbox-%s.json" % stamp)
	hub.profile.data.modes.bronca.seen_help = true
	hub.profile.data.extra.colonia = "centro" if player == 1 else "narvarte"
	hub.room_nudges = false
	root.add_child(hub)
	await process_frame
	hub.open_mode("bronca")
	var view: Control = hub.screen
	view.search("ranked")
	var began := Time.get_ticks_msec()
	var dropped := false
	var returned := false
	var clash := ""
	while not view.reported and Time.get_ticks_msec() - began < 80000:
		await process_frame
		if view.kind != "live" or view.countdown > 0.0 or view.duel.winner != -1:
			continue
		if player == 2 and view.duel.tick > 300 and not dropped:
			dropped = true
			view.net.socket.close()
		if dropped and view.lost_for < 0.0 and view.net.socket != null:
			returned = true
		# A simple plan: the first card you can pay for, down one lane.
		for id in view.duel.hands[view.seat]:
			if view.duel.varos[view.seat] >= int(Duel.card(id).cost) * 1000 + 1000:
				view.play_card(id, Duel.flip(Vector2i(1700 if player == 1 else 6300, 9200), view.seat))
				break
	var ok: bool = view.reported and view.find_child("End", true, false) != null and (player == 1 or returned)
	print("AOMX_DUEL:" + JSON.stringify({"ok": ok, "kind": view.kind, "seat": view.seat, "hash": view.duel.state_hash() if view.duel != null else "", "tick": view.duel.tick if view.duel != null else 0,
		"trophies": view.trophies, "share": view.share_id, "returned": returned, "clash": clash, "started": hub.profile.data.modes.bronca.started, "completed": hub.profile.data.modes.bronca.finished}))
	quit(0 if ok else 1)
