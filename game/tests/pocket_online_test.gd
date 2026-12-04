extends SceneTree
## Run by `npm run pocket:integration` against its own host (AOMX_POCKET_ENDPOINT):
## Pleito asks for real neighbours, plays the run and gets it checked.

const Bot = preload("res://pocket/pleito/bot.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var hub: Control = load("res://pocket/pocket.tscn").instantiate()
	hub.profile = load("res://pocket/profile.gd").new("user://online-profile-%d.json" % Time.get_ticks_usec())
	hub.outbox = load("res://funnel_outbox.gd").new("user://online-outbox-%d.json" % Time.get_ticks_usec())
	hub.profile.data.modes.pleito.seen_help = true
	hub.profile.data.extra.colonia = "centro"
	root.add_child(hub)
	await process_frame
	hub.open_mode("pleito")
	var view: Control = hub.screen
	for i in 600:
		if not view.online.is_empty():
			break
		await process_frame
	check(not view.online.is_empty() and view.match_id != "", "the run came from the pocket service and was reported once")
	check(not view.run.ghosts.is_empty(), "real neighbours' streets are in the run: " + str(view.run.ghosts.keys()))
	while view.run.phase != "over":
		if view.run.phase == "report":
			view.run.act({"a": "next"})
			continue
		Bot.shop_round(view.run, 2)
		view.run.act({"a": "fight"})
	view._show_end()
	var status: Label = null
	for i in 900:
		status = view.find_child("Checked", true, false)
		if status != null and status.text.begins_with("Checked."):
			break
		await process_frame
	check(status != null and status.text.begins_with("Checked."), "the finished run was checked by the host: " + (status.text if status else "no status"))
	await process_frame
	check(view.find_child("Share", true, false) != null, "a checked run can be shared")
	print("POCKET_ONLINE %s" % ("ok" if failures == 0 else "failed"))
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	print(("ok    " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1
