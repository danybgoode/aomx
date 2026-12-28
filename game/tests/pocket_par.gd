extends SceneTree
## La Tabla, P0: measures par for every Pocket setup with the practice bots, and writes
## res://content/pocket_points.v1.json. Par is the bot's median score on that exact setup;
## `win` is the bot's win rate there, which sets the difficulty weight. Re-run after any
## rules change (the points test fails when a rules version has no table):
##   godot --headless --path game --script res://tests/pocket_par.gd

const Pleito = preload("res://pocket/pleito/run.gd")
const PleitoBot = preload("res://pocket/pleito/bot.gd")
const Bronca = preload("res://pocket/bronca/duel.gd")
const BroncaBot = preload("res://pocket/bronca/bot.gd")
const HoraPico = preload("res://pocket/hora_pico/run.gd")
const HoraPicoBot = preload("res://pocket/hora_pico/bot.gd")
const Turnos = preload("res://pocket/turnos/game.gd")
const TurnosAi = preload("res://pocket/turnos/ai.gd")
const Mudanza = preload("res://pocket/mudanza/puzzle.gd")
const MudanzaBot = preload("res://pocket/mudanza/bot.gd")
const OUT := "res://content/pocket_points.v1.json"

func _initialize() -> void:
	call_deferred("_go")

## Par is a good run, not a typical one: the 75th percentile. Where the bot loses more than half
## its runs, a median would land on a loss and make every decent player hit the cap.
static func good_run(values: Array) -> int:
	if values.is_empty():
		return 0
	var sorted := values.duplicate()
	sorted.sort()
	return int(sorted[mini(sorted.size() - 1, sorted.size() * 3 / 4)])

static func entry(scores: Array, wins: int) -> Dictionary:
	return {"par": maxi(1, good_run(scores)), "win": snappedf(float(wins) / float(maxi(1, scores.size())), 0.01), "runs": scores.size()}

func _go() -> void:
	var out := {"schema_version": 1,
		"note": "La Tabla par tables, measured by game/tests/pocket_par.gd with the practice bots on each game's normal setting. Points = base × min(cap, score ÷ par) × difficulty × handicap, difficulty capped at 2. See src/pocket/points.mjs.",
		"base": 200, "cap": 3.0, "difficulty_cap": 2.0}
	# Pleito: one setup; the bot at its normal skill over 30 seeds.
	var scores: Array = []
	var wins := 0
	for s in 30:
		var run = PleitoBot.play(7000 + s, 2)
		scores.append(run.score())
		wins += 1 if run.won else 0
	out.pleito = {"rules": Pleito.RULES_VERSION, "setups": {"standard": entry(scores, wins)}}
	print("pleito ", out.pleito.setups.standard)
	# Hora Pico: par per street at Normal (level 1), where the bot plays well. Harder levels use the
	# game's own score steps; a street's weight comes from how often the bot holds it at Normal.
	var hp := {}
	for map in HoraPico.content().maps:
		scores = []
		wins = 0
		for s in 12:
			var run = HoraPicoBot.play(8000 + s, str(map.id), 1, 1)
			scores.append(run.score())
			wins += 1 if run.won else 0
		hp[str(map.id)] = entry(scores, wins)
	var levels_mult: Array = HoraPico.content().levels.map(func(l: Dictionary) -> float: return float(l.score) / 125.0)
	out.hora_pico = {"rules": HoraPico.rules(), "reference_level": 1, "streets": hp, "level_weight": levels_mult, "street_weight_per_loss": 0.5}
	print("hora_pico ", hp)
	# 30 Turnos solo: par per number of rivals against the easiest computer; harder computers and more
	# rivals use fixed steps (published below).
	var tt := {}
	for rivals in range(1, 4):
		scores = []
		wins = 0
		for s in 12:
			var game = Turnos.new(9000 + s, Turnos.make_seats("oaxaquenos", rivals, 0))
			var guard := 0
			while game.phase != "over" and guard < 20000:
				guard += 1
				var move: Dictionary = TurnosAi.next(game, game.seat, 1)
				if not game.act(move).is_empty():
					game.act({"a": "end"})
			scores.append(game.score(0))
			wins += 1 if game.won else 0
		tt[str(rivals)] = entry(scores, wins)
	out.turnos = {"rules": Turnos.rules(), "rivals": tt, "level_weight": [1.0, 1.3, 1.6], "rivals_weight": [1.0, 1.15, 1.3]}
	print("turnos ", tt)
	# La Mudanza: par per level from the good bot (it loads every truck). Later levels are worth more:
	# difficulty rises with the level number (see points.mjs).
	var par: Array = []
	var count: int = Mudanza.content().levels.size()
	for i in count:
		par.append(maxi(1, int(MudanzaBot.play(Mudanza.new(i + 1)).score)))
	out.mudanza = {"rules": Mudanza.rules(), "par": par, "booster_cost": 0.15}
	print("mudanza ", count, " levels")
	# Bronca: the even computer with the starter deck against itself. One par for every level and for
	# live duels: the rough computer beats this pilot, so its own par would pay triple for any win.
	scores = []
	for s in 60:
		var starter: Array = Bronca.content().starter
		var duel = Bronca.new(11000 + s, [starter, starter], 1)
		var pilot = BroncaBot.new(11000 + s, 0, 1)
		while duel.winner == -1:
			pilot.think(duel)
			duel.step()
			duel.events.clear()
		scores.append(duel.score(0))
	out.bronca = {"rules": Bronca.content().rules, "par": good_run(scores), "level_weight": [0.8, 1.0, 1.4], "ranked_weight": 1.3}
	print("bronca ", out.bronca.par)
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "  ", false) + "\n")
	file.close()
	print("POCKET_PAR_WRITTEN")
	quit()
