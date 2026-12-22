extends SceneTree
## Rent, payday, rush hour, the Metro and the age cards.

const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Mirror = preload("res://multiplayer_state.gd")
const RulesContent = preload("res://rules_content.gd")

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
		print("FAIL ", message)

func quiet(map: String = "la_roma") -> Skirmish:
	var game := Skirmish.new("regios", {}, 1, "standard", map)
	game.ai_enabled = false
	return game

func build_all(game: Skirmish, side: int, kinds: Array) -> void:
	var at := Vector2i(1, 20)
	for kind in kinds:
		game._add_entity(side, kind, at)
		at.x += 3

func walk(game: Skirmish, id: int, ticks: int) -> int:
	var from: Vector2i = game.entities[id].pos
	for i in ticks:
		game.tick()
	return absi(game.entities[id].pos.x - from.x) + absi(game.entities[id].pos.y - from.y)

func _initialize() -> void:
	_rent()
	_payday()
	_rush_hour()
	_metro()
	_cards()
	_maps()
	_rival()
	print("city economy: %d failures" % failures)
	quit(1 if failures else 0)

func _rent() -> void:
	var game := quiet()
	build_all(game, 0, ["housing", "depot", "barracks"])
	check(game.rent_due(0) == 0, "no rent in the first age")
	var last := 0
	for age in [1, 2, 3]:
		game.age_index[0] = age
		check(game.rent_due(0) == 3 * age and game.rent_due(0) > last, "rent rises with every age")
		last = game.rent_due(0)
	game._add_balance(0, "terrenos", 16)
	check(game.rent_due(0) == 3, "every 8 Terrenos cover one building")
	game._add_balance(0, "terrenos", 100)
	check(game.rent_due(0) == 0, "rent never turns into income")
	game.other_stockpiles[0].terrenos = 0
	game.age_index[0] = 1
	game.age_cards[0] = ["fotocopias"]
	game.tick_number = 899
	game.stockpile[0] = 10
	game.tick()
	check(game.balance(0, "varos") == 7 and not game.rent_late[0], "rent day takes 3 Varos")
	game.tick_number = 1799
	game.stockpile[0] = 2
	game.tick()
	check(game.balance(0, "varos") == 0 and game.rent_late[0], "short on rent: pay what there is and fall behind")
	var post := game._find(0, "command_post")
	game.stockpile[0] = 50
	game._add_balance(0, "comida", 50)
	check(game.issue(0, "train", post, "worker").ok, "recruiting still works while behind")
	for i in 40:
		game.tick()
	check(game.entities[post].queue.size() == 1 and game.entities[post].queue[0].remaining in [19, 20, 21], "behind on rent, queues run at half speed")
	game.tick_number = 2699
	game.tick()
	check(not game.rent_late[0], "paying in full clears it")

func _payday() -> void:
	var game := quiet()
	game.tick_number = 449
	game.tick()
	check(game.balance(0, "varos") == 16 and game.rush_ticks_left() == 0, "no payday before the Godín age")
	game.age_index[0] = 2
	game.age_cards[0] = ["fotocopias", "vales"]
	game.city_busy = true
	game.tick_number = 1349
	var food := game.balance(0, "comida")
	game.tick()
	check(game.balance(0, "varos") == 16 + 6, "payday brings 2 Varos per worker")
	check(game.balance(0, "comida") == food + 6, "Vales add 2 food per worker")
	check(game.balance(1, "varos") == 16, "the rival still waits for its own Godín age")

func _rush_hour() -> void:
	var steps := []
	for busy in [false, true]:
		var game := quiet()
		game.tick_number = 1350
		game.city_busy = busy
		var id := game._add_entity(0, "melee", Vector2i(0, 15))
		var rider := game._add_entity(0, "bicitaxi", Vector2i(0, 4))
		game.entities[id].job = "move"
		game.entities[id].order_pos = Vector2i(9, 15)
		game.entities[id].path = game._route_to(Vector2i(0, 15), Vector2i(9, 15))
		game.issue(0, "move", rider, Vector2i(9, 4))
		var foot := walk(game, id, 18)
		steps.append([foot, game.entities[rider].pos.x, game.rush_ticks_left()])
	check(steps[0][0] == 6 and steps[1][0] == 3, "avenues halve walking speed in rush hour %s" % str(steps))
	check(steps[0][1] == steps[1][1] and steps[0][1] > 0, "the Bicitaxista ignores traffic")
	check(steps[0][2] == 0 and steps[1][2] == 182, "the rush hour timer counts down")

func _metro() -> void:
	var game := quiet()
	var from: Vector2i = game.metro_stations[0]
	var to: Vector2i = game.metro_stations[1]
	var id := game._add_entity(0, "melee", from + Vector2i(0, 3))
	check(game.issue(0, "metro", id, from).reason == "metro_closed", "the Metro opens with the Godín age")
	game.age_index[0] = 2
	game.age_cards[0] = ["fotocopias", "vales"]
	check(game.issue(0, "metro", id, Vector2i(1, 1)).reason == "metro_station_required", "only stations take riders")
	var people := game._population_alive(0)
	var second := game._add_entity(0, "worker", from + Vector2i(0, 4))
	check(game.issue(0, "metro", id, from).ok and game.issue(0, "metro", second, from).ok, "anyone on foot can ride")
	var under := 0
	while game.metro_riders.size() < 2 and under < 200:
		game.tick()
		under += 1
	check(game.metro_riders.size() == 2 and not game.entities.has(id), "riders leave the street")
	check(game._population_alive(0) == people + 1, "riders still count as people")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Save.capture(game, "solo_11111111111111111111111111111111")))
	var back: Dictionary = Save.restore(saved)
	check(back.ok, "a save works with people underground: " + str(back.get("reason", "")))
	var mirrored: Dictionary = Mirror.restore_for_side(JSON.parse_string(JSON.stringify(game.snapshot())), "solo_11111111111111111111111111111111", 1)
	check(mirrored.ok and mirrored.game.metro_riders[0].entity.side == 1 and mirrored.game.age_index[1] == 2 and mirrored.game.age_cards[1].size() == 2, "the second player sees the same city from the other side")
	for i in 80:
		game.tick()
		if back.ok:
			back.game.tick()
	check(game.metro_riders.is_empty() and game.entities.has(id) and game._distance(game.entities[id].pos, to) <= 2, "riders come out at the other station")
	check(back.ok and back.game.state_hash() == game.state_hash(), "a resumed ride ends the same way")
	saved.state.metro_riders[0].exit = [0, 0]
	check(not Save.restore(saved).ok, "a ride to nowhere is rejected")

