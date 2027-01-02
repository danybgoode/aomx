extends RefCounted

const Skirmish = preload("res://skirmish.gd")
const RulesContent = preload("res://rules_content.gd")
const CampaignMissions = preload("res://campaign_missions.gd")
const Save = preload("res://skirmish_persistence.gd")
const REPLAY_SCHEMA_VERSION := 7

static func record(game: RefCounted) -> Dictionary:
	var human: Array[Dictionary] = []
	for command in game.command_log:
		if command.side == Skirmish.HUMAN:
			human.append(command.duplicate(true))
	var recording := {"format": "battle-for-la-roma-replay", "replay_schema_version": REPLAY_SCHEMA_VERSION,
		"game_version": Skirmish.GAME_VERSION, "content_version": game.content.content_id,
		"content_hash": game.content_hash, "map_id": game.map_id,
		"human_faction": game.factions[Skirmish.HUMAN], "opponent_faction": game.factions[Skirmish.COMPUTER],
		"ai_difficulty": game.ai_difficulty,
		"initial_seed": game.initial_seed, "end_tick": game.tick_number,
		"human_commands": human, "checkpoints": game.hash_checkpoints.duplicate(true),
		"expected_hash": game.state_hash(),
		"expected_log_hash": JSON.stringify(game.command_log).sha256_text()}
	if not game.mission_id.is_empty():
		recording["mission_id"] = game.mission_id
		recording["mission_hash"] = game.mission_hash
	if game.objective_id != "la_roma":
		recording["objective_id"] = game.objective_id
	if game.team_mode:
		recording["team_mode"] = true
	if game.events_on:
		recording["events"] = true
	if game.moment:
		recording["moment"] = true
	return recording

