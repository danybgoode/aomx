extends SceneTree
## Plays one Pleito or Hora Pico run with the plain bot and writes its recording, for the pocket
## integration test. Args after `--`: <start answer JSON file> <recording out file>.

const Bot = preload("res://pocket/pleito/bot.gd")
const HoraPicoBot = preload("res://pocket/hora_pico/bot.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var start: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0])) if args.size() == 2 else null
	if not start is Dictionary:
		printerr("usage: bot_cli.gd -- <start.json> <out.json>")
		quit(2)
		return
	var run = HoraPicoBot.play(int(start.seed), str(start.map)) if start.get("mode") == "hora_pico" else Bot.play(int(start.seed), 2, start.get("ghosts", {}))
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	file.store_string(JSON.stringify(run.recording()))
	file.close()
	quit(0)
