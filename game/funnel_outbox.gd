extends RefCounted

const AlphaConfig = preload("res://alpha_config.gd")
const CampaignMissions = preload("res://campaign_missions.gd")
const WonderFlagCache = preload("res://wonder_flag_cache.gd")
const SCHEMA_VERSION := 1
const GAME_VERSION := "godot-4.7.2-skirmish-1"
const CONTENT_VERSION := "la-roma-prototype-1"
## Minutes of play that a solo match marks as it goes, so we can see where people leave.
const MINUTES := [1, 2, 3, 5, 8, 12]
const POCKET_MODES := ["pleito", "hora_pico", "bronca", "turnos", "mudanza"]

var filename: String
var state: Dictionary
var game_version := GAME_VERSION
var content_version := CONTENT_VERSION
var faction := "neutral"
var test_account := AlphaConfig.TEST_ACCOUNT

func _init(path: String = "user://funnel-outbox.json") -> void:
	filename = path
	if FileAccess.file_exists(filename):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(filename))
		if parsed is Dictionary and parsed.has("player_id") and parsed.has("events") and parsed.has("next_sequence"):
			state = parsed
			return
		push_error("Outbox cannot be read; existing events were left untouched.")
		return
	state = {"player_id": _id(), "next_sequence": 1, "events": []}
	if not _save(state):
		state = {}

func queue_open_for_launch() -> Dictionary:
	if state.is_empty():
		return {"ok": false, "reason": "outbox_unavailable"}
	var last_open: Dictionary = {}
	var last_open_status := ""
	for item in state.events:
		if item.event.type == "game_opened":
			last_open = item.event
			last_open_status = item.status
	var today := Time.get_date_string_from_system(true)
	if not last_open.is_empty() and last_open.claimed_at.substr(0, 10) == today and last_open_status != "needs_attention":
		return {"ok": true, "event": last_open, "existing": true}
	return queue("game_opened", "", "", not last_open.is_empty())

func queue(type: String, match_id: String = "", result: String = "", new_session: bool = false, mode: String = "solo", mission_id: String = "", objective_id: String = "la_roma", wonder_flag_version: int = -1, wonder_exposure_proof: String = "", surface: String = "") -> Dictionary:
	if state.is_empty() or type not in ["game_opened", "match_started", "match_completed", "campaign_mission_completed", "wonder_match_completed", "board_viewed"] + MINUTES.map(func(minute: int) -> String: return "match_minute_%d" % minute):
		return {"ok": false, "reason": "outbox_unavailable"}
	if mode not in ["solo", "multiplayer", "campaign"] + POCKET_MODES:
		return {"ok": false, "reason": "invalid_mode"}
	if mode == "campaign":
		if mission_id not in CampaignMissions.MISSION_IDS or type == "game_opened" or (type != "campaign_mission_completed" and mission_id != CampaignMissions.FINALE):
			return {"ok": false, "reason": "invalid_campaign_context"}
	elif not mission_id.is_empty() or type == "campaign_mission_completed":
		return {"ok": false, "reason": "invalid_campaign_context"}
	if objective_id not in ["la_roma", "conquest", "wonder"] or (objective_id != "la_roma" and mode != "solo") or (type == "wonder_match_completed" and (objective_id != "wonder" or mode != "solo")):
		return {"ok": false, "reason": "invalid_objective"}
	if type == "board_viewed":
		return _queue_look(mode, surface)
	elif not surface.is_empty():
		return {"ok": false, "reason": "invalid_surface"}
	for item in state.events:
		if item.event.type == type and (type == "game_opened" and not new_session or type != "game_opened" and item.event.get("match_id", "") == match_id):
			return {"ok": true, "event": item.event, "existing": true}
	if type != "game_opened" and match_id.is_empty():
		return {"ok": false, "reason": "missing_match_id"}
	if type in ["match_completed", "wonder_match_completed"] and result not in ["win", "loss", "draw"]:
		return {"ok": false, "reason": "invalid_result"}
	if type == "campaign_mission_completed" and result != "win":
		return {"ok": false, "reason": "invalid_result"}
	if type not in ["match_completed", "campaign_mission_completed", "wonder_match_completed"] and not result.is_empty():
		return {"ok": false, "reason": "unexpected_result"}
	if type.begins_with("match_minute_") and (mode != "solo" or objective_id == "wonder"):
		return {"ok": false, "reason": "invalid_mode"}
	if (type == "match_completed" or type.begins_with("match_minute_")) and not state.events.any(func(item: Dictionary) -> bool:
		return item.event.type == "match_started" and item.event.get("match_id", "") == match_id):
		return {"ok": false, "reason": "missing_match_start"}
	if type == "wonder_match_completed" and not state.events.any(func(item: Dictionary) -> bool:
		return item.event.type == "match_completed" and item.event.get("match_id", "") == match_id and item.event.get("objective_id", "") == "wonder"):
		return {"ok": false, "reason": "missing_wonder_finish"}
	if objective_id == "wonder":
		if type == "match_started" and (wonder_flag_version < 0 or not WonderFlagCache._proof(wonder_exposure_proof)):
			return {"ok": false, "reason": "wonder_flag_version_missing"}
		if type != "match_started":
			for item in state.events:
				if item.event.type == "match_started" and item.event.get("match_id", "") == match_id:
					wonder_flag_version = int(item.event.get("wonder_flag_version", -1))
					wonder_exposure_proof = str(item.event.get("wonder_exposure_proof", ""))
					break
			if wonder_flag_version < 0 or not WonderFlagCache._proof(wonder_exposure_proof):
				return {"ok": false, "reason": "wonder_flag_version_missing"}
	var utc := Time.get_datetime_string_from_system(true) + ".000Z"
	var event := {"schema_version": SCHEMA_VERSION, "type": type, "event_id": _id(),
		"player_id": state.player_id, "claimed_at": utc, "local_sequence": state.next_sequence,
		"game_version": game_version, "content_version": content_version,
		"mode": mode, "faction": faction, "test_account": test_account, "bot": false}
	if type != "game_opened":
		event.match_id = match_id
	if type in ["match_completed", "wonder_match_completed"]:
		event.result = result
	if type == "campaign_mission_completed":
		event.result = "win"
	if mode == "campaign":
		event.mission_id = mission_id
	if type != "game_opened" and objective_id != "la_roma":
		event.objective_id = objective_id
	if objective_id == "wonder" and type != "game_opened":
		event.wonder_flag_version = wonder_flag_version
		event.wonder_exposure_proof = wonder_exposure_proof
	var next: Dictionary = state.duplicate(true)
	next.events.append({"event": event, "status": "pending", "receipt": null})
	next.next_sequence += 1
	if not _save(next):
		return {"ok": false, "reason": "could_not_save"}
	state = next
	return {"ok": true, "event": event, "existing": false}

