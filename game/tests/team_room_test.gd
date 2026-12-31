extends SceneTree

# Online 2 v 2: four seats on one board. Every seat sees itself as HUMAN, its friend as ALLY and nothing of the others' books.
const Skirmish = preload("res://skirmish.gd")
const State = preload("res://multiplayer_state.gd")
const Replay = preload("res://multiplayer_replay.gd")
var failed := false

func _initialize() -> void:
	for map_id in Skirmish.RulesContent.TEAM_MAP_IDS:
		if map_id in ["insurgentes", "estadio", "castillo", "xochimilco"]:
			_seats(map_id)
	_match()
	if not failed:
		print("team_room_test PASS")
	quit(1 if failed else 0)

func _new(map_id: String) -> RefCounted:
	return Replay.new_match([Skirmish.REGIOS, Skirmish.OAXAQUENOS], 1, map_id, true)

func _look(game: RefCounted, side: int) -> Dictionary:
	# Over the wire every number is a float.
	var view: Dictionary = JSON.parse_string(JSON.stringify(State.view_for_side(game, side, game.snapshot())))
	return State.restore_for_side(view, "online_" + "a".repeat(32), side)

func _seats(map_id: String) -> void:
	var game := _new(map_id)
	var clubs := ["regios", "oaxaquenos", "poblanos", "veracruzanos"]
	for side in 4:
		var seen := _look(game, side)
		check(seen.ok, "%s seat %d opens: %s" % [map_id, side, seen.get("reason", "")])
		if not seen.ok:
			continue
		var mine: RefCounted = seen.game
		check(mine.factions[0] == clubs[side] and mine.factions[2] == clubs[side ^ 2], "%s seat %d has its club and its friend's" % [map_id, side])
		for other in 4:
			var post: int = game._find(other, "command_post")
			var here: int = mine._find(other ^ side, "command_post")
			check((here == post) == (other % 2 == side % 2), "%s seat %d knows only its team's post (%d)" % [map_id, side, other])
			check(mine.resource_sources[other ^ side].comida.pos == game.resource_sources[other].comida.pos, "%s seat %d: source %d in its place" % [map_id, side, other])
			check((mine.balance(other ^ side, "varos") > 0) == (other % 2 == side % 2), "%s seat %d: books of %d" % [map_id, side, other])

func _match() -> void:
	var game := _new("insurgentes")
	var seats := []
	for side in [1, 3]:
		check(game.set_computer(side, true), "the computer sits")
		seats.append({"tick": 0, "side": side, "computer": true})
	check(not game.set_computer(1, true) and not game.set_computer(4, true), "only a free chair")
	var first: String = game.state_hash()
	var commands := []
	var later := ""
	var began := Time.get_ticks_msec()
	while game.result == "" and game.tick_number < 9000 and Time.get_ticks_msec() - began < 60000:
		if game.tick_number == 5:
			var worker: int = game._find(Skirmish.ALLY, "worker")
			check(game.issue(Skirmish.ALLY, "gather", worker, game.resource_sources[Skirmish.ALLY].comida.pos).ok, "the friend's seat gives orders")
			commands.append(game.command_log[-1].duplicate(true))
		if game.tick_number in [100, 160, 400]:
			var plays: bool = game.tick_number != 160
			check(game.set_computer(Skirmish.ALLY, plays), "the chair changes hands")
			seats.append({"tick": game.tick_number, "side": Skirmish.ALLY, "computer": plays})
		game.tick()
		if game.tick_number == 600:
			later = game.state_hash()
		if game.tick_number % 900 == 0 or game.result != "":
			for side in 4:
				var seen := _look(game, side)
				check(seen.ok, "seat %d at %d: %s" % [side, game.tick_number, seen.get("reason", "")])
				if seen.ok:
					for entity in seen.game.entities.values():
						check(entity.side % 2 == 0 or game.is_entity_visible(side, game.entities[entity.id]), "no hidden rival reaches a player")
					if game.result != "":
						check(seen.game.result == (game.result if side % 2 == 0 else "loss" if game.result == "win" else "win"), "seat %d reads the right ending" % side)
	print("ended ", game.tick_number, " ", game.result, " entities ", game.entities.size(), " in ", Time.get_ticks_msec() - began, " ms")
	check(game._find(Skirmish.COMPUTER, "barracks") != -1 and game._find(Skirmish.SECOND_OPPONENT, "barracks") != -1, "the computer plays every seat it has")
	if game.result == "":
		return
	var ours: String = game.result
	var theirs := "loss" if ours == "win" else "win"
	var recording: Dictionary = JSON.parse_string(JSON.stringify({"format": "battle-for-la-roma-multiplayer-replay", "replay_schema_version": 1,
		"match_id": "online_" + "a".repeat(32), "game_version": Skirmish.GAME_VERSION, "content_version": Skirmish.CONTENT_VERSION,
		"content_hash": game.content_hash, "map_id": game.map_id, "factions": [game.factions[0], game.factions[1]], "initial_seed": 1,
		"team": true, "seats": seats, "end_tick": game.tick_number, "commands": commands, "checkpoints": [{"tick": 0, "hash": first}, {"tick": 600, "hash": later}],
		"expected_hash": game.state_hash(), "terminal": {"tick": game.tick_number, "reason": game.result_reason,
		"results": [ours, theirs, ours, theirs], "hash": game.state_hash()}}))
	var replayed := Replay.verify(recording)
	check(replayed.ok, "the replay plays every change of hands: " + str(replayed.get("reason", "")))
	recording.seats.pop_back()
	check(not Replay.verify(recording).ok, "and notices one that is missing")

func check(passed: bool, label: String) -> void:
	if not passed:
		failed = true
		printerr("FAIL: " + label)
