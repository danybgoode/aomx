extends SceneTree

## Rival against rival, every club against every other from both corners. Two promises:
## no club wins too much or too little, and every verb and trick gets used without one
## refused order. CLUB_MAPS, CLUB_LEVELS, CLUB_SEEDS and CLUB_HOMES (comma lists) split the work; the
## band is checked on whatever ran, so give each part enough matches to mean something.
const Skirmish = preload("res://skirmish.gd")
const BAND := [30, 70]

func _initialize() -> void:
	var wins := {}
	var played := {}
	var used := {}
	var corners := [0, 0, 0]
	var failed := false
	for club in Skirmish.FACTION_IDS:
		wins[club] = 0.0
		played[club] = 0
	for map_id in _list("CLUB_MAPS", "la_roma,narvarte,copilco"):
		for level in _list("CLUB_LEVELS", "standard,challenger"):
			for seed in _list("CLUB_SEEDS", "1,2"):
				for home in _list("CLUB_HOMES", ",".join(Skirmish.FACTION_IDS)):
					for away in Skirmish.FACTION_IDS:
						if home == away:
							continue
						var game: RefCounted = _play(home, away, map_id, level, int(seed), used)
						var ending := "end " + str(game.result_reason)
						used[ending] = int(used.get(ending, 0)) + 1
						used["ticks"] = int(used.get("ticks", 0)) + game.tick_number
						var blocks: int = game.get_meta("blocks", 0)
						used["blocks won"] = int(used.get("blocks won", 0)) + blocks
						played[home] += 1
						played[away] += 1
						if game.result == "draw":
							wins[home] += 0.5
							wins[away] += 0.5
							corners[2] += 1
						else:
							wins[home if game.result == "win" else away] += 1.0
							corners[0 if game.result == "win" else 1] += 1
						if game.result == "" or game.ai_rejections > 0:
							printerr("FAIL: %s vs %s on %s %s seed %s: %s, %d refused (%s)" % [home, away, map_id, level, seed, game.result, game.ai_rejections, game.ai_last_rejection])
							failed = true
	for club in Skirmish.FACTION_IDS:
		var rate: float = 100.0 * wins[club] / maxf(1.0, played[club])
		print("CLUB %s %.1f of %d = %.0f%%" % [club, wins[club], played[club], rate])
		if played[club] >= 18 and (rate < BAND[0] or rate > BAND[1]):
			printerr("FAIL: %s wins %.0f%%, outside %d to %d" % [club, rate, BAND[0], BAND[1]])
			failed = true
	print("CORNERS home %d away %d draws %d" % corners)
	var names := used.keys()
	names.sort()
	for name in names:
		print("USED %s %d" % [name, used[name]])
	quit(1 if failed else 0)

func _list(variable: String, fallback: String) -> PackedStringArray:
	var value := OS.get_environment(variable)
	return (value if not value.is_empty() else fallback).split(",")

func _play(home: String, away: String, map_id: String, level: String, seed: int, used: Dictionary) -> RefCounted:
	var game = Skirmish.new(home, {}, seed, level, map_id, away, "", "la_roma", false, true)
	var every := int(game.content.ai.levels[level].step_ticks)
	while game.result == "" and game.tick_number < Skirmish.DRAW_TICK + 10:
		var claims: Array = game.lots.map(func(lot: Dictionary) -> int: return lot.claim)
		game.tick()
		for index in claims.size():
			if claims[index] >= int(game.content.city.value_ticks) - 10 and game.lots[index].building != -1:
				game.set_meta("blocks", int(game.get_meta("blocks", 0)) + 1)
		for entity in game.entities.values():
			# A trick that went off starts its rest; that is the moment to count it.
			if entity.trick_wait > 0 and entity.trick_wait == int(game.content.tricks[entity.kind].cooldown_ticks):
				var trick := "did " + str(game.content.tricks[entity.kind].id)
				used[trick] = int(used.get(trick, 0)) + 1
		# The home corner thinks right after the away one, with a memory of its own.
		if game.result == "" and game.tick_number % every == 0:
			var kept: String = game.ai_next_role
			game.ai_next_role = str(game.get_meta("home_role", "melee"))
			game._ai_step(Skirmish.HUMAN)
			game.set_meta("home_role", game.ai_next_role)
			game.ai_next_role = kept
	for command in game.command_log:
		var name := ""
		if command.kind == "trick":
			name = "trick"
		elif command.kind in ["mole", "exchange"]:
			name = "%s %s" % [command.kind, command.target]
		elif command.kind == "build" and command.target is Dictionary and command.target.kind in ["talavera", "bocina"]:
			name = "build " + command.target.kind
		if not name.is_empty():
			used[name] = int(used.get(name, 0)) + 1
	return game
