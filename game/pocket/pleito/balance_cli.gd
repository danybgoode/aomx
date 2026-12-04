extends SceneTree
## Pleito balance report: the plain bot, then one bot per trait that builds toward it,
## over the same seeds. Prints one AOMX_BALANCE JSON line. Args after `--`: runs per bot.

const Bot = preload("res://pocket/pleito/bot.gd")
const Battle = preload("res://pocket/pleito/battle.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var per := int(args[0]) if args.size() > 0 else 100
	var bots: Array = [""]
	for entry in Canon.data().traits:
		bots.append(entry.id)
	var rows: Array = []
	for focus in bots:
		var won := 0
		var rounds := 0
		var active := 0
		for i in per:
			var run = Bot.play((i + 1) * 7919, 2, {}, focus)
			won += 1 if run.won else 0
			rounds += run.round
			if not focus.is_empty() and int(Battle.count_traits(run.board()).get(focus, 0)) >= int(Canon.trait_of(focus).needs):
				active += 1
		rows.append({"bot": focus if not focus.is_empty() else "plain", "runs": per, "won": won,
			"win_rate": float(won) / per, "average_round": float(rounds) / per, "trait_on_at_end": float(active) / per if not focus.is_empty() else null})
	print("AOMX_BALANCE:" + JSON.stringify({"rules": load("res://pocket/pleito/run.gd").RULES_VERSION, "canon": Canon.data().canon_id, "rows": rows}))
	quit(0)
