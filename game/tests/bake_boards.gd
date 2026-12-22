extends SceneTree
# Bakes the little board pictures of match setup from the real maps:
#   Godot --headless --path game --script res://tests/bake_boards.gd
const Scene = preload("res://skirmish_main.tscn")
const Skirmish = preload("res://skirmish.gd")
const COLORS := {"grass": Color("6fb35b"), "asphalt": Color("4a5273"), "sidewalk": Color("d8c49a"), "plaza": Color("ffc72c")}
const SCALE := {28: 0.62, 56: 0.8, 96: 1.0}
const W := 320
const H := 176

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var client = Scene.instantiate()
	root.add_child(client)
	for map_id in Skirmish.MAP_IDS:
		client.sim = Skirmish.new(Skirmish.REGIOS, {}, 1, "standard", map_id)
		var side: int = client.sim.map_width
		var share: float = SCALE.get(side, 0.62)
		var image := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
		var homes: Array = []
		for team in 2:
			homes.append(Vector2(client.sim.entities[client.sim._find(team, "command_post")].pos))
		for y in H:
			for x in W:
				# Four samples per pixel keep the diamond's edge smooth.
				var sum := Color(0, 0, 0, 0)
				for shift in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
					var p: Vector2 = (Vector2(x, y) + shift - Vector2(W, H - 14) * 0.5) / (Vector2(W * 0.5, (H - 16) * 0.5) * share)
					var tile: Vector2 = Vector2((p.x + p.y + 1.0) * 0.5, (p.y - p.x + 1.0) * 0.5) * side
					var c := Color(0, 0, 0, 0)
					if tile.x >= 0 and tile.y >= 0 and tile.x < side and tile.y < side:
						c = COLORS[client._terrain_id(Vector2i(tile)).trim_prefix("terrain_").trim_prefix("cdmx_").get_slice("_", 0)]
						for team in 2:
							var far: float = (tile - homes[team] - Vector2(0.5, 0.5)).length() * share / side
							if far < 0.055:
								c = Color("1f4bb8") if team == 0 else Color("cf3323")
							elif far < 0.075:
								c = Color.WHITE
					else:
						# The board is a slab, so it has a side.
						var up := p - Vector2(0, 0.09 / share * 0.8)
						if p.y > 0 and absf(up.x) + absf(up.y) <= 1.0:
							c = Color("3f6b34")
					sum += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a) * 0.25
				if sum.a > 0:
					image.set_pixel(x, y, Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, sum.a))
		image.save_png(ProjectSettings.globalize_path("res://assets/ui/board-%s.png" % map_id))
	quit()
