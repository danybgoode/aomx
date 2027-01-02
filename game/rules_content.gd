extends RefCounted

const DEFAULT_PATH := "res://content/skirmish.v1.json"
const WONDER_PATH := "res://content/wonder.v1.json"
const WONDER_CONTENT_ID := "la-roma-wonder-1"
const WONDER_CONTENT_IDS := {
	"la_roma": WONDER_CONTENT_ID,
	"narvarte": "narvarte-wonder-1",
	"copilco": "copilco-wonder-1",
	"la_roma_medium": "la-roma-medium-wonder-1",
	"la_roma_large": "la-roma-large-wonder-1",
	"insurgentes": "insurgentes-wonder-1",
	"estadio": "estadio-wonder-1",
	"castillo": "castillo-wonder-1",
	"xochimilco": "xochimilco-wonder-1",
}
const RESOURCE_IDS := ["comida", "materiales", "varos", "terrenos"]
const UNIT_IDS := ["worker", "melee", "ranged", "armored", "siege", "support"]
const SCOUT_ID := "bicitaxi"
const SUPPORT_ID := "support"
const BUILDING_IDS := ["command_post", "barracks", "depot", "housing", "registry"]
# Buildings only one club puts up. They pay no rent and cannot be converted.
const CLUB_BUILDINGS := {"talavera": "poblanos", "bocina": "veracruzanos"}
const EVENT_KEYS := ["first", "every", "notice", "ticks", "marcha_damage", "lluvia_range", "obra_speed", "obra_armor", "luz_damage"]
## What only one map does, and on which one.
const HAPPENINGS := {"estadio": "match_day", "castillo": "school_visit", "insurgentes": "emos_punks", "xochimilco": "axolotl", "romita": "axolotl"}
## A mission's own link starts the map's clock late: its moment arrives this many ticks in, with the plaza and the rival in step.
const MOMENT_LEAD := 300
## Nobody marches on the other Vecindad before this, so the moment gets its audience.
const MOMENT_PEACE := 1800
## What both sides have then. The short match brings its own.
const MOMENT_START := {"age": 1, "cards": ["fotocopias"], "fighters": ["melee", "melee", "ranged"], "stockpile": {"comida": 20, "materiales": 30, "varos": 30, "terrenos": 8}}
## Read and checked once, then handed out as copies: an online match asks for its map with every message.
static var _maps_read := {}
static var _team_homes: Dictionary = {}
const VALUE_KEYS := ["value_radius", "value_lead", "value_ticks", "value_housing"]
const TRICKS := {"melee": "planton", "ranged": "junta", "armored": "tarjetazo", "siege": "render"}
const VERB_NUMBERS := {"tequio": ["bonus"], "talavera": ["radius", "damage_cut"], "mole": ["cook_ticks", "buff_ticks", "damage", "heal_ticks"],
	"bocina": ["radius", "max_radius", "grow_ticks", "cooldown_cut"], "dollars": ["step_ticks", "lot", "max"]}
const FACTION_IDS := ["regios", "poblanos", "oaxaquenos", "veracruzanos"]
const MAP_IDS := ["la_roma", "narvarte", "copilco", "la_roma_medium", "la_roma_large", "insurgentes", "estadio", "castillo", "xochimilco"]
# The short match. It is played on a board of its own, which brings its clock, its crew and its rival with it.
const QUICK_MAP := "romita"
const ALL_MAP_IDS := MAP_IDS + [QUICK_MAP]
const EXPANSION_MAP_IDS := ["la_roma_medium", "la_roma_large", "insurgentes", "estadio", "castillo", "xochimilco"]
# Where 2 v 2 is played: four homes, all with their own resources.
const TEAM_MAP_IDS := ["la_roma_large", "insurgentes", "estadio", "castillo", "xochimilco"]
const TEAM_HOMES_PATH := "res://content/maps/team_homes.json"
# What a map drawn street by street says about each tile: grass, sidewalk, avenue, side street, plaza,
# the middle of a boulevard, garden. Only avenues jam.
const GROUND := "gsarpmkvtwbc"
const AGE_IDS := ["foranea", "universitaria", "godin", "gentrificacion"]
const TECH_IDS := ["carry_capacity_i", "construction_rate_i", "combat_training_i", "cooperative_build_i", "street_exchange_i"]
const CARD_IDS := ["fotocopias", "aguas_locas", "vales", "horas_extra", "renta_congelada", "caseta"]
const CARD_EFFECTS := ["tech_cost_percent", "move_percent", "miss_every", "payday_food", "train_percent", "rent_percent", "building_armor"]
const CITY_KEYS := ["clock_ticks", "payday_tick", "rush_ticks", "rush_slowdown", "payday_age", "payday_varos", "terrenos_per_building", "metro_age", "metro_ticks", "ai_rent_notice"]
const EFFECT_IDS := ["carry_capacity", "construction_rate", "combat_training", "trade_bonus"]
const AI_LEVELS := ["learner", "standard", "challenger"]

