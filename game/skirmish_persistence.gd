extends RefCounted

const Skirmish = preload("res://skirmish.gd")
const CampaignMissions = preload("res://campaign_missions.gd")
const RulesContent = preload("res://rules_content.gd")
const SAVE_PATH := "user://solo-skirmish-save.v1.json"
const SAVE_SCHEMA_VERSION := 8
const MAX_SAVE_BYTES := 16777216
const JOBS := ["idle", "move", "gather", "plant", "deliver", "build", "attack", "assist", "repair", "attack_move", "hold", "steal", "metro", "trick"]
const RESOURCE_IDS := ["comida", "materiales", "varos", "terrenos"]
const QUEUE_KINDS := ["unit", "tech", "age"]
const RESULTS := ["", "win", "loss", "draw"]

static func capture(game: RefCounted, match_id: String, completion_queued: bool = false) -> Dictionary:
	var board: Dictionary = game.snapshot()
	return {"format": "battle-for-la-roma-save", "save_schema_version": SAVE_SCHEMA_VERSION,
		"game_version": Skirmish.GAME_VERSION, "content_version": game.content.content_id,
		"content_hash": game.content_hash, "map_id": game.map_id, "match_id": match_id,
		"completion_queued": completion_queued, "state": board,
		"state_hash": JSON.stringify(board).sha256_text(), "command_log": game.command_log.duplicate(true),
		"hash_checkpoints": game.hash_checkpoints.duplicate(true)}

static func write(game: RefCounted, match_id: String, completion_queued: bool = false, path: String = SAVE_PATH) -> Dictionary:
	if not _match_id(match_id):
		return _bad("invalid_match_id")
	var kept := capture(game, match_id, completion_queued)
	var payload := JSON.stringify(kept)
	if payload.to_utf8_buffer().size() > MAX_SAVE_BYTES:
		return _bad("save_too_large")
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _bad("save_storage_unavailable")
	file.store_string(payload)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(temporary) != payload:
		return _bad("save_write_failed")
	var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if rename_error != OK:
		return _bad("save_replace_failed")
	return {"ok": true, "path": path, "state_hash": kept.state_hash}

static func read(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _bad("save_missing")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _bad("save_storage_unavailable")
	if file.get_length() > MAX_SAVE_BYTES:
		file.close()
		return _bad("save_too_large")
	var raw := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return _bad("save_corrupt")
	var parsed = parser.data
	if not parsed is Dictionary:
		return _bad("save_corrupt")
	return restore(parsed)

static func export_bytes(path: String = SAVE_PATH) -> Dictionary:
	var checked := read(path)
	if not checked.ok:
		return checked
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _bad("save_storage_unavailable")
	var bytes := file.get_buffer(file.get_length())
	file.close()
	return {"ok": true, "bytes": bytes,
		"name": "battle-for-la-roma-%s.json" % str(checked.match_id)}

static func import_bytes(bytes: PackedByteArray, path: String = SAVE_PATH) -> Dictionary:
	if bytes.is_empty() or bytes.size() > MAX_SAVE_BYTES:
		return _bad("save_too_large" if bytes.size() > MAX_SAVE_BYTES else "save_corrupt")
	var parser := JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK or not parser.data is Dictionary:
		return _bad("save_corrupt")
	var checked := restore(parser.data)
	if not checked.ok:
		return checked
	var temporary := path + ".import.tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _bad("save_storage_unavailable")
	file.store_buffer(bytes)
	file.flush()
	file.close()
	if FileAccess.get_file_as_bytes(temporary) != bytes:
		return _bad("save_write_failed")
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path)) != OK:
		return _bad("save_replace_failed")
	return {"ok": true, "match_id": checked.match_id, "state_hash": checked.state_hash}

static func import_file(source: String, path: String = SAVE_PATH) -> Dictionary:
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		return _bad("save_storage_unavailable")
	if file.get_length() > MAX_SAVE_BYTES:
		file.close()
		return _bad("save_too_large")
	var bytes := file.get_buffer(file.get_length())
	file.close()
	return import_bytes(bytes, path)

static func export_file(destination: String, path: String = SAVE_PATH) -> Dictionary:
	var exported := export_bytes(path)
	if not exported.ok:
		return exported
	var file := FileAccess.open(destination, FileAccess.WRITE)
	if file == null:
		return _bad("save_storage_unavailable")
	file.store_buffer(exported.bytes)
	file.flush()
	file.close()
	return {"ok": true, "path": destination}

static var _layout: RefCounted
static var _layout_key: Array = []

