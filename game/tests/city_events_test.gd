extends SceneTree
## The city fights back: four events for everyone, a Cibeles that pays in steps, and blocks that
## follow whoever builds around them.

const Skirmish = preload("res://skirmish.gd")
const Replay = preload("res://skirmish_replay.gd")
const Save = preload("res://skirmish_persistence.gd")
const Bare = preload("res://tests/support/bare_start.gd")
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failed = true

func _initialize() -> void:
	_schedule()
	_effects()
	_cibeles()
	_value()
	_history()
	if not failed:
		print("City events, Cibeles steps and block value checks passed.")
	quit(1 if failed else 0)

func fresh(club: String = Skirmish.REGIOS, seed: int = 1, events: bool = true) -> RefCounted:
	var game = Skirmish.new(club, {}, seed, "standard", "la_roma", Skirmish.POBLANOS, "", "la_roma", false, events)
	game.ai_enabled = false
	return game

## The clock moved to the middle of this event.
func during(game: RefCounted, id: String) -> void:
	var rule: Dictionary = game.content.events
	for turn in 4:
		game.tick_number = int(rule.first) + turn * int(rule.every) + 10
		if game.city_event().id == id:
			return
	check(false, "%s never comes" % id)

func _schedule() -> void:
	var orders := {}
	for seed in range(1, 17):
		var game := fresh(Skirmish.REGIOS, seed)
		var rule: Dictionary = game.content.events
		var seen: Array = []
		for turn in 4:
			var starts := int(rule.first) + turn * int(rule.every)
			game.tick_number = starts - int(rule.notice) - 1
			check(game.city_event().is_empty(), "silence before the notice")
			game.tick_number = starts - int(rule.notice)
			var warned: Dictionary = game.city_event()
			check(warned.starts_in == 200 and warned.left == 0 and not game.event_on(warned.id), "announced 20 seconds ahead and not yet on")
			game.tick_number = starts
			check(game.event_on(warned.id) and game.city_event().left == int(rule.ticks), "on when it said")
			game.tick_number = starts + int(rule.ticks)
			check(game.city_event().is_empty(), "and over")
			seen.append(warned.id)
		var sorted := seen.duplicate()
		sorted.sort()
		check(sorted == ["lluvia", "marcha", "obra_eterna", "se_fue_la_luz"], "all four before any repeats: %s" % [seen])
		orders[seen] = true
	check(orders.size() >= 6, "seeds change the order: %d" % orders.size())
	# "Cibeles is open" is the notice nobody can miss: no event talks over it.
	var clock := fresh()
	for level in clock.content.objectives.hold_unlock_ticks:
		var opens := int(clock.content.objectives.hold_unlock_ticks[level])
		for moment in [int(clock.content.events.first) - int(clock.content.events.notice), int(clock.content.events.first)]:
			var after := posmod(opens - moment, int(clock.content.events.every))
			check(after >= 50 and after <= int(clock.content.events.every) - 50, "%s: the center opens at least 5 seconds away from an event notice" % level)
	var quiet := fresh(Skirmish.REGIOS, 1, false)
	quiet.tick_number = 2100
	check(quiet.city_event().is_empty() and quiet.march_ticks_left() == 0, "switched off, nothing happens")
	var lesson = Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", "la_roma", "", preload("res://campaign_missions.gd").MISSION_IDS[0], "la_roma", false, true)
	check(not lesson.events_on, "the campaign writes its own surprises")

func _effects() -> void:
	var game := fresh()
	var fighter: Dictionary = game.entities[game._add_entity(0, "melee", Vector2i(10, 22))]
	var desk: Dictionary = game.entities[game._add_entity(0, "ranged", Vector2i(11, 22))]
	var target: Dictionary = game.entities[game._add_entity(1, "support", Vector2i(12, 22))]
	var strike: int = game._attack_damage(fighter, target)
	var shot: int = game._attack_damage(desk, target)
	var reach: int = game.unit_range("ranged")
	during(game, "marcha")
	check(game._attack_damage(fighter, target) == strike * 3 / 2 and game._attack_damage(desk, target) == shot, "the march lends Asambleístas half again")
	check(game.march_ticks_left() == 290, "and holds the avenues")
	during(game, "lluvia")
	check(game.unit_range("ranged") == reach - 1 and game.unit_range("melee") == 1, "rain costs shooters a tile, never the last one")
	during(game, "se_fue_la_luz")
	check(game._attack_damage(desk, target) == maxi(1, shot / 2) and game._attack_damage(fighter, target) == strike, "no light, half a Godín")
	var speaker: int = game._add_entity(0, "bocina", Vector2i(8, 22))
	check(not game._in_own_noise(fighter), "and silent speakers")
	during(game, "marcha")
	check(game.entities[speaker].complete and game._in_own_noise(fighter), "which come back with it")
	during(game, "obra_eterna")
	check(game._attack_damage(fighter, target) == maxi(1, strike - 1), "roadworks soften every hit")
	var steps := {true: 0, false: 0}
	for on in [true, false]:
		game.events_on = on
		during_or_plain(game, on)
		var from: int = game.tick_number
		for n in 240:
			game.tick_number = from + n
			steps[on] += int(game._steps_now(fighter))
	check(steps[false] == 80 and absi(steps[true] - 60) <= 1, "roadworks slow everyone by a quarter: %s" % steps)

