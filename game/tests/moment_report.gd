extends SceneTree
# Matches opened from a mission's link, computer against computer: who wins, when and how.
#   MOMENT_MAPS=romita,insurgentes MOMENT_LEVELS=standard MOMENT_SEEDS=1 Godot --headless --path game --script res://tests/moment_report.gd
const Skirmish = preload("res://skirmish.gd")

func _initialize() -> void:
	for map in _list("MOMENT_MAPS", "romita,insurgentes"):
		for level in _list("MOMENT_LEVELS", "standard"):
			for seed in _list("MOMENT_SEEDS", "1"):
				for index in 4:
					for step in [1, 2, 3]:
						_play(map, level, int(seed), Skirmish.FACTION_IDS[index], Skirmish.FACTION_IDS[(index + step) % 4])
	quit()

func _list(name: String, fallback: String) -> PackedStringArray:
	var value := OS.get_environment(name)
	return (value if not value.is_empty() else fallback).split(",")

func _play(map: String, level: String, seed: int, home: String, away: String) -> void:
	var game = Skirmish.new(home, {}, seed, level, map, away, "", "la_roma", false, true, 0, true)
	var every := int(game.content.ai.levels[level].step_ticks)
	var idle := OS.get_environment("MOMENT_IDLE") == "1"  # somebody who only looks
	var role := "melee"
	while game.result == "":
		game.tick()
		if not idle and game.result == "" and game.tick_number > seed % 60 and game.tick_number % every == seed % every:
			# Each side remembers its own next recruit.
			var kept: String = game.ai_next_role
			game.ai_next_role = role
			game._ai_step(Skirmish.HUMAN)
			role = game.ai_next_role
			game.ai_next_role = kept
	print("MOMENT ", JSON.stringify({"map": map, "level": level, "home": home, "away": away, "result": game.result, "reason": game.result_reason, "seconds": game.tick_number / 10}))
