extends RefCounted
## La Tabla for the RTS: packs a finished solo match for the host, and there plays it again to score it.
## Nobody's word counts: the header has to say the same as the match inside.

const Skirmish = preload("res://skirmish.gd")
const Replay = preload("res://skirmish_replay.gd")
const PATH := "res://content/rts_points.v1.json"
const MAX_BYTES := 8388608  # of a match once unpacked

static func table() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))

## Solo matches of any kind count. The campaign and matches between friends don't.
static func counts(game: RefCounted) -> bool:
	return game != null and game.result != "" and game.mission_id == ""

## A solo match somebody left halfway. It earns a little, always less than losing it.
static func unfinished(game: RefCounted) -> bool:
	return game != null and game.result == "" and game.mission_id == ""

static func header(game: RefCounted) -> Dictionary:
	var said := {"mode": "rts", "rules": Skirmish.GAME_VERSION, "seed": int(game.initial_seed), "map": game.map_id,
		"club": game.factions[Skirmish.HUMAN], "rival": game.factions[Skirmish.COMPUTER], "level": game.ai_difficulty,
		"objective": game.objective_id, "team": game.team_mode, "events": game.events_on}
	if game.moment:
		said["moment"] = true
	if unfinished(game):
		said["unfinished"] = true
	return said

## `id` is the match's own, so the host knows when a match left halfway was finished later.
static func pack(game: RefCounted, id: String = "") -> Dictionary:
	var packed := header(game)
	if not id.is_empty():
		packed["match_id"] = id
	var recording := Replay.record(game)
	# A match that was saved and opened again remembers its orders as 3.0 where the replay says 3.
	var log: Array = _whole(game.command_log)
	recording.human_commands = log.filter(func(command: Dictionary) -> bool: return command.side == Skirmish.HUMAN)
	recording.expected_log_hash = JSON.stringify(log).sha256_text()
	packed["match"] = Marshalls.raw_to_base64(JSON.stringify(recording).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	return packed

static func _whole(value: Variant) -> Variant:
	if value is float and value == floorf(value):
		return int(value)
	if value is Array:
		return value.map(_whole)
	if value is Dictionary:
		var clean := {}
		for key in value:
			clean[key] = _whole(value[key])
		return clean
	return value

## A win is worth 1,000 and up to 500 more the sooner it comes. A loss is worth what you did to their Vecindad.
static func score(game: RefCounted) -> int:
	var t := table()
	var orders := 0
	for command in game.command_log:
		orders += 1 if command.side == Skirmish.HUMAN else 0
	if orders < int(t.least_orders):
		return 0
	if game.result == "" and game.tick_number < int(t.unfinished.least_ticks):
		return 0
	match game.result:
		"win":
			return int(t.win) + roundi(float(t.fast) * (1.0 - clampf(float(game.city_tick()) / float(game.content.objectives.draw_tick), 0.0, 1.0)))
		"draw":
			return int(t.draw)
	var standing := 0.0
	for id in game.entities:
		var e: Dictionary = game.entities[id]
		if e.side == Skirmish.COMPUTER and e.kind == "command_post":
			standing = clampf(float(e.hp) / float(game.max_health(e)), 0.0, 1.0)
	if game.result == "":
		# Half for how long you stayed, half for what you did to their Vecindad.
		var far := (clampf(float(game.city_tick()) / float(game.content.objectives.draw_tick), 0.0, 1.0) + 1.0 - standing) / 2.0
		return roundi(lerpf(float(t.unfinished.score), float(t.unfinished.most), far))
	return int(t.loss) + roundi(float(t.damage) * (1.0 - standing))

static func verify(packed: Dictionary) -> Dictionary:
	if not packed.get("match") is String or packed.get("rules") != Skirmish.GAME_VERSION:
		return {"ok": false, "reason": "recording_invalid"}
	var bytes := Marshalls.base64_to_raw(packed["match"])
	if bytes.size() < 18 or bytes[0] != 0x1f or bytes[1] != 0x8b:
		return {"ok": false, "reason": "recording_invalid"}
	var recording: Variant = JSON.parse_string(bytes.decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not recording is Dictionary:
		return {"ok": false, "reason": "recording_invalid"}
	var played := Replay.verify(recording)
	if not played.ok:
		return {"ok": false, "reason": str(played.reason)}
	var game: RefCounted = played.game
	if not counts(game) and not unfinished(game):
		return {"ok": false, "reason": "match_not_counted"}
	var truth := header(game)
	if packed.has("unfinished") and not truth.has("unfinished") or packed.has("moment") and not truth.has("moment"):
		return {"ok": false, "reason": "header_mismatch"}
	for key in truth:
		var said: Variant = packed.get(key)
		if key == "seed":
			said = int(said) if said is float or said is int else -1
		if typeof(said) != typeof(truth[key]) or said != truth[key]:
			return {"ok": false, "reason": "header_mismatch"}
	return {"ok": true, "score": score(game), "won": game.result == "win", "unfinished": unfinished(game), "result": game.result, "ticks": game.tick_number, "quick": game.is_quick()}
