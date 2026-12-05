extends RefCounted
## A plain La Roma en 30 Turnos player for tests and balance: it plays the human seat
## with the same brain as a computer rival of the given level.

const Game = preload("res://pocket/turnos/game.gd")
const Ai = preload("res://pocket/turnos/ai.gd")

static func play(seed: int, setup: Array, level: int = 1) -> Game:
	var game := Game.new(seed, setup)
	var guard := 0
	while game.phase != "over" and guard < Game.MAX_ACTIONS:
		guard += 1
		var action := Ai.next(game, game.seat, level)
		if not game.act(action).is_empty():
			game.act({"a": "end"})
	return game
