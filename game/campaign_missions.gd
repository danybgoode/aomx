extends RefCounted
## The campaign: one act per age, each with a story, a twist rule and up to five goals.
## A twist only ever acts inside its own mission; ordinary matches never see one.

const RulesContent = preload("res://rules_content.gd")
const PATH := "res://content/campaign.v2.json"
const CHAPTER_ID := "de-la-caguama-al-maridaje"
const MISSION_IDS := ["act_foranea", "act_universitaria", "act_godin", "act_gentrificacion"]
const FINALE := "act_gentrificacion"
const AGES := ["foranea", "universitaria", "godin", "gentrificacion"]
const STORY_KEYS := ["stamp", "quote", "who", "body", "outro"]
const CONDITIONS := {"balance_gte": ["resource", "amount"], "building_exists": ["building"], "unit_exists": ["unit", "amount"],
	"age_reached": ["age"], "district_progress_gte": ["ticks"], "boss_defeated": []}
# Every number a twist carries, with the range it may take.
const TWISTS := {
	"rush_hour": {},
	"march": {"first": [1, 9000], "every": [100, 9000], "ticks": [10, 9000], "damage_percent": [100, 300]},
	"rent_hike": {"varos": [1, 10], "max_varos": [1, 50]},
	"developer": {"arrives": [1, 8000], "health": [1, 5000], "every": [10, 1000], "damage": [1, 50], "demolish": [1, 50], "radius": [1, 10]}}

static func load_manifest() -> Dictionary:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return _bad("campaign_missing")
	var raw := file.get_as_text()
	var parsed = JSON.parse_string(raw)
	var checked := validate(parsed)
	if not checked.ok:
		return checked
	return {"ok": true, "data": parsed, "hash": raw.sha256_text()}

static func find_mission(id: String) -> Dictionary:
	var loaded := load_manifest()
	if not loaded.ok:
		return loaded
	for mission in loaded.data.missions:
		if mission.id == id:
			return {"ok": true, "data": mission, "hash": loaded.hash}
	return _bad("mission_unknown")

static func validate(value: Variant) -> Dictionary:
	if not value is Dictionary or value.get("schema_version") != 2 or value.get("chapter_id") != CHAPTER_ID or not value.get("missions") is Array:
		return _bad("campaign_schema_invalid")
	if not _keys(value, ["schema_version", "chapter_id", "missions"]):
		return _bad("campaign_schema_invalid")
	if value.missions.size() != MISSION_IDS.size():
		return _bad("mission_count_invalid")
	for i in MISSION_IDS.size():
		var mission: Variant = value.missions[i]
		if not mission is Dictionary or not _keys(mission, ["id", "act", "age", "title", "map_id", "prerequisite", "tutorial", "start", "center_opens", "story", "twist", "steps"]):
			return _bad("mission_invalid")
		if mission.id != MISSION_IDS[i] or mission.act != i + 1 or mission.age != AGES[i] or mission.map_id not in RulesContent.MAP_IDS or not _text(mission.title) or not mission.tutorial is bool or not _bounded(mission.center_opens, 0, 9000):
			return _bad("mission_invalid")
		if mission.prerequisite != ("" if i == 0 else MISSION_IDS[i - 1]):
			return _bad("mission_prerequisite_invalid")
		if not mission.story is Dictionary or not _keys(mission.story, STORY_KEYS) or not mission.story.values().all(_text):
			return _bad("mission_story_invalid")
		var checked := _check_start(mission.start)
		if checked.ok:
			checked = _check_twist(mission.twist)
		if checked.ok:
			checked = _check_steps(mission.steps, mission.twist.kind == "developer")
		if not checked.ok:
			return checked
	return {"ok": true}

