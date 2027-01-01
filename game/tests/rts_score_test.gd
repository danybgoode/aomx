extends SceneTree
const Skirmish = preload("res://skirmish.gd")
const Score = preload("res://rts_score.gd")
const Bot = preload("res://tests/rts_bot.gd")
const Save = preload("res://skirmish_persistence.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("ok   " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func _initialize() -> void:
	check(Score.table().rules == Skirmish.GAME_VERSION, "the points table is for these rules")
	var game: RefCounted = Bot.play("regios", "poblanos", "learner", 7)
	print("     %s by %s at %d, %d orders, score %d" % [game.result, game.result_reason, game.tick_number, game.command_log.filter(func(c: Dictionary) -> bool: return c.side == 0).size(), Score.score(game)])
	var packed := Score.pack(game)
	print("     packed: %d bytes" % JSON.stringify(packed).length())
	# It travels as JSON, so it is checked as JSON.
	packed = JSON.parse_string(JSON.stringify(packed))
	var at := Time.get_ticks_msec()
	var verdict := Score.verify(packed)
	print("     checked in %d ms" % (Time.get_ticks_msec() - at))
	check(verdict.ok and verdict.score == Score.score(game) and verdict.quick and verdict.won == (game.result == "win"), "a real match checks out: %s" % verdict)
	for change in [["club", "oaxaquenos"], ["level", "challenger"], ["seed", 8], ["events", false], ["team", true], ["objective", "conquest"], ["map", "la_roma"]]:
		var lie: Dictionary = packed.duplicate()
		lie[change[0]] = change[1]
		check(Score.verify(lie).reason == "header_mismatch", "a different %s on the label is refused" % change[0])
	for broken in ["", "hello", Marshalls.raw_to_base64("not a match".to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))]:
		var bad: Dictionary = packed.duplicate()
		bad["match"] = broken
		check(not Score.verify(bad).ok, "nonsense is refused")
	var inside: Dictionary = JSON.parse_string(Marshalls.base64_to_raw(packed["match"]).decompress_dynamic(Score.MAX_BYTES, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	inside.human_commands.remove_at(3)
	var edited: Dictionary = packed.duplicate()
	edited["match"] = Marshalls.raw_to_base64(JSON.stringify(inside).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	check(not Score.verify(edited).ok, "a match with an order taken out is refused")
	var lazy: RefCounted = Bot.play("regios", "poblanos", "standard", 7, true)
	check(Score.score(lazy) == 0 and Score.verify(JSON.parse_string(JSON.stringify(Score.pack(lazy)))).ok, "watching without playing is worth nothing")
	var half = Skirmish.new("regios", {}, 7, "learner", "romita")
	check(not Score.counts(half) and Score.unfinished(half) and Score.score(half) == 0, "a match nobody started playing is worth nothing")
	while half.tick_number < 1500:
		half.tick()
		Bot.step(half)
	var left: Dictionary = JSON.parse_string(JSON.stringify(Score.pack(half, "solo_" + "b".repeat(32))))
	var partly := Score.verify(left)
	check(partly.ok and partly.unfinished and not partly.won and partly.score >= 25 and partly.score <= 125 and partly.score < int(Score.table().loss), "a match left halfway is worth less than losing it: %s" % partly)
	var hidden: Dictionary = left.duplicate()
	hidden.erase("unfinished")
	check(Score.verify(hidden).reason == "header_mismatch", "and has to say so")
	var modest: Dictionary = packed.duplicate()
	modest["unfinished"] = true
	check(Score.verify(modest).reason == "header_mismatch", "a finished one can't pass for it")
	# A match that was saved and picked up again is still the same match.
	var path := "user://rts-score-test.json"
	var saved := Save.write(game, "solo_" + "a".repeat(32), false, path)
	var again := Save.read(path)
	if not again.ok:
		print("     ", saved, " ", again)
	var resumed := Score.verify(JSON.parse_string(JSON.stringify(Score.pack(again.game))))
	check(resumed.ok, "%s a match that was saved and resumed counts" % [resumed])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failures else 0)
