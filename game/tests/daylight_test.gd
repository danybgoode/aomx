extends SceneTree
const Daylight = preload("res://ui/daylight.gd")
const Skirmish = preload("res://skirmish.gd")
const Outbox = preload("res://funnel_outbox.gd")
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)
		print("FAIL: ", what)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	check(Daylight.at(180.0).dark == 0.0 and Daylight.at(285.0).dark == 0.0, "it is still day when Cibeles opens")
	check(Daylight.at(480.0).dark == 1.0 and Daylight.at(700.0).dark == 1.0, "it is night after eight minutes")
	check(Daylight.at(900.0).dark < 0.2 and Daylight.at(5000.0).dark < 0.2, "dawn comes with the time limit")
	var before: Dictionary = Daylight.at(0.0)
	for second in range(1, 960):
		var now: Dictionary = Daylight.at(second)
		check(absf(now.dark - before.dark) < 0.03 and absf(now.sun.r - before.sun.r) + absf(now.sun.g - before.sun.g) + absf(now.sun.b - before.sun.b) < 0.04, "the light never jumps, at %d s" % second)
		before = now
	var map: Image = Daylight.light_map(Vector2i(10, 6), [Vector3(2, 3, 2.0)])
	check(map.get_size() == Vector2i(36, 28) and map.get_pixel((2 + 4) * 2, (3 + 4) * 2).r > 0.6 and map.get_pixel(30, 4).r == 0.0, "a lamp lights its corner and no other")
	# Every pixel of the art says what it is. Anything else would keep its daytime colour at night.
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixel-pack.json"))
	var windows := 0
	for asset in pack.assets:
		if asset.category in ["stage", "intro"]:
			continue  # The campaign's pictures hang on a card and the opening plays before the menu: neither is ever on the board.
		var bytes: PackedByteArray = (load(asset.path) as Texture2D).get_image().get_data()
		var strange := 0
		for i in range(3, bytes.size(), 4):
			var tag := bytes[i]
			if tag > 0 and tag != 88 and (tag < 248 or tag > 254):
				strange += 1
			if tag >= 251 and tag <= 253:
				windows += 1
		check(strange == 0, "%s has %d pixels without a tag" % [asset.id, strange])
	check(windows > 500, "somebody is home at night")
	var client = load("res://skirmish_main.tscn").instantiate()
	client.outbox = Outbox.new("user://daylight-%d.json" % Time.get_ticks_usec())
	client.ui_settings_path = "user://daylight-ui-%d.json" % Time.get_ticks_usec()
	root.add_child(client)
	client._choose_faction(Skirmish.REGIOS)
	client.sim.ai_enabled = false
	client.set_process(false)
	var hash_before: String = client.sim.state_hash()
	client._update_daylight(Vector2.ZERO)
	check(client.street_lamps.size() > 4 and client.crisp_pixel.get_shader_parameter("dark") == 0.0, "a match starts by day, with lamps on the corners")
	check(client.sim.state_hash() == hash_before, "the light never touches the match")
	client.sim.tick_number = 5000
	client._update_daylight(Vector2.ZERO)
	check(client.crisp_pixel.get_shader_parameter("dark") == 1.0, "the client follows the match clock")
	var rival: Dictionary = client.sim.entities[client.sim._find(Skirmish.COMPUTER, "command_post")]
	check(not client.sim.is_entity_visible(Skirmish.HUMAN, rival) and not client.lamps_key.contains(str(Vector3(rival.pos.x + 1.0, rival.pos.y + 1.0, 2.6))), "a rival you can't see gives no light")
	var mine: Dictionary = client.sim.entities[client.sim._find(Skirmish.HUMAN, "command_post")]
	check(client.lamps_key.contains(str(Vector3(mine.pos.x + 1.0, mine.pos.y + 1.0, 2.6))), "your own home does")
	client._set_art_style(true)
	check(client.material == null, "Maqueta keeps its own light")
	print("daylight: ", "ok" if failures == 0 else "%d failures" % failures)
	client.queue_free()
	await process_frame
	quit(1 if failures else 0)
