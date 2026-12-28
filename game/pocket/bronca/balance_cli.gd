extends SceneTree
## Bronca balance: rough computers against each other with random decks, then each level
## against the one above it. Prints one AOMX_BRONCA JSON line. Args after `--`: matches, first seed.

const Duel = preload("res://pocket/bronca/duel.gd")
const Bot = preload("res://pocket/bronca/bot.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 100
	var first := int(args[1]) if args.size() > 1 else 0
	var ids: Array = Duel.content().cards.map(func(entry: Dictionary) -> String: return entry.id)
	var cards := {}
	for id in ids:
		cards[id] = {"with": 0, "won": 0, "played": 0}
	var ends := {"cibeles": 0, "stands": 0, "overtime": 0, "time": 0, "draw": 0}
	var sides := [0, 0, 0]
	var ticks := 0
	var spent := Time.get_ticks_msec()
	for i in count:
		var pick := RandomNumberGenerator.new()
		pick.seed = (first + i + 1) * 7919
		var decks := [_deck(ids, pick), _deck(ids, pick)]
		var duel := play((first + i + 1) * 104729 % 2147483646 + 1, decks, [2, 2])
		ticks += duel.tick
		sides[duel.winner] += 1
		for side in 2:
			for id in decks[side]:
				cards[id].with += 2
				cards[id].won += 2 if duel.winner == side else 1 if duel.winner == 2 else 0
		for entry in duel.actions:
			cards[entry[2]].played += 1
		ends["draw" if duel.winner == 2 else "cibeles" if duel.crowns(duel.winner) == 3 else "stands" if duel.tick <= int(Duel.content().regular_ticks) else "overtime" if duel.crowns(0) != duel.crowns(1) else "time"] += 1
	spent = Time.get_ticks_msec() - spent
	var ladder: Array = []
	for pair in [[1, 0], [2, 1]]:
		var won := 0
		for i in count / 4:
			var deck: Array = Duel.content().starter
			# Both ends of the street, so the side never decides it.
			var duel := play((first + i + 1) * 611953 % 2147483646 + 1, [deck, deck], pair if i % 2 == 0 else [pair[1], pair[0]])
			won += 1 if duel.winner == i % 2 else 0
		ladder.append([pair, won, count / 4])
	print("AOMX_BRONCA:" + JSON.stringify({"rules": Duel.content().rules, "matches": count, "cards": cards, "ends": ends, "sides": sides, "ticks": ticks, "ms": spent, "ladder": ladder}))
	quit(0)

func _deck(ids: Array, pick: RandomNumberGenerator) -> Array:
	var pile := ids.duplicate()
	var out: Array = []
	while out.size() < 8:
		out.append(pile.pop_at(pick.randi() % pile.size()))
	return out

## Two computers through the same door people use.
static func play(seed: int, decks: Array, levels: Array) -> RefCounted:
	var duel := Duel.new(seed, decks)
	var brains := [Bot.new(seed, 0, levels[0]), Bot.new(seed, 1, levels[1])]
	while duel.winner == -1:
		# Take turns going first, so neither side sees the other's play before its own.
		for side in ([0, 1] if duel.tick % 2 == 0 else [1, 0]):
			brains[side].think(duel)
		duel.step()
		duel.events.clear()
	return duel
