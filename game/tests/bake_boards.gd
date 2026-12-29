extends SceneTree
# Bakes the little board pictures of match setup from the real maps:
#   Godot --headless --path game --script res://tests/bake_boards.gd
const Scene = preload("res://skirmish_main.tscn")
const Skirmish = preload("res://skirmish.gd")
const COLORS := {"grass": Color("629b3c"), "asphalt": Color("ddccb9"), "plaza": Color("ffd04f")}
const TEAMS := [Color("3873cf"), Color("de3440")]
const W := 64  # art pixels; saved five times bigger so they stay square on a card
const H := 42

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var client = Scene.instantiate()
	root.add_child(client)
	for map_id in Skirmish.MAP_IDS:
		client.sim = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		var side: int = client.sim.map_width
		var half: int = {40: 24, 56: 27, 96: 31}.get(side, 24)
		var image := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
		var middle := Vector2(W * 0.5, 19.0)
		var last := -1
		for y in H:
			for x in W:
				var p := Vector2(x + 0.5, y + 0.5) - middle
				var tile := Vector2((p.x / half + p.y * 2.0 / half + 1.0) * 0.5, (p.y * 2.0 / half - p.x / half + 1.0) * 0.5) * side
				if tile.x >= 0 and tile.y >= 0 and tile.x < side and tile.y < side:
					var kind: String = client._terrain_id(Vector2i(tile)).trim_prefix("terrain_").trim_prefix("cdmx_").get_slice("_", 0)
					# At this size only the streets tell one map from another, not the pavement or the walls.
					if kind == "asphalt" and not client.sim.is_avenue(Vector2i(tile)):
						kind = "grass"
					image.set_pixel(x, y, COLORS["grass" if kind == "sidewalk" else kind])
		# The board is a slab, so it has a side: grass, earth and a dark line.
		var top := image.duplicate()
		for x in W:
			last = -1
			for y in H:
				if top.get_pixel(x, y).a > 0.0:
					last = y
			if last >= 0:
				for deep in 4:
					image.set_pixel(x, last + 1 + deep, [Color("2f713f"), Color("60362e"), Color("60362e"), Color("1b1028")][deep])
		for team in 2:
			var tile := Vector2(client.sim.entities[client.sim._find(team, "command_post")].pos) + Vector2.ONE
			var at := Vector2i(middle + Vector2((tile.x - tile.y) / side * half, (tile.x + tile.y - side) / side * half * 0.5))
			image.fill_rect(Rect2i(at + Vector2i(-3, -4), Vector2i(7, 7)), Color("1b1028"))
			image.fill_rect(Rect2i(at + Vector2i(-2, -3), Vector2i(5, 5)), Color("fffdf4"))
			image.fill_rect(Rect2i(at + Vector2i(-1, -2), Vector2i(3, 3)), TEAMS[team])
		image.resize(W * 5, H * 5, Image.INTERPOLATE_NEAREST)
		image.save_png(ProjectSettings.globalize_path("res://assets/ui/board-%s.png" % map_id))
	quit()
