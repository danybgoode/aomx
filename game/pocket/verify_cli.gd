extends SceneTree
## Re-simulates one submitted pocket run for the match host. Reads the recording
## from the file named after `--`, prints one prefixed JSON line and exits.

const Run = preload("res://pocket/pleito/run.gd")
const HoraPico = preload("res://pocket/hora_pico/run.gd")
const Turnos = preload("res://pocket/turnos/game.gd")
const Mudanza = preload("res://pocket/mudanza/puzzle.gd")
const Bronca = preload("res://pocket/bronca/duel.gd")
const PREFIX := "AOMX_POCKET:"
const MAX_BYTES := 262144

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var answer: Dictionary = {"ok": false, "reason": "recording_invalid"}
	if args.size() == 1 and FileAccess.file_exists(args[0]):
		var file := FileAccess.open(args[0], FileAccess.READ)
		if file != null and file.get_length() <= MAX_BYTES:
			var record: Variant = JSON.parse_string(file.get_as_text())
			if record is Dictionary and record.get("mode") == "pleito":
				answer = Run.verify(record)
			elif record is Dictionary and record.get("mode") == "hora_pico":
				answer = HoraPico.verify(record)
			elif record is Dictionary and record.get("mode") == "turnos" and record.get("check") == "turn":
				answer = Turnos.check_turn(record)
			elif record is Dictionary and record.get("mode") == "turnos":
				answer = Turnos.verify(record)
			elif record is Dictionary and record.get("mode") == "mudanza":
				answer = Mudanza.verify(record)
			elif record is Dictionary and record.get("mode") == "bronca":
				answer = Bronca.settle(record) if record.get("check") == "settle" else Bronca.verify(record)
			elif record is Dictionary and record.get("mode") == "rts":
				# Loaded only when asked for: the RTS is big and Pocket's own checks shouldn't wait for it.
				answer = load("res://rts_score.gd").verify(record)
			elif record is Dictionary:
				answer = {"ok": false, "reason": "mode_unknown"}
	print(PREFIX + JSON.stringify(answer))
	quit(0)