static func verify(recording: Dictionary) -> Dictionary:
	if recording.get("format") != "battle-for-la-roma-replay" or recording.get("replay_schema_version") != REPLAY_SCHEMA_VERSION:
		return _bad("unsupported_replay_version", 0)
	if recording.get("game_version") != Skirmish.GAME_VERSION:
		return _bad("game_version_mismatch", 0)
	if recording.get("map_id") not in RulesContent.ALL_MAP_IDS:
		return _bad("replay_map_invalid", 0)
	if recording.get("objective_id", "la_roma") not in Skirmish.OBJECTIVE_IDS:
		return _bad("replay_objective_invalid", 0)
	var loaded: Dictionary = RulesContent.load_wonder(recording.map_id) if recording.get("objective_id", "la_roma") == "wonder" else RulesContent.load_map(recording.map_id)
	if not loaded.ok or recording.get("content_version") != loaded.data.content_id or recording.get("content_hash") != loaded.hash:
		return _bad("content_version_mismatch", 0)
	if recording.get("objective_id", "la_roma") not in Skirmish.OBJECTIVE_IDS:
		return _bad("replay_objective_invalid", 0)
	# An explicit legacy default would replay to a different canonical hash.
	if recording.has("objective_id") and recording.objective_id == "la_roma":
		return _bad("replay_objective_invalid", 0)
	if recording.has("team_mode") and recording.team_mode != true:
		return _bad("replay_team_invalid", 0)
	if recording.get("team_mode", false) and (recording.map_id not in RulesContent.TEAM_MAP_IDS or recording.get("objective_id") != "conquest" or recording.has("mission_id")):
		return _bad("replay_team_invalid", 0)
	if recording.has("events") and (recording.events != true or recording.has("mission_id")):
		return _bad("replay_events_invalid", 0)
	if recording.has("moment") and (recording.moment != true or not Skirmish.moment_allowed(recording.map_id, str(recording.get("mission_id", "")), str(recording.get("objective_id", "la_roma")), recording.get("team_mode", false), recording.has("events"))):
		return _bad("replay_moment_invalid", 0)
	var selected_mission := str(recording.get("mission_id", ""))
	if not selected_mission.is_empty():
		var mission := CampaignMissions.find_mission(selected_mission)
		if not mission.ok or mission.data.map_id != recording.map_id or recording.get("mission_hash") != mission.hash:
			return _bad("mission_version_mismatch", 0)
	elif recording.has("mission_hash"):
		return _bad("mission_metadata_invalid", 0)
	if recording.get("human_faction") not in Skirmish.FACTION_IDS or recording.get("opponent_faction") not in Skirmish.FACTION_IDS or recording.get("ai_difficulty") not in Skirmish.AI_LEVELS or not _integer(recording.get("initial_seed"), 1) or not _integer(recording.get("end_tick"), 0):
		return _bad("replay_metadata_invalid", 0)
	if not recording.get("human_commands") is Array or not recording.get("checkpoints") is Array:
		return _bad("replay_history_invalid", 0)
	if not recording.get("expected_hash") is String or recording.expected_hash.length() != 64 or not recording.get("expected_log_hash") is String or recording.expected_log_hash.length() != 64:
		return _bad("replay_hash_invalid", 0)
	var commands: Array = recording.human_commands
	var checkpoints: Array = recording.checkpoints
	var end_tick := int(recording.end_tick)
	if end_tick > 100000 or commands.size() > 200000 or checkpoints.size() > 200000:
		return _bad("replay_history_invalid", 0)
	var last_command_tick := -1
	for entry in commands:
		if not entry is Dictionary or not _integer(entry.get("issued_tick"), 0) or int(entry.issued_tick) < last_command_tick or int(entry.issued_tick) > end_tick:
			return _bad("replay_history_invalid", 0)
		if entry.get("schema_version") != Skirmish.COMMAND_SCHEMA_VERSION or entry.get("side") != Skirmish.HUMAN or not _integer(entry.get("actor_id"), 1) or not Save._command_target(entry.get("kind"), entry.get("target"), loaded.data):
			return _bad("replay_history_invalid", int(entry.issued_tick))
		last_command_tick = int(entry.issued_tick)
	var last_checkpoint_tick := -1
	for entry in checkpoints:
		if not entry is Dictionary or not _integer(entry.get("tick"), 1) or int(entry.tick) <= last_checkpoint_tick or int(entry.tick) > end_tick or not entry.get("hash") is String or entry.hash.length() != 64:
			return _bad("replay_history_invalid", 0)
		last_checkpoint_tick = int(entry.tick)
	if not selected_mission.is_empty() and recording.get("objective_id", "la_roma") != "la_roma":
		return _bad("replay_objective_invalid", 0)
	var game = Skirmish.new(recording.human_faction, {}, int(recording.initial_seed), recording.ai_difficulty, recording.map_id, recording.opponent_faction, selected_mission, str(recording.get("objective_id", "la_roma")), recording.get("team_mode", false), recording.has("events"), 0, recording.has("moment"))
	var command_index := 0
	var checkpoint_index := 0
	for logical_tick in range(end_tick + 1):
		if logical_tick > 0:
			game.tick()
			if game.tick_number != logical_tick:
				return _bad("replay_ended_early", logical_tick)
		while checkpoint_index < checkpoints.size() and checkpoints[checkpoint_index].get("tick") == logical_tick:
			var cp: Dictionary = checkpoints[checkpoint_index]
			if cp.get("hash") != game.state_hash():
				return _bad("checkpoint_mismatch", logical_tick)
			checkpoint_index += 1
		while command_index < commands.size() and commands[command_index].get("issued_tick") == logical_tick:
			var command: Dictionary = commands[command_index]
			if command.get("side") != Skirmish.HUMAN or command.get("schema_version") != Skirmish.COMMAND_SCHEMA_VERSION:
				return _bad("replay_command_invalid", logical_tick)
			var response: Dictionary = game.issue_command(command)
			if not response.ok:
				return _bad("replay_command_" + response.reason, logical_tick)
			command_index += 1
	if command_index != commands.size() or checkpoint_index != checkpoints.size():
		return _bad("replay_history_out_of_range", int(recording.end_tick))
	if JSON.stringify(game.command_log).sha256_text() != recording.expected_log_hash:
		return _bad("command_log_mismatch", int(recording.end_tick))
	if game.state_hash() != recording.expected_hash:
		return _bad("final_hash_mismatch", int(recording.end_tick))
	return {"ok": true, "game": game, "tick": game.tick_number, "hash": game.state_hash()}

static func _integer(v: Variant, minimum: int) -> bool:
	return (v is int or v is float) and float(v) == float(int(v)) and int(v) >= minimum

static func _bad(reason: String, tick: int) -> Dictionary:
	return {"ok": false, "reason": reason, "first_divergent_tick": tick}