static func load_default() -> Dictionary:
	var file := FileAccess.open(DEFAULT_PATH, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "content_missing"}
	var raw := file.get_as_text()
	var parsed = JSON.parse_string(raw)
	var check := validate(parsed)
	if not check.ok:
		return check
	return {"ok": true, "data": parsed, "hash": raw.sha256_text()}

static func load_map(map_id: String) -> Dictionary:
	if map_id not in ALL_MAP_IDS:
		return _bad("unknown_map_id")
	if not _maps_read.has(map_id):
		var loaded := _read_map(map_id)
		if not loaded.ok:
			return loaded
		_maps_read[map_id] = loaded
	var ready: Dictionary = _maps_read[map_id]
	return {"ok": true, "data": ready.data.duplicate(true), "hash": ready.hash}

static func _read_map(map_id: String) -> Dictionary:
	var base := load_default()
	if not base.ok or map_id == "la_roma":
		return base
	var path := "res://content/maps/%s.json" % map_id
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _bad("map_content_missing")
	var overlay = JSON.parse_string(file.get_as_text())
	if not overlay is Dictionary or overlay.get("id") != map_id or not overlay.get("sources") is Dictionary:
		return _bad("map_content_invalid")
	var data: Dictionary = base.data.duplicate(true)
	data.map_id = map_id
	data.map = overlay.get("map")
	if map_id in EXPANSION_MAP_IDS:
		if not overlay.get("expansion_sources") is Dictionary or not overlay.get("units") is Dictionary or not overlay.units.get(SCOUT_ID) is Dictionary:
			return _bad("large_map_content_invalid")
		data.units[SCOUT_ID] = overlay.units[SCOUT_ID]
	for resource_id in RESOURCE_IDS:
		if not overlay.sources.get(resource_id) is Array:
			return _bad("map_sources_invalid")
		data.resources[resource_id].source_positions = overlay.sources[resource_id]
		if map_id in EXPANSION_MAP_IDS:
			data.resources[resource_id].expansion_positions = overlay.expansion_sources.get(resource_id)
	if overlay.has("quick"):
		if map_id != QUICK_MAP or not overlay.quick is Dictionary or not overlay.quick.get("rules") is Dictionary:
			return _bad("quick_rules_invalid")
		_lay_over(data, overlay.quick.rules)
		data.quick = {"age": overlay.quick.get("age"), "cards": overlay.quick.get("cards"), "fighters": overlay.quick.get("fighters"), "buildings": overlay.quick.get("buildings")}
	var check := validate(data)
	if not check.ok:
		return check
	return {"ok": true, "data": data, "hash": JSON.stringify(data).sha256_text()}

## Changes only the numbers the short match names. A name the common rules don't have stays out, so validate() sees it missing.
static func _lay_over(base: Dictionary, changes: Dictionary) -> void:
	for key in changes:
		if changes[key] is Dictionary and base.get(key) is Dictionary:
			_lay_over(base[key], changes[key])
		elif base.has(key):
			base[key] = changes[key]

## The map's own file, as two players' builds compare it before they share a room.
static func map_file_hash(map_id: String) -> String:
	var path := DEFAULT_PATH if map_id == "la_roma" else "res://content/maps/%s.json" % map_id
	return FileAccess.get_file_as_string(path).sha256_text() if map_id in MAP_IDS else ""

## What both ends of an online 2 v 2 compare: the map and where its second pair of homes is.
static func team_file_hash(map_id: String) -> String:
	return (map_file_hash(map_id) + FileAccess.get_file_as_string(TEAM_HOMES_PATH).sha256_text()).sha256_text() if map_id in TEAM_MAP_IDS else ""

## The second pair of homes on a map of real streets, or {} where it is the first pair seen in a mirror.
## Kept apart from the map (scripts/team_homes.py), so matches of two do not depend on it.
static func team_homes(map_id: String) -> Dictionary:
	if _team_homes.is_empty():
		_team_homes = JSON.parse_string(FileAccess.get_file_as_string(TEAM_HOMES_PATH))
	return _team_homes.get(map_id, {})

static func load_wonder(map_id: String) -> Dictionary:
	if not WONDER_CONTENT_IDS.has(map_id):
		return _bad("wonder_map_invalid")
	var base := load_map(map_id)
	if not base.ok:
		return base
	var file := FileAccess.open(WONDER_PATH, FileAccess.READ)
	if file == null:
		return _bad("wonder_content_missing")
	var overlay = JSON.parse_string(file.get_as_text())
	if not overlay is Dictionary or overlay.get("content_id") != WONDER_CONTENT_ID or overlay.get("map_id") != "la_roma" or not overlay.get("building") is Dictionary or not _whole(overlay.get("hold_ticks"), 1) or int(overlay.hold_ticks) != 900:
		return _bad("wonder_content_invalid")
	var data: Dictionary = base.data.duplicate(true)
	data.content_id = WONDER_CONTENT_IDS[map_id]
	data.buildings["wonder"] = overlay.building
	data.objectives["wonder_hold_ticks"] = overlay.hold_ticks
	var check := validate(data)
	if not check.ok:
		return check
	return {"ok": true, "data": data, "hash": JSON.stringify(data).sha256_text()}