static func restore(payload: Dictionary, validate_history: bool = true, validate_hash: bool = true, seat: int = 0) -> Dictionary:
	if payload.get("format") != "battle-for-la-roma-save":
		return _bad("save_format_unknown")
	if not _integer(payload.get("save_schema_version"), 0) or int(payload.save_schema_version) != SAVE_SCHEMA_VERSION:
		return _bad("unsupported_save_version")
	if payload.get("game_version") != Skirmish.GAME_VERSION:
		return _bad("unsupported_game_version")
	var map_id: Variant = payload.get("map_id")
	if not map_id is String or map_id not in preload("res://rules_content.gd").ALL_MAP_IDS:
		return _bad("save_map_invalid")
	if not payload.get("state") is Dictionary:
		return _bad("save_state_invalid")
	var objective_id := str(payload.state.get("objective_id", "la_roma"))
	if objective_id not in Skirmish.OBJECTIVE_IDS:
		return _bad("state_objective_invalid")
	var loaded: Dictionary = preload("res://rules_content.gd").load_wonder(map_id) if objective_id == "wonder" else preload("res://rules_content.gd").load_map(map_id)
	if not loaded.ok or payload.get("content_version") != loaded.data.content_id or payload.get("content_hash") != loaded.hash:
		return _bad("content_version_mismatch")
	if not _match_id(payload.get("match_id")) or not payload.get("completion_queued") is bool:
		return _bad("save_metadata_invalid")
	if not payload.get("state") is Dictionary or not payload.get("state_hash") is String:
		return _bad("save_state_invalid")
	var state: Dictionary = payload.state
	var checked := _validate_state(state, loaded.data, loaded.hash, seat, not validate_hash)
	if not checked.ok:
		return checked
	if validate_history:
		if not payload.get("command_log") is Array or not payload.get("hash_checkpoints") is Array:
			return _bad("save_history_invalid")
		if not _validate_history(payload.command_log, payload.hash_checkpoints, state, loaded.data):
			return _bad("save_history_invalid")
	var selected_mission := str(state.get("mission_id", ""))
	var game = Skirmish.new(state.factions[0], {}, int(state.initial_seed), state.ai_difficulty, map_id, state.factions[1], selected_mission, str(state.get("objective_id", "la_roma")), state.get("team_mode", false), state.events, seat, state.has("moment"))
	if game.team_mode:
		for side in game._sides():
			game.factions[side] = str(state.factions[side])
	if not selected_mission.is_empty():
		game.mission_steps = state.mission_steps.duplicate()
		game.mission_result = state.mission_result
		game.mission_boss = int(state.mission_boss)
	game.tick_number = int(state.tick)
	game.result = state.result
	game.terminal_tick = int(state.terminal_tick)
	game.result_reason = state.result_reason
	game.district_side = int(state.district_side)
	game.district_progress = int(state.district_progress)
	game.district_state = state.district_state
	if game.objective_id == "wonder":
		game.wonder_progress = [int(state.wonder_progress[0]), int(state.wonder_progress[1])]
	for side in game._sides():
		var saved_balances: Dictionary = state.balances[side]
		game.stockpile[side] = int(saved_balances.varos)
		for resource_id in RESOURCE_IDS:
			if resource_id != "varos":
				game.other_stockpiles[side][resource_id] = int(saved_balances[resource_id])
			var saved_source: Dictionary = state.resource_sources[side][resource_id]
			var source: Dictionary = game.resource_sources[side][resource_id]
			source.amount = int(saved_source.amount)
			source.refresh_remaining = int(saved_source.refresh_remaining)
			source.refreshes_left = int(saved_source.refreshes_left)
			if map_id in RulesContent.EXPANSION_MAP_IDS:
				var saved_expansion: Dictionary = state.expansion_sources[side][resource_id]
				var expansion: Dictionary = game.expansion_sources[side][resource_id]
				expansion.amount = int(saved_expansion.amount)
				expansion.refresh_remaining = int(saved_expansion.refresh_remaining)
				expansion.refreshes_left = int(saved_expansion.refreshes_left)
		game.sources[side] = game.resource_sources[side].varos
		for saved_field in state.food_fields[side]:
			var at := Vector2i(int(saved_field.pos[0]), int(saved_field.pos[1]))
			game.food_fields[side].append({"pos": at, "amount": int(saved_field.amount), "progress": int(saved_field.progress)})
			game.source_tiles[at] = true
		game.field_renewal[side] = state.field_renewal[side]
		game.age_index[side] = int(state.age_index[side])
		game.researched[side] = state.researched[side].duplicate()
		game.age_cards[side] = state.age_cards[side].duplicate()
		game.rent_late[side] = state.rent_late[side]
		game.dollars[side] = int(state.dollars[side])
		game.mole_lit[side] = int(state.mole_lit[side])
	for index in game.lots.size():
		game.lots[index].building = int(state.lots[index].building)
		game.lots[index].claim = int(state.lots[index].claim)
		game.lots[index].claim_side = int(state.lots[index].claim_side)
	for index in game.map_sites.size():
		game.map_sites[index].amount = int(state.map_sites[index].amount)
		game.map_sites[index].refresh_remaining = int(state.map_sites[index].refresh_remaining)
		game.map_sites[index].refreshes_left = int(state.map_sites[index].refreshes_left)
	game.next_id = int(state.next_id)
	game.next_command = int(state.next_command)
	game.ai_next_role = state.ai_next_role
	game.ai_enabled = state.ai_enabled
	game.ai_opening = int(state.ai_opening)
	game.ai_plan = state.ai_plan
	game.ai_stall_reason = state.ai_stall_reason
	game.ai_rejections = int(state.ai_rejections)
	game.ai_last_rejection = state.ai_last_rejection
	if game.team_mode:
		for side in [Skirmish.ALLY, Skirmish.SECOND_OPPONENT]:
			game.team_ai_state[side] = state.team_ai_state[side - 2].duplicate(true)
		game.team_ai_state[Skirmish.COMPUTER] = {"next_role": game.ai_next_role, "opening": game.ai_opening,
			"plan": game.ai_plan, "stall_reason": game.ai_stall_reason, "rejections": game.ai_rejections,
			"last_rejection": game.ai_last_rejection}
	game.rng_state = int(state.rng_state)
	game.city_busy = state.city_busy
	game.entities.clear()
	for raw_entity in state.entities:
		game.entities[int(raw_entity.id)] = _entity(raw_entity)
	game.metro_riders.clear()
	for rider in state.metro_riders:
		game.metro_riders.append({"entity": _entity(rider.entity), "arrival": int(rider.arrival), "exit": Vector2i(int(rider.exit[0]), int(rider.exit[1]))})
	game.projectiles.clear()
	for p in state.projectiles:
		game.projectiles.append({"target_id": int(p.target_id), "tile": Vector2i(int(p.tile[0]), int(p.tile[1])), "origin": Vector2i(int(p.origin[0]), int(p.origin[1])), "damage": int(p.damage), "launch": int(p.launch), "arrival": int(p.arrival)})
	for side in game._sides():
		game.explored_tiles[side].clear()
		var kept: Dictionary = {} if validate_history or validate_hash else _streets.get(map_id, {}).get(side, {})
		if not kept.is_empty() and kept.written == state.explored[side]:
			game.explored_tiles[side] = kept.tiles.duplicate()
		else:
			for p in state.explored[side]:
				game.explored_tiles[side][Vector2i(int(p[0]), int(p[1]))] = true
			if not validate_history and not validate_hash:
				if not _streets.has(map_id):
					_streets = {map_id: {}}
				_streets[map_id][side] = {"written": state.explored[side].duplicate(true), "tiles": game.explored_tiles[side].duplicate()}
		game.last_seen[side].clear()
		for memory in state.last_seen[side]:
			game.last_seen[side][int(memory.id)] = {"pos": Vector2i(int(memory.pos[0]), int(memory.pos[1])),
				"kind": memory.kind, "tick": int(memory.tick)}
	game._find_plantones()
	if validate_history or validate_hash:
		game._refresh_visibility()
		game.rebuild_navigation()
	else:
		_see_again(game)
	game.command_log.clear()
	if validate_history:
		for command in payload.command_log:
			game.command_log.append(command.duplicate(true))
	game.hash_checkpoints.clear()
	if validate_history:
		for checkpoint in payload.hash_checkpoints:
			game.hash_checkpoints.append({"tick": int(checkpoint.tick), "hash": checkpoint.hash})
	if validate_hash and game.state_hash() != payload.state_hash:
		return _bad("save_hash_mismatch")
	return {"ok": true, "game": game, "match_id": payload.match_id,
		"completion_queued": payload.completion_queued, "state_hash": payload.state_hash}

