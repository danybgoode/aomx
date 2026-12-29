extends SceneTree
# The menus and icons in pixel art: every picture is made of whole pixels, the letters cover both
# languages, and the square behind the menus follows the clock.
const HudSkin = preload("res://ui/hud_skin.gd")
const HomeScreen = preload("res://ui/home_screen.gd")
const HomeSquare = preload("res://ui/home_square.gd")
const Daylight = preload("res://ui/daylight.gd")

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

## Saved some times bigger: every block of that many pixels is one color.
func whole(texture: Texture2D, times: int, what: String) -> void:
	var image := texture.get_image()
	check(image.get_width() % times == 0 and image.get_height() % times == 0, "%s has whole pixels" % what)
	for y in range(0, image.get_height() - times + 1, times):
		for x in range(0, image.get_width() - times + 1, times):
			var first := image.get_pixel(x, y)
			# See-through pixels carry any color, so only their transparency counts.
			var same := func(other: Color) -> bool: return other == first or other.a == 0.0 and first.a == 0.0
			if not same.call(image.get_pixel(x + times - 1, y + times - 1)) or not same.call(image.get_pixel(x + times / 2, y)):
				check(false, "%s is square at %d, %d" % [what, x, y])
				return

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for group: Dictionary in [HudSkin.ICONS, HudSkin.CRESTS, HudSkin.GOODS]:
		for id: String in group:
			whole(group[id], 6, id)
	check(HudSkin.GOODS.size() == 4, "four things to gather, four pictures")
	for i in HomeScreen.SALSAS.size():
		whole(HomeScreen.SALSAS[i], 6, "salsa %d" % i)
	for i in HomeScreen.ACTS.size():
		whole(HomeScreen.ACTS[i], 4, "act %d" % (i + 1))
	for id: String in HomeScreen.BOARDS:
		whole(HomeScreen.BOARDS[id], 5, "map " + id)
	for letter in "ABCÑÁÉÍÓÚÜñáéíóúü¡!¿?«»0123456789·•…–—×":
		check(HudSkin.SIGN.has_char(letter.unicode_at(0)) or letter == "•" and HudSkin.SIGN.has_char(0x2022), "the lettering has %s" % letter)
	# The clock: bright at noon, lamps on at night, and never a jump at midnight.
	check(Daylight.at(HomeSquare.match_second(13.0)).dark == 0.0, "no lamps at one in the afternoon")
	check(Daylight.at(HomeSquare.match_second(23.0)).dark == 1.0, "lamps at eleven at night")
	check(is_equal_approx(HomeSquare.match_second(0.0), HomeSquare.match_second(24.0)), "midnight is the same on both sides")
	for step in 288:
		var now := Daylight.at(HomeSquare.match_second(step / 12.0))
		var next := Daylight.at(HomeSquare.match_second((step + 1) / 12.0))
		check(absf(now.dark - next.dark) < 0.15, "the light changes slowly at %.1f" % (step / 12.0))
	var square: TextureRect = HomeSquare.new()
	root.add_child(square)
	for size in [Vector2(1280, 800), Vector2(844, 390), Vector2(390, 844)]:
		square.size = size
		square.hour = 22.0
		square.light()
		check(square.material.get_shader_parameter("dark") == 1.0, "the square is lit at night")
		check(square.material.get_shader_parameter("zoom") >= maxf(size.x / 640.0, size.y / 360.0) - 0.001, "the square fills %s" % size)
	_table()
	print("pixel menu test: %d failures" % failures)
	quit(1 if failures else 0)

## The table for four: your team first wherever you sit, only the host starts, and a taken chair is not a button.
func _table() -> void:
	var home: Control = HomeScreen.new()
	root.add_child(home)
	home.section = "multiplayer"
	var picked := []
	home.chair_picked.connect(func(side: int) -> void: picked.append(side))
	var clubs := ["regios", "oaxaquenos", "poblanos", "veracruzanos"]
	var seats := range(4).map(func(side: int) -> Dictionary: return {"taken": side in [0, 3], "you": side == 3, "host": side == 0, "computer": false, "club": clubs[side]})
	home.set_table(seats, "code")
	check(home.at_table and home.blocks.table.visible and not home.blocks.host.get_parent().visible, "the table takes the page")
	check(home.tables[0].get_meta("sides") == [1, 3] and home.tables[0].selected == 1 and home.tables[1].selected == -1, "you are in your own team")
	check(home.table_scene.chairs == [false, true, true, false], "whoever arrived is sitting")
	check(not home.table_start.visible, "a guest does not start")
	home.tables[1].cards[0].pressed.emit()
	home.tables[0].cards[0].pressed.emit()
	check(picked == [1] and home.tables[0].selected == 1 and home.tables[1].selected == -1, "a free chair is asked for, a taken one is not: %s" % [picked])
	seats[0].you = true
	seats[3].you = false
	home.set_table(seats, "code")
	check(home.table_start.visible and not home.table_start.disabled, "the host starts once somebody is here")
	seats[3].taken = false
	home.set_table(seats, "code")
	check(home.table_start.disabled, "but not alone")
	home._size_room(1)
	check(home.room_board.selected == 1 and not home.room_board.cards[0].visible, "La Roma has no room for four")
	home.set_table([])
	check(not home.blocks.table.visible and home.blocks.host.get_parent().visible, "and leaving puts the table away")
	home.queue_free()