static func validate(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return _bad("content_not_object")
	var d: Dictionary = value
	if not _whole(d.get("schema_version"), 1) or int(d.schema_version) != 3:
		return _bad("unsupported_content_schema")
	if not d.get("content_id") is String or d.content_id.is_empty():
		return _bad("content_id_missing")
	if d.get("map_id") not in ALL_MAP_IDS:
		return _bad("map_id_invalid")
	if not _whole(d.get("tick_ms"), 1) or int(d.tick_ms) != 100:
		return _bad("unsupported_tick_duration")
	var map_check := _map(d.get("map"))
	if not map_check.ok:
		return map_check
	for section in ["resources", "units", "buildings", "factions", "objectives", "ai", "population", "city", "events", "verbs", "tricks", "ages", "techs"]:
		if not d.get(section) is Dictionary:
			return _bad("missing_" + section)
	if not _known_keys(d.resources, RESOURCE_IDS):
		return _bad("resource_ids_invalid")
	for id in RESOURCE_IDS:
		var source: Dictionary = d.resources[id]
		if not source.get("source_positions") is Array or source.source_positions.size() != 2:
			return _bad("invalid_%s_positions" % id)
		for point in source.source_positions:
			if not _point(point, int(d.map.width), int(d.map.height)):
				return _bad("invalid_%s_positions" % id)
			if not map_check.reachable.has(Vector2i(int(point[0]), int(point[1]))):
				return _bad("inaccessible_%s_source" % id)
		if d.map_id in EXPANSION_MAP_IDS:
			if not source.get("expansion_positions") is Array or source.expansion_positions.size() != 2:
				return _bad("invalid_%s_expansion_positions" % id)
			for point in source.expansion_positions:
				if not _point(point, int(d.map.width), int(d.map.height)) or not map_check.reachable.has(Vector2i(int(point[0]), int(point[1]))):
					return _bad("invalid_%s_expansion_positions" % id)
		for key in ["amount", "refresh_amount", "refresh_ticks", "refresh_count"]:
			if not _whole(source.get(key), 1):
				return _bad("invalid_%s_%s" % [id, key])
	var source_tiles := {}
	for resource_id in RESOURCE_IDS:
		for point in d.resources[resource_id].source_positions:
			var tile := Vector2i(int(point[0]), int(point[1]))
			if source_tiles.has(tile):
				return _bad("source_positions_overlap")
			source_tiles[tile] = true
		for point in d.resources[resource_id].get("expansion_positions", []):
			var tile := Vector2i(int(point[0]), int(point[1]))
			if source_tiles.has(tile):
				return _bad("source_positions_overlap")
			source_tiles[tile] = true
	var occupied_anchors := {}
	for point in d.map.command_posts + d.map.barracks_positions:
		var at := Vector2i(int(point[0]), int(point[1]))
		for dx in 2:
			for dy in 2:
				var tile := at + Vector2i(dx, dy)
				if tile.x >= int(d.map.width) or tile.y >= int(d.map.height) or not map_check.reachable.has(tile) or source_tiles.has(tile) or occupied_anchors.has(tile):
					return _bad("map_building_footprint_invalid")
				occupied_anchors[tile] = true
	for point in d.map.metro_stations:
		var tile := Vector2i(int(point[0]), int(point[1]))
		if not map_check.reachable.has(tile) or source_tiles.has(tile) or occupied_anchors.has(tile):
			return _bad("map_metro_stations_invalid")
		source_tiles[tile] = true
	if d.map_id in EXPANSION_MAP_IDS:
		if not d.map.get("discovery_sources") is Dictionary or d.map.discovery_sources.size() != RESOURCE_IDS.size():
			return _bad("map_discovery_sources_invalid")
		for resource_id in RESOURCE_IDS:
			var sites: Variant = d.map.discovery_sources.get(resource_id)
			if not sites is Array or sites.size() != 2:
				return _bad("map_discovery_sources_invalid")
			for point in sites:
				if not _point(point, int(d.map.width), int(d.map.height)):
					return _bad("map_discovery_sources_invalid")
				var tile := Vector2i(int(point[0]), int(point[1]))
				if not map_check.reachable.has(tile) or source_tiles.has(tile) or occupied_anchors.has(tile):
					return _bad("map_discovery_sources_invalid")
				source_tiles[tile] = true
		if not d.map.get("scouts") is Array or d.map.scouts.size() != 2:
			return _bad("map_scouts_invalid")
		for point in d.map.scouts:
			if not _point(point, int(d.map.width), int(d.map.height)):
				return _bad("map_scouts_invalid")
			var tile := Vector2i(int(point[0]), int(point[1]))
			if not map_check.reachable.has(tile) or source_tiles.has(tile) or occupied_anchors.has(tile):
				return _bad("map_scouts_invalid")
	if d.map.lots.size() != d.map.valet_spots.size():
		return _bad("map_lots_invalid")
	for index in d.map.lots.size():
		var at := Vector2i(int(d.map.lots[index][0]), int(d.map.lots[index][1]))
		var valet := Vector2i(int(d.map.valet_spots[index][0]), int(d.map.valet_spots[index][1]))
		var beside := false
		for dx in 2:
			for dy in 2:
				var tile := at + Vector2i(dx, dy)
				if not map_check.reachable.has(tile) or source_tiles.has(tile) or occupied_anchors.has(tile):
					return _bad("map_lots_invalid")
				occupied_anchors[tile] = true
				beside = beside or absi(tile.x - valet.x) + absi(tile.y - valet.y) == 1
		if not beside or not map_check.reachable.has(valet) or source_tiles.has(valet) or occupied_anchors.has(valet):
			return _bad("map_valet_spots_invalid")
	if d.has("quick") != (d.map_id == QUICK_MAP):
		return _bad("quick_rules_invalid")
	if d.has("quick"):
		var quick: Dictionary = d.quick
		if not _whole(quick.get("age"), 0) or int(quick.age) > 3 or not quick.get("fighters") is Array or not quick.fighters.all(func(kind: Variant) -> bool: return kind in ["melee", "ranged"]) or not quick.get("buildings") is Dictionary:
			return _bad("quick_rules_invalid")
		# Whoever starts in a later age already picked a card for each one on the way.
		if not quick.get("cards") is Array or quick.cards.size() != int(quick.age):
			return _bad("quick_cards_invalid")
		for index in quick.cards.size():
			if not d.ages.cards.has(quick.cards[index]) or d.ages.cards[quick.cards[index]].age != d.ages.order[index + 1]:
				return _bad("quick_cards_invalid")
		for kind in quick.buildings:
			if kind not in ["barracks", "depot", "housing"] or not quick.buildings[kind] is Array or quick.buildings[kind].size() != 2:
				return _bad("quick_buildings_invalid")
			for point in quick.buildings[kind]:
				if not _point(point, int(d.map.width), int(d.map.height)):
					return _bad("quick_buildings_invalid")
				for dx in 2:
					for dy in 2:
						var tile := Vector2i(int(point[0]) + dx, int(point[1]) + dy)
						# The Cantina stands where its place is already kept.
						if not map_check.reachable.has(tile) or source_tiles.has(tile) or occupied_anchors.has(tile) and kind != "barracks":
							return _bad("quick_buildings_invalid")
						occupied_anchors[tile] = true
	if not _known_keys(d.units, UNIT_IDS + [SCOUT_ID]):
		return _bad("unit_ids_invalid")
	for id in d.units:
		var u: Dictionary = d.units[id]
		if not _whole(u.get("armor"), 0) or u.get("attack_class") not in ["none", "blunt", "piercing", "siege"] or not u.get("bonuses") is Dictionary or not _whole(u.get("projectile_ticks"), 0):
			return _bad("invalid_%s_combat" % id)
		for bonus in u.bonuses:
			if bonus not in UNIT_IDS and bonus != "structure" or not _whole(u.bonuses[bonus], 1):
				return _bad("invalid_%s_bonus" % id)
		for key in ["health", "cost", "train_ticks"]:
			if not _whole(u.get(key), 1 if key != "cost" else 0):
				return _bad("invalid_%s_%s" % [id, key])
		if not _costs(u.get("costs")) or int(u.costs.varos) != int(u.cost):
			return _bad("invalid_%s_costs" % id)
		if u.get("min_age") not in AGE_IDS:
			return _bad("invalid_%s_min_age" % id)
		if id == SCOUT_ID and (not _whole(u.get("sight"), 6) or not _whole(u.get("move_ticks"), 1) or not _whole(u.get("steal"), 1)):
			return _bad("invalid_scout_mobility")
		if id not in ["worker", SCOUT_ID]:
			for key in ["heal" if id == SUPPORT_ID else "damage", "range", "cooldown_ticks"]:
				if not _whole(u.get(key), 1):
					return _bad("invalid_%s_%s" % [id, key])
	var is_wonder: bool = d.content_id in WONDER_CONTENT_IDS.values()
	var building_ids: Array = BUILDING_IDS + CLUB_BUILDINGS.keys() + (["wonder"] if is_wonder else [])
	if is_wonder and d.content_id != WONDER_CONTENT_IDS[d.map_id]:
		return _bad("wonder_map_invalid")
	if not _known_keys(d.buildings, building_ids):
		return _bad("building_ids_invalid")
	for id in building_ids:
		var b: Dictionary = d.buildings[id]
		if not _whole(b.get("armor"), 0):
			return _bad("invalid_%s_armor" % id)
		if not _whole(b.get("health"), 1) or not b.get("trains") is Array:
			return _bad("invalid_building_" + id)
		for role in b.trains:
			if role not in UNIT_IDS + [SCOUT_ID]:
				return _bad("invalid_train_role_" + str(role))
		if not _whole(b.get("cost"), 0) or not _whole(b.get("build_ticks"), 1):
			return _bad("invalid_%s_rules" % id)
		if not _costs(b.get("costs")) or int(b.costs.varos) != int(b.cost):
			return _bad("invalid_%s_costs" % id)
		if b.get("min_age") not in AGE_IDS or not _whole(b.get("population_bonus"), 0):
			return _bad("invalid_%s_progression" % id)
		if CLUB_BUILDINGS.has(id) and (b.get("requires_faction") != CLUB_BUILDINGS[id] or not _whole(b.get("limit"), 1)):
			return _bad("invalid_%s_club" % id)
	if not _known_keys(d.factions, FACTION_IDS):
		return _bad("faction_ids_invalid")
	for id in FACTION_IDS:
		for key in ["carry_limit", "combat_cost_extra", "building_health_percent", "gather_ticks", "move_ticks"]:
			if not _whole(d.factions[id].get(key), 0):
				return _bad("invalid_%s_%s" % [id, key])
		if int(d.factions[id].gather_ticks) < 1 or int(d.factions[id].move_ticks) < 1:
			return _bad("invalid_%s_interval" % id)
	for key in ["base_cap", "max_cap", "housing_bonus"]:
		if not _whole(d.population.get(key), 1):
			return _bad("invalid_population_%s" % key)
	if int(d.population.max_cap) < int(d.population.base_cap) or int(d.buildings.housing.population_bonus) != int(d.population.housing_bonus):
		return _bad("invalid_population_cap")
	for key in ["draw_tick", "district_hold_ticks", "district_vision_ticks", "district_varos_ticks", "district_varos_every", "district_drain"]:
		if not _whole(d.objectives.get(key), 1):
			return _bad("invalid_objective_" + key)
	if not d.objectives.get("hold_unlock_ticks") is Dictionary or d.objectives.hold_unlock_ticks.size() != AI_LEVELS.size():
		return _bad("invalid_objective_hold_unlock_ticks")
	for level in AI_LEVELS:
		if not _whole(d.objectives.hold_unlock_ticks.get(level), 0):
			return _bad("invalid_objective_hold_unlock_ticks")
	if not d.get("start") is Dictionary or not _whole(d.start.get("workers"), 1) or not _whole(d.start.get("scouts"), 0) or int(d.start.scouts) > 1 or not _costs(d.start.get("stockpile")):
		return _bad("invalid_start")
	if int(d.start.workers) + int(d.start.scouts) > int(d.population.base_cap):
		return _bad("start_exceeds_population")
	if is_wonder:
		if not _whole(d.objectives.get("wonder_hold_ticks"), 1) or int(d.objectives.wonder_hold_ticks) != 900 or d.buildings.wonder.min_age != "godin" or int(d.buildings.wonder.build_ticks) != 180:
			return _bad("wonder_rules_invalid")
		for resource_id in RESOURCE_IDS:
			var approved := {"comida": 32, "materiales": 40, "varos": 40, "terrenos": 24}
			if int(d.buildings.wonder.costs[resource_id]) != approved[resource_id]:
				return _bad("wonder_rules_invalid")
	elif d.objectives.has("wonder_hold_ticks"):
		return _bad("wonder_rules_invalid")
	for key in ["step_ticks", "district_tick", "attack_tick", "army_cap"]:
		if not _whole(d.ai.get(key), 1):
			return _bad("invalid_ai_" + key)
	if not _known_keys(d.ai.get("levels"), AI_LEVELS):
		return _bad("invalid_ai_levels")
	for level in AI_LEVELS:
		var profile: Dictionary = d.ai.levels[level]
		for key in ["step_ticks", "scout_tick", "district_tick", "attack_tick", "army_cap", "workers", "memory_ticks", "raid_tick", "raid_ticks", "raid_size", "steal_tick"]:
			if not _whole(profile.get(key), 1):
				return _bad("invalid_ai_%s_%s" % [level, key])
		if not profile.get("counter") is bool or int(profile.scout_tick) > int(profile.district_tick) or int(profile.district_tick) > int(profile.attack_tick):
			return _bad("invalid_ai_" + level)
	if not d.ages.get("order") is Array or d.ages.order != AGE_IDS or not d.ages.get("transitions") is Dictionary:
		return _bad("age_order_invalid")
	for key in CITY_KEYS:
		if not _whole(d.city.get(key), 1):
			return _bad("invalid_city_" + key)
	if int(d.city.payday_tick) + int(d.city.rush_ticks) > int(d.city.clock_ticks) or not d.city.get("rent_by_age") is Array or d.city.rent_by_age.size() != AGE_IDS.size() or not d.city.rent_by_age.all(func(rate: Variant) -> bool: return _whole(rate, 0)):
		return _bad("invalid_city_clock")
	if not VALUE_KEYS.all(func(key: String) -> bool: return _whole(d.city.get(key), 1)) or int(d.city.value_housing) > int(d.population.housing_bonus):
		return _bad("invalid_city_value")
	if d.events.size() != EVENT_KEYS.size() or not EVENT_KEYS.all(func(key: String) -> bool: return _whole(d.events.get(key), 1)):
		return _bad("invalid_events")
	# Every event is announced after the last one is over, and the first one is announced after the start.
	if int(d.events.ticks) + int(d.events.notice) > int(d.events.every) or int(d.events.notice) > int(d.events.first) or int(d.events.obra_speed) > 100 or int(d.events.luz_damage) > 100:
		return _bad("invalid_events")
	if not _happening_fits(d):
		return _bad("map_happening_invalid")
	if int(d.objectives.district_vision_ticks) >= int(d.objectives.district_varos_ticks) or int(d.objectives.district_varos_ticks) >= int(d.objectives.district_hold_ticks):
		return _bad("invalid_district_steps")
	if d.verbs.get("age") not in AGE_IDS or d.verbs.size() != VERB_NUMBERS.size() + 1:
		return _bad("invalid_verbs")
	for id in VERB_NUMBERS:
		if not d.verbs.get(id) is Dictionary or not VERB_NUMBERS[id].all(func(key: String) -> bool: return _whole(d.verbs[id].get(key), 1)):
			return _bad("invalid_verb_" + id)
	if not _costs(d.verbs.mole.get("costs")) or int(d.verbs.bocina.max_radius) < int(d.verbs.bocina.radius):
		return _bad("invalid_verbs")
	if not d.verbs.dollars.get("rates") is Array or d.verbs.dollars.rates.is_empty() or not d.verbs.dollars.rates.all(func(rate: Variant) -> bool: return _whole(rate, 1)):
		return _bad("invalid_verb_dollars")
	if not _known_keys(d.tricks, TRICKS.keys()):
		return _bad("trick_ids_invalid")
	for role in TRICKS:
		var trick: Dictionary = d.tricks[role]
		if trick.get("id") != TRICKS[role] or trick.get("min_age") not in AGE_IDS or not _whole(trick.get("ticks"), 1) or not _whole(trick.get("cooldown_ticks"), 1):
			return _bad("invalid_trick_" + role)
		for key in ["range", "radius", "varos"]:
			if not _whole(trick.get(key), 0):
				return _bad("invalid_trick_" + role)
	if not _known_keys(d.ages.get("cards"), CARD_IDS):
		return _bad("age_cards_invalid")
	if not _known_keys(d.ages.transitions, AGE_IDS.slice(1)):
		return _bad("age_transition_ids_invalid")
	if not _known_keys(d.techs, TECH_IDS):
		return _bad("tech_ids_invalid")
	for id in TECH_IDS:
		var tech: Dictionary = d.techs[id]
		if tech.get("age") not in AGE_IDS or not _costs(tech.get("costs")) or not _whole(tech.get("duration_ticks"), 1):
			return _bad("invalid_%s_rules" % id)
		if tech.get("requires_faction", "") != "" and tech.get("requires_faction") not in FACTION_IDS:
			return _bad("invalid_%s_faction" % id)
		if not _references(tech.get("requires_techs"), TECH_IDS):
			return _bad("invalid_%s_prerequisites" % id)
		for prerequisite in tech.requires_techs:
			if AGE_IDS.find(d.techs[prerequisite].get("age")) > AGE_IDS.find(tech.age):
				return _bad("invalid_%s_prerequisite_age" % id)
		if not tech.get("effect") is Dictionary or tech.effect.get("kind") not in EFFECT_IDS or not _whole(tech.effect.get("amount"), 1):
			return _bad("invalid_%s_effect" % id)
	var visiting := {}
	var visited := {}
	for id in TECH_IDS:
		if _tech_cycle(id, d.techs, visiting, visited):
			return _bad("tech_cycle")
	for index in range(1, AGE_IDS.size()):
		var id: String = AGE_IDS[index]
		var cards: Array = d.ages.cards.values().filter(func(card: Dictionary) -> bool: return card.get("age") == id)
		if cards.size() != 2:
			return _bad("invalid_%s_cards" % id)
		for card in cards:
			if not card.get("effects") is Dictionary or card.effects.is_empty():
				return _bad("invalid_%s_cards" % id)
			for effect in card.effects:
				if effect not in CARD_EFFECTS or not _whole(card.effects[effect], 1):
					return _bad("invalid_%s_cards" % id)
		var transition: Dictionary = d.ages.transitions[id]
		if not _costs(transition.get("costs")) or not _whole(transition.get("duration_ticks"), 1):
			return _bad("invalid_%s_transition" % id)
		if not _references(transition.get("requires_buildings"), BUILDING_IDS) or not _references(transition.get("requires_techs"), TECH_IDS):
			return _bad("invalid_%s_prerequisites" % id)
		for building in transition.requires_buildings:
			if AGE_IDS.find(d.buildings[building].min_age) >= index:
				return _bad("invalid_%s_prerequisite_age" % id)
		for tech_id in transition.requires_techs:
			if AGE_IDS.find(d.techs[tech_id].age) >= index:
				return _bad("invalid_%s_prerequisite_age" % id)
	return {"ok": true}

## A map's own event belongs to that map, and never shares the clock with one of the city's.
static func _happening_fits(d: Dictionary) -> bool:
	if not d.map.has("happening"):
		return true
	var rule: Variant = d.map.happening
	if not rule is Dictionary or rule.get("id") != HAPPENINGS.get(d.map_id) or not (["first", "every", "notice", "ticks"] + (["step_ticks", "dry_ticks"] if rule.id == "axolotl" else ["pay_every"])).all(func(key: String) -> bool: return _whole(rule.get(key), 1)):
		return false
	if int(rule.notice) > int(rule.first) or int(rule.notice) + int(rule.ticks) > int(rule.every):
		return false
	if not rule.get("gates") is Array or not rule.gates.all(func(p: Variant) -> bool: return _point(p, int(d.map.width), int(d.map.height))):
		return false
	if rule.id == "axolotl" and not _lane_fits(d, rule):
		return false
	for turn in range(int(rule.first), int(d.objectives.draw_tick), int(rule.every)):
		for city in range(int(d.events.first), int(d.objectives.draw_tick) + int(d.events.every), int(d.events.every)):
			if turn - int(rule.notice) < city + int(d.events.ticks) and city - int(d.events.notice) < turn + int(rule.ticks):
				return false
	return true

## Two tiles wide, from one side of the map to the other, and the event lasts until the last of it is dry.
static func _lane_fits(d: Dictionary, rule: Dictionary) -> bool:
	if not rule.get("lane") is Array or rule.lane.size() != 2 or not rule.lane.all(func(p: Variant) -> bool: return _point(p, int(d.map.width), int(d.map.height))):
		return false
	var wide := int(rule.lane[1][0]) - int(rule.lane[0][0]) + 1
	var tall := int(rule.lane[1][1]) - int(rule.lane[0][1]) + 1
	return (wide == 2 and tall == int(d.map.height) or tall == 2 and wide == int(d.map.width)) and int(rule.ticks) == maxi(wide, tall) * int(rule.step_ticks) + int(rule.dry_ticks)

static func _map(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return _bad("map_missing")
	var m: Dictionary = value
	if not _whole(m.get("width"), 8) or not _whole(m.get("height"), 8):
		return _bad("map_size_invalid")
	var w := int(m.width)
	var h := int(m.height)
	if w > 128 or h > 128:
		return _bad("map_size_unsupported")
	for key in ["blocked_tiles", "resource_positions", "command_posts", "workers", "barracks_positions", "metro_stations", "district_min", "district_max", "ai_district_target"]:
		if key == "blocked_tiles":
			if not m.get(key) is Array:
				return _bad("map_" + key + "_invalid")
			for p in m[key]:
				if not _point(p, w, h):
					return _bad("map_" + key + "_invalid")
		elif key in ["district_min", "district_max", "ai_district_target"]:
			if not _point(m.get(key), w, h):
				return _bad("map_" + key + "_invalid")
		else:
			if not m.get(key) is Array or m[key].size() != 2:
				return _bad("map_" + key + "_invalid")
			for p in m[key]:
				if not _point(p, w, h):
					return _bad("map_" + key + "_invalid")
	for key in ["lots", "valet_spots"]:
		if not m.get(key) is Array or not m[key].all(func(p: Variant) -> bool: return _point(p, w, h)):
			return _bad("map_" + key + "_invalid")
	if not _whole(m.get("resource_amount"), 1):
		return _bad("map_resource_amount_invalid")
	if int(m.district_min[0]) > int(m.district_max[0]) or int(m.district_min[1]) > int(m.district_max[1]):
		return _bad("district_bounds_invalid")
	var blocked_lookup := {}
	for p in m.blocked_tiles:
		blocked_lookup[Vector2i(int(p[0]), int(p[1]))] = true
	var terrain_lookup := blocked_lookup.duplicate()
	for key in ["elevated_tiles", "cliff_tiles"]:
		if not m.get(key) is Array:
			return _bad("map_" + key + "_invalid")
		for p in m[key]:
			if not _point(p, w, h):
				return _bad("map_" + key + "_invalid")
			var terrain_tile := Vector2i(int(p[0]), int(p[1]))
			if terrain_lookup.has(terrain_tile):
				return _bad("map_" + key + "_invalid")
			terrain_lookup[terrain_tile] = true
	if m.has("canal_tiles"):
		if not m.canal_tiles is Array or not m.canal_tiles.all(func(p: Variant) -> bool: return _point(p, w, h) and blocked_lookup.has(Vector2i(int(p[0]), int(p[1])))):
			return _bad("map_canal_tiles_invalid")
	if m.has("ground"):
		if not m.ground is Array or m.ground.size() != h or not m.ground.all(func(row: Variant) -> bool: return row is String and row.length() == w and row.lstrip(GROUND).is_empty()):
			return _bad("map_ground_invalid")
		if not m.get("halves") is Array or not m.halves.all(func(half: Variant) -> bool: return half is Array and half.size() == 3 and _point(half.slice(0, 2), w, h) and _whole(half[2], 0) and int(half[2]) < 4):
			return _bad("map_halves_invalid")
		if not m.get("scenery") is Array or not m.scenery.all(func(thing: Variant) -> bool: return thing is Array and thing.size() == 3 and thing[0] is String and _point(thing.slice(1), w, h) and blocked_lookup.has(Vector2i(int(thing[1]), int(thing[2])))):
			return _bad("map_scenery_invalid")
	var impassable := {}
	for p in m.blocked_tiles + m.cliff_tiles:
		impassable[Vector2i(int(p[0]), int(p[1]))] = true
	var open_district_tiles := 0
	for x in range(int(m.district_min[0]), int(m.district_max[0]) + 1):
		for y in range(int(m.district_min[1]), int(m.district_max[1]) + 1):
			if not impassable.has(Vector2i(x, y)):
				open_district_tiles += 1
	if open_district_tiles < 2:
		return _bad("district_blocked")
	var start := Vector2i(int(m.workers[0][0]), int(m.workers[0][1]))
	var finish := Vector2i(int(m.workers[1][0]), int(m.workers[1][1]))
	var frontier: Array[Vector2i] = [start]
	var reached := {start: true}
	var cursor := 0
	while cursor < frontier.size():
		var tile := frontier[cursor]
		cursor += 1
		for step in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			var next: Vector2i = tile + step
			if next.x >= 0 and next.y >= 0 and next.x < w and next.y < h and not impassable.has(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	if not reached.has(finish) or not reached.has(Vector2i(int(m.ai_district_target[0]), int(m.ai_district_target[1]))):
		return _bad("critical_route_disconnected")
	for key in ["workers", "command_posts", "barracks_positions", "resource_positions"]:
		for p in m[key]:
			if not reached.has(Vector2i(int(p[0]), int(p[1]))):
				return _bad("critical_route_disconnected")
	return {"ok": true, "reachable": reached}

static func _known_keys(value: Variant, ids: Array) -> bool:
	if not value is Dictionary or value.size() != ids.size():
		return false
	for id in ids:
		if not value.get(id) is Dictionary:
			return false
	return true

static func _costs(value: Variant) -> bool:
	if not value is Dictionary or value.size() != RESOURCE_IDS.size():
		return false
	for id in RESOURCE_IDS:
		if not _whole(value.get(id), 0):
			return false
	return true

static func _references(value: Variant, ids: Array) -> bool:
	if not value is Array:
		return false
	var seen := {}
	for id in value:
		if id not in ids or seen.has(id):
			return false
		seen[id] = true
	return true

static func _tech_cycle(id: String, techs: Dictionary, visiting: Dictionary, visited: Dictionary) -> bool:
	if visiting.has(id):
		return true
	if visited.has(id):
		return false
	visiting[id] = true
	for dependency in techs[id].requires_techs:
		if _tech_cycle(dependency, techs, visiting, visited):
			return true
	visiting.erase(id)
	visited[id] = true
	return false

static func _point(p: Variant, w: int, h: int) -> bool:
	return p is Array and p.size() == 2 and _whole(p[0], 0) and _whole(p[1], 0) and int(p[0]) < w and int(p[1]) < h

static func _whole(v: Variant, minimum: int) -> bool:
	return (v is int or v is float) and float(v) == float(int(v)) and int(v) >= minimum

static func _bad(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