func _cards() -> void:
	var game := quiet()
	for age in RulesContent.AGE_IDS.slice(1):
		check(game.cards_for(age).size() == 2, "two cards for " + age)
	build_all(game, 0, ["housing", "depot", "registry", "barracks"])
	for resource in Skirmish.RESOURCE_IDS:
		game._add_balance(0, resource, 900)
	var post := game._find(0, "command_post")
	check(game.issue(0, "advance", post, "universitaria").reason == "next_age_required", "an age needs a card")
	check(game.issue(0, "advance", post, "vales").reason == "next_age_required", "a later age's card waits")
	check(game.issue(0, "advance", post, "fotocopias").ok and game.issue(0, "advance", post, "aguas_locas").reason == "age_already_queued", "one card per age")
	for i in 90:
		game.tick()
	check(game.age_index[0] == 1 and game.age_cards[0] == ["fotocopias"], "the age brings its card")
	check(game.tech_costs(0, "carry_capacity_i").comida == 6 and game.tech_costs(1, "carry_capacity_i").comida == 8, "Fotocopias cut research costs by 30%")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Save.capture(game, "solo_11111111111111111111111111111111")))
	check(Save.restore(saved).ok, "cards survive a save")
	saved.state.age_cards[0] = ["vales"]
	check(Save.restore(saved).reason == "state_age_cards_invalid", "a card from another age is rejected")
	# Aguas locas: faster feet, one lost shot in five.
	var party := quiet()
	party.age_index[0] = 1
	party.age_cards[0] = ["aguas_locas"]
	var hits := 0
	for shot in 100:
		party.tick_number = 1000 + shot * 14
		hits += 0 if party._shot_misses({"side": 0, "kind": "ranged", "id": 7}) else 1
	check(hits == 80, "one shot in five misses, got %d hits" % hits)
	var paces := []
	for side in [0, 1]:
		var count := 0
		for t in range(1, 1201):
			party.tick_number = t
			count += 1 if party._steps_now({"kind": "worker", "side": side, "carry": 0, "pos": Vector2i(1, 1)}) else 0
		paces.append(count)
	check(paces == [500, 400], "Aguas locas walk 25%% faster %s" % str(paces))
	party.age_cards[0] = ["aguas_locas", "horas_extra", "caseta"]
	check(party.train_ticks(0, "melee") == 31 and party.train_ticks(1, "melee") == 45, "Horas extra recruit 30% faster")
	var wall := {"side": 0, "kind": "housing"}
	var plain := {"side": 1, "kind": "housing"}
	check(party._attack_damage({"side": 1, "kind": "siege"}, wall) + 2 == party._attack_damage({"side": 1, "kind": "siege"}, plain), "the Caseta takes 2 off every hit on a building")
	build_all(party, 0, ["housing", "depot", "barracks"])
	party.age_index[0] = 3
	check(party.rent_due(0) == 9, "full rent")
	party.age_cards[0][2] = "renta_congelada"
	check(party.rent_due(0) == 5, "frozen rent is half, rounded up")

func _maps() -> void:
	for map in RulesContent.MAP_IDS:
		var game := quiet(map)
		check(game.metro_stations.size() == 2, map + " has two stations")
		var walks := []
		for side in [0, 1]:
			var station: Vector2i = game.metro_stations[side]
			check(not game._walkable(station) and not game._in_district(station), map + " station is a solid spot outside the center")
			var beside: bool = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(step: Vector2i) -> bool: return game.is_avenue(station + step))
			check(beside and not game.is_avenue(station), map + " station stands beside an avenue")
			var worker := game._find(side, "worker")
			walks.append(game._route_until(game.entities[worker].pos, func(tile: Vector2i) -> bool: return game._distance(tile, station) == 1).size())
		check(walks.min() > 0 and absi(walks[0] - walks[1]) <= 4, "%s stations are fair: %s" % [map, str(walks)])
	var team := Skirmish.new("regios", {}, 1, "standard", "la_roma_large", "", "", "conquest", true)
	for entity in team.entities.values():
		check(entity.pos not in team.metro_stations, "2 v 2 starts leave the stations free")

func _rival() -> void:
	var game := Skirmish.new("regios", {}, 1, "challenger")
	var saw_saving := false
	while game.tick_number < 6000 and game.result == "":
		game.tick()
		saw_saving = saw_saving or game._ai_rent_reserve(1) > 0
	print("rival: age %d cards %s late %s varos %d" % [game.age_index[1], str(game.age_cards[1]), str(game.rent_late[1]), game.balance(1, "varos")])
	check(game.age_cards[1].size() == game.age_index[1] and game.age_index[1] >= 2, "the rival picks a card with every age")
	check(saw_saving, "the rival sets rent aside")
