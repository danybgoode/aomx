extends SceneTree

const CampaignMissions = preload("res://campaign_missions.gd")
const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
var failed := false

func _initialize() -> void:
	var loaded := CampaignMissions.load_manifest()
	check(loaded.ok and loaded.data.missions.size() == 4, "four versioned missions load")
	if not loaded.ok:
		quit(1)
		return
	var invalid: Dictionary = loaded.data.duplicate(true)
	invalid.missions[1].prerequisite = "act_godin"
	check(CampaignMissions.validate(invalid).reason == "mission_prerequisite_invalid", "prerequisite cycle rejected")
	invalid = loaded.data.duplicate(true)
	invalid.missions[0].steps[0].amount = 100000
	check(CampaignMissions.validate(invalid).reason == "mission_condition_invalid", "unbounded condition rejected")
	invalid = loaded.data.duplicate(true)
	invalid.missions[0].steps[1].kind = "execute_script"
	check(CampaignMissions.validate(invalid).reason == "mission_step_invalid", "arbitrary action rejected")
	invalid = loaded.data.duplicate(true)
	invalid["custom_action"] = "spawn"
	check(CampaignMissions.validate(invalid).reason == "campaign_schema_invalid", "unknown chapter action rejected")
	invalid = loaded.data.duplicate(true)
	invalid.missions[0]["script"] = "spawn"
	check(CampaignMissions.validate(invalid).reason == "mission_invalid", "unknown mission action rejected")
	invalid = loaded.data.duplicate(true)
	invalid.missions[3].map_id = "atlantis"
	check(CampaignMissions.validate(invalid).reason == "mission_invalid", "unknown map rejected")
	var ordinary = Skirmish.new()
	check(not ordinary.snapshot().has("mission_id"), "ordinary skirmish snapshot unchanged")
	var game = Skirmish.new(Skirmish.REGIOS, {}, 1, "learner", "copilco", "", "act_foranea")
	game.ai_enabled = false
	game.stockpile[Skirmish.HUMAN] = 24
	game.tick()
	check(game.mission_steps == ["gather"] and game.mission_result == "", "gather goal advances once")
	var post := game._add_entity(Skirmish.HUMAN, "barracks", Vector2i(5, 6))
	game.entities[post].complete = true
	game.tick()
	check(game.mission_steps == ["gather", "build"], "construction goal advances")
	var fighter := game._add_entity(Skirmish.HUMAN, "melee", Vector2i(6, 7))
	game.entities[fighter].complete = true
	game.tick()
	check(game.mission_steps == ["gather", "build", "recruit"] and game.mission_result == "", "recruiting goal advances")
	game._add_entity(Skirmish.HUMAN, "depot", Vector2i(9, 6))
	game.district_side = Skirmish.HUMAN
	game.district_progress = 200
	check(CampaignMissions.advance(game, game.mission_definition, game.mission_steps).size() == 5, "expansion and center goals complete the act")
	game.entities[fighter].pos = game._point(game.content.map.ai_district_target)
	for i in 130:
		game.tick()
	check(game.mission_steps.size() == 5 and game.mission_result == "win", "tutorial terminal is deterministic")
	var terminal_tick: int = game.tick_number
	game.tick()
	check(game.tick_number == terminal_tick, "completed tutorial cannot advance again")
	var match_id := "solo_0123456789abcdef0123456789abcdef"
	var saved := Save.capture(game, match_id)
	var restored := Save.restore(saved)
	check(restored.ok, "mission state restores")
	if restored.ok:
		check(restored.game.mission_id == "act_foranea" and restored.game.mission_result == "win" and restored.game.state_hash() == game.state_hash(), "mission hash and result survive restore")
	var bad: Dictionary = saved.duplicate(true)
	bad.state.mission_hash = "0".repeat(64)
	check(Save.restore(bad).reason == "state_mission_invalid", "changed mission definition rejected")
	bad = saved.duplicate(true)
	bad.state.mission_steps = ["recruit"]
	check(Save.restore(bad).reason == "state_mission_invalid", "out-of-order mission progress rejected")
	var played = Skirmish.new(Skirmish.POBLANOS, {}, 1, "learner", "copilco", "", "act_foranea")
	var worker: int = played._find(Skirmish.HUMAN, "worker")
	check(gather_to(played, worker, "materiales", 20), "real material gathering")
	check(gather_to(played, worker, "varos", 26), "real cash gathering")
	check(gather_to(played, worker, "comida", 10), "real food gathering")
	var build_pos: Vector2i = played._point(played.content.map.barracks_positions[Skirmish.HUMAN])
	check(played.issue(Skirmish.HUMAN, "build", worker, {"kind": "barracks", "pos": build_pos}).ok, "real construction order")
	var barracks: int = played._find(Skirmish.HUMAN, "barracks")
	for i in 150:
		if barracks != -1 and played.entities[barracks].complete:
			break
		played.tick()
	check(barracks != -1 and played.entities[barracks].complete, "real construction finishes")
	if barracks != -1 and played.entities[barracks].complete:
		check(played.issue(Skirmish.HUMAN, "train", barracks, "melee").ok, "real training order")
	for i in 150:
		if played.mission_steps.size() == 3:
			break
		played.tick()
	check(played.mission_steps.size() == 3, "real orders advance the lessons")
	var recording := Replay.record(played)
	check(Replay.verify(recording).ok, "real mission replays with matching canonical hash")
	var wrong_mission: Dictionary = recording.duplicate(true)
	wrong_mission.mission_hash = "0".repeat(64)
	check(Replay.verify(wrong_mission).reason == "mission_version_mismatch", "changed mission replay rejected")
	if not failed:
		print("Campaign mission checks passed: manifest, fixed ticks, terminal and save validation")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)

func gather_to(game: RefCounted, worker: int, resource_id: String, amount: int) -> bool:
	for i in 100:
		if game.entities[worker].carry == 0:
			break
		game.tick()
	var source: Dictionary = game.resource_sources[Skirmish.HUMAN][resource_id]
	if not game.issue(Skirmish.HUMAN, "gather", worker, source.pos).ok:
		return false
	for i in 900:
		if game.balance(Skirmish.HUMAN, resource_id) >= amount:
			return true
		game.tick()
	return false
