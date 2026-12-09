extends SceneTree
## Generates La Mudanza's levels into content/mudanza.v1.json, keeping everything else.
##   godot --headless --path game --script res://pocket/mudanza/levels_cli.gd -- [count]
## Each level is the first seed the packer bot can finish within the curve; the bot's taps
## are stored with it as the proof. Prints one review line per level.

const Generator = preload("res://pocket/mudanza/generator.gd")
const PATH := "res://content/mudanza.v1.json"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 60
	var lines: PackedStringArray = []
	var started := Time.get_ticks_msec()
	for n in range(1, count + 1):
		var level: Dictionary = {}
		var attempt := 0
		while level.is_empty() and attempt < 40:
			level = Generator.make(n, n * 7919 + attempt * 104729, count)
			attempt += 1
		if level.is_empty():
			printerr("level %d: no seed worked" % n)
			quit(1)
			return
		var p := Generator.params(n, count)
		print("%3d  goal %2d  supply %2d  spare %d  clutter %2d  plants %d  tier %d  stars %s  tries %d" % [n, level.goal, level.pieces.size(), p.spare, level.clutter.size(), level.plants.size(), p.tier, str(level.stars), attempt])
		lines.append("    " + JSON.stringify(level))
	var text := FileAccess.get_file_as_string(PATH)
	var cut := text.find("\"levels\":")
	if cut < 0:
		printerr("no levels key in " + PATH)
		quit(1)
		return
	text = text.substr(0, cut) + "\"levels\": [\n" + ",\n".join(lines) + "\n  ]\n}\n"
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("%d levels in %.1f s" % [count, (Time.get_ticks_msec() - started) / 1000.0])
	quit(0)