## What can be seen from a tile only depends on the map, and online the board is built again five times a second.
static var _streets := {}
static var _sight_map := ""
static var _sight := {}

## Skirmish.rebuild_navigation for a board that came from the host, without working out again what each tile sees.
static func _see_again(game: RefCounted) -> void:
	var map := "%s %s" % [game.map_id, game.content_hash]
	if map != _sight_map:
		_sight_map = map
		_sight = {}
	game.move_route_cache.clear()
	game.observer_sight.clear()
	for side in game._sides():
		game.visibility_counts[side] = {}
		game.visible_tiles[side] = {}
	game.building_tiles.clear()
	for lot in game.lots:
		game._occupy_building(lot.pos)
	for e in game.entities.values():
		if e.kind in game.content.buildings and e.hp > 0:
			game._occupy_building(e.pos)
	game.sight_cache = _sight
	game._refresh_visibility()
	# The board keeps its own list, so clearing it later does not empty this one.
	game.sight_cache = _sight.duplicate()

static func _entity(e: Dictionary) -> Dictionary:
	var path: Array[Vector2i] = []
	for p in e.path:
		path.append(Vector2i(int(p[0]), int(p[1])))
	var queue: Array = []
	for order in e.queue:
		queue.append({"kind": order.kind, "role": order.role, "remaining": int(order.remaining)})
	return {"id": int(e.id), "side": int(e.side), "kind": e.kind,
		"pos": Vector2i(int(e.pos[0]), int(e.pos[1])), "hp": int(e.hp),
		"complete": e.complete, "progress": int(e.progress), "carry": int(e.carry),
		"carry_resource": e.carry_resource, "source_resource": e.source_resource,
		"job": e.job, "target_id": int(e.target_id), "cooldown": int(e.cooldown),
		"trick_wait": int(e.trick_wait), "stun": int(e.stun),
		"blocked_ticks": int(e.blocked_ticks), "order_pos": Vector2i(int(e.order_pos[0]), int(e.order_pos[1])),
		"rally": Vector2i(int(e.rally[0]), int(e.rally[1])),
		"path": path, "queue": queue}