func during_or_plain(game: RefCounted, on: bool) -> void:
	if on:
		during(game, "obra_eterna")

func _cibeles() -> void:
	var game = Bare.strip(fresh(Skirmish.REGIOS, 1, false))
	var goal: Dictionary = game.content.objectives
	var guard: int = game._add_entity(0, "melee", Vector2i(18, 18))
	game.tick_number = game.hold_unlock_tick()
	game.district_side = 0
	game.district_progress = int(goal.district_vision_ticks) - 2
	game.tick()
	var far := Vector2i(-1, -1)
	for tile in game._sight_for(Vector2i(19, 19), Skirmish.PLAZA_SIGHT):
		if not game.is_visible(0, tile) and not game.is_visible(1, tile):
			far = tile
	check(far.x >= 0, "the fountain sees further than a fighter")
	check(not game.is_visible(0, far), "no view before its step")
	game.tick()
	check(game.is_visible(0, far) and not game.is_visible(1, far), "30 seconds in, whoever holds Cibeles sees around it")
	game.district_progress = int(goal.district_varos_ticks) - 1
	var varos: int = game.balance(0, "varos")
	game.tick()
	check(game.balance(0, "varos") == varos + 1, "60 seconds in, it pays")
	for n in int(goal.district_varos_every):
		game.tick()
	check(game.balance(0, "varos") == varos + 2, "one Varo every two seconds")
	game.entities[guard].pos = Vector2i(3, 6)
	for n in 101:
		game.tick()
	check(game.district_progress > 0 and game.district_progress < 400 and game.balance(0, "varos") == varos + 2, "leaving costs time and pays nothing: %d" % game.district_progress)
	for n in 120:
		game.tick()
	check(game.district_side == -1 and not game.is_visible(0, far), "and in the end the view goes too")
	var worker: int = game._find(0, "worker")
	game.entities[worker].pos = Vector2i(18, 18)
	game.tick()
	check(game.district_side == -1, "only fighters hold")
	# A rival that can read the clock comes before its usual hour.
	var alert = Bare.strip(fresh(Skirmish.REGIOS, 1, false))
	alert.ai_enabled = true
	alert._add_entity(0, "melee", Vector2i(18, 18))
	var sent: int = alert._add_entity(1, "melee", Vector2i(30, 30))
	alert.age_index[1] = 1
	alert.tick_number = alert.hold_unlock_tick() + 19
	alert.district_side = 0
	alert.district_progress = 200
	while alert.tick_number % 20 != 0 or alert.entities[sent].job == "idle" and alert.tick_number < alert.hold_unlock_tick() + 100:
		alert.tick()
	check(alert.entities[sent].job != "idle", "the rival contests Cibeles early: %s" % alert.entities[sent].job)

func _value() -> void:
	var game := fresh(Skirmish.REGIOS, 1, false)
	var lot: Dictionary = game.lots[0]
	check(game.value_side(lot.pos) == -1, "an empty block belongs to nobody")
	game._add_entity(0, "depot", lot.pos + Vector2i(-4, 0))
	check(game.value_side(lot.pos) == -1, "one building is not a neighborhood")
	var second: int = game._add_entity(0, "depot", lot.pos + Vector2i(-4, 2))
	check(game.value_side(lot.pos) == 0, "two more than the rival is")
	var cap: int = game._population_cap(0)
	for n in 300:
		game.tick()
	check(lot.claim == 300 and lot.claim_side == 0 and lot.building == -1, "it takes a while: %d" % lot.claim)
	var other: int = game._add_entity(1, "depot", lot.pos + Vector2i(3, 2))
	for n in 100:
		game.tick()
	check(lot.claim == 200, "a rival next door undoes it")
	game.entities[other].hp = 0
	for n in 401:
		game.tick()
	check(lot.building != -1 and game.entities[lot.building].side == 0 and game.entities[lot.building].kind == "housing", "then the building is yours without a Mirrey")
	check(game._population_cap(0) == cap + int(game.content.population.housing_bonus), "with its four rooms")
	# My room inside their block.
	var rival := fresh(Skirmish.REGIOS, 1, false)
	var room: int = rival._add_entity(0, "housing", Vector2i(24, 26))
	var before: int = rival._population_cap(0)
	for at in [Vector2i(22, 27), Vector2i(26, 27), Vector2i(24, 29)]:
		rival._add_entity(1, "depot", at)
	check(rival.entities[room].complete and rival._population_cap(0) == before - int(rival.content.population.housing_bonus) + int(rival.content.city.value_housing), "a room in their block fits two people, not four")
	check(game.entities.has(second), "nothing else moved")

func _history() -> void:
	var game = Skirmish.new(Skirmish.VERACRUZANOS, {}, 5, "standard", "narvarte", Skirmish.OAXAQUENOS, "", "la_roma", false, true)
	for n in 2300:
		game.tick()
	check(Replay.verify(Replay.record(game)).ok, "a match with events replays to the same hash")
	var bare: Dictionary = Replay.record(game)
	bare.erase("events")
	check(not Replay.verify(bare).ok, "and not without them")
	var restored: Dictionary = Save.restore_network(game.snapshot(), "online_" + "b".repeat(32))
	check(restored.get("ok", false) and restored.game.events_on and restored.game.city_event() == game.city_event() and restored.game.lots == game.lots, "and comes back from a saved state: %s" % restored.get("reason", ""))
