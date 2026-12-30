extends SceneTree
## Plays one short match with a player's own orders and packs it for the host, for scripts/pocket-integration.mjs.
##   Godot --headless --path game --script res://tests/rts_bot.gd -- <setup.json> <out.json>
const Skirmish = preload("res://skirmish.gd")
const Score = preload("res://rts_score.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var setup: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var game := play(str(setup.club), str(setup.rival), str(setup.level), int(setup.seed), bool(setup.get("lazy", false)))
	FileAccess.open(args[1], FileAccess.WRITE).store_string(JSON.stringify(Score.pack(game)))
	quit()

## Workers gather, the Cantina trains, and every fighter stands in the plaza.
static func play(club: String, rival: String, level: String, seed: int, lazy: bool = false) -> RefCounted:
	var game = Skirmish.new(club, {}, seed, level, "romita", rival, "", "la_roma", false, true)
	while game.result == "":
		game.tick()
		if not lazy:
			step(game)
	return game

static func step(game: RefCounted) -> void:
	if game.result != "" or game.tick_number % 20 != 0:
		return
	var low: Vector2i = game._point(game.content.map.district_min)
	var high: Vector2i = game._point(game.content.map.district_max)
	var kinds: Array = Skirmish.RESOURCE_IDS
	var at := 0
	for id in game.entities.keys():
		var e: Dictionary = game.entities[id]
		if e.side != Skirmish.HUMAN or e.hp <= 0:
			continue
		if e.kind == "worker":
			if e.job == "idle":
				game.issue(Skirmish.HUMAN, "gather", id, game.resource_sources[Skirmish.HUMAN][kinds[at % 3]].pos)
			at += 1
		elif e.kind == "barracks":
			game.issue(Skirmish.HUMAN, "train", id, "melee" if game.tick_number % 40 == 0 else "ranged")
		elif e.kind in Skirmish.COMBAT_KINDS and e.job == "idle" and not Rect2i(low, high - low + Vector2i.ONE).has_point(e.pos):
			game.issue(Skirmish.HUMAN, "attack_move", id, (low + high) / 2)
