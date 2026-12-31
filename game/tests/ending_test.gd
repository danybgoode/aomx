extends SceneTree
## The endings: the right one for the match, the card always arrives, and the street never keeps anybody from it.

const Ending = preload("res://ui/ending.gd")
const ArtCatalog = preload("res://art_catalog.gd")
const Skirmish = preload("res://skirmish.gd")
var failures := 0
var client: Node

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + text)

func _press(pressed: bool = true) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	return click

func _run() -> void:
	var art := ArtCatalog.new()
	art.load_manifest()
	for how in ["win", "loss", "draw"]:
		var scene := Ending.new()
		root.add_child(scene)
		scene.show_ending(art, how, ["taquero", "foraneo", "godin"], ["asambleista", "foraneo"], 0.0, true, false)
		scene.set_process(false)
		var times := [0]
		scene.settled.connect(func() -> void: times[0] += 1)
		scene._input(_press())
		check(not scene.is_settled, "%s: the last order of the match does not skip it" % how)
		var seconds := 0.0
		while not scene.is_settled and seconds < 20.0:
			scene._process(0.05)
			seconds += 0.05
		check(times[0] == 1 and seconds < 6.0, "%s: the card arrives by itself after %.1f seconds" % [how, seconds])
		check(ResourceLoader.exists("res://assets/audio/street/%s.mp3" % Ending.TUNES[how]), "%s has its tune" % how)
		scene._gui_input(_press())
		check(scene.done, "%s: touching the street goes back to the board" % how)
	var quick := Ending.new()
	root.add_child(quick)
	quick.show_ending(art, "win", ["godin"], ["broker"], 0.0, true, true)
	check(quick.is_settled and quick.player == null, "with reduced motion it is a still picture and the card is there at once")
	quick.queue_free()
	client = load("res://skirmish_main.tscn").instantiate()
	client.ui_settings_path = "user://test-ending-ui.json"
	client.audio_settings_path = "user://test-ending-audio.json"
	root.add_child(client)
	client.set_process(false)
	for club in Skirmish.FACTION_IDS:
		client._show_setup()
		client._choose_faction(club)
		for side in [Skirmish.HUMAN, Skirmish.COMPUTER]:
			for who in client._ending_cast(side):
				check(client.art.textures.has("px_unit_%s_blue" % who) and (who in ["taquero", "alebrije", "trajinera"] or client.art.textures.has("px_intro_sit_%s_red" % who)), "%s can dance and sit" % who)
			check(client._ending_cast(side).find("alebrije") in [-1, 5] and client._ending_cast(side).find("trajinera") in [-1, 5], "the alebrije and the boat dance; nobody offers them a chair")
	client._update_hud()
	client.sim._finish("win", "command_post")
	client._update_hud()
	check(client.ending == null and client.hud_ui.result_panel.visible, "inside a test the card comes at once")
	client._play_ending()
	client.ending.set_process(false)
	client._update_hud()
	check(not client.hud_ui.result_panel.visible, "the card waits for the street")
	client.ending._settle()
	client._update_hud()
	check(client.hud_ui.result_panel.visible and client.hud_ui.result_panel.position.y < 20.0 and client.hud_ui.result_panel.z_index > client.ending.z_index, "then hangs over it")
	client.ending.finish()
	client._update_hud()
	check(client.ending == null and client.hud_ui.result_panel.visible, "and stays when the street goes")
	client._play_ending()
	client._show_setup()
	check(client.ending == null and not client.hud_ui.result_panel.visible, "a new match leaves nothing behind")
	client.queue_free()
	if failures == 0:
		print("Ending checks: PASS")
	quit(1 if failures else 0)
