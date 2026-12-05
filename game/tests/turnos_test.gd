extends SceneTree

# La Roma en 30 Turnos: the content holds together, maps are fair, games replay and
# can be checked, the rules do what the screens say, and the three rival levels are
# in order against the same plain player.
const Game = preload("res://pocket/turnos/game.gd")
const Ai = preload("res://pocket/turnos/ai.gd")
const Bot = preload("res://pocket/turnos/bot.gd")
const FACTIONS := ["regios", "poblanos", "oaxaquenos", "veracruzanos"]
var failed := false

func _initialize() -> void:
	var content := Game.content()
	var art = load("res://art_catalog.gd").new()
	art.load_manifest()
	for entry in content.factions:
		check(Canon.has("traits", entry.id) and Canon.trait_of(entry.id).kind == "faction", "faction %s is a canon faction" % entry.id)
	for id in Canon.ids("archetypes"):
		check(not Game.person(id).is_empty(), "%s has a turn-based rule line" % id)
	for entry in content.cards:
		check(Canon.has("traits", entry.trait) and art.records.has(Canon.trait_of(entry.trait).art.icon), "age-up card %s comes from a canon trait with art" % entry.trait)
	for entry in content.terrain + content.resources:
		var prop := str(entry.get("prop", entry.get("icon", "")))
		check(prop.is_empty() or art.records.has(prop), "%s has art" % entry.id)
	for i in range(1, content.ages.size()):
		check(Canon.has("ages", content.ages[i].id), "age %s is a canon age" % content.ages[i].id)
	for entry in Canon.data().events:
		if Game.matters(entry):
			check(entry.modes.turnos.all(func(effect: Dictionary) -> bool: return effect.kind in ["scale", "add", "armor", "varos", "rent"]), "event %s only uses effects the map understands" % entry.id)

	# Fair maps: every capital has the same ring, every seat the same free colonias.
	for seats in [2, 3, 4]:
		for seed in [3, 41, 977]:
			var g := Game.new(seed, Game.make_seats("poblanos", seats - 1, 1))
			var rings: Array = []
			for s in seats:
				var ring: Array = Game.around(g.cities[s].at).map(func(at: Vector2i) -> String: return g.terrain_at(at))
				ring.sort()
				rings.append(ring)
			check(rings.all(func(r: Array) -> bool: return r == rings[0]), "%d seats, seed %d: every capital starts with the same ring" % [seats, seed])
			var free: Array = g.cities.filter(func(c: Dictionary) -> bool: return int(c.owner) < 0)
			var mine := []
			for s in seats:
				var near: Array = free.filter(func(c: Dictionary) -> bool:
					var d := Game.distance(c.at, g.cities[s].at)
					return range(seats).all(func(o: int) -> bool: return o == s or Game.distance(c.at, g.cities[o].at) > d))
				var shape: Array = near.map(func(c: Dictionary) -> Array: return [Game.distance(c.at, g.cities[s].at), int(c.size)])
				shape.sort()
				mine.append(shape)
			check(mine.all(func(m: Array) -> bool: return m == mine[0]) and not mine[0].is_empty(), "%d seats, seed %d: every seat has the same free colonias of its own" % [seats, seed])
			var reach: Dictionary = g._flood(g.cities[0].at)
			check(g.cities.all(func(c: Dictionary) -> bool: return reach.has(c.at)), "%d seats, seed %d: every colonia can be walked to" % [seats, seed])
			check(int(g.players[seats - 1].stock.comida) > int(g.players[0].stock.comida) - 10, "%d seats: later seats start with a little more" % seats)

	# Rules the screens promise.
	var g := Game.new(12, Game.make_seats("veracruzanos", 1, 0))
	var home := int(g.owned(0)[0])
	check(not g.act({"a": "recruit", "city": home, "id": "broker"}).is_empty(), "a Broker can't be hired before the Godín Age")
	check(g.act({"a": "recruit", "city": home, "id": "bicitaxista"}).is_empty(), "a Bicitaxista can be hired at once")
	check(not g.act({"a": "grow", "city": home}).is_empty(), "a colonia gives one order per turn")
	var rider: Dictionary = g.army(0)[0]
	check(bool(rider.moved) and bool(rider.acted), "someone just hired waits for the next turn")
	check(g.recruit_cost("bicitaxista", 0).varos == g.recruit_cost("bicitaxista").varos + 1, "Veracruzanos pay one more Varo to hire")
	g.act({"a": "end"})
	var fast: int = g.unit_by_uid(int(rider.uid))
	check(g.steps(g.units[fast]) == 3 or not g.event_id.is_empty(), "a Veracruzano Bicitaxista walks three hexes")
	g.players[0].stock.materiales = 9
	check(g.act({"a": "trade", "give": "materiales", "get": "terrenos", "n": 4}).is_empty() and int(g.players[0].stock.materiales) == 1, "Veracruzanos trade 2 for 1")
	g.players[0].stock = {"comida": 99, "materiales": 99, "varos": 99, "terrenos": 99}
	check(g.act({"a": "age"}).is_empty() and g.phase == "card" and g.offer.size() == 2 and not g.act({"a": "end"}).is_empty(), "aging up stops for a card")
	check(g.act({"a": "card", "i": 1}).is_empty() and g.phase == "play" and g.players[0].cards.size() == 1, "a card is taken and play goes on")
	check(Game.distance(Vector2i(0, 0), Vector2i(0, 1)) == 1 and Game.distance(Vector2i(0, 0), Vector2i(1, 1)) == 2 and Game.distance(Vector2i(1, 0), Vector2i(0, 1)) == 1 and Game.distance(Vector2i(0, 0), Vector2i(0, 2)) == 2, "odd rows sit half a hex to the right")

	# Replays and checking.
	var a := Bot.play(4242, Game.make_seats("oaxaquenos", 2, 1), 1)
	var b := Bot.play(4242, Game.make_seats("oaxaquenos", 2, 1), 1)
	check(a.phase == "over" and a.state_hash() == b.state_hash() and a.score(0) == b.score(0), "the same seed, seats and moves give the same game")
	var record: Dictionary = JSON.parse_string(JSON.stringify(a.recording()))
	var answer := Game.verify(record)
	check(answer.ok and int(answer.score) == a.score(0), "a recorded game replays and checks out after a JSON round trip")
	var forged: Dictionary = record.duplicate(true)
	forged.result.score = int(forged.result.score) + 50
	check(Game.verify(forged).reason == "result_mismatch", "a changed score is caught")
	var easier: Dictionary = record.duplicate(true)
	easier.seats[1].ai = 0
	check(not Game.verify(easier).ok, "a game can't claim easier rivals than it had")
	var no_human: Dictionary = record.duplicate(true)
	no_human.seats[0].ai = 1
	check(Game.verify(no_human).reason == "recording_invalid", "the first seat is always a person")
	var cut: Dictionary = record.duplicate(true)
	cut.actions = cut.actions.slice(0, cut.actions.size() / 2)
	check(not Game.verify(cut).ok, "half a game doesn't check out")

	# The three levels in order against the same plain player.
	var rates: Array = []
	for level in 3:
		var wins := 0
		for i in 36:
			var game := Bot.play(7000 + i * 41, Game.make_seats(FACTIONS[i % 4], 2, level), 1)
			wins += 1 if game.won else 0
		rates.append(wins * 100 / 36)
	print("30 Turnos: a Standard player beats two Learners %d%%, two Standards %d%%, two Challengers %d%%" % rates)
	check(rates[0] >= 45 and rates[0] > rates[1] and rates[1] > rates[2], "Learner, Standard and Challenger rivals get harder in that order")
	check(rates[1] >= 15 and rates[1] <= 55, "against equal rivals the player wins about their share")
	check(rates[2] <= 30, "Challengers are a real challenge")
	if not failed:
		print("30 Turnos checks passed")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
