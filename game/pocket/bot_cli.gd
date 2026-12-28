extends SceneTree
## Plays one Pleito or Hora Pico run with the plain bot and writes its recording, for the pocket
## integration test. Args after `--`: <start answer JSON file> <recording out file>.

const Bot = preload("res://pocket/pleito/bot.gd")
const HoraPicoBot = preload("res://pocket/hora_pico/bot.gd")
const Turnos = preload("res://pocket/turnos/game.gd")
const Bronca = preload("res://pocket/bronca/duel.gd")
const BroncaBot = preload("res://pocket/bronca/bot.gd")
const TurnosAi = preload("res://pocket/turnos/ai.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var start: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0])) if args.size() == 2 else null
	if not start is Dictionary:
		printerr("usage: bot_cli.gd -- <start.json> <out.json>")
		quit(2)
		return
	if start.get("mode") == "turnos":
		_turnos_turn(start, args[1])
		return
	if start.get("mode") == "bronca":
		var duel := Bronca.new(int(start.seed), [Bronca.content().starter, Bronca.bot_deck(int(start.seed))], int(start.level))
		var pilot := BroncaBot.new(5, 0, 2)
		while duel.winner == -1:
			pilot.think(duel)
			duel.step()
			duel.events.clear()
		var out := FileAccess.open(args[1], FileAccess.WRITE)
		out.store_string(JSON.stringify(duel.recording()))
		out.close()
		quit(0)
		return
	var run = HoraPicoBot.play(int(start.seed), str(start.map)) if start.get("mode") == "hora_pico" else Bot.play(int(start.seed), 2, start.get("ghosts", {}))
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	file.store_string(JSON.stringify(run.recording()))
	file.close()
	quit(0)

## One 30 Turnos room turn for seat `me`, played by the Standard brain on top of the room's moves.
func _turnos_turn(view: Dictionary, out: String) -> void:
	var game := Turnos.new(int(view.seed), view.seats)
	for entry in view.actions:
		game.act(entry)
	var start := game.actions.size()
	var guard := 0
	while game.phase != "over" and game.seat == int(view.me) and guard < 300:
		guard += 1
		var action := TurnosAi.next(game, game.seat, 1)
		if not game.act(action).is_empty():
			game.act({"a": "end"})
		if action.get("a") == "end":
			break
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"actions": game.actions.slice(start)}))
	file.close()
	quit(0)