static func _check_start(start: Variant) -> Dictionary:
	if not start is Dictionary or not _keys(start, ["age", "cards", "stock"]) or not _bounded(start.age, 0, 3) or not start.cards is Array or start.cards.size() != int(start.age) or not start.stock is Dictionary:
		return _bad("mission_start_invalid")
	for i in start.cards.size():
		if start.cards[i] not in RulesContent.CARD_IDS:
			return _bad("mission_start_invalid")
	for resource_id in start.stock:
		if resource_id not in RulesContent.RESOURCE_IDS or not _bounded(start.stock[resource_id], 0, 200):
			return _bad("mission_start_invalid")
	return {"ok": true}

static func _check_twist(twist: Variant) -> Dictionary:
	if not twist is Dictionary or not TWISTS.has(twist.get("kind")) or not _text(twist.get("icon")) or not _text(twist.get("headline")) or not _text(twist.get("plain")):
		return _bad("mission_twist_invalid")
	var numbers: Dictionary = TWISTS[twist.kind]
	var expected: Array = ["kind", "icon", "headline", "plain"] + numbers.keys()
	if twist.kind == "march":
		expected.append("unit")
		if twist.get("unit") not in RulesContent.UNIT_IDS:
			return _bad("mission_twist_invalid")
	if not _keys(twist, expected):
		return _bad("mission_twist_invalid")
	for key in numbers:
		if not _bounded(twist[key], numbers[key][0], numbers[key][1]):
			return _bad("mission_twist_invalid")
	return {"ok": true}

static func _check_steps(steps: Variant, has_boss: bool) -> Dictionary:
	if not steps is Array or steps.is_empty() or steps.size() > 5:
		return _bad("mission_steps_invalid")
	var step_ids := {}
	for step in steps:
		if not step is Dictionary or not _text(step.get("id")) or step_ids.has(step.id) or not _text(step.get("label")) or not CONDITIONS.has(step.get("kind")):
			return _bad("mission_step_invalid")
		step_ids[step.id] = true
		if not _keys(step, ["id", "label", "kind"] + CONDITIONS[step.kind]):
			return _bad("mission_condition_invalid")
		var ok := true
		match step.kind:
			"balance_gte": ok = step.resource in RulesContent.RESOURCE_IDS and _bounded(step.amount, 1, 1000)
			"building_exists": ok = step.building in RulesContent.BUILDING_IDS and step.building != "command_post"
			"unit_exists": ok = step.unit in RulesContent.UNIT_IDS and _bounded(step.amount, 1, 10)
			"age_reached": ok = step.age in AGES
			"district_progress_gte": ok = _bounded(step.ticks, 1, 1199)
			"boss_defeated": ok = has_boss
		if not ok:
			return _bad("mission_condition_invalid")
	return {"ok": true}

static func advance(game: RefCounted, mission: Dictionary, completed: Array) -> Array:
	var result: Array = completed.duplicate()
	while result.size() < mission.steps.size():
		var step: Dictionary = mission.steps[result.size()]
		# Winning the whole match always finishes the act.
		if game.result != "win" and not _met(game, step):
			break
		result.append(step.id)
	return result

static func _met(game: RefCounted, step: Dictionary) -> bool:
	match step.kind:
		"balance_gte":
			return game.balance(0, step.resource) >= int(step.amount)
		"building_exists", "unit_exists":
			var wanted: String = step.building if step.kind == "building_exists" else step.unit
			var count := 0
			for entity in game.entities.values():
				if entity.side == 0 and entity.kind == wanted and entity.hp > 0 and entity.complete:
					count += 1
			return count >= int(step.get("amount", 1))
		"age_reached":
			return int(game.age_index[0]) >= AGES.find(step.age)
		"district_progress_gte":
			return game.district_side == 0 and game.district_progress >= int(step.ticks)
		"boss_defeated":
			return game.boss_defeated()
	return false

static func _text(value: Variant) -> bool:
	return value is String and not str(value).is_empty()

static func _keys(value: Dictionary, expected: Array) -> bool:
	return value.size() == expected.size() and expected.all(func(key: String) -> bool: return value.has(key))

static func _bounded(value: Variant, lo: int, hi: int) -> bool:
	return (value is int or value is float) and float(value) == float(int(value)) and int(value) >= lo and int(value) <= hi

static func _bad(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