static func restore_network(state: Dictionary, match_id: String, seat: int = 0) -> Dictionary:
	if not _match_id(match_id) or not state.get("content_hash") is String:
		return _bad("network_state_invalid")
	var payload := {"format": "battle-for-la-roma-save", "save_schema_version": SAVE_SCHEMA_VERSION,
		"game_version": Skirmish.GAME_VERSION, "content_version": state.get("content_version"),
		"content_hash": state.content_hash, "map_id": state.get("map_id"),
		"match_id": match_id, "completion_queued": false, "state": state,
		"state_hash": ""}
	return restore(payload, false, false, seat)

static func _validate_state(s: Dictionary, content: Dictionary, hash: String, seat: int = 0, from_host: bool = false) -> Dictionary:
	if s.get("state_schema_version") != Skirmish.STATE_SCHEMA_VERSION or s.get("content_version") != content.content_id or s.get("content_hash") != hash or s.get("map_id") != content.map_id:
		return _bad("state_version_mismatch")
	if s.get("objective_id", "la_roma") not in Skirmish.OBJECTIVE_IDS:
		return _bad("state_objective_invalid")
	var team_mode: bool = s.get("team_mode", false) == true
	if s.has("team_mode") and s.team_mode != true:
		return _bad("state_team_invalid")
	if team_mode and (content.map_id not in Skirmish.RulesContent.TEAM_MAP_IDS or s.get("objective_id") != "conquest" or s.has("mission_id")):
		return _bad("state_team_invalid")
	var side_count := 4 if team_mode else 2
	# The old default is encoded by absence so its snapshot and hash stay byte-for-byte stable.
	if s.has("objective_id") and s.objective_id == "la_roma":
		return _bad("state_objective_invalid")
	if s.has("mission_id") and s.get("objective_id", "la_roma") != "la_roma":
		return _bad("state_objective_invalid")
	if s.get("objective_id", "la_roma") == "wonder":
		if not s.get("wonder_progress") is Array or s.wonder_progress.size() != 2 or not _integer(s.wonder_progress[0], 0) or not _integer(s.wonder_progress[1], 0) or int(s.wonder_progress[0]) > 900 or int(s.wonder_progress[1]) > 900:
			return _bad("state_wonder_progress_invalid")
	elif s.has("wonder_progress"):
		return _bad("state_wonder_progress_invalid")
	if s.has("mission_id"):
		if not s.get("mission_id") is String or not s.get("mission_hash") is String or not s.get("mission_steps") is Array or s.get("mission_result") not in ["", "win", "loss"]:
			return _bad("state_mission_invalid")
		var mission := CampaignMissions.find_mission(s.mission_id)
		if not mission.ok or content.map_id not in Skirmish.MAP_IDS or mission.hash != s.mission_hash or s.mission_steps.size() > mission.data.steps.size():
			return _bad("state_mission_invalid")
		for i in s.mission_steps.size():
			if s.mission_steps[i] != mission.data.steps[i].id:
				return _bad("state_mission_invalid")
		if not _integer(s.get("mission_boss"), -1) or int(s.mission_boss) != -1 and (mission.data.twist.kind != "developer" or int(s.mission_boss) >= int(s.get("next_id", 0))):
			return _bad("state_mission_invalid")
		if s.mission_result == "win" and s.mission_steps.size() != mission.data.steps.size():
			return _bad("state_mission_invalid")
	else:
		for field in ["mission_hash", "mission_steps", "mission_result", "mission_boss"]:
			if s.has(field):
				return _bad("state_mission_invalid")
	if s.has("moment") and (s.moment != true or not s.get("events") is bool or not Skirmish.moment_allowed(content.map_id, str(s.get("mission_id", "")), str(s.get("objective_id", "la_roma")), team_mode, s.events)):
		return _bad("state_moment_invalid")
	for key in ["tick", "district_progress", "next_id", "next_command", "rng_state", "initial_seed"]:
		if not _integer(s.get(key), 1 if key in ["next_id", "next_command", "rng_state", "initial_seed"] else 0):
			return _bad("state_" + key + "_invalid")
	if not _integer(s.get("terminal_tick"), -1) or not _integer(s.get("district_side"), -1) or int(s.district_side) > 1:
		return _bad("state_terminal_invalid")
	if s.get("result") not in RESULTS or not s.get("result_reason") is String or not s.get("district_state") is String:
		return _bad("state_result_invalid")
	if s.result == "" and int(s.terminal_tick) != -1:
		return _bad("state_terminal_invalid")
	if s.result != "" and int(s.terminal_tick) > int(s.tick):
		return _bad("state_terminal_invalid")
	if not s.get("factions") is Array or s.factions.size() != side_count:
		return _bad("state_factions_invalid")
	for faction in s.factions:
		if faction not in Skirmish.FACTION_IDS:
			return _bad("state_factions_invalid")
	if not s.get("balances") is Array or s.balances.size() != side_count:
		return _bad("state_balances_invalid")
	if not s.get("resource_sources") is Array or s.resource_sources.size() != side_count:
		return _bad("state_resource_sources_invalid")
	if not s.get("food_fields") is Array or s.food_fields.size() != side_count:
		return _bad("state_food_fields_invalid")
	if not s.get("field_renewal") is Array or s.field_renewal.size() != side_count or not s.field_renewal.all(func(on: Variant) -> bool: return on is bool):
		return _bad("state_field_renewal_invalid")
	if not s.get("map_sites") is Array:
		return _bad("state_map_sites_invalid")
	if content.map_id in RulesContent.EXPANSION_MAP_IDS and (not s.get("expansion_sources") is Array or s.expansion_sources.size() != side_count):
		return _bad("state_expansion_sources_invalid")
	if not s.get("age_index") is Array or s.age_index.size() != side_count:
		return _bad("state_age_index_invalid")
	if not s.get("researched") is Array or s.researched.size() != side_count:
		return _bad("state_researched_invalid")
	if not s.get("age_cards") is Array or s.age_cards.size() != side_count or not s.get("rent_late") is Array or s.rent_late.size() != side_count or not s.rent_late.all(func(late: Variant) -> bool: return late is bool) or not s.get("city_busy") is bool:
		return _bad("state_city_invalid")
	for key in ["dollars", "mole_lit"]:
		if not s.get(key) is Array or s[key].size() != side_count or not s[key].all(func(amount: Variant) -> bool: return _integer(amount, 0)):
			return _bad("state_verbs_invalid")
	if s.dollars.any(func(amount: Variant) -> bool: return int(amount) > int(content.verbs.dollars.max)) or s.mole_lit.any(func(lit: Variant) -> bool: return int(lit) > maxi(1, int(s.tick))):
		return _bad("state_verbs_invalid")
	if not s.get("events") is bool or s.events and s.has("mission_id"):
		return _bad("state_events_invalid")
	if not s.get("lots") is Array or s.lots.size() != content.map.lots.size():
		return _bad("state_lots_invalid")
	for lot in s.lots:
		if not _keys_exact(lot, ["building", "claim", "claim_side"]) or not _integer(lot.claim, 0) or int(lot.claim) >= int(content.city.value_ticks) or not _integer(lot.claim_side, -1) or int(lot.claim_side) >= side_count or not _integer(lot.building, -1) or int(lot.building) == 0 or int(lot.building) >= int(s.get("next_id", 0)):
			return _bad("state_lots_invalid")
	# An online match asks this several times a second, always about the same empty board. It is only read from.
	var layout_key := [s.factions[0], s.factions[1], int(s.initial_seed), content.map_id, str(s.get("objective_id", "la_roma")), team_mode, seat]
	if not from_host or _layout_key != layout_key:
		_layout = Skirmish.new(s.factions[0], {}, int(s.initial_seed), "standard", content.map_id, s.factions[1], "", str(s.get("objective_id", "la_roma")), team_mode, false, seat)
		_layout_key = layout_key
	var field_layout := _layout
	# From the host the four come in the order of whoever is looking, so only a save can be held to the order they were dealt in.
	if team_mode and from_host and not s.factions.all(func(club: Variant) -> bool: return club in Skirmish.FACTION_IDS):
		return _bad("state_factions_invalid")
	if team_mode and not from_host and (s.factions[2] != field_layout.factions[2] or s.factions[3] != field_layout.factions[3]):
		return _bad("state_factions_invalid")
	if s.map_sites.size() != field_layout.map_sites.size():
		return _bad("state_map_sites_invalid")
	for index in s.map_sites.size():
		var site: Variant = s.map_sites[index]
		var expected: Dictionary = field_layout.map_sites[index]
		if not _keys_exact(site, ["pos", "resource_id", "amount", "refresh_remaining", "refreshes_left"]):
			return _bad("state_map_sites_invalid")
		# From the host every number arrives as a float, and [3.0] is not [3].
		if site.resource_id != expected.resource_id or not site.pos is Array or site.pos.size() != 2 or not _integer(site.pos[0], 0) or not _integer(site.pos[1], 0) or Vector2i(int(site.pos[0]), int(site.pos[1])) != expected.pos:
			return _bad("state_map_sites_invalid")
		for key in ["amount", "refresh_remaining", "refreshes_left"]:
			if not _integer(site[key], 0):
				return _bad("state_map_sites_invalid")
		if int(site.refreshes_left) > 2 or int(site.amount) > int(content.resources[site.resource_id].amount):
			return _bad("state_map_sites_invalid")
	var used_field_tiles := {}
	for side in range(side_count):
		var balance: Variant = s.balances[side]
		if not _keys_exact(balance, RESOURCE_IDS):
			return _bad("state_balances_invalid")
		for resource_id in RESOURCE_IDS:
			if not _integer(balance[resource_id], 0):
				return _bad("state_balances_invalid")
		var source_set: Variant = s.resource_sources[side]
		if not _keys_exact(source_set, RESOURCE_IDS):
			return _bad("state_resource_sources_invalid")
		for resource_id in RESOURCE_IDS:
			var source: Variant = source_set[resource_id]
			if not _keys_exact(source, ["amount", "refresh_remaining", "refreshes_left"]):
				return _bad("state_resource_sources_invalid")
			for field in ["amount", "refresh_remaining", "refreshes_left"]:
				if not _integer(source[field], 0):
					return _bad("state_resource_sources_invalid")
			if int(source.refreshes_left) > int(content.resources[resource_id].refresh_count):
				return _bad("state_resource_sources_invalid")
		if content.map_id in RulesContent.EXPANSION_MAP_IDS:
			var expansion_set: Variant = s.expansion_sources[side]
			if not _keys_exact(expansion_set, RESOURCE_IDS):
				return _bad("state_expansion_sources_invalid")
			for resource_id in RESOURCE_IDS:
				var expansion: Variant = expansion_set[resource_id]
				if not _keys_exact(expansion, ["amount", "refresh_remaining", "refreshes_left"]):
					return _bad("state_expansion_sources_invalid")
				for field in ["amount", "refresh_remaining", "refreshes_left"]:
					if not _integer(expansion[field], 0):
						return _bad("state_expansion_sources_invalid")
				if int(expansion.refreshes_left) > int(content.resources[resource_id].refresh_count):
					return _bad("state_expansion_sources_invalid")
		if not s.food_fields[side] is Array or s.food_fields[side].size() > Skirmish.FIELD_LIMIT:
			return _bad("state_food_fields_invalid")
		for field in s.food_fields[side]:
			if not _keys_exact(field, ["pos", "amount", "progress"]) or not _point(field.pos, int(content.map.width), int(content.map.height)):
				return _bad("state_food_fields_invalid")
			if not _integer(field.amount, 0) or int(field.amount) > Skirmish.FIELD_YIELD or not _integer(field.progress, 0) or int(field.progress) > Skirmish.FIELD_BUILD_TICKS:
				return _bad("state_food_fields_invalid")
			var at := Vector2i(int(field.pos[0]), int(field.pos[1]))
			if int(field.amount) > 0 and int(field.progress) != Skirmish.FIELD_BUILD_TICKS or used_field_tiles.has(at):
				return _bad("state_food_fields_invalid")
			if not field_layout._walkable(at) or field_layout._in_district(at):
				return _bad("state_food_fields_invalid")
			used_field_tiles[at] = true
		if not _integer(s.age_index[side], 0) or int(s.age_index[side]) >= content.ages.order.size():
			return _bad("state_age_index_invalid")
		if not s.age_cards[side] is Array or s.age_cards[side].size() != int(s.age_index[side]):
			return _bad("state_age_cards_invalid")
		for index in s.age_cards[side].size():
			var card_id: Variant = s.age_cards[side][index]
			if not card_id is String or not content.ages.cards.has(card_id) or content.ages.cards[card_id].age != content.ages.order[index + 1]:
				return _bad("state_age_cards_invalid")
		if not s.researched[side] is Array or s.researched[side].size() > content.techs.size():
			return _bad("state_researched_invalid")
		var seen_techs: Dictionary = {}
		for tech_id in s.researched[side]:
			if not tech_id is String or tech_id not in content.techs or seen_techs.has(tech_id):
				return _bad("state_researched_invalid")
			if content.techs[tech_id].get("requires_faction", "") not in ["", s.factions[side]]:
				return _bad("state_researched_invalid")
			seen_techs[tech_id] = true
	if s.get("ai_next_role") not in ["melee", "ranged"] or not s.get("ai_enabled") is bool or s.get("ai_difficulty") not in Skirmish.AI_LEVELS:
		return _bad("state_ai_invalid")
	if not _integer(s.get("ai_opening"), 0) or int(s.ai_opening) > 1 or not s.get("ai_plan") is String or not s.get("ai_stall_reason") is String or not _integer(s.get("ai_rejections"), 0) or not s.get("ai_last_rejection") is String:
		return _bad("state_ai_invalid")
	if team_mode:
		if not s.get("team_ai_state") is Array or s.team_ai_state.size() != 2:
			return _bad("state_ai_invalid")
		for ai in s.team_ai_state:
			if not _keys_exact(ai, ["next_role", "opening", "plan", "stall_reason", "rejections", "last_rejection"]) or ai.next_role not in ["melee", "ranged"] or not _integer(ai.opening, 0) or int(ai.opening) > 1 or not ai.plan is String or not ai.stall_reason is String or not _integer(ai.rejections, 0) or not ai.last_rejection is String:
				return _bad("state_ai_invalid")
	elif s.has("team_ai_state"):
		return _bad("state_ai_invalid")
	if not s.get("projectiles") is Array or s.projectiles.size() > 10000 or not s.get("explored") is Array or s.explored.size() != side_count or not s.get("last_seen") is Array or s.last_seen.size() != side_count:
		return _bad("state_visibility_invalid")
	for side in range(side_count):
		# Streets once seen stay seen, so most messages from the host repeat the last list exactly.
		var known: bool = from_host and s.explored[side] is Array and not s.explored[side].is_empty() and _streets.has(content.map_id) and s.explored[side] == _streets[content.map_id].get(side, {}).get("written")
		for p in [] if known else s.explored[side]:
			if not _point(p, int(content.map.width), int(content.map.height)):
				return _bad("state_visibility_invalid")
		for memory in s.last_seen[side]:
			if not memory is Dictionary or not _integer(memory.get("id"), 1) or not _point(memory.get("pos"), int(content.map.width), int(content.map.height)) or memory.get("kind") not in content.units and memory.get("kind") not in content.buildings or not _integer(memory.get("tick"), 0) or int(memory.tick) > int(s.tick):
				return _bad("state_visibility_invalid")
	for p in s.projectiles:
		if not p is Dictionary or not _integer(p.get("target_id"), 1) or not _point(p.get("tile"), int(content.map.width), int(content.map.height)) or not _point(p.get("origin"), int(content.map.width), int(content.map.height)) or not _integer(p.get("damage"), 1) or not _integer(p.get("launch"), 0) or not _integer(p.get("arrival"), 1) or int(p.arrival) <= int(p.launch):
			return _bad("state_projectile_invalid")
	if not s.get("entities") is Array or s.entities.size() > 10000:
		return _bad("state_entities_invalid")
	var last_id := 0
	for raw_entity in s.entities:
		if not raw_entity is Dictionary:
			return _bad("state_entity_invalid")
		var e: Dictionary = raw_entity
		if not _integer(e.get("id"), 1) or int(e.id) <= last_id or not _integer(e.get("side"), 0) or int(e.side) >= side_count:
			return _bad("state_entity_id_invalid")
		last_id = int(e.id)
		var problem := _entity_problem(e, s, content)
		if not problem.is_empty():
			return _bad(problem)
	if not s.get("metro_riders") is Array or s.metro_riders.size() > 1000:
		return _bad("state_metro_invalid")
	var known_ids := {}
	for e in s.entities:
		known_ids[int(e.id)] = true
	for rider in s.metro_riders:
		if not _keys_exact(rider, ["entity", "arrival", "exit"]) or not rider.entity is Dictionary or not _integer(rider.arrival, 1) or not _point(rider.exit, int(content.map.width), int(content.map.height)) or Vector2i(int(rider.exit[0]), int(rider.exit[1])) not in field_layout.metro_stations:
			return _bad("state_metro_invalid")
		var person: Dictionary = rider.entity
		if not _integer(person.get("id"), 1) or known_ids.has(int(person.id)) or int(person.id) >= int(s.next_id) or not _integer(person.get("side"), 0) or int(person.side) >= side_count or person.get("kind") not in content.units or not _entity_problem(person, s, content).is_empty() or int(person.hp) <= 0:
			return _bad("state_metro_invalid")
		known_ids[int(person.id)] = true
	if int(s.next_id) <= last_id:
		return _bad("state_next_id_invalid")
	return {"ok": true}

