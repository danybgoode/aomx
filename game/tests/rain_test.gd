extends SceneTree
## Rain on the street: it comes, fills and dries, everything it needs is drawn, and no rule changes.

const Rain = preload("res://ui/rain.gd")
const ArtCatalog = preload("res://art_catalog.gd")
var failures := 0

func _initialize() -> void:
	var art := ArtCatalog.new()
	art.load_manifest()
	for shape in 3:
		for size in 3:
			for beat in ["dry", "0", "1", "2", "3"]:
				check(art.textures.has("px_fx_puddle_%d/s%d_%s" % [shape, size, beat]), "puddle %d %d %s" % [shape, size, beat])
	for color in ["blue", "red", "pink", "gold"]:
		check(art.textures.has("px_fx_umbrella_%s/f3" % color), "umbrella " + color)
	check(art.textures.has("px_fx_lona/f5") and art.textures.has("px_fx_splash/f2"), "tarp and splash")
	check(ResourceLoader.exists("res://assets/audio/street/lluvia.ogg"), "and it can be heard")
	var rain := Rain.new()
	check(puddles(rain) == 0 and rain.umbrella(4, 0.0, false) == -1 and rain.tarp(Vector2i(3, 3), 0.0, false) == -1, "a dry street has nothing out")
	for n in 100:
		rain.step(true, 0.1)
	var most := puddles(rain)
	check(most > 60 and most < 400, "puddles here and there, not a lake: %d of 1600" % most)
	for who in 60:
		check(rain.umbrella(who, 900.0, false) in [2, 3] and rain.umbrella(who, 900.0, true) == 2, "every umbrella is open")
		check(rain.tarp(Vector2i(who, who * 3), 900.0, false) in [2, 3, 4, 5], "every tarp is up")
	for n in 40:
		rain.step(false, 0.1)
	check(rain.umbrella(4, 0.0, false) == -1 and rain.pour == 0.0, "umbrellas close when it stops")
	check(puddles(rain) > 0, "the street is still wet")
	for n in 260:
		rain.step(false, 0.1)
	check(puddles(rain) == 0, "until it dries")
	if failures == 0:
		print("Rain checks: PASS")
	quit(1 if failures else 0)

func puddles(rain: RefCounted) -> int:
	var count := 0
	for x in 40:
		for y in 40:
			count += 0 if rain.puddle(Vector2i(x, y)).is_empty() else 1
	return count

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + text)