## board_viewed (Pocket): one look per mode and surface per UTC day is enough for the board read.
func _queue_look(mode: String, surface: String) -> Dictionary:
	if mode not in POCKET_MODES or surface not in ["result", "today", "yesterday", "week"]:
		return {"ok": false, "reason": "invalid_surface"}
	var today := Time.get_date_string_from_system(true)
	for item in state.events:
		var seen: Dictionary = item.event
		if seen.type == "board_viewed" and seen.mode == mode and seen.get("surface") == surface and str(seen.claimed_at).substr(0, 10) == today:
			return {"ok": true, "event": seen, "existing": true}
	var event := {"schema_version": SCHEMA_VERSION, "type": "board_viewed", "event_id": _id(),
		"player_id": state.player_id, "claimed_at": Time.get_datetime_string_from_system(true) + ".000Z", "local_sequence": state.next_sequence,
		"game_version": game_version, "content_version": content_version,
		"mode": mode, "faction": faction, "test_account": test_account, "bot": false, "surface": surface}
	var next: Dictionary = state.duplicate(true)
	next.events.append({"event": event, "status": "pending", "receipt": null})
	next.next_sequence += 1
	if not _save(next):
		return {"ok": false, "reason": "could_not_save"}
	state = next
	return {"ok": true, "event": event, "existing": false}

func first_pending() -> Dictionary:
	if state.is_empty():
		return {}
	for item in state.events:
		if item.status == "pending":
			return item.event
	return {}

func apply_receipt(receipt: Dictionary) -> bool:
	if state.is_empty() or not receipt.get("event_id") is String or not receipt.get("receipt_id") is String or not receipt.get("received_at") is String:
		return false
	if receipt.event_id.is_empty() or receipt.receipt_id.is_empty() or not receipt.received_at.ends_with("Z"):
		return false
	if receipt.get("status") not in ["accepted", "excluded", "rejected", "quarantined"]:
		return false
	if receipt.status in ["rejected", "quarantined"] and (not receipt.get("reason") is String or receipt.reason.is_empty()):
		return false
	var next: Dictionary = state.duplicate(true)
	for item in next.events:
		if item.event.event_id == receipt.event_id and item.status == "pending":
			item.receipt = receipt
			item.status = "accepted" if receipt.get("status") in ["accepted", "excluded"] else "needs_attention"
			if _save(next):
				state = next
				return true
			return false
	return false

func attention_count() -> int:
	if state.is_empty():
		return 0
	return state.events.filter(func(item: Dictionary) -> bool: return item.status == "needs_attention").size()

func summary() -> String:
	if state.is_empty():
		return "Could not save local play data. Check device storage."
	var pending := 0
	var accepted := 0
	var attention := 0
	var attention_reason := ""
	for item in state.events:
		match item.status:
			"pending": pending += 1
			"accepted": accepted += 1
			"needs_attention":
				attention += 1
				if attention_reason.is_empty():
					attention_reason = item.receipt.get("reason", "sync error")
	if attention > 0:
		var action := tr("Correct your device clock, then restart the app") if attention_reason in ["clock_ahead", "clock_reversal"] else tr("Check the local audit or contact support")
		return tr("%d event(s) need attention: %s. %s; local copy retained. %d later event(s) pending sync.") % [attention, attention_reason, action, pending]
	if pending > 0:
		return tr("%d event(s) saved on this device. Pending sync.") % pending
	return tr("%d event(s) synced. %s") % [accepted, tr("Test play is not counted.") if test_account else tr("Accepted play will appear after cohort review.")]

func _save(next: Dictionary) -> bool:
	var absolute := ProjectSettings.globalize_path(filename)
	var temp := absolute + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(next))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return false
	return DirAccess.rename_absolute(temp, absolute) == OK

func _id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
