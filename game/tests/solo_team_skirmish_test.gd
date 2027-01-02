extends SceneTree

const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
var failures := 0

func _initialize() -> void:
	var game = Skirmish.new(Skirmish.REGIOS, {}, 23, "standard", "la_roma_large", Skirmish.POBLANOS, "", "conquest", true)
	check(game.team_mode and game._sides().size() == 4 and game.map_width == 96, "four sides play on the large map")
	for side in game._sides():
		check(game._find(side, "command_post") != -1 and game._find(side, "worker") != -1 and game._find(side, "bicitaxi") != -1,
			"side %d has its own base, worker and scout" % side)
		check(game.resource_sources[side].size() == 4 and game.expansion_sources[side].size() == 4,
			"side %d has separate starter and expansion resources" % side)
		var home_worker: Dictionary = game.entities[game._find(side, "worker")]
		for resource_id in Skirmish.RESOURCE_IDS:
			var source: Dictionary = game.resource_sources[side][resource_id]
			var route: Array[Vector2i] = game._route_until(home_worker.pos, func(tile: Vector2i) -> bool: return game._distance(tile, source.pos) == 1)
			check(not game._wall(source.pos) and (not route.is_empty() or game._distance(home_worker.pos, source.pos) == 1),
				"side %d can reach its %s starter source" % [side, resource_id])
	var human_post := game._find(Skirmish.HUMAN, "command_post")
	var ally_post := game._find(Skirmish.ALLY, "command_post")
	var enemy_post := game._find(Skirmish.COMPUTER, "command_post")
	var other_enemy_post := game._find(Skirmish.SECOND_OPPONENT, "command_post")
	check(game._is_enemy(Skirmish.HUMAN, Skirmish.COMPUTER) and not game._is_enemy(Skirmish.HUMAN, Skirmish.ALLY),
		"team membership defines hostility")
	check(game.is_visible(Skirmish.HUMAN, game.entities[ally_post].pos), "allied vision is shared")
	game.ai_enabled = false
	game.entities[enemy_post].hp = 0
	game.tick()
	check(game.result == "", "one destroyed opposing post does not end 2v2")
	game.entities[other_enemy_post].hp = 0
	game.tick()
	check(game.result == "win" and game.entities[human_post].hp > 0 and game.entities[ally_post].hp > 0,
		"both opposing posts must fall for a team win")
	var diplomacy = Skirmish.new(Skirmish.OAXAQUENOS, {}, 33, "standard", "la_roma_large", Skirmish.VERACRUZANOS, "", "conquest", true)
	var fighter := diplomacy._add_entity(Skirmish.HUMAN, "melee", Vector2i(16, 13))
	check(diplomacy.issue(Skirmish.HUMAN, "attack", fighter, diplomacy._find(Skirmish.ALLY, "worker")).reason == "invalid_enemy_target",
		"player cannot attack an ally")
	var active = Skirmish.new(Skirmish.OAXAQUENOS, {}, 33, "standard", "la_roma_large", Skirmish.VERACRUZANOS, "", "conquest", true)
	for i in 160:
		active.tick()
	for side in [Skirmish.COMPUTER, Skirmish.ALLY, Skirmish.SECOND_OPPONENT]:
		check(active.command_log.any(func(command: Dictionary) -> bool: return command.side == side),
			"AI side %d issues independent orders" % side)
	var saved := Save.restore(Save.capture(active, "solo_" + "f".repeat(32)))
	check(saved.ok and saved.game.state_hash() == active.state_hash(), "four-side save restores exactly")
	var tampered := Save.capture(active, "solo_" + "e".repeat(32))
	tampered.state.factions[2] = Skirmish.POBLANOS
	check(Save.restore(tampered).reason == "state_factions_invalid", "save rejects a forged ally faction")
	var verified := Replay.verify(Replay.record(active))
	check(verified.ok and verified.hash == active.state_hash(), "four-side replay reconstructs the match")
	var hunt = Skirmish.new(Skirmish.REGIOS, {}, 23, "standard", "insurgentes", Skirmish.POBLANOS, "", "conquest", true, true)
	check(hunt._ai_target_side(Skirmish.ALLY) == Skirmish.COMPUTER, "the friend starts with the first rival")
	hunt.entities.erase(hunt._find(Skirmish.COMPUTER, "command_post"))
	check(hunt._ai_target_side(Skirmish.ALLY) == Skirmish.SECOND_OPPONENT, "and goes for the other once that one is out")
	_check_real_streets()
	print("Solo 2v2 checks: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failures += 1

## The maps of real streets: a second pair of homes, as good as the first and fair to both teams.
func _check_real_streets() -> void:
	for map_id in ["insurgentes", "estadio", "castillo", "xochimilco"]:
		var game = Skirmish.new(Skirmish.REGIOS, {}, 23, "standard", map_id, Skirmish.POBLANOS, "", "conquest", true, true)
		var walks := {}
		for side in game._sides():
			var post: Dictionary = game.entities[game._find(side, "command_post")]
			var from: Vector2i = game.entities[game._find(side, "worker")].pos
			check(game._clear_footprint(game._team_start_point("barracks_positions", side), side), "%s: side %d has room for a cantina" % [map_id, side])
			for id in Skirmish.RESOURCE_IDS:
				for far in [false, true]:
					var source: Dictionary = (game.expansion_sources if far else game.resource_sources)[side][id]
					var way: Array[Vector2i] = game._route_until(from, func(tile: Vector2i) -> bool: return game._distance(tile, source.pos) == 1)
					check(not game._wall(source.pos) and (not way.is_empty() or game._distance(from, source.pos) == 1), "%s: side %d reaches %s" % [map_id, side, id])
					walks["%d %s %s" % [side, id, far]] = way.size()
			for site in game.map_sites:
				check(game._distance(site.pos, post.pos) > 2, "%s: nothing sits on a doorstep" % map_id)
		for id in Skirmish.RESOURCE_IDS:
			for far in [false, true]:
				check(absi(walks["2 %s %s" % [id, far]] - walks["3 %s %s" % [id, far]]) <= 2, "%s: both friends walk as far for %s" % [map_id, id])
		if game.content.map.has("happening") and game.content.map.happening.id != "axolotl":  # It pays nobody.
			check(_event_pay(map_id, [Skirmish.HUMAN, Skirmish.ALLY]) == [22, 22, 0] and _event_pay(map_id, [Skirmish.HUMAN, Skirmish.COMPUTER]) == ([22, 0, 22] if map_id == "castillo" else [0, 0, 0]),
				"%s: a team shares the place, two teams do not" % map_id)
		for i in 200:
			game.tick()
		var saved := Save.restore(Save.capture(game, "solo_" + "d".repeat(32)))
		check(saved.ok and saved.game.state_hash() == game.state_hash(), "%s: a match of four saves and opens again" % map_id)
		check(Replay.verify(Replay.record(game)).ok, "%s: and replays" % map_id)

## What a whole event pays the player, the friend and the first rival when these sides have somebody there.
func _event_pay(map_id: String, there: Array) -> Array:
	var game = Skirmish.new(Skirmish.REGIOS, {}, 23, "standard", map_id, Skirmish.POBLANOS, "", "conquest", true, true)
	var what := "comida" if map_id == "castillo" else "varos"
	var middle: Vector2i = game._point(game.content.map.district_min)
	for side in there:
		for tile in range(0, 4):
			var at := middle + Vector2i(tile, side)
			if game._walkable(at):
				game._add_entity(side, "melee", at)
				break
	var sides := [Skirmish.HUMAN, Skirmish.ALLY, Skirmish.COMPUTER]
	var had := sides.map(func(side: int) -> int: return game.balance(side, what))
	for tick in range(int(game.content.map.happening.first), int(game.content.map.happening.first) + int(game.content.map.happening.ticks)):
		game.tick_number = tick
		game._tick_happening()
	return sides.map(func(side: int) -> int: return game.balance(side, what) - had[sides.find(side)])