static func _entity_problem(e: Dictionary, s: Dictionary, content: Dictionary) -> String:
	if e.get("kind") not in content.units and e.get("kind") not in content.buildings:
		return "state_entity_kind_invalid"
	if not _point(e.get("pos"), int(content.map.width), int(content.map.height)):
		return "state_entity_position_invalid"
	for key in ["hp", "progress", "carry", "cooldown", "trick_wait", "stun", "blocked_ticks"]:
		if not _integer(e.get(key), -10000 if key == "hp" else 0):
			return "state_entity_" + key + "_invalid"
	if not _integer(e.get("target_id"), -1) or not e.get("complete") is bool or e.get("job") not in JOBS:
		return "state_entity_job_invalid"
	if not _point(e.get("order_pos"), int(content.map.width), int(content.map.height)):
		return "state_entity_order_invalid"
	var rally: Variant = e.get("rally")
	if not _point(rally, int(content.map.width), int(content.map.height)) and not (rally is Array and rally.size() == 2 and rally[0] == -1 and rally[1] == -1):
		return "state_entity_rally_invalid"
	if not _resource_or_empty(e.get("carry_resource")) or not _resource_or_empty(e.get("source_resource")):
		return "state_entity_resource_invalid"
	if not e.get("path") is Array or e.path.size() > int(content.map.width) * int(content.map.height):
		return "state_entity_path_invalid"
	for p in e.path:
		if not _point(p, int(content.map.width), int(content.map.height)):
			return "state_entity_path_invalid"
	if not e.get("queue") is Array or e.queue.size() > 3:
		return "state_entity_queue_invalid"
	for order in e.queue:
		if not _keys_exact(order, ["kind", "role", "remaining"]) or order.kind not in QUEUE_KINDS or not _integer(order.remaining, 0):
			return "state_entity_queue_invalid"
		match order.kind:
			"unit":
				if order.role not in content.units:
					return "state_entity_queue_invalid"
			"tech":
				if order.role not in content.techs:
					return "state_entity_queue_invalid"
				if content.techs[order.role].get("requires_faction", "") not in ["", s.factions[int(e.side)]]:
					return "state_entity_queue_invalid"
			"age":
				if order.role not in content.ages.cards:
					return "state_entity_queue_invalid"
	return ""

