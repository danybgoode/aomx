extends SceneTree
## The four acts' twists, El Desarrollador, and saves and replays in the middle of them.

const Missions = preload("res://campaign_missions.gd")
const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
const MATCH_ID := "solo_0123456789abcdef0123456789abcdef"
var failed := false

func _initialize() -> void:
	_march()
	_rent()
	_developer()
	_round_trips()
	if not failed:
		print("Campaign act checks passed: rush hour, march, rent hikes, El Desarrollador, saves and replays")
	quit(1 if failed else 0)

func act(id: String) -> RefCounted:
	return Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", Missions.find_mission(id).data.map_id, "", id)

func _march() -> void:
	var first = act("act_foranea")
	check(first.city_busy and first._metro_open(0), "Act I has rush hour and the Metro from the first day")
	check(not Skirmish.new()._metro_open(0), "an ordinary match still earns its Metro")
	var game = act("act_universitaria")
	game.ai_enabled = false
	check(game.hold_unlock_tick() == 2400 and game.march_ticks_left() == 0, "the center opens early and no march yet")
	var fighter: int = game._add_entity(0, "melee", Vector2i(6, 8))
	var worker: int = game._find(0, "worker")
	var rival: int = game._add_entity(1, "ranged", Vector2i(7, 8))
	var calm: int = game._attack_damage(game.entities[fighter], game.entities[rival])
	game.tick_number = 600
	check(game.march_ticks_left() == 300, "the march starts on time")
	check(game._attack_damage(game.entities[fighter], game.entities[rival]) == calm * 3 / 2, "Asambleístas hit half as hard again")
	var avenue := Vector2i(-1, -1)
	for y in game.map_height:
		for x in game.map_width:
			if game.is_avenue(Vector2i(x, y)):
				avenue = Vector2i(x, y)
	game.entities[fighter].pos = avenue
	game.entities[worker].pos = avenue
	var steps := {fighter: 0, worker: 0}
	var calm_steps := {fighter: 0, worker: 0}
	for i in 60:
		for id in steps:
			game.tick_number = 601 + i
			steps[id] += int(game._steps_now(game.entities[id]))
			game.tick_number = 1000 + i
			calm_steps[id] += int(game._steps_now(game.entities[id]))
	check(steps[fighter] == calm_steps[fighter] and steps[worker] * 2 == calm_steps[worker], "the march slows everyone else on the avenue: %s %s" % [steps, calm_steps])
	game.tick_number = 900
	check(game.march_ticks_left() == 0 and game.ticks_to_march() == 600, "the march goes home and comes back")

func _rent() -> void:
	var game = act("act_godin")
	check(game.age_index == {0: 1, 1: 1} or game.age_index[0] == 1 and game.age_index[1] == 1, "both sides start in the University Age")
	check(game.age_cards[0] == ["fotocopias"] and game.balance(0, "varos") == game.balance(1, "varos"), "both sides start with the same card and stock")
	var base: int = game.rent_rate(0)
	game.tick_number = 900
	check(game.rent_rate(0) == base, "the first rent day charges the ordinary rate")
	game.tick_number = 901
	check(game.rent_rate(0) == base + 1, "the next one costs a Varo more")
	game.tick_number = 8999
	check(game.rent_rate(0) <= base + 6, "the hike has a ceiling")

func _developer() -> void:
	var game = act("act_gentrificacion")
	game.ai_enabled = false
	var home: Vector2i = game.entities[game._find(0, "command_post")].pos
	var depot: int = game._add_entity(0, "depot", home + Vector2i(4, 0))
	var full: int = game.entities[depot].hp
	game.tick_number = 2999
	check(game.mission_boss == -1 and not game.boss_defeated(), "he isn't here yet, and not being here isn't losing")
	game.tick()
	check(game.entities.has(game.mission_boss) and game.entities[game.mission_boss].hp == 300, "he arrives on time with his own health")
	var boss: Dictionary = game.entities[game.mission_boss]
	check(game.is_entity_visible(0, boss) and game.max_health(boss) == 300, "the player always sees him coming")
	check(game._count_fighters(1) == 0, "he isn't part of the rival's army")
	for i in 1200:
		if not game.entities.has(depot):
			break
		game.tick()
	check(not game.entities.has(depot) and full > 0, "he walks to the nearest building and demolishes it")
	check(game.entities.has(game._find(0, "command_post")), "he leaves the Vecindad for last")
	var saved := Save.capture(game, MATCH_ID)
	var restored := Save.restore(saved)
	check(restored.ok and restored.game.mission_boss == game.mission_boss and restored.game.state_hash() == game.state_hash(), "a save in the middle of his visit restores")
	if restored.ok:
		for i in 200:
			game.tick()
			restored.game.tick()
		check(restored.game.state_hash() == game.state_hash(), "and plays on identically")
	var bad: Dictionary = saved.duplicate(true)
	bad.state.mission_boss = 99999
	check(not Save.restore(bad).ok, "a made-up boss is refused")
	game.mission_steps = ["linen"]
	game.entities[game.mission_boss].hp = 0
	game.tick()
	check(game.boss_defeated() and game.mission_result == "win" and game.result == "", "beating him ends the campaign")
	check(Save.restore(Save.capture(game, MATCH_ID)).ok, "the finished act restores")

func _round_trips() -> void:
	for id in Missions.MISSION_IDS:
		var game = act(id)
		for i in 1300:
			game.tick()
		var restored := Save.restore(Save.capture(game, MATCH_ID))
		check(restored.ok and restored.game.state_hash() == game.state_hash(), id + " restores")
		check(Replay.verify(Replay.record(game)).ok, id + " replays")
	# Winning the whole match finishes any act.
	var early = act("act_foranea")
	early.entities[early._find(1, "command_post")].hp = 0
	early.tick()
	check(early.result == "win" and early.mission_result == "win", "beating the rival finishes the act")
	check(Save.restore(Save.capture(early, MATCH_ID)).ok, "and that result restores")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
