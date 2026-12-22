extends SceneTree

const Skirmish = preload("res://skirmish.gd")
const Progress = preload("res://campaign_progress.gd")
var failed := false

func _initialize() -> void:
	var path := OS.get_user_data_dir().path_join("aomx-campaign-progress-%d.json" % Time.get_ticks_usec())
	var initial := Progress.read(path)
	check(initial.ok and initial.completed.is_empty(), "new profile has empty progress")
	check(Progress.available("act_foranea", initial.completed), "first mission is available")
	check(not Progress.available("act_universitaria", initial.completed), "second mission starts locked")
	var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", "copilco", "", "act_foranea")
	check(Progress.record_verified(game, path).reason == "mission_not_won", "unwon mission cannot unlock")
	game.mission_steps = ["gather", "build", "recruit", "expand", "contest"]
	game.mission_result = "win"
	game.tick_number = 1
	var recorded := Progress.record_verified(game, path)
	check(recorded.ok and recorded.completed == ["act_foranea"] and not recorded.existing, "verified win writes one unlock")
	var again := Progress.record_verified(game, path)
	check(again.ok and again.existing and again.completed == ["act_foranea"], "duplicate result is idempotent")
	var restarted := Progress.read(path)
	check(restarted.ok and restarted.completed == ["act_foranea"] and Progress.available("act_universitaria", restarted.completed), "restart restores next mission")
	var final_game = Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", "la_roma_large", "", "act_gentrificacion")
	final_game.mission_steps = ["linen", "developer"]
	final_game.mission_result = "win"
	final_game.result = "win"
	final_game.tick_number = 1
	final_game.terminal_tick = 1
	check(Progress.record_verified(final_game, path).reason == "mission_locked", "later mission cannot skip prerequisite")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{bad")
	file.close()
	check(Progress.read(path).reason == "progress_version_or_format_invalid", "corrupt ledger is rejected")
	check(FileAccess.get_file_as_string(path) == "{bad", "corrupt ledger remains intact")
	DirAccess.remove_absolute(path)
	# A player who finished the old chapter's lessons starts at Act II.
	var legacy := path + ".v1"
	for lessons in [["arrival_copilco", "foothold_narvarte"], ["arrival_copilco"]]:
		file = FileAccess.open(legacy, FileAccess.WRITE)
		file.store_string(JSON.stringify({"schema_version": 1, "chapter_id": "arrival-to-la-roma", "mission_hash": "0".repeat(64), "completed": lessons}))
		file.close()
		check(Progress.read(path, legacy).completed == (["act_foranea"] if lessons.size() == 2 else []), "old lessons carry over: %d" % lessons.size())
	DirAccess.remove_absolute(legacy)
	if not failed:
		print("Campaign progress checks passed: locked, verified, duplicate, restart and corruption")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
