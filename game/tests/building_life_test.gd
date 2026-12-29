extends SceneTree
## Buildings at work, hurt and coming down: every picture exists, nothing leaks to the other side, no rule changes.

const BuildingLife = preload("res://ui/building_life.gd")
const Skirmish = preload("res://skirmish.gd")
const ArtCatalog = preload("res://art_catalog.gd")
var failures := 0

func _initialize() -> void:
	var art := ArtCatalog.new()
	art.load_manifest()
	for kind in ["roma_command_post", "barracks", "depot", "registry", "housing", "bocina", "talavera"]:
		for tail in ["", "_d1", "_d2"]:
			for beat in 6:
				check(art.textures.has("px_building_%s%s/calm_%d" % [kind, tail, beat]), "%s%s moves" % [kind, tail])
				if kind in ["roma_command_post", "barracks", "depot", "registry"]:
					check(art.textures.has("px_building_%s%s/busy_%d" % [kind, tail, beat]), "%s%s works" % [kind, tail])
	for kind in ["command_post", "barracks", "depot", "registry", "housing", "bocina", "talavera", "wonder"]:
		check(art.textures.has(BuildingLife.fall_art(kind) + "/f5"), "%s comes down" % kind)
	for club in Skirmish.FACTION_IDS:
		for kind in ["roma_command_post", "barracks", "depot", "registry", "housing"]:
			var usual: String = "px_building_" + kind
			var own := "%s_%s" % [usual, club]
			check(art.records.has(own) and not art.textures.has(own), "%s waits for its club" % own)
			for tail in ["", "_d1", "_d2", "_fall"]:
				check(art.ensure(own + tail), "%s%s loads" % [own, tail])
				check(art.records[own + tail].frames == art.records[usual + tail].frames, "%s%s moves like the usual one" % [own, tail])
	check(not art.ensure("px_building_talavera_regios"), "and says so when a club has none of its own")
	var game := Skirmish.new(Skirmish.REGIOS, {}, 7)
	game.ai_enabled = false
	var life := BuildingLife.new()
	var view := {"art_of": func(_e: Dictionary) -> String: return "", "ground_of": func(e: Dictionary) -> Vector2: return Vector2(e.pos), "seen": func(_e: Dictionary) -> bool: return true}
	var before := game.state_hash()
	life.step(game, 0.0, view, false)
	var post: Dictionary = game.entities[game._find(Skirmish.HUMAN, "command_post")]
	check(life.pose(post, true, 0.0, false).begins_with("calm") and life.pose(post, true, 0.0, true) == "idle", "calm with nothing to do, still with reduced motion")
	check(game.state_hash() == before, "looking changes nothing")
	post.queue = [{"kind": "unit", "role": "worker", "remaining": 50}]
	check(life.pose(post, true, 0.0, false).begins_with("busy"), "busy while somebody trains")
	check(life.pose(post, false, 0.0, false).begins_with("calm"), "a rival's is not telling")
	post.hp -= 10
	life.step(game, 100.0, view, false)
	check(life.puffs.size() == 1, "a hit raises dust")
	life.step(game, 900.0, view, false)
	check(life.puffs.is_empty(), "which settles")
	game.entities.erase(post.id)
	life.step(game, 1000.0, view, false)
	check(life.falls.size() == 1 and life.falls[0].kind == "command_post", "and it falls once")
	life.step(game, 3000.0, view, false)
	check(life.falls.is_empty(), "until it is down")
	if failures == 0:
		print("Building life checks: PASS")
	quit(1 if failures else 0)

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + text)
