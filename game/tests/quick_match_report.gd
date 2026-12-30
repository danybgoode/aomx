extends SceneTree
# The short match, computer against computer: how long it lasts, how it ends and who wins.
#   QUICK_LEVELS=standard QUICK_SEEDS=1,2 Godot --headless --path game --script res://tests/quick_match_report.gd
# scripts/quick-balance.mjs runs it for every level and adds it up.
const Skirmish = preload("res://skirmish.gd")

func _initialize() -> void:
	var levels := _list("QUICK_LEVELS", "standard")
	var seeds := _list("QUICK_SEEDS", "1")
	for level in levels:
		for seed in seeds:
			for home in Skirmish.FACTION_IDS:
				for away in Skirmish.FACTION_IDS:
					var game := _play(home, away, level, int(seed))
					var people := [0, 0]
					for e in game.entities.values():
						if e.hp > 0 and e.kind in game.content.units:
							people[e.side] += 1
					print("QUICK ", JSON.stringify({"level": level, "seed": int(seed), "home": home, "away": away, "result": game.result,
						"reason": game.result_reason, "tick": game.tick_number, "ages": [game.age_index[0], game.age_index[1]], "people": people}))
	quit()

func _list(name: String, fallback: String) -> PackedStringArray:
	var value := OS.get_environment(name)
	return (value if not value.is_empty() else fallback).split(",")

func _play(home: String, away: String, level: String, seed: int) -> RefCounted:
	var game = Skirmish.new(home, {}, seed, level, "romita", away, "", "la_roma", false, true)
	var every := int(game.content.ai.levels[level].step_ticks)
	var role := "melee"
	while game.result == "" and game.tick_number < 6000:
		game.tick()
		# The home corner thinks at a moment of its own, set by the seed: a seed alone changes only the city's
		# surprises, and most matches would come out the same.
		if game.result == "" and game.tick_number > seed % 60 and game.tick_number % every == seed % every:
			var kept: String = game.ai_next_role
			game.ai_next_role = role
			game._ai_step(Skirmish.HUMAN)
			role = game.ai_next_role
			game.ai_next_role = kept
	return game