static func _validate_history(commands: Array, checkpoints: Array, state: Dictionary, content: Dictionary) -> bool:
	if commands.size() > 200000 or checkpoints.size() > 200000 or int(state.next_command) != commands.size() + 1:
		return false
	var sequence := 0
	for raw in commands:
		if not raw is Dictionary:
			return false
		sequence += 1
		if not _integer(raw.get("sequence"), 1) or int(raw.sequence) != sequence or not _integer(raw.get("issued_tick"), 0) or int(raw.issued_tick) > int(state.tick):
			return false
		if raw.get("schema_version") != Skirmish.COMMAND_SCHEMA_VERSION or not _integer(raw.get("side"), 0) or int(raw.side) >= state.factions.size() or not _integer(raw.get("actor_id"), 1):
			return false
		if not _command_target(raw.get("kind"), raw.get("target"), content):
			return false
	var last_tick := -1
	for cp in checkpoints:
		if not cp is Dictionary or not _integer(cp.get("tick"), 1) or int(cp.tick) <= last_tick or int(cp.tick) > int(state.tick):
			return false
		if not cp.get("hash") is String or cp.hash.length() != 64:
			return false
		last_tick = int(cp.tick)
	return true

static func _command_target(kind: Variant, target: Variant, content: Dictionary) -> bool:
	var width := int(content.map.width)
	var height := int(content.map.height)
	match kind:
		"move", "gather", "attack_move", "plant", "rally", "metro", "trick":
			return _point(target, width, height)
		"build":
			if _point(target, width, height):
				return true
			return _keys_exact(target, ["kind", "pos"]) and target.kind in content.buildings and target.kind != "command_post" and _point(target.pos, width, height)
		"train":
			return target is String and target in content.units
		"research":
			return target is String and target in content.techs
		"advance":
			return target is String and target in content.ages.cards
		"stop", "hold", "mole":
			return target is String and target == ""
		"attack", "assist", "repair", "steal":
			return _integer(target, 1)
		"auto_renew":
			return target is String and target in ["on", "off"]
		"exchange":
			return target is String and target in ["bank", "convert"]
		"cancel":
			return _integer(target, 0)
	return false

static func _keys_exact(value: Variant, expected: Array) -> bool:
	if not value is Dictionary or value.size() != expected.size():
		return false
	for key in expected:
		if not value.has(key):
			return false
	return true

static func _resource_or_empty(value: Variant) -> bool:
	return value is String and (value == "" or value in RESOURCE_IDS)

static func _integer(v: Variant, minimum: int) -> bool:
	return (v is int or v is float) and float(v) == float(int(v)) and int(v) >= minimum

static func _point(p: Variant, w: int, h: int) -> bool:
	return p is Array and p.size() == 2 and _integer(p[0], 0) and _integer(p[1], 0) and int(p[0]) < w and int(p[1]) < h

static func _match_id(value: Variant) -> bool:
	if not value is String or not ((value.length() == 37 and value.begins_with("solo_")) or (value.length() == 39 and value.begins_with("online_"))):
		return false
	for c in value.substr(5 if value.begins_with("solo_") else 7):
		if c not in "0123456789abcdef":
			return false
	return true

static func _bad(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
