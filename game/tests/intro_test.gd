extends SceneTree
## The opening: it ends by itself, any key ends it sooner, and it never gets between a test or a replay and the game.

const Intro = preload("res://ui/intro.gd")
const ArtCatalog = preload("res://art_catalog.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + text)

func _open(seen: bool) -> Control:
	var art := ArtCatalog.new()
	art.load_manifest()
	var intro := Intro.new()
	root.add_child(intro)
	intro.begin(art, seen, 0.0, true)
	intro.set_process(false)
	return intro

func _run() -> void:
	for seen in [false, true]:
		var intro := _open(seen)
		var ended := [0]
		intro.finished.connect(func() -> void: ended[0] += 1)
		var seconds := 0.0
		while not intro.done and seconds < 20.0:
			intro._process(0.05)
			seconds += 0.05
		check(ended[0] == 1 and seconds < (4.0 if seen else 9.0), "it ends by itself after %.1f seconds" % seconds)
		intro.finish()
		check(ended[0] == 1, "and only once")
	var skipped := _open(false)
	check(skipped.size == root.get_visible_rect().size, "it fills the window: %s" % skipped.size)
	var moved := InputEventMouseMotion.new()
	skipped._input(moved)
	check(not skipped.done, "moving the mouse is not skipping")
	var key := InputEventKey.new()
	key.pressed = true
	skipped._input(key)
	check(skipped.done, "any key skips it")
	for view: Vector2 in [Vector2(320, 568), Vector2(390, 844), Vector2(844, 390), Vector2(1280, 720), Vector2(2560, 1080)]:
		var k := Intro.times(view)
		check(k == floorf(k) and k >= 1.0 and view.x / k <= 620.0, "whole pixels at %s: %.1f" % [view, k])
	check(Intro.walker_x(0.0) < 100.0 and is_equal_approx(Intro.walker_x(8.0), Intro.STOPS), "they arrive")
	var client = load("res://skirmish_main.tscn").instantiate()
	client.ui_settings_path = "user://test-intro-ui.json"
	client.audio_settings_path = "user://test-intro-audio.json"
	root.add_child(client)
	check(client.find_children("*", "Control", true, false).all(func(node: Node) -> bool: return node.get_script() != Intro), "a client inside something else opens on the menu")
	client.queue_free()
	if failures == 0:
		print("Intro checks: PASS")
	quit(1 if failures else 0)
