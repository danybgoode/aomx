extends RefCounted

const RulesContent = preload("res://rules_content.gd")
const CampaignMissions = preload("res://campaign_missions.gd")

const WIDTH := 40
const HEIGHT := 40
const HUMAN := 0
const COMPUTER := 1
const ALLY := 2
const SECOND_OPPONENT := 3
const REGIOS := "regios"
const POBLANOS := "poblanos"
const OAXAQUENOS := "oaxaquenos"
const VERACRUZANOS := "veracruzanos"
const FACTION_IDS := [REGIOS, POBLANOS, OAXAQUENOS, VERACRUZANOS]
const MAP_IDS := RulesContent.MAP_IDS
const RESOURCE_IDS := ["comida", "materiales", "varos", "terrenos"]
const BUILDING_KINDS := ["command_post", "barracks", "depot", "housing", "registry"]
const COMBAT_KINDS := ["melee", "ranged", "armored", "siege"]
const RAIDER_KIND := "bicitaxi"
const SUPPORT_KIND := "support"
# What a Broker's render can turn into yours.
const CONVERTIBLE_KINDS := ["barracks", "depot", "housing", "registry"]
# After a Junta nobody can be called into another one for this long.
const STUN_REST_TICKS := 100
const NO_TILE := Vector2i(-1, -1)
# Tiles around a 2x2 building, the ones in front of it first: a unit that
# appears behind its own building is easy to lose.
const SPAWN_STEPS := [Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 0), Vector2i(0, 2), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(0, -1), Vector2i(-1, 0)]
const PREY_TILES := 5
const ROUTE_STEPS := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
const DRAW_TICK := 9000
const RESOURCE_POS := {HUMAN: Vector2i(8, 1), COMPUTER: Vector2i(31, 38)}
const BARRACKS_POS := {HUMAN: Vector2i(5, 6), COMPUTER: Vector2i(33, 32)}
const COST := {"barracks": 6, "worker": 4, "melee": 3, "ranged": 4}
const TRAIN_TICKS := {"worker": 40, "melee": 45, "ranged": 55}
const HEALTH := {"worker": 8, "melee": 14, "ranged": 8, "command_post": 50, "barracks": 30}
const DAMAGE := {"melee": 3, "ranged": 2}
const RANGE := {"melee": 1, "ranged": 3}
const COOLDOWN := {"melee": 10, "ranged": 14}
const BUILD_TICKS := 40
const CARRY_LIMIT := 4
const FIELD_COST := {"materiales": 4, "varos": 2}
const FIELD_BUILD_TICKS := 24
const FIELD_YIELD := 80
const FIELD_LIMIT := 40
const GUARD_TILES := 4
const AI_ATTACK_TICK := 2600
const AI_DISTRICT_TICK := 2400
const DISTRICT_MIN := Vector2i(18, 18)
const DISTRICT_MAX := Vector2i(21, 21)
# Columns and rows of avenue on the small boards, the same from both corners.
const SMALL_AVENUES := {
	"la_roma": [[5, 14, 25, 34], [4, 15, 24, 35]],
	"narvarte": [[5, 12, 19, 20, 27, 34], [4, 11, 19, 20, 28, 35]],
	"copilco": [[4, 9, 15, 24, 30, 35], [5, 12, 27, 34]],
	"romita": [[6, 13, 14, 21], [6, 13, 14, 21]],
}
const HOLD_TICKS := 1200
const EVENT_IDS := ["marcha", "lluvia", "obra_eterna", "se_fue_la_luz"]
const PLAZA_OBSERVER := -1
const PLAZA_SIGHT := 9
const GAME_VERSION := "godot-4.7.2-skirmish-17"
const CONTENT_VERSION := "la-roma-world-11"
const COMMAND_SCHEMA_VERSION := 6
const STATE_SCHEMA_VERSION := 11
const YIELDING_JOBS := ["gather", "plant", "deliver", "build", "repair", "attack_move"]
const AI_LEVELS := ["learner", "standard", "challenger"]
const OBJECTIVE_IDS := ["la_roma", "conquest", "wonder"]

var factions: Dictionary = {HUMAN: REGIOS, COMPUTER: POBLANOS}
var content: Dictionary = {}
var content_hash := ""
var mission_id := ""
var mission_hash := ""
var mission_definition: Dictionary = {}
var mission_steps: Array = []
var mission_result := ""
var mission_boss := -1
var map_id := "la_roma"
var objective_id := "la_roma"
var team_mode := false
var team_homes: Dictionary = {}
var wonder_progress := [0, 0]
var wonder_built_this_tick: Dictionary = {}
var map_width := WIDTH
var map_height := HEIGHT
var blocked_tiles: Dictionary = {}
# Water a trajinera floats on and nobody else crosses. Every one of these is a blocked tile too.
var canal_tiles: Dictionary = {}
var cliff_tiles: Dictionary = {}
var elevated_tiles: Dictionary = {}
var ground: Array = []  # rows of letters, on maps drawn street by street (RulesContent.GROUND)
var visible_tiles: Dictionary = {HUMAN: {}, COMPUTER: {}}
var explored_tiles: Dictionary = {HUMAN: {}, COMPUTER: {}}
var last_seen: Dictionary = {HUMAN: {}, COMPUTER: {}}
var sight_cache: Dictionary = {}
var observer_sight: Dictionary = {}
var visibility_counts: Dictionary = {HUMAN: {}, COMPUTER: {}}
var move_route_cache: Dictionary = {}
var building_tiles: Dictionary = {}
var projectiles: Array[Dictionary] = []
var rng_state := 1
var initial_seed := 1
var hash_checkpoints: Array[Dictionary] = []
var entities: Dictionary = {}
var sources: Dictionary = {}
var stockpile: Dictionary = {HUMAN: 0, COMPUTER: 0}
var resource_sources: Dictionary = {}
var expansion_sources: Dictionary = {}
var map_sites: Array[Dictionary] = []
var food_fields: Dictionary = {HUMAN: [], COMPUTER: []}
# Per side: a worker whose field runs out pays to plant it again.
var field_renewal: Dictionary = {HUMAN: true, COMPUTER: true}
var source_tiles: Dictionary = {}
var other_stockpiles: Dictionary = {}
var age_index: Dictionary = {HUMAN: 0, COMPUTER: 0}
var researched: Dictionary = {HUMAN: [], COMPUTER: []}
# Per side: the card picked with each age, in order.
var age_cards: Dictionary = {HUMAN: [], COMPUTER: []}
# Per side: the last rent came up short, so queues run at half speed.
var rent_late: Dictionary = {HUMAN: false, COMPUTER: false}
# The first side to reach the Godín age brings paydays' traffic to the whole city.
var city_busy := false
var metro_stations: Array[Vector2i] = []
# People underground: {"entity", "arrival", "exit"}. They are not in `entities`.
var metro_riders: Array[Dictionary] = []
# Buildings nobody owns yet: {"pos", "valet", "building", "claim", "claim_side"}. The block always
# stands; `building` is the id of whoever's building it is now, or -1. `claim` counts how long the
# value around it has belonged to `claim_side`.
var lots: Array[Dictionary] = []
# Whether the city interrupts this match. When and which follows from the seed and the clock.
var events_on := false
var wet_now := {}  # this tick's wet_tiles()
## The second player of a room sees themselves as side 0, but lives in side 1's corner. Only their view is built like this.
## Whose eyes this board is seen through online. The sides are renumbered so whoever looks is always HUMAN: side XOR seat.
## 0 is the board as the host runs it, and every match against the computer.
var seat := 0
## Seats the computer plays in an online 2 v 2. Everywhere else `ai_enabled` says it all.
var ai_seats: Array[int] = []
# Per side: dollars the Regios have put away, and the tick the Poblanos lit the mole (0: cold).
var dollars: Dictionary = {HUMAN: 0, COMPUTER: 0}
var mole_lit: Dictionary = {HUMAN: 0, COMPUTER: 0}
# This tick's plantones, and how many people have worked on each site so far. Never saved.
var plantones: Array[Dictionary] = []
# Match day at the stadium: the tiles the fans plug, and everything behind them. Fixed for the whole match.
var gates: Dictionary = {}
var pitch: Dictionary = {}
var hands: Dictionary = {}
var detour_side := -1
var next_id := 1
var tick_number := 0
# A match opened from a mission's own link: the map's clock is already `head_start` ticks in.
var moment := false
var head_start := 0
var result := ""
var terminal_tick := -1
var result_reason := ""
var district_side := -1
var district_progress := 0
var district_state := "neutral"
var feedback := "Gather resource, build a recruitment post, then train an army."
var command_log: Array[Dictionary] = []
var next_command := 1
var ai_next_role := "melee"
var ai_enabled := true
var ai_difficulty := "standard"
var ai_opening := 0
var ai_plan := "opening"
var ai_stall_reason := ""
var ai_rejections := 0
var ai_last_rejection := ""
var team_ai_state: Dictionary = {}
var pending_footprint := Vector2i(-1, -1)

func _init(human_faction: String = REGIOS, custom_content: Dictionary = {}, seed: int = 1, difficulty: String = "standard", selected_map: String = "la_roma", opponent_faction: String = "", selected_mission: String = "", selected_objective: String = "la_roma", selected_team_mode: bool = false, city_events: bool = false, from_seat: int = 0, selected_moment: bool = false) -> void:
	assert(human_faction in FACTION_IDS, "Choose a supported faction.")
	assert(difficulty in AI_LEVELS, "Choose a supported opponent level.")
	assert(selected_objective in OBJECTIVE_IDS, "Choose a supported objective.")
	assert(selected_objective != "wonder" or selected_map in MAP_IDS, "Wonder requires a supported map.")
	assert(selected_mission.is_empty() or selected_objective == "la_roma", "Missions pin their own objective.")
	assert(not selected_team_mode or selected_map in RulesContent.TEAM_MAP_IDS and selected_objective == "conquest" and selected_mission.is_empty(), "2v2 requires a solo Conquest match on a map with four homes.")
	objective_id = selected_objective
	assert(not selected_moment or moment_allowed(selected_map, selected_mission, selected_objective, selected_team_mode, city_events), "A moment needs a map with one, in a plain match with surprises.")
	moment = selected_moment
	team_mode = selected_team_mode
	seat = from_seat
	# The campaign writes its own surprises.
	events_on = city_events and selected_mission.is_empty()
	if opponent_faction.is_empty():
		opponent_faction = POBLANOS if human_faction == REGIOS else REGIOS
	assert(opponent_faction in FACTION_IDS, "Choose a supported opponent.")
	if custom_content.is_empty():
		var loaded := RulesContent.load_wonder(selected_map) if selected_objective == "wonder" else RulesContent.load_map(selected_map)
		assert(loaded.ok, "Could not load validated skirmish content: " + str(loaded.get("reason", "unknown")))
		content = loaded.data
		content_hash = loaded.hash
	else:
		var checked := RulesContent.validate(custom_content)
		assert(checked.ok, "Invalid skirmish content: " + str(checked.get("reason", "unknown")))
		assert((selected_objective == "wonder") == (custom_content.get("content_id") in RulesContent.WONDER_CONTENT_IDS.values()), "Objective and content must match.")
		content = custom_content.duplicate(true)
		content_hash = JSON.stringify(content).sha256_text()
	map_id = str(content.map_id)
	if not selected_mission.is_empty():
		var mission := CampaignMissions.find_mission(selected_mission)
		assert(mission.ok and map_id in MAP_IDS, "Mission and map must both be valid before play.")
		mission_id = selected_mission
		mission_hash = mission.hash
		mission_definition = mission.data
	if team_mode:
		team_homes = RulesContent.team_homes(map_id)
	if moment:
		head_start = int(content.map.happening.first) - RulesContent.MOMENT_LEAD
	map_width = int(content.map.width)
	map_height = int(content.map.height)
	ground = content.map.get("ground", [])
	for point in content.map.blocked_tiles:
		blocked_tiles[Vector2i(int(point[0]), int(point[1]))] = true
	for point in content.map.get("canal_tiles", []):
		canal_tiles[Vector2i(int(point[0]), int(point[1]))] = true
	for point in content.map.cliff_tiles:
		cliff_tiles[Vector2i(int(point[0]), int(point[1]))] = true
	for point in content.map.elevated_tiles:
		elevated_tiles[Vector2i(int(point[0]), int(point[1]))] = true
	rng_state = seed if seed != 0 else 1
	initial_seed = rng_state
	ai_difficulty = difficulty
	ai_opening = posmod(initial_seed, 2)
	factions = {HUMAN: human_faction, COMPUTER: opponent_faction}
	if team_mode:
		team_ai_state[COMPUTER] = {"next_role": ai_next_role, "opening": ai_opening, "plan": ai_plan,
			"stall_reason": ai_stall_reason, "rejections": ai_rejections, "last_rejection": ai_last_rejection}
		factions[ALLY] = FACTION_IDS[(FACTION_IDS.find(human_faction) + 1) % FACTION_IDS.size()]
		factions[SECOND_OPPONENT] = FACTION_IDS[(FACTION_IDS.find(opponent_faction) + 1) % FACTION_IDS.size()]
		for side in [ALLY, SECOND_OPPONENT]:
			visible_tiles[side] = {}
			explored_tiles[side] = {}
			last_seen[side] = {}
			visibility_counts[side] = {}
			stockpile[side] = 0
			food_fields[side] = []
			field_renewal[side] = true
			age_index[side] = 0
			researched[side] = []
			age_cards[side] = []
			rent_late[side] = false
			dollars[side] = 0
			mole_lit[side] = 0
			team_ai_state[side] = {"next_role": "melee", "opening": posmod(initial_seed + side, 2), "plan": "opening", "stall_reason": "", "rejections": 0, "last_rejection": ""}
	for side in _sides():
		resource_sources[side] = {}
		expansion_sources[side] = {}
		other_stockpiles[side] = {"comida": 0, "materiales": 0, "terrenos": 0}
		for resource_id in RESOURCE_IDS:
			var rule: Dictionary = content.resources[resource_id]
			var source_pos := _team_start_point(resource_id, side)
			source_tiles[source_pos] = true
			resource_sources[side][resource_id] = {"pos": source_pos,
				"amount": int(rule.amount), "refresh_remaining": 0, "refreshes_left": int(rule.refresh_count)}
			if map_id in RulesContent.EXPANSION_MAP_IDS:
				var expansion_pos := _team_start_point(resource_id, side, true)
				source_tiles[expansion_pos] = true
				expansion_sources[side][resource_id] = {"pos": expansion_pos,
					"amount": int(rule.amount), "refresh_remaining": 0, "refreshes_left": int(rule.refresh_count)}
		sources[side] = resource_sources[side].varos
	for point in content.map.metro_stations:
		metro_stations.append(_point(point))
		source_tiles[_point(point)] = true
	for index in content.map.lots.size():
		lots.append({"pos": _point(content.map.lots[index]), "valet": _point(content.map.valet_spots[index]), "building": -1, "claim": 0, "claim_side": -1})
		_occupy_building(lots[-1].pos)
	_init_discovery_sources()
	_init_gates()
	for side in _sides():
		_add_entity(side, "command_post", _team_start_point("command_posts", side))
		var first_worker := _team_start_point("workers", side)
		_add_entity(side, "worker", first_worker)
		for extra in int(content.start.workers) - 1:
			_add_entity(side, "worker", _free_start_tile(side, first_worker))
		if int(content.start.scouts) > 0 and not moment:
			_add_entity(side, "bicitaxi", _team_start_point("scouts", side) if content.map.has("scouts") else _free_start_tile(side, first_worker))
		for resource_id in RESOURCE_IDS:
			_add_balance(side, resource_id, int(content.start.stockpile[resource_id]))
	if is_quick():
		_start_quick()
	elif moment:
		_start_moment()
	if not mission_id.is_empty():
		_start_mission()
	_refresh_visibility()

## The short match, on its own small board.
func is_quick() -> bool:
	return content.has("quick")

static func moment_allowed(on_map: String, mission: String, objective: String, team: bool, surprises: bool) -> bool:
	return RulesContent.HAPPENINGS.has(on_map) and mission.is_empty() and objective == "la_roma" and not team and surprises

## Where the map's clock is: the plaza, the surprises and the rival's plans follow it.
func city_tick() -> int:
	return tick_number + head_start

## The learner rival gives a newcomer the time it always gives: only the map hurries.
func rival_tick() -> int:
	return tick_number if ai_difficulty == "learner" else city_tick()

## Played against a clock that decides, instead of until a draw.
func is_timed() -> bool:
	return is_quick() or moment

func time_left() -> int:
	return maxi(0, int(content.objectives.draw_tick) - city_tick())

## On a big map both sides come with a Cantina, a Vecindad and fighters waiting a few steps from the center: whoever
## opened the link came to see what happens there.
func _start_moment() -> void:
	var start: Dictionary = RulesContent.MOMENT_START
	for side in _sides():
		age_index[side] = int(start.age)
		age_cards[side] = start.cards.duplicate()
		for resource_id in start.stockpile:
			_add_balance(side, resource_id, int(start.stockpile[resource_id]))
		var post: Vector2i = entities[_find(side, "command_post")].pos
		for kind in ["barracks", "housing"]:
			var at := _team_start_point("barracks_positions", side) if kind == "barracks" else _room_near(post, side)
			var id := _add_entity(side, kind, at)
			entities[id].complete = true
			entities[id].progress = int(content.buildings[kind].build_ticks)
		var center := (_point(content.map.district_min) + _point(content.map.district_max)) / 2
		var wait := center + (post - center) * 2 / 10
		for kind in start.fighters:
			var tile := _standing_room(wait)
			if tile != NO_TILE:
				_add_entity(side, kind, tile)
	rebuild_navigation()

func _room_near(post: Vector2i, side: int) -> Vector2i:
	for radius in range(3, 15):
		for y in range(post.y - radius, post.y + radius + 1):
			for x in range(post.x - radius, post.x + radius + 1):
				if _distance(Vector2i(x, y), post) == radius and _clear_footprint(Vector2i(x, y), side):
					return Vector2i(x, y)
	return NO_TILE

func _standing_room(near: Vector2i) -> Vector2i:
	for radius in 8:
		for y in range(near.y - radius, near.y + radius + 1):
			for x in range(near.x - radius, near.x + radius + 1):
				var tile := Vector2i(x, y)
				if _distance(tile, near) == radius and _walkable(tile) and _unit_at(tile) == -1:
					return tile
	return NO_TILE

## Both crews are already on the street, with a Cantina, a Bodega and a Vecindad for four more.
func _start_quick() -> void:
	for side in _sides():
		age_index[side] = int(content.quick.age)
		age_cards[side] = content.quick.cards.duplicate()
		for kind in ["barracks", "depot", "housing"]:
			var id := _add_entity(side, kind, _point(content.quick.buildings[kind][(side ^ seat) % 2]))
			entities[id].complete = true
			entities[id].progress = int(content.buildings[kind].build_ticks)
	for side in _sides():
		# Fighters wait outside the Cantina, on the side of the plaza, away from the people who gather.
		var tiles := _spawn_tiles(_point(content.quick.buildings.barracks[(side ^ seat) % 2]))
		var plaza := _point(content.map.district_min) + _point(content.map.district_max)
		tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da := absi(a.x * 2 - plaza.x) + absi(a.y * 2 - plaza.y)
			var db := absi(b.x * 2 - plaza.x) + absi(b.y * 2 - plaza.y)
			return da < db or da == db and (a.x < b.x) == ((side ^ seat) % 2 == 0) and a.x != b.x)
		for kind in content.quick.fighters:
			for tile in tiles:
				if _walkable(tile) and _unit_at(tile) == -1:
					_add_entity(side, kind, tile)
					break
	rebuild_navigation()

## Time is up in the short match. The center decides; if nobody has it, whoever has more people standing.
func _last_call() -> void:
	var people := [0, 0]
	for e in entities.values():
		if e.hp > 0 and e.kind in content.units:
			people[_team(e.side)] += 1
	var ahead := district_side if district_side != -1 and district_progress > 0 else HUMAN if people[0] > people[1] else COMPUTER if people[1] > people[0] else -1
	_finish("draw" if ahead == -1 else "win" if _team(ahead) == 0 else "loss", "time_limit" if ahead == -1 else "last_call_center" if district_side != -1 and district_progress > 0 else "last_call_people")

func _start_mission() -> void:
	# Each act picks up where the last one left the story, for both sides alike.
	for side in _sides():
		age_index[side] = int(mission_definition.start.age)
		age_cards[side] = mission_definition.start.cards.duplicate()
		for resource_id in mission_definition.start.stock:
			_add_balance(side, resource_id, int(mission_definition.start.stock[resource_id]))
	if not _twist("rush_hour").is_empty() or int(mission_definition.start.age) >= 2:
		city_busy = true

## The mission's twist when it is of this kind, or nothing.
func _twist(kind: String) -> Dictionary:
	var twist: Dictionary = mission_definition.get("twist", {})
	return twist if twist.get("kind", "") == kind else {}

func is_computer(side: int) -> bool:
	return ai_enabled and side != HUMAN or side in ai_seats

## Online 2 v 2: somebody never came, left for good, or is back.
func set_computer(side: int, plays: bool) -> bool:
	if not team_mode or side not in _sides() or plays == (side in ai_seats):
		return false
	if plays:
		ai_seats.append(side)
		ai_seats.sort()
		if not team_ai_state.has(side):
			team_ai_state[side] = {"next_role": "melee", "opening": posmod(initial_seed + side, 2), "plan": "opening", "stall_reason": "", "rejections": 0, "last_rejection": ""}
	else:
		ai_seats.erase(side)
	return true

func _sides() -> Array:
	return [HUMAN, COMPUTER, ALLY, SECOND_OPPONENT] if team_mode else [HUMAN, COMPUTER]

## Where a side's home has its things: "command_posts", "workers"… or a resource, near or far from home.
## The large map mirrors the first pair of homes for the second. A map of real streets has a second pair of its own.
func _team_start_point(what: String, side: int, expansion: bool = false) -> Vector2i:
	side = side ^ seat
	var corner := side % 2
	var group := "expansion_sources" if expansion else "sources"
	if side >= 2 and not team_homes.is_empty():
		return _point(team_homes[group][what][corner] if what in RESOURCE_IDS else team_homes[what][corner])
	var points: Array = content.map[what] if what not in RESOURCE_IDS else content.resources[what].expansion_positions if expansion else content.resources[what].source_positions
	var point := _point(points[corner])
	return Vector2i(map_width - 1 - point.x, point.y) if side >= 2 else point

func _free_start_tile(side: int, near: Vector2i) -> Vector2i:
	# The opening crew lines up around its own post, closest to the authored
	# worker first, and never on a tile another unit already holds.
	var post: Vector2i = entities[_find(side, "command_post")].pos
	var tiles := _spawn_tiles(post)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var a_front := a.x + a.y > post.x + post.y
		if a_front != (b.x + b.y > post.x + post.y):
			return a_front
		var da := _distance(a, near)
		var db := _distance(b, near)
		return da < db or da == db and (a.x < b.x or a.x == b.x and a.y < b.y))
	for tile in tiles:
		if _walkable(tile) and _unit_at(tile) == -1:
			return tile
	return near

func _team(side: int) -> int:
	return 0 if side in [HUMAN, ALLY] else 1

func _is_enemy(side: int, other: int) -> bool:
	return side != other and (not team_mode or _team(side) != _team(other))

func _init_discovery_sources() -> void:
	if map_id not in RulesContent.EXPANSION_MAP_IDS:
		return
	for resource_index in RESOURCE_IDS.size():
		var resource_id: String = RESOURCE_IDS[resource_index]
		for pair_index in 2:
			var authored := _point(content.map.discovery_sources[resource_id][pair_index])
			var offsets := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]
			var start := posmod(initial_seed + resource_index * 3, offsets.size())
			var chosen := authored
			for attempt in offsets.size():
				var offset: Vector2i = offsets[(start + attempt) % offsets.size()]
				var candidate: Vector2i = authored + (offset if pair_index == 0 else -offset)
				if _walkable(candidate) and not _in_district(candidate) and _discovery_clear_of_starts(candidate):
					chosen = candidate
					break
			source_tiles[chosen] = true
			map_sites.append({"pos": chosen, "resource_id": resource_id, "amount": int(content.resources[resource_id].amount),
				"refresh_remaining": 0, "refreshes_left": 2})

func _discovery_clear_of_starts(tile: Vector2i) -> bool:
	var homes: Array = content.map.command_posts + content.map.barracks_positions + content.map.workers
	if not team_homes.is_empty():
		homes += team_homes.command_posts + team_homes.barracks_positions + team_homes.workers
	for point in homes:
		if _distance(tile, _point(point)) <= 4:
			return false
	return true

func issue_command(command: Dictionary) -> Dictionary:
	if command.get("schema_version") != COMMAND_SCHEMA_VERSION:
		return {"ok": false, "reason": "unsupported_command_schema"}
	if command.get("issued_tick") != tick_number or command.get("sequence") != next_command:
		return {"ok": false, "reason": "command_order_mismatch"}
	for key in ["side", "kind", "actor_id", "target"]:
		if not command.has(key):
			return {"ok": false, "reason": "command_missing_" + key}
	if not _whole_number(command.side) or not _whole_number(command.actor_id) or not command.kind is String:
		return {"ok": false, "reason": "command_type_invalid"}
	var target: Variant = command.target
	if command.kind in ["move", "gather", "attack_move", "plant", "rally", "metro", "trick"]:
		if not target is Array or target.size() != 2 or not _whole_number(target[0]) or not _whole_number(target[1]):
			return {"ok": false, "reason": "command_target_invalid"}
		target = Vector2i(int(target[0]), int(target[1]))
	elif command.kind == "build":
		if target is Array and target.size() == 2 and _whole_number(target[0]) and _whole_number(target[1]):
			target = Vector2i(int(target[0]), int(target[1]))
		elif target is Dictionary and target.get("kind") is String and target.get("pos") is Array and target.pos.size() == 2 and _whole_number(target.pos[0]) and _whole_number(target.pos[1]):
			target = {"kind": target.kind, "pos": Vector2i(int(target.pos[0]), int(target.pos[1]))}
		else:
			return {"ok": false, "reason": "command_target_invalid"}
	elif command.kind in ["attack", "assist", "repair", "cancel", "steal"]:
		if not _whole_number(target):
			return {"ok": false, "reason": "command_target_invalid"}
		target = int(target)
	elif command.kind in ["train", "research", "advance", "stop", "hold", "auto_renew", "mole", "exchange"]:
		if not target is String:
			return {"ok": false, "reason": "command_target_invalid"}
	else:
		return {"ok": false, "reason": "command_kind_invalid"}
	return issue(int(command.side), command.kind, int(command.actor_id), target)

func issue(side: int, kind: String, actor_id: int, target: Variant = null) -> Dictionary:
	var rejected := {"ok": false, "reason": "invalid_order"}
	if result != "":
		return {"ok": false, "reason": "match_finished"}
	if side not in _sides() or not entities.has(actor_id):
		return {"ok": false, "reason": "unknown_actor"}
	var actor: Dictionary = entities[actor_id]
	if actor.side != side or actor.hp <= 0:
		return {"ok": false, "reason": "wrong_side_or_dead"}
	match kind:
		"stop", "hold":
			if actor.kind in content.buildings:
				rejected.reason = "mobile_unit_required"
			else:
				actor.path.clear()
				actor.job = "hold" if kind == "hold" else "idle"
				actor.target_id = -1
				rejected = {"ok": true, "reason": "holding" if kind == "hold" else "stopped"}
		"attack_move":
			if actor.kind not in COMBAT_KINDS + [SUPPORT_KIND] or not target is Vector2i or not can_stand(actor, target):
				rejected.reason = "combat_unit_and_tile_required"
			elif shut_out(actor.pos, target):
				rejected.reason = "tunnels_packed"
			else:
				var route := _route_to(actor.pos, target)
				if route.is_empty() and actor.pos != target:
					rejected.reason = "unreachable_tile"
				else:
					actor.path = route
					actor.job = "attack_move"
					actor.order_pos = target
					rejected = {"ok": true, "reason": "advancing"}
		"move":
			if actor.kind in content.buildings or not target is Vector2i or not can_stand(actor, target):
				rejected.reason = "blocked_or_invalid_tile"
			elif shut_out(actor.pos, target):
				rejected.reason = "tunnels_packed"
			else:
				var destination: Vector2i = _free_move_destination(actor, target)
				var route: Array[Vector2i] = []
				if destination.x >= 0:
					route = _route_until(actor.pos, func(tile: Vector2i) -> bool: return tile == destination, true, side)
				if destination.x < 0 or route.is_empty() and actor.pos != destination:
					rejected.reason = "unreachable_tile"
				else:
					actor.path = route
					actor.job = "move" if not route.is_empty() else "idle"
					actor.order_pos = destination
					rejected = {"ok": true, "reason": "moving"}
		"gather":
			var resource_id := _resource_at(side, target) if target is Vector2i else ""
			if actor.kind != "worker" or resource_id.is_empty():
				rejected.reason = "resource_unavailable"
			elif _is_map_site(target) and not is_explored(side, target):
				rejected.reason = "resource_not_discovered"
			else:
				var source: Dictionary = _source_for_tile(side, resource_id, target)
				if source.amount <= 0:
					rejected.reason = "resource_depleted"
				else:
					var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance(tile, target) == 1)
					if route.is_empty() and _distance(actor.pos, target) != 1:
						rejected.reason = "resource_unreachable"
					elif actor.carry > 0 and actor.carry_resource != resource_id and _dropoff_for(side, actor.carry_resource, actor.pos).id == -1:
						rejected.reason = "dropoff_unreachable"
					else:
						actor.source_resource = resource_id
						actor.order_pos = target
						if actor.carry > 0 and actor.carry_resource != resource_id:
							_begin_delivery(actor)
							rejected = {"ok": true, "reason": "delivering_then_gathering"}
						else:
							actor.path = route
							actor.job = "gather"
							rejected = {"ok": true, "reason": "gathering"}
		"plant":
			var existing := _field_at(side, target) if target is Vector2i else {}
			if actor.kind != "worker" or not target is Vector2i:
				rejected.reason = "worker_and_tile_required"
			elif not existing.is_empty() and existing.amount > 0:
				rejected.reason = "field_already_active"
			elif existing.is_empty() and (food_fields[side].size() >= FIELD_LIMIT or not _walkable(target) or _unit_at(target) != -1 or _in_district(target)):
				rejected.reason = "field_site_unavailable"
			else:
				var needs_seed: bool = existing.is_empty() or existing.progress == FIELD_BUILD_TICKS
				if needs_seed and not _can_pay(side, FIELD_COST):
					rejected.reason = "insufficient_stockpile"
				else:
					var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance(tile, target) == 1, true)
					if route.is_empty() and _distance(actor.pos, target) != 1:
						rejected.reason = "field_unreachable"
					else:
						var routes_open := true
						if existing.is_empty():
							source_tiles[target] = true
							routes_open = _build_preserves_worker_routes(side)
							source_tiles.erase(target)
						if not routes_open:
							rejected.reason = "blocked_worker_route"
						else:
							if needs_seed:
								_pay(side, FIELD_COST)
							if existing.is_empty():
								food_fields[side].append({"pos": target, "amount": 0, "progress": 0})
								source_tiles[target] = true
							elif needs_seed:
								existing.progress = 0
							actor.path = route
							actor.order_pos = target
							actor.source_resource = "comida"
							actor.job = "plant"
							rejected = {"ok": true, "reason": "planting"}
		"build":
			var building_kind := "barracks"
			var at := Vector2i(-1, -1)
			if target is Vector2i:
				at = target
			elif target is Dictionary and target.get("kind") is String and target.get("pos") is Vector2i:
				building_kind = target.kind
				at = target.pos
			if actor.kind != "worker":
				rejected.reason = "worker_required"
			elif building_kind not in content.buildings or building_kind == "command_post":
				rejected.reason = "building_unavailable"
			elif building_kind == "wonder" and _find(side, "wonder") != -1:
				rejected.reason = "wonder_already_active"
			elif content.buildings[building_kind].get("requires_faction", factions[side]) != factions[side]:
				rejected.reason = "building_unavailable"
			elif content.buildings[building_kind].has("limit") and _count_kind(side, building_kind) >= int(content.buildings[building_kind].limit):
				rejected.reason = "building_limit"
			elif not _age_allows(side, content.buildings[building_kind].min_age):
				rejected.reason = "age_required"
			elif not _can_pay(side, _costs(side, building_kind)):
				rejected.reason = "insufficient_stockpile"
			elif not _clear_footprint(at, side):
				rejected.reason = "blocked_footprint"
			else:
				pending_footprint = at
				var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance_to_footprint(tile, at) == 1)
				var workers_can_exit := _build_preserves_worker_routes(side)
				# A wall may narrow a street but never seal the city in two.
				var city_open := not RulesContent.CLUB_BUILDINGS.has(building_kind) or _posts_connected()
				pending_footprint = Vector2i(-1, -1)
				if not workers_can_exit or not city_open:
					rejected.reason = "blocked_worker_route"
				elif route.is_empty() and _distance_to_footprint(actor.pos, at) != 1:
					rejected.reason = "building_unreachable"
				else:
					_pay(side, _costs(side, building_kind))
					var building_id := _add_entity(side, building_kind, at)
					entities[building_id].complete = false
					entities[building_id].progress = 0
					actor.path = route
					actor.job = "build"
					actor.target_id = building_id
					_leave_site(at)
					rejected = {"ok": true, "reason": "construction_started"}
		"assist":
			if actor.kind != "worker" or not target is int or not entities.has(target) or entities[target].side != side or entities[target].kind not in content.buildings or entities[target].complete:
				rejected.reason = "incomplete_friendly_building_required"
			else:
				var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, entities[target]) == 1)
				if route.is_empty() and _distance_to_entity(actor.pos, entities[target]) != 1:
					rejected.reason = "building_unreachable"
				else:
					actor.path = route
					actor.job = "build"
					actor.target_id = target
					rejected = {"ok": true, "reason": "assisting_construction"}
		"repair":
			if actor.kind != "worker" or not target is int or not entities.has(target) or entities[target].side != side or entities[target].kind not in content.buildings or not entities[target].complete:
				rejected.reason = "complete_friendly_building_required"
			elif entities[target].hp >= _starting_health(side, entities[target].kind):
				rejected.reason = "building_undamaged"
			elif balance(side, "materiales") < 1:
				rejected.reason = "need_materiales"
			else:
				var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, entities[target]) == 1)
				if route.is_empty() and _distance_to_entity(actor.pos, entities[target]) != 1:
					rejected.reason = "building_unreachable"
				else:
					actor.path = route
					actor.job = "repair"
					actor.target_id = target
					rejected = {"ok": true, "reason": "repairing"}
		"train":
			if actor.kind not in content.buildings or not target is String or target not in content.units:
				rejected.reason = "production_building_required"
			elif not actor.complete:
				rejected.reason = "building_incomplete"
			elif target not in content.buildings[actor.kind].trains:
				rejected.reason = "role_unavailable"
			elif not _age_allows(side, content.units[target].min_age):
				rejected.reason = "age_required"
			elif _population_used(side) >= _population_cap(side):
				rejected.reason = "population_cap"
			elif not _can_pay(side, _costs(side, target)):
				rejected.reason = "insufficient_stockpile"
			elif actor.queue.size() >= 3:
				rejected.reason = "queue_full"
			else:
				_pay(side, _costs(side, target))
				actor.queue.append({"kind": "unit", "role": target, "remaining": train_ticks(side, target)})
				rejected = {"ok": true, "reason": "training_queued"}
		"research":
			if actor.kind != "registry" or not actor.complete or not target is String or target not in content.techs:
				rejected.reason = "registry_and_tech_required"
			elif target in researched[side] or _queued(side, "tech", target):
				rejected.reason = "already_researched_or_queued"
			elif content.techs[target].get("requires_faction", "") not in ["", factions[side]]:
				rejected.reason = "faction_tech_unavailable"
			elif not _age_allows(side, content.techs[target].age):
				rejected.reason = "age_required"
			elif not _has_techs(side, content.techs[target].requires_techs):
				rejected.reason = "tech_prerequisite_missing"
			elif not _can_pay(side, tech_costs(side, target)):
				rejected.reason = "insufficient_stockpile"
			elif actor.queue.size() >= 3:
				rejected.reason = "queue_full"
			else:
				_pay(side, tech_costs(side, target))
				actor.queue.append({"kind": "tech", "role": target, "remaining": int(content.techs[target].duration_ticks)})
				rejected = {"ok": true, "reason": "research_queued"}
		"metro":
			if actor.kind in content.buildings or not target is Vector2i or target not in metro_stations:
				rejected.reason = "metro_station_required"
			elif not _metro_open(side):
				rejected.reason = "metro_closed"
			else:
				var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance(tile, target) == 1)
				if route.is_empty() and _distance(actor.pos, target) != 1:
					rejected.reason = "metro_unreachable"
				else:
					actor.path = route
					actor.job = "metro"
					actor.target_id = -1
					actor.order_pos = target
					rejected = {"ok": true, "reason": "taking_metro"}
		"advance":
			var next_age := ""
			if age_index[side] < content.ages.order.size() - 1:
				next_age = content.ages.order[age_index[side] + 1]
			if actor.kind != "command_post" or not actor.complete or next_age.is_empty() or not target is String or card_age(target) != next_age:
				rejected.reason = "next_age_required"
			else:
				var transition: Dictionary = content.ages.transitions[next_age]
				if not _has_buildings(side, transition.requires_buildings):
					rejected.reason = "building_prerequisite_missing"
				elif not _has_techs(side, transition.requires_techs):
					rejected.reason = "tech_prerequisite_missing"
				elif _queued(side, "age", next_age):
					rejected.reason = "age_already_queued"
				elif not _can_pay(side, transition.costs):
					rejected.reason = "insufficient_stockpile"
				elif actor.queue.size() >= 3:
					rejected.reason = "queue_full"
				else:
					_pay(side, transition.costs)
					actor.queue.append({"kind": "age", "role": target, "remaining": int(transition.duration_ticks)})
					rejected = {"ok": true, "reason": "age_queued"}
		"cancel":
			if actor.kind in content.buildings and actor.complete and target is int and target >= 0 and target < actor.queue.size():
				var order: Dictionary = actor.queue[target]
				_refund(side, _order_costs(side, order), 50 if target == 0 else 100)
				actor.queue.remove_at(target)
				rejected = {"ok": true, "reason": "queue_canceled"}
			elif actor.kind == "worker" and target is int and entities.has(target) and entities[target].side == side and entities[target].kind in content.buildings and not entities[target].complete:
				var canceled: Dictionary = entities[target]
				_refund(side, _costs(side, canceled.kind), 50)
				_release_building(canceled.pos)
				entities.erase(target)
				for worker in entities.values():
					if worker.kind == "worker" and worker.target_id == target:
						worker.job = "idle"
						worker.target_id = -1
				rejected = {"ok": true, "reason": "construction_canceled"}
			else:
				rejected.reason = "nothing_to_cancel"
		"attack":
			if actor.kind not in COMBAT_KINDS or not target is int or not entities.has(target):
				rejected.reason = "combat_unit_and_target_required"
			elif not _is_enemy(side, entities[target].side) or entities[target].hp <= 0:
				rejected.reason = "invalid_enemy_target"
			elif not is_entity_visible(side, entities[target]):
				rejected.reason = "target_not_visible"
			else:
				var reach := unit_range(actor.kind)
				var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, entities[target]) <= reach)
				if route.is_empty() and _distance_to_entity(actor.pos, entities[target]) > reach:
					rejected.reason = "target_unreachable"
				else:
					actor.path = route
					actor.job = "attack"
					actor.target_id = target
					rejected = {"ok": true, "reason": "attacking"}
		"steal":
			if actor.kind != RAIDER_KIND or not target is int or not entities.has(target) or entities[target].kind != "worker":
				rejected.reason = "raider_and_worker_required"
			elif not _is_enemy(side, entities[target].side) or entities[target].hp <= 0:
				rejected.reason = "invalid_enemy_target"
			elif not is_entity_visible(side, entities[target]):
				rejected.reason = "target_not_visible"
			else:
				var prey: Dictionary = entities[target]
				var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _distance(tile, prey.pos) == 1)
				if route.is_empty() and _distance(actor.pos, prey.pos) != 1:
					rejected.reason = "target_unreachable"
				else:
					actor.order_pos = prey.pos
					if actor.carry > 0:
						# Bank the last haul first; the delivery comes back here.
						_begin_delivery(actor)
					else:
						actor.path = route
						actor.job = "steal"
						actor.target_id = target
					rejected = {"ok": true, "reason": "stealing"}
		"rally":
			if actor.kind not in content.buildings or content.buildings[actor.kind].trains.is_empty():
				rejected.reason = "production_building_required"
			elif not target is Vector2i or target.x < 0 or target.y < 0 or target.x >= map_width or target.y >= map_height or _wall(target):
				rejected.reason = "blocked_or_invalid_tile"
			else:
				actor.rally = NO_TILE if _contains(actor.pos, target) else target
				rejected = {"ok": true, "reason": "rally_cleared" if actor.rally == NO_TILE else "rally_set"}
		"trick":
			rejected = _issue_trick(side, actor, target)
		"mole":
			var mole: Dictionary = content.verbs.mole
			if actor.kind != "command_post" or factions[side] != POBLANOS or not target is String or target != "":
				rejected.reason = "mole_unavailable"
			elif not _age_allows(side, content.verbs.age):
				rejected.reason = "age_required"
			elif mole_lit[side] > 0:
				rejected.reason = "mole_already_on"
			elif not _can_pay(side, mole.costs):
				rejected.reason = "insufficient_stockpile"
			else:
				_pay(side, mole.costs)
				mole_lit[side] = maxi(1, tick_number)
				rejected = {"ok": true, "reason": "mole_cooking"}
		"exchange":
			var bank: Dictionary = content.verbs.dollars
			var price := dollar_rate() * int(bank.lot)
			if actor.kind != "command_post" or factions[side] != REGIOS or not target is String or target not in ["bank", "convert"]:
				rejected.reason = "exchange_unavailable"
			elif not _age_allows(side, content.verbs.age):
				rejected.reason = "age_required"
			elif target == "bank" and dollars[side] + int(bank.lot) > int(bank.max):
				rejected.reason = "dollars_full"
			elif target == "bank" and balance(side, "varos") < price:
				rejected.reason = "insufficient_stockpile"
			elif target == "convert" and dollars[side] == 0:
				rejected.reason = "no_dollars"
			elif target == "bank":
				_add_balance(side, "varos", -price)
				dollars[side] += int(bank.lot)
				rejected = {"ok": true, "reason": "dollars_banked"}
			else:
				_add_balance(side, "varos", dollars[side] * dollar_rate())
				dollars[side] = 0
				rejected = {"ok": true, "reason": "dollars_converted"}
		"auto_renew":
			if actor.kind != "command_post" or not target is String or target not in ["on", "off"]:
				rejected.reason = "command_post_required"
			else:
				field_renewal[side] = target == "on"
				rejected = {"ok": true, "reason": "fields_renew_" + target}
	if rejected.ok:
		if actor.kind in content.units:
			actor.blocked_ticks = 0
			actor.progress = 0
		command_log.append({"command_id": "command_%05d" % next_command,
			"schema_version": COMMAND_SCHEMA_VERSION, "sequence": next_command, "issued_tick": tick_number, "side": side, "kind": kind,
			"actor_id": actor_id, "target": _log_target(target), "game_version": GAME_VERSION,
			"content_version": CONTENT_VERSION, "test_account": true})
		next_command += 1
	elif is_computer(side):
		ai_rejections += 1
		ai_last_rejection = rejected.reason
	if side == HUMAN:
		feedback = rejected.reason.replace("_", " ")
	return rejected

func tick() -> void:
	if result != "" or mission_result != "":
		return
	move_route_cache.clear()
	tick_number += 1
	wonder_built_this_tick.clear()
	_tick_sources()
	_tick_city()
	_tick_happening()
	_tick_verbs()
	_tick_value()
	_tick_metro_arrivals()
	if ai_enabled and tick_number % int(_ai_profile().step_ticks) == 0:
		_refresh_visibility()
		_ai_step(COMPUTER)
		if team_mode:
			_save_team_ai(COMPUTER)
			for side in [ALLY, SECOND_OPPONENT]:
				_load_team_ai(side)
				_ai_step(side)
				_save_team_ai(side)
			_load_team_ai(COMPUTER)
	elif not ai_seats.is_empty() and tick_number % int(_ai_profile().step_ticks) == 0:
		_refresh_visibility()
		for side in ai_seats:
			_load_team_ai(side)
			_ai_step(side)
			_save_team_ai(side)
	_tick_developer()
	hands.clear()
	_find_plantones()
	var damages: Dictionary = {}
	var moved_ids: Dictionary = {}
	var boarding: Array[int] = []
	for projectile in projectiles:
		if int(projectile.arrival) <= tick_number and entities.has(int(projectile.target_id)) and entities[projectile.target_id].hp > 0 and entities[projectile.target_id].pos == projectile.tile and not in_truce(projectile.tile):
			damages[projectile.target_id] = int(damages.get(projectile.target_id, 0)) + int(projectile.damage)
	projectiles = projectiles.filter(func(p: Dictionary) -> bool: return int(p.arrival) > tick_number)
	var ids: Array = entities.keys()
	ids.sort()
	# Movement checks many adjacent tiles in a crowded tick. Preserve the first
	# live unit at each tile, as _unit_at does, and update this index on moves.
	var occupied: Dictionary = {}
	var stacked_tiles: Dictionary = {}
	for unit_id in entities:
		var unit: Dictionary = entities[unit_id]
		if unit.hp > 0 and unit.kind in content.units:
			if occupied.has(unit.pos):
				stacked_tiles[unit.pos] = true
			else:
				occupied[unit.pos] = unit_id
	for id in ids:
		if not entities.has(id):
			continue
		var entity: Dictionary = entities[id]
		if entity.hp <= 0:
			continue
		if entity.kind in content.buildings:
			var next_spawn_id := next_id
			_tick_production(entity)
			for spawned_id in range(next_spawn_id, next_id):
				var spawned: Dictionary = entities[spawned_id]
				if spawned.hp > 0 and spawned.kind in content.units:
					if occupied.has(spawned.pos):
						stacked_tiles[spawned.pos] = true
					else:
						occupied[spawned.pos] = spawned_id
			continue
		if entity.cooldown > 0:
			entity.cooldown -= 1
		if entity.trick_wait > 0:
			entity.trick_wait -= 1
		if entity.stun > 0:
			entity.stun -= 1
			if is_stunned(entity):
				continue
		if entity.job == "attack" and (not entities.has(entity.target_id) or entities[entity.target_id].hp <= 0 or not _is_enemy(entity.side, entities[entity.target_id].side) or not is_entity_visible(entity.side, entities[entity.target_id])):
			entity.job = "idle"
			entity.path.clear()
			entity.blocked_ticks = 0
			entity.target_id = -1
			if entity.side == HUMAN:
				feedback = "Target lost from sight. Scout before attacking again."
		if entity.job in ["attack_move", "hold", "idle"] and (_tick_heal(entity) if entity.kind == SUPPORT_KIND else _tick_auto_attack(entity, damages)):
			continue
		if entity.kind == SUPPORT_KIND and entity.job == "idle" and tick_number % 5 == 0:
			_seek_patient(entity)
		if entity.job == "steal":
			_track_prey(entity)
		if entity.job == "idle" and entity.kind in COMBAT_KINDS and tick_number % 5 == 0:
			_guard_nearby(entity)
		if entity.job == "attack" and not entity.path.is_empty() and _distance_to_entity(entity.pos, entities[entity.target_id]) <= unit_range(entity.kind):
			# Two fighters closing on each other would otherwise wait for the
			# tile between them instead of striking.
			entity.path.clear()
			entity.blocked_ticks = 0
		if not entity.path.is_empty():
			if _steps_now(entity):
				if moved_ids.has(id):
					continue
				if not plantones.is_empty() and _held_by_planton(entity):
					continue
				if _paint_stops(entity.pos, entity.path[0]):
					if entity.side == HUMAN:
						feedback = "Wet paint. They will cross when it dries."
					continue
				var occupied_by := int(occupied.get(entity.path[0], -1))
				if occupied_by != -1 and occupied_by != id and entities[occupied_by].side == entity.side and not moved_ids.has(occupied_by) and not _paint_stops(entities[occupied_by].pos, entity.pos) and _can_trade_places(entity, entities[occupied_by]):
					var old_pos: Vector2i = entity.pos
					entity.pos = entity.path.pop_front()
					entities[occupied_by].pos = old_pos
					if not entities[occupied_by].path.is_empty() and entities[occupied_by].path[0] == old_pos:
						entities[occupied_by].path.pop_front()
					elif entities[occupied_by].job != "idle" or entity.path.size() > 0:
						# Back to where it was, then on with its own way. Only an idle
						# friend whose spot the mover came to stay on gives it up.
						entities[occupied_by].path.push_front(entity.pos)
					occupied[entity.pos] = _unit_at(entity.pos) if stacked_tiles.has(entity.pos) else id
					occupied[old_pos] = _unit_at(old_pos) if stacked_tiles.has(old_pos) else occupied_by
					entity.blocked_ticks = 0
					entities[occupied_by].blocked_ticks = 0
					moved_ids[id] = true
					moved_ids[occupied_by] = true
				elif can_stand(entity, entity.path[0]) and occupied_by == -1:
					var old_pos: Vector2i = entity.pos
					entity.pos = entity.path.pop_front()
					if stacked_tiles.has(old_pos):
						var remaining := _unit_at(old_pos)
						if remaining == -1:
							occupied.erase(old_pos)
						else:
							occupied[old_pos] = remaining
					else:
						occupied.erase(old_pos)
					occupied[entity.pos] = id
					entity.blocked_ticks = 0
				elif can_stand(entity, entity.path[0]):
					entity.blocked_ticks += 3
					if entity.path.size() == 1 and entity.blocked_ticks < 90 and (entity.blocked_ticks <= 9 or entity.blocked_ticks % 9 == 0):
						_take_free_spot(entity, entities[occupied_by])
					elif entity.blocked_ticks % 30 == 0 and entity.blocked_ticks < 90:
						_reroute_occupied(entity)
						if entity.blocked_ticks > 0 and entity.job == "attack" and _is_enemy(entity.side, entities[occupied_by].side):
							# No way around whoever plugs the gap: fight them.
							entity.target_id = occupied_by
							entity.path.clear()
							entity.blocked_ticks = 0
					elif entity.blocked_ticks >= 90:
						entity.path.clear()
						entity.blocked_ticks = 90
						if entity.side == HUMAN:
							feedback = "Route blocked; unit will retry or accept a new order."
				else:
					_reroute_blocked(entity)
			continue
		if entity.blocked_ticks >= 90:
			if tick_number % 30 == 0:
				_retry_waiting_job(entity)
			continue
		if entity.kind in ["worker", RAIDER_KIND] and entity.job == "idle" and entity.carry > 0:
			_begin_delivery(entity)
		match entity.job:
			"gather": _tick_gather(entity)
			"plant": _tick_plant(entity)
			"deliver": _tick_deliver(entity)
			"build": _tick_build(entity)
			"repair": _tick_repair(entity)
			"attack": _tick_attack(entity, damages)
			"steal": _tick_steal(entity)
			"metro":
				if _distance(entity.pos, entity.order_pos) == 1:
					boarding.append(id)
				else:
					entity.path = _direct_route(entity)
					if entity.path.is_empty():
						entity.job = "idle"
			"trick": _tick_trick(entity)
			"hold": pass  # Somebody in reach was already answered above.
			"attack_move":
				# Nobody to fight here (checked above), so the march is over.
				if entity.pos == entity.order_pos:
					entity.job = "idle"
			"move": entity.job = "idle"
	var damage_ids: Array = damages.keys()
	damage_ids.sort()
	for target_id in damage_ids:
		if entities.has(target_id):
			entities[target_id].hp -= damages[target_id]
			if entities[target_id].job == "trick" and entities[target_id].kind == "siege" and entities[target_id].progress > 0:
				# Nobody signs anything while being hit.
				_drop_trick(entities[target_id])
	for id in ids:
		if entities.has(id) and entities[id].hp <= 0 and entities[id].kind not in ["command_post"]:
			if entities[id].kind in content.buildings:
				_release_building(entities[id].pos)
				for lot in lots:
					if lot.building == id:
						lot.building = -1
			entities.erase(id)
	for id in boarding:
		_board_metro(id)
	var human_dead := _team_posts_dead(0)
	var computer_dead := _team_posts_dead(1)
	if human_dead and computer_dead:
		_finish("draw", "simultaneous_posts")
	elif computer_dead:
		_finish("win", "command_post")
	elif human_dead:
		_finish("loss", "command_post")
	else:
		if objective_id == "la_roma":
			_tick_district()
		elif objective_id == "wonder":
			_tick_wonder()
		if result == "" and time_left() == 0:
			if is_timed():
				_last_call()
			else:
				_finish("draw", "time_limit")
	_refresh_visibility()
	_advance_mission()
	if tick_number % 50 == 0 or result != "" or mission_result != "":
		hash_checkpoints.append({"tick": tick_number, "hash": state_hash()})

func _team_posts_dead(team: int) -> bool:
	for side in _sides():
		if _team(side) != team:
			continue
		var post_id := _find(side, "command_post")
		if post_id != -1 and entities[post_id].hp > 0:
			return false
	return true

func _advance_mission() -> void:
	if mission_id.is_empty() or mission_result != "":
		return
	if result in ["loss", "draw"]:
		mission_result = "loss"
		return
	mission_steps = CampaignMissions.advance(self, mission_definition, mission_steps)
	if mission_steps.size() == mission_definition.steps.size():
		mission_result = "win"
	elif result != "":
		mission_result = "loss"

func _reroute_blocked(entity: Dictionary) -> void:
	entity.path.clear()
	if _waits_at_gate(entity):
		entity.blocked_ticks = 90
		if entity.side == HUMAN:
			feedback = "The tunnels are packed. They will go through after the final whistle."
		return
	_reroute_occupied(entity)
	if not entity.path.is_empty() or entity.blocked_ticks == 0:
		return
	entity.blocked_ticks = 90
	if entity.side == HUMAN:
		feedback = "Route blocked; unit will retry or accept a new order."

func _reroute_occupied(entity: Dictionary) -> void:
	# A stationary neighbor can block an otherwise valid static path forever.
	# Replan against current unit positions while preserving the order and the
	# original path if the crowd has no open detour yet.
	if _waits_at_gate(entity):
		return
	var route: Array[Vector2i] = []
	match entity.job:
		"move", "attack_move":
			var goal: Vector2i = entity.order_pos
			if _unit_at(goal) == -1 and can_stand(entity, goal):
				route = _route_until(entity.pos, func(tile: Vector2i) -> bool: return tile == goal, true)
			else:
				# Somebody took that tile meanwhile: anywhere close will do.
				if _distance(entity.pos, goal) > 3:
					route = _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance(tile, goal) <= 3 and _unit_at(tile) == -1, true)
				entity.order_pos = route[-1] if not route.is_empty() else entity.pos if _distance(entity.pos, goal) <= 3 else goal
				if entity.order_pos == entity.pos:
					entity.path.clear()
					entity.blocked_ticks = 0
		"trick":
			route = _route_until(entity.pos, func(tile: Vector2i) -> bool: return _trick_in_reach(entity, tile), true)
		"metro":
			if _has_free_approach(entity.order_pos, false):
				route = _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance(tile, entity.order_pos) == 1, true)
		"gather", "plant":
			if entity.source_resource in RESOURCE_IDS:
				var source: Dictionary = _ordered_source(entity)
				if not source.is_empty() and (source.amount > 0 or entity.job == "plant") and _has_free_approach(source.pos, false):
					route = _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance(tile, source.pos) == 1, true)
		"deliver", "build", "repair", "attack", "steal":
			if entities.has(entity.target_id):
				var target: Dictionary = entities[entity.target_id]
				var reach := unit_range(entity.kind) if entity.job == "attack" else 1
				if reach > 1 or _has_free_approach(target.pos, target.kind in content.buildings):
					route = _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, target) <= reach, true)
	if route.is_empty() and entity.blocked_ticks >= 90:
		# No free detour exists, so two columns may be facing off in a one-tile
		# gap. Take the direct route again; facing units then trade places.
		route = _direct_route(entity)
	if not route.is_empty():
		entity.path = route
		entity.blocked_ticks = 0
	elif entity.side == HUMAN and entity.blocked_ticks == 30:
		feedback = "Crowded route; unit looking for a free tile."

func _take_free_spot(entity: Dictionary, occupant: Dictionary) -> void:
	# Somebody stands on the spot this unit was walking to. Every side of a
	# source, building or target is as good, so go to one nobody stands on.
	if not occupant.path.is_empty() and occupant.blocked_ticks == 0:
		return # Only passing through; the spot is free in a moment.
	var target_pos: Vector2i = entity.order_pos
	var reach := 1
	var target: Dictionary = {}
	match entity.job:
		"idle":
			# It stepped aside and somebody took its place: stay here, unless
			# this is a building site.
			entity.path = _off_building(entity.pos)
			entity.blocked_ticks = 0
			return
		"move", "attack_move":
			# A friend already stands there. Next to them is close enough.
			if occupant.side == entity.side:
				entity.order_pos = entity.pos
				entity.path.clear()
				entity.blocked_ticks = 0
			return
		"gather", "plant":
			pass
		"deliver", "build", "repair", "attack":
			if not entities.has(entity.target_id):
				return
			target = entities[entity.target_id]
			target_pos = target.pos
			reach = unit_range(entity.kind) if entity.job == "attack" else 1
		_:
			return
	if reach == 1 and not _has_free_approach(target_pos, not target.is_empty() and target.kind in content.buildings):
		return
	var arrived := func(tile: Vector2i) -> bool:
		return (_distance(tile, target_pos) if target.is_empty() else _distance_to_entity(tile, target)) <= reach and _unit_at(tile) == -1
	# Friends at work let it through; friends in a fight do not.
	var route := _route_until(entity.pos, arrived, entity.job == "attack")
	if not route.is_empty():
		entity.path = route
		entity.blocked_ticks = 0

func _direct_route(entity: Dictionary) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	match entity.job:
		"move", "attack_move":
			return _route_until(entity.pos, func(tile: Vector2i) -> bool: return tile == entity.order_pos) if can_stand(entity, entity.order_pos) and _unit_at(entity.order_pos) == -1 else none
		"metro":
			return _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance(tile, entity.order_pos) == 1)
		"trick":
			return _route_until(entity.pos, func(tile: Vector2i) -> bool: return _trick_in_reach(entity, tile))
		"gather", "plant":
			if entity.source_resource in RESOURCE_IDS:
				var source: Dictionary = _ordered_source(entity)
				if not source.is_empty():
					return _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance(tile, source.pos) == 1)
		"deliver", "build", "repair", "attack", "steal":
			if entities.has(entity.target_id):
				var target: Dictionary = entities[entity.target_id]
				var reach := unit_range(entity.kind) if entity.job == "attack" else 1
				return _route_until(entity.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, target) <= reach)
	return none

func _can_trade_places(mover: Dictionary, other: Dictionary) -> bool:
	# Nobody steps into the water to let a trajinera land.
	if canal_tiles.has(mover.pos) and not _floats(other):
		return false
	if not other.path.is_empty():
		if other.path[0] == mover.pos:
			return true
		# Someone waiting in line lets a friend with other business pass. Two in
		# the same line keep their turns, or they would swap forever.
		return other.blocked_ticks > 0 and mover.path.size() > 1 and mover.path[1] != other.path[0]
	# Con permiso: a friend standing in the way lets the mover through. Someone at
	# work steps back to their spot afterwards, so only for a mover who is passing
	# by, never for one who wants that same spot.
	if _stays_put(other):
		return false
	return mover.path.size() > 1 or mover.job != "idle" and other.job == "idle"

func _stays_put(unit: Dictionary) -> bool:
	# Holding and fighting units keep their tile.
	return is_stunned(unit) or unit.path.is_empty() and (unit.cooldown > 0 or unit.job != "idle" and unit.job not in YIELDING_JOBS)

func _free_move_destination(actor: Dictionary, requested: Vector2i) -> Vector2i:
	var occupant := _unit_at(requested)
	if occupant == -1 or occupant == actor.id or entities[occupant].side != actor.side:
		return requested
	# A parked friendly unit can hold this tile forever. Complete the order at
	# the nearest reachable free tile instead of waiting on that exact tile.
	for radius in range(1, 4):
		var candidates: Array[Vector2i] = []
		for x in range(requested.x - radius, requested.x + radius + 1):
			for y in range(requested.y - radius, requested.y + radius + 1):
				var tile := Vector2i(x, y)
				if _distance(tile, requested) == radius and can_stand(actor, tile) and (_unit_at(tile) == -1 or tile == actor.pos):
					candidates.append(tile)
		candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da := _distance(a, actor.pos)
			var db := _distance(b, actor.pos)
			return da < db or da == db and (a.x < b.x or a.x == b.x and a.y < b.y))
		for tile in candidates:
			if tile == actor.pos or not _route_until(actor.pos, func(at: Vector2i) -> bool: return at == tile, true, actor.side).is_empty():
				return tile
	return Vector2i(-1, -1)

func _retry_waiting_job(entity: Dictionary) -> void:
	# Jobs can change while a unit waits: a source empties, a drop-off falls,
	# or the original build/attack target disappears. Re-evaluate these before
	# retrying the old target, so a worker never becomes a permanent cargo trap.
	match entity.job:
		"deliver":
			_begin_delivery(entity)
			if entity.job != "deliver":
				entity.blocked_ticks = 0
				return
			if entities.has(entity.target_id) and _distance_to_entity(entity.pos, entities[entity.target_id]) == 1:
				entity.blocked_ticks = 0
				return
		"gather", "plant":
			var ordered: Dictionary = _ordered_source(entity) if entity.source_resource in RESOURCE_IDS else {}
			if ordered.is_empty() or (entity.job == "gather" and ordered.amount <= 0):
				if entity.carry > 0:
					_begin_delivery(entity)
				elif not _renew_field(entity):
					entity.job = "idle"
					entity.path.clear()
				entity.blocked_ticks = 0
				return
			if _distance(entity.pos, ordered.pos) == 1:
				entity.blocked_ticks = 0
				return
		"build", "repair", "attack", "steal":
			if not entities.has(entity.target_id):
				entity.job = "idle"
				entity.path.clear()
				entity.blocked_ticks = 0
				return
			var target: Dictionary = entities[entity.target_id]
			var reach := unit_range(entity.kind) if entity.job == "attack" else 1
			if _distance_to_entity(entity.pos, target) <= reach:
				entity.blocked_ticks = 0
				return
		"move", "attack_move":
			if entity.pos == entity.order_pos:
				entity.blocked_ticks = 0
				return
		"metro":
			if _distance(entity.pos, entity.order_pos) == 1:
				entity.blocked_ticks = 0
				return
		"trick":
			if _trick_in_reach(entity, entity.pos):
				entity.blocked_ticks = 0
				return
	_reroute_occupied(entity)

func _has_free_approach(target: Vector2i, is_building: bool) -> bool:
	var neighbors: Array = _perimeter(target) if is_building else [target + Vector2i.LEFT, target + Vector2i.UP, target + Vector2i.RIGHT, target + Vector2i.DOWN]
	for tile in neighbors:
		if _walkable(tile) and _unit_at(tile) == -1:
			return true
	return false

## The avenues drawn on each map. Rush hour slows whoever is standing on one.
func is_avenue(tile: Vector2i) -> bool:
	if not ground.is_empty():
		return tile.x >= 0 and tile.y >= 0 and tile.x < map_width and tile.y < map_height and ground[tile.y][tile.x] == "a"
	if map_id in RulesContent.EXPANSION_MAP_IDS:
		var block_size := 16 if map_id == "la_roma_medium" else 24
		return posmod(tile.x - 16, block_size) < 2 or posmod(tile.y - 16, block_size) < 2
	return tile.x in SMALL_AVENUES[map_id][0] or tile.y in SMALL_AVENUES[map_id][1]

## The sidewalk along a small board's avenues.
func is_avenue_edge(tile: Vector2i) -> bool:
	for step in [-1, 1]:
		if tile.x + step in SMALL_AVENUES[map_id][0] or tile.y + step in SMALL_AVENUES[map_id][1]:
			return true
	return false

## Ticks of rush hour left, 0 when traffic flows. It starts with every payday.
func rush_ticks_left() -> int:
	var since := posmod(tick_number - int(content.city.payday_tick), int(content.city.clock_ticks))
	return maxi(0, int(content.city.rush_ticks) - since) if city_busy and tick_number >= int(content.city.payday_tick) else 0

func ticks_to_rent() -> int:
	return int(content.city.clock_ticks) - tick_number % int(content.city.clock_ticks)

func ticks_to_payday() -> int:
	return int(content.city.clock_ticks) - posmod(tick_number - int(content.city.payday_tick), int(content.city.clock_ticks))

## Buildings that owe rent: everything finished except the home base.
func rented_buildings(side: int) -> int:
	var count := 0
	for entity in entities.values():
		if entity.side == side and entity.kind in content.buildings and entity.kind != "command_post" and not RulesContent.CLUB_BUILDINGS.has(entity.kind) and entity.hp > 0 and entity.complete:
			count += 1
	return count

## Varos each uncovered building owes on the next rent day.
func rent_rate(side: int) -> int:
	var rate := int(content.city.rent_by_age[age_index[side]])
	var hike := _twist("rent_hike")
	if rate > 0 and not hike.is_empty():
		rate += mini(int(hike.max_varos), maxi(0, tick_number - 1) / int(content.city.clock_ticks) * int(hike.varos))
	return rate

## What the city is up to: {"id", "starts_in", "left"}. Announced once `starts_in` is set, on while
## `left` is. {} the rest of the time. The same for everyone, and never saved: it follows from the
## seed and the clock.
func city_event() -> Dictionary:
	var own := _happening()
	if not own.is_empty():
		return own
	var rule: Dictionary = content.events
	var since := city_tick() - int(rule.first) + int(rule.notice)
	if not events_on or since < 0 or since % int(rule.every) >= int(rule.notice) + int(rule.ticks):
		return {}
	var turn := since / int(rule.every)
	# Whatever began before the match did is over.
	if since % int(rule.every) > tick_number and head_start > 0:
		return {}
	var within := since % int(rule.every) - int(rule.notice)
	# Four events, no repeats until all have come. The seed picks the first one and the direction.
	var id: String = EVENT_IDS[posmod(initial_seed + turn * (1 if initial_seed / 4 % 2 == 0 else 3), 4)]
	return {"id": id, "starts_in": maxi(0, -within), "left": int(rule.ticks) - within if within >= 0 else 0}

## What only this map does, on a clock of its own that never meets the city's (RulesContent checks).
func _happening() -> Dictionary:
	var rule: Dictionary = content.map.get("happening", {})
	if not events_on or rule.is_empty():
		return {}
	var since := city_tick() - int(rule.first) + int(rule.notice)
	if since < 0 or since % int(rule.every) >= int(rule.notice) + int(rule.ticks):
		return {}
	var within := since % int(rule.every) - int(rule.notice)
	return {"id": str(rule.id), "starts_in": maxi(0, -within), "left": int(rule.ticks) - within if within >= 0 else 0}

func _tick_happening() -> void:
	wet_now = wet_tiles()
	var event := _happening()
	if event.is_empty() or event.left == 0 or event.id == "axolotl" or event.id == "emos_punks" and objective_id != "conquest" or event.left % int(content.map.happening.pay_every) != 0:
		return
	var there := {}
	var teams := {}
	for e in entities.values():
		if e.hp > 0 and e.kind in content.units and _in_district(e.pos):
			there[e.side] = true
			teams[_team(e.side)] = true
	# The stands buy from whoever has the place to themselves, and so does the crowd at Insurgentes when there is
	# no clock to run twice as fast. The children share lunch with everybody.
	if event.id != "school_visit" and teams.size() > 1:
		return
	for side in _sides():
		if there.has(side):
			_add_balance(side, "comida" if event.id == "school_visit" else "varos", 1)

## Where the axolotl walks this time: the two rows it covers, tile by tile in the order it gets to them. The seed picks
## the way it goes, and next time it goes back. Empty on maps without one.
func axolotl_walk() -> Array:
	var rule: Dictionary = content.map.get("happening", {})
	if not events_on or rule.get("id") != "axolotl":
		return []
	var low := _point(rule.lane[0])
	var high := _point(rule.lane[1])
	var along := Vector2i.RIGHT if high.x - low.x > high.y - low.y else Vector2i.DOWN
	var rows := []
	for index in maxi(high.x - low.x, high.y - low.y) + 1:
		rows.append([low + along * index, low + along * index + Vector2i(along.y, along.x)])
	var turn := maxi(0, floori(float(city_tick() - int(rule.first) + int(rule.notice)) / float(rule.every)))
	if posmod(initial_seed + turn, 2) == 1:
		rows.reverse()
	return rows

## Tile to ticks until it dries. It follows from the clock, like the events, so it is never saved.
func wet_tiles() -> Dictionary:
	var wet := {}
	var event := _happening()
	if event.get("id") != "axolotl" or event.left == 0:
		return wet
	var rule: Dictionary = content.map.happening
	var since := int(rule.ticks) - int(event.left)
	var rows := axolotl_walk()
	for index in rows.size():
		var painted := index * int(rule.step_ticks)
		if since >= painted and since < painted + int(rule.dry_ticks):
			for tile: Vector2i in rows[index]:
				wet[tile] = painted + int(rule.dry_ticks) - since
	return wet

## Nobody steps onto wet paint. Whoever it caught inside already has purple shoes and walks on.
func _paint_stops(from: Vector2i, to: Vector2i) -> bool:
	return wet_now.has(to) and not wet_now.has(from)

func _init_gates() -> void:
	for point in content.map.get("happening", {}).get("gates", []):
		gates[_point(point)] = true
	if gates.is_empty():
		return
	var line: Array[Vector2i] = [_point(content.map.district_min)]
	pitch[line[0]] = true
	while not line.is_empty():
		var tile: Vector2i = line.pop_back()
		for step in ROUTE_STEPS:
			var next: Vector2i = tile + step
			if not pitch.has(next) and not gates.has(next) and not _wall(next):
				pitch[next] = true
				line.append(next)

func gates_shut() -> bool:
	return not gates.is_empty() and event_on("match_day")

## One of them is inside the stadium, the other is not, and the tunnels are full. Whoever stands in the tunnel can still step off.
func shut_out(from: Vector2i, to: Vector2i) -> bool:
	return gates_shut() and not gates.has(from) and pitch.has(from) != pitch.has(to)

func _waits_at_gate(e: Dictionary) -> bool:
	if e.job in ["move", "attack_move"]:
		return shut_out(e.pos, e.order_pos)
	return e.job == "attack" and entities.has(e.target_id) and shut_out(e.pos, entities[e.target_id].pos)

## Nobody hits anybody in front of the children.
func in_truce(tile: Vector2i) -> bool:
	return events_on and _in_district(tile) and event_on("school_visit")

func event_on(id: String) -> bool:
	if not events_on:
		return false
	var event := city_event()
	return not event.is_empty() and event.id == id and event.left > 0

## How far this kind reaches today. In the rain, shooters come one tile closer.
func unit_range(kind: String) -> int:
	var reach := int(content.units[kind].range)
	return maxi(1, reach - int(content.events.lluvia_range)) if reach > 1 and event_on("lluvia") else reach

## Ticks the march still holds the avenues, 0 when there is none.
func march_ticks_left() -> int:
	var march := _twist("march")
	if event_on("marcha"):
		return city_event().left
	if march.is_empty() or tick_number < int(march.first):
		return 0
	return maxi(0, int(march.ticks) - (tick_number - int(march.first)) % int(march.every))

func ticks_to_march() -> int:
	var march := _twist("march")
	return int(march.first) - tick_number if tick_number < int(march.first) else int(march.every) - (tick_number - int(march.first)) % int(march.every)

func boss_defeated() -> bool:
	return mission_boss != -1 and not entities.has(mission_boss)

func max_health(entity: Dictionary) -> int:
	return int(_twist("developer").health) if mission_boss != -1 and int(entity.get("id", -1)) == mission_boss else _starting_health(entity.side, entity.kind)

func _in_demolition(at: Vector2i, entity: Dictionary, radius: int) -> bool:
	# A square block around him, the same diamond the board draws.
	var size := Vector2i(2, 2) if entity.kind in content.buildings else Vector2i.ONE
	return Rect2i(at - Vector2i(radius, radius), Vector2i.ONE * (radius * 2 + 1)).intersects(Rect2i(entity.pos, size))

func _tick_developer() -> void:
	# He is not part of the rival's army: he has a plan of his own, and it is your block.
	var rule := _twist("developer")
	if rule.is_empty() or boss_defeated():
		return
	if mission_boss == -1:
		var office := _find(COMPUTER, "command_post")
		var door := _metro_door(entities[office].pos + Vector2i.ONE) if office != -1 and tick_number >= int(rule.arrives) else NO_TILE
		if door != NO_TILE:
			mission_boss = _add_entity(COMPUTER, "siege", door)
			entities[mission_boss].hp = int(rule.health)
		return
	var boss: Dictionary = entities[mission_boss]
	if tick_number % int(rule.every) == 0:
		for entity in entities.values():
			if entity.side == HUMAN and entity.hp > 0 and _in_demolition(boss.pos, entity, int(rule.radius)):
				entity.hp -= int(rule.demolish if entity.kind in content.buildings else rule.damage)
	if tick_number % 20 != 0:
		return
	# The nearest building first; the Vecindad only once nothing else is standing.
	var target := -1
	var best := 100000
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		if entities[id].side != HUMAN or entities[id].kind not in content.buildings or entities[id].hp <= 0:
			continue
		var weight := _distance(boss.pos, entities[id].pos) + (10000 if entities[id].kind == "command_post" else 0)
		if weight < best:
			best = weight
			target = id
	if target == -1 or boss.order_pos == entities[target].pos and (not boss.path.is_empty() or _distance_to_entity(boss.pos, entities[target]) <= 2):
		return
	var lot: Dictionary = entities[target]
	boss.job = "move"
	boss.order_pos = lot.pos
	boss.path = _route_until(boss.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, lot) <= 2)

## Varos the next rent day takes: buildings times the age's rate, less one
## building for every few Terrenos in the stockpile.
func rent_due(side: int) -> int:
	var rate := rent_rate(side)
	if rate == 0:
		return 0
	var owed := maxi(0, rented_buildings(side) - balance(side, "terrenos") / int(content.city.terrenos_per_building)) * rate
	return ceili(owed * _card_amount(side, "rent_percent", 100) / 100.0)

## Varos the next payday brings, 0 before the Godín age.
func payday_due(side: int) -> int:
	return _worker_count(side) * int(content.city.payday_varos) if age_index[side] >= int(content.city.payday_age) else 0

func _worker_count(side: int) -> int:
	var count := 0
	for entity in entities.values():
		if entity.side == side and entity.kind == "worker" and entity.hp > 0:
			count += 1
	for rider in metro_riders:
		if rider.entity.side == side and rider.entity.kind == "worker":
			count += 1
	return count

func _tick_city() -> void:
	if ticks_to_payday() == int(content.city.clock_ticks):
		for side in _sides():
			if age_index[side] >= int(content.city.payday_age):
				_add_balance(side, "varos", payday_due(side))
				_add_balance(side, "comida", _worker_count(side) * _card_amount(side, "payday_food", 0))
	if ticks_to_rent() == int(content.city.clock_ticks):
		for side in _sides():
			var due := rent_due(side)
			rent_late[side] = due > balance(side, "varos")
			_add_balance(side, "varos", -mini(due, balance(side, "varos")))

func card_age(card_id: String) -> String:
	return str(content.ages.cards[card_id].age) if content.ages.cards.has(card_id) else ""

func cards_for(age_id: String) -> Array:
	return content.ages.cards.keys().filter(func(id: String) -> bool: return content.ages.cards[id].age == age_id)

func _card_amount(side: int, effect: String, fallback: int) -> int:
	for card_id in age_cards[side]:
		if content.ages.cards[card_id].effects.has(effect):
			return int(content.ages.cards[card_id].effects[effect])
	return fallback

func tech_costs(side: int, tech_id: String) -> Dictionary:
	var costs: Dictionary = content.techs[tech_id].costs.duplicate()
	var percent := _card_amount(side, "tech_cost_percent", 100)
	for resource_id in costs:
		costs[resource_id] = ceili(int(costs[resource_id]) * percent / 100.0)
	return costs

func train_ticks(side: int, role: String) -> int:
	return int(content.units[role].train_ticks) * _card_amount(side, "train_percent", 100) / 100

func _steps_now(entity: Dictionary) -> bool:
	# A loaded bicitaxi rides at half speed: that is when to catch it.
	var interval := int(content.units[entity.kind].move_ticks) * (2 if entity.carry > 0 else 1) if entity.kind == RAIDER_KIND else int(content.factions[factions[entity.side]].move_ticks)
	if entity.kind != RAIDER_KIND and rush_ticks_left() > 0 and is_avenue(entity.pos):
		interval *= int(content.city.rush_slowdown)
	elif march_ticks_left() > 0 and entity.kind not in [RAIDER_KIND, "melee"] and is_avenue(entity.pos):
		interval *= int(content.city.rush_slowdown)
	var percent := _card_amount(entity.side, "move_percent", 100)
	if event_on("obra_eterna"):
		percent = percent * int(content.events.obra_speed) / 100
	if percent == 100:
		return tick_number % interval == 0
	return tick_number * percent / (interval * 100) > (tick_number - 1) * percent / (interval * 100)

func _shot_misses(attacker: Dictionary) -> bool:
	# No dice: the same shot misses on every device and in every replay.
	var every := _card_amount(attacker.side, "miss_every", 0)
	return every > 0 and (tick_number / int(content.units[attacker.kind].cooldown_ticks) + int(attacker.id)) % every == 0

func _metro_open(side: int) -> bool:
	return age_index[side] >= int(content.city.metro_age) or not _twist("rush_hour").is_empty()

func metro_exit(station: Vector2i) -> Vector2i:
	return metro_stations[(metro_stations.find(station) + 1) % metro_stations.size()]

func _board_metro(id: int) -> void:
	if not entities.has(id) or entities[id].hp <= 0 or entities[id].job != "metro":
		return
	var rider: Dictionary = entities[id]
	rider.path.clear()
	rider.blocked_ticks = 0
	metro_riders.append({"entity": rider, "arrival": tick_number + int(content.city.metro_ticks), "exit": metro_exit(rider.order_pos)})
	entities.erase(id)

func _tick_metro_arrivals() -> void:
	if metro_riders.is_empty():
		return
	var waiting: Array[Dictionary] = []
	for rider in metro_riders:
		var tile := _metro_door(rider.exit) if int(rider.arrival) <= tick_number else NO_TILE
		if tile == NO_TILE:
			waiting.append(rider)
			continue
		var person: Dictionary = rider.entity
		person.pos = tile
		person.order_pos = tile
		person.job = "idle"
		entities[person.id] = person
	if waiting.size() == metro_riders.size():
		return
	metro_riders = waiting
	# Saves list people by id, so the live order has to match after a ride.
	entities.sort()

func _metro_door(station: Vector2i) -> Vector2i:
	for radius in range(1, 5):
		for x in range(station.x - radius, station.x + radius + 1):
			for y in range(station.y - radius, station.y + radius + 1):
				var tile := Vector2i(x, y)
				if _distance(tile, station) == radius and _walkable(tile) and _unit_at(tile) == -1:
					return tile
	return NO_TILE

func hold_unlock_tick() -> int:
	# Guided lessons teach the hold itself, so they open the center at once.
	if not mission_id.is_empty():
		return int(mission_definition.center_opens)
	return maxi(0, int(content.objectives.hold_unlock_ticks[ai_difficulty]) - head_start)

func _tick_district() -> void:
	var present := {HUMAN: false, COMPUTER: false}
	for e in entities.values():
		if e.hp > 0 and e.kind in COMBAT_KINDS and _in_district(e.pos):
			present[_team(e.side)] = true
	if tick_number < hold_unlock_tick():
		district_state = "locked"
		district_side = -1
		district_progress = 0
		return
	if gates_shut():
		# The referee keeps the time: nobody could come in to stop a hold.
		district_state = "match_day"
		return
	if present[HUMAN] and present[COMPUTER]:
		# Both inside: nobody gains, nobody loses.
		district_state = "contested"
		return
	var owner: int = HUMAN if present[HUMAN] else COMPUTER if present[COMPUTER] else -1
	if owner == -1 or district_side not in [-1, owner]:
		# Left alone, or in the other club's hands: the hold runs out, faster than it was won.
		district_progress = maxi(0, district_progress - int(content.objectives.district_drain))
		if district_progress > 0:
			district_state = "draining"
			return
		district_side = -1
		if owner == -1:
			district_state = "neutral"
			return
	district_side = owner
	district_state = "human_hold" if owner == HUMAN else "computer_hold"
	# With both crowds watching, the time of whoever holds the roundabout counts double.
	for beat in 2 if event_on("emos_punks") else 1:
		district_progress += 1
		if district_progress >= int(content.objectives.district_varos_ticks) and district_progress % int(content.objectives.district_varos_every) == 0:
			_add_balance(owner, "varos", 1)
		if district_progress >= int(content.objectives.district_hold_ticks):
			break
	if district_progress >= int(content.objectives.district_hold_ticks):
		_finish("win" if owner == HUMAN else "loss", "district")

## Whose block this is: buildings within reach, counted for each team. The team that is ahead by
## enough gets the block. Returns the side with the most buildings in that team, or -1.
func value_side(tile: Vector2i) -> int:
	var counts := {}
	var teams := [0, 0]
	for entity in entities.values():
		if entity.kind in content.buildings and entity.complete and entity.hp > 0 and _distance(entity.pos, tile) <= int(content.city.value_radius):
			counts[entity.side] = int(counts.get(entity.side, 0)) + 1
			teams[_team(entity.side)] += 1
	if absi(teams[0] - teams[1]) < int(content.city.value_lead):
		return -1
	var ahead := 0 if teams[0] > teams[1] else 1
	var best := -1
	for side in _sides():
		if _team(side) == ahead and counts.has(side) and (best == -1 or counts[side] > counts[best]):
			best = side
	return best

func _tick_value() -> void:
	if tick_number % 10 != 0:
		return
	for lot in lots:
		if lot.building != -1:
			continue
		var side := value_side(lot.pos)
		if side != -1 and lot.claim_side in [-1, side]:
			lot.claim_side = side
			lot.claim += 10
			if lot.claim >= int(content.city.value_ticks):
				_claim_lot(lot, side)
		elif lot.claim_side != -1:
			lot.claim -= 10
			if lot.claim <= 0:
				lot.claim = 0
				lot.claim_side = -1

func _tick_wonder() -> void:
	for side in [HUMAN, COMPUTER]:
		var id := _find(side, "wonder")
		wonder_progress[side] = wonder_progress[side] + 1 if id != -1 and entities[id].hp > 0 and entities[id].complete and not wonder_built_this_tick.has(id) else 0
	var goal := int(content.objectives.wonder_hold_ticks)
	if wonder_progress[HUMAN] >= goal and wonder_progress[COMPUTER] >= goal:
		_finish("draw", "simultaneous_wonders")
	elif wonder_progress[HUMAN] >= goal:
		_finish("win", "wonder")
	elif wonder_progress[COMPUTER] >= goal:
		_finish("loss", "wonder")

func _entity_state(e: Dictionary) -> Dictionary:
	return {"id": e.id, "side": e.side, "kind": e.kind, "pos": [e.pos.x, e.pos.y],
		"hp": e.hp, "complete": e.complete, "progress": e.progress, "carry": e.carry,
		"carry_resource": e.carry_resource, "source_resource": e.source_resource,
		"job": e.job, "target_id": e.target_id, "cooldown": e.cooldown,
		"trick_wait": e.trick_wait, "stun": e.stun,
		"blocked_ticks": e.blocked_ticks, "order_pos": [e.order_pos.x, e.order_pos.y], "rally": [e.rally.x, e.rally.y],
		"path": e.path.map(func(p: Vector2i) -> Array: return [p.x, p.y]), "queue": e.queue.duplicate(true)}

func snapshot() -> Dictionary:
	var list: Array = []
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		list.append(_entity_state(entities[id]))
	var balances: Array = []
	var source_states: Array = []
	var field_states: Array = []
	var discovered_source_states: Array = []
	for source in map_sites:
		discovered_source_states.append({"pos": [source.pos.x, source.pos.y], "resource_id": source.resource_id,
			"amount": source.amount, "refresh_remaining": source.refresh_remaining, "refreshes_left": source.refreshes_left})
	for side in _sides():
		var side_balances := {}
		var side_sources := {}
		for resource_id in RESOURCE_IDS:
			side_balances[resource_id] = balance(side, resource_id)
			var source: Dictionary = resource_sources[side][resource_id]
			side_sources[resource_id] = {"amount": source.amount,
				"refresh_remaining": source.refresh_remaining, "refreshes_left": source.refreshes_left}
		balances.append(side_balances)
		source_states.append(side_sources)
		var side_fields: Array = []
		for field in food_fields[side]:
			side_fields.append({"pos": [field.pos.x, field.pos.y], "amount": field.amount, "progress": field.progress})
		field_states.append(side_fields)
	var state := {"tick": tick_number, "result": result, "terminal_tick": terminal_tick,
		"result_reason": result_reason, "district_side": district_side,
		"district_progress": district_progress, "district_state": district_state,
		"state_schema_version": STATE_SCHEMA_VERSION, "content_version": content.content_id, "map_id": map_id,
		"content_hash": content_hash, "rng_state": rng_state, "initial_seed": initial_seed,
		"factions": _sides().map(func(side: int) -> String: return factions[side]),
		"balances": balances, "resource_sources": source_states, "food_fields": field_states, "field_renewal": _sides().map(func(side: int) -> bool: return field_renewal[side]), "map_sites": discovered_source_states,
		"age_index": _sides().map(func(side: int) -> int: return age_index[side]),
		"researched": _sides().map(func(side: int) -> Array: return researched[side].duplicate()),
		"age_cards": _sides().map(func(side: int) -> Array: return age_cards[side].duplicate()),
		"rent_late": _sides().map(func(side: int) -> bool: return rent_late[side]), "city_busy": city_busy,
		"dollars": _sides().map(func(side: int) -> int: return dollars[side]), "mole_lit": _sides().map(func(side: int) -> int: return mole_lit[side]),
		"events": events_on, "lots": lots.map(func(lot: Dictionary) -> Dictionary: return {"building": lot.building, "claim": lot.claim, "claim_side": lot.claim_side}),
		"metro_riders": metro_riders.map(func(rider: Dictionary) -> Dictionary: return {"entity": _entity_state(rider.entity), "arrival": rider.arrival, "exit": [rider.exit.x, rider.exit.y]}),
		"entities": list, "projectiles": projectiles.map(func(p: Dictionary) -> Dictionary: return {"target_id": p.target_id, "tile": [p.tile.x, p.tile.y], "origin": [p.origin.x, p.origin.y], "damage": p.damage, "launch": p.launch, "arrival": p.arrival}),
		"explored": _sides().map(func(side: int) -> Array: return _explored_points(side)),
		"last_seen": _sides().map(func(side: int) -> Array: return _sorted_sight_memory(side)),
		"next_id": next_id, "next_command": next_command, "ai_next_role": ai_next_role,
		"ai_enabled": ai_enabled, "ai_difficulty": ai_difficulty, "ai_opening": ai_opening,
		"ai_plan": ai_plan, "ai_stall_reason": ai_stall_reason,
		"ai_rejections": ai_rejections, "ai_last_rejection": ai_last_rejection}
	if team_mode:
		state["team_mode"] = true
		state["team_ai_state"] = [team_ai_state[ALLY].duplicate(true), team_ai_state[SECOND_OPPONENT].duplicate(true)]
	if map_id in RulesContent.EXPANSION_MAP_IDS:
		var expansion_states: Array = []
		for side in _sides():
			var side_expansion := {}
			for resource_id in RESOURCE_IDS:
				var source: Dictionary = expansion_sources[side][resource_id]
				side_expansion[resource_id] = {"amount": source.amount,
					"refresh_remaining": source.refresh_remaining, "refreshes_left": source.refreshes_left}
			expansion_states.append(side_expansion)
		state["expansion_sources"] = expansion_states
	if moment:
		state["moment"] = true
	if not mission_id.is_empty():
		state["mission_id"] = mission_id
		state["mission_hash"] = mission_hash
		state["mission_steps"] = mission_steps.duplicate()
		state["mission_result"] = mission_result
		state["mission_boss"] = mission_boss
	if objective_id != "la_roma":
		state["objective_id"] = objective_id
	if objective_id == "wonder":
		state["wonder_progress"] = wonder_progress.duplicate()
	return state

func state_hash() -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(JSON.stringify(snapshot()).to_utf8_buffer())
	return hash.finish().hex_encode()

func _add_entity(side: int, kind: String, pos: Vector2i) -> int:
	assert(kind in content.units or kind in content.buildings, "Unknown content ID: " + kind)
	var id := next_id
	next_id += 1
	entities[id] = {"id": id, "side": side, "kind": kind, "pos": pos, "hp": _starting_health(side, kind),
		"complete": true, "progress": 0, "carry": 0, "carry_resource": "", "source_resource": "",
		"job": "idle", "path": [],
		"target_id": -1, "cooldown": 0, "trick_wait": 0, "stun": 0, "queue": [], "blocked_ticks": 0, "order_pos": pos, "rally": NO_TILE}
	if kind in content.buildings:
		_occupy_building(pos)
	return id

func _occupy_building(at: Vector2i) -> void:
	move_route_cache.clear()
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
		var tile: Vector2i = at + offset
		building_tiles[tile] = int(building_tiles.get(tile, 0)) + 1

func _release_building(at: Vector2i) -> void:
	move_route_cache.clear()
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
		var tile: Vector2i = at + offset
		var remaining := int(building_tiles.get(tile, 0)) - 1
		if remaining > 0:
			building_tiles[tile] = remaining
		else:
			building_tiles.erase(tile)

func rebuild_navigation() -> void:
	move_route_cache.clear()
	sight_cache.clear()
	observer_sight.clear()
	visibility_counts.clear()
	visible_tiles.clear()
	for side in _sides():
		visibility_counts[side] = {}
		visible_tiles[side] = {}
	building_tiles.clear()
	for lot in lots:
		_occupy_building(lot.pos)
	for e in entities.values():
		if e.kind in content.buildings and e.hp > 0:
			_occupy_building(e.pos)
	_refresh_visibility()

func _find(side: int, kind: String) -> int:
	for id in entities:
		if entities[id].side == side and entities[id].kind == kind and entities[id].hp > 0:
			return id
	return -1

func _tick_sources() -> void:
	for side in _sides():
		for resource_id in RESOURCE_IDS:
			var sites: Array = [resource_sources[side][resource_id]]
			if expansion_sources[side].has(resource_id):
				sites.append(expansion_sources[side][resource_id])
			for source in sites:
				if source.amount > 0 or source.refreshes_left <= 0:
					continue
				if source.refresh_remaining <= 0:
					source.refresh_remaining = int(content.resources[resource_id].refresh_ticks)
				source.refresh_remaining -= 1
				if source.refresh_remaining <= 0:
					source.amount = int(content.resources[resource_id].refresh_amount)
					source.refreshes_left -= 1
	for source in map_sites:
		if source.amount > 0 or source.refreshes_left <= 0:
			continue
		if source.refresh_remaining <= 0:
			source.refresh_remaining = int(content.resources[source.resource_id].refresh_ticks)
		source.refresh_remaining -= 1
		if source.refresh_remaining <= 0:
			source.amount = int(content.resources[source.resource_id].refresh_amount)
			source.refreshes_left -= 1

func _resource_at(side: int, tile: Vector2i) -> String:
	for source in map_sites:
		if source.pos == tile:
			return source.resource_id
	var field := _field_at(side, tile)
	if not field.is_empty() and field.amount > 0:
		return "comida"
	for owner in _sides():
		for resource_id in RESOURCE_IDS:
			if resource_sources[owner][resource_id].pos == tile or expansion_sources[owner].has(resource_id) and expansion_sources[owner][resource_id].pos == tile:
				return resource_id
	return ""

func _is_map_site(tile: Vector2i) -> bool:
	for source in map_sites:
		if source.pos == tile:
			return true
	return false

func _source_for_tile(side: int, resource_id: String, tile: Vector2i) -> Dictionary:
	for source in map_sites:
		if source.resource_id == resource_id and source.pos == tile:
			return source
	if resource_id == "comida":
		var field := _field_at(side, tile)
		if not field.is_empty():
			return field
	for owner in _sides():
		if expansion_sources[owner].has(resource_id) and expansion_sources[owner][resource_id].pos == tile:
			return expansion_sources[owner][resource_id]
		if resource_sources[owner][resource_id].pos == tile:
			return resource_sources[owner][resource_id]
	return resource_sources[side][resource_id]

func _field_at(side: int, tile: Vector2i) -> Dictionary:
	for field in food_fields[side]:
		if field.pos == tile:
			return field
	return {}

func _ordered_source(entity: Dictionary) -> Dictionary:
	return _source_for_tile(entity.side, entity.source_resource, entity.order_pos)

func _dropoff_for(side: int, resource_id: String, from: Vector2i) -> Dictionary:
	var best_id := -1
	var best_route: Array[Vector2i] = []
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		var building: Dictionary = entities[id]
		if building.side != side or building.hp <= 0 or not building.complete:
			continue
		var valid: bool = building.kind in ["command_post", "registry"] if resource_id == "terrenos" else building.kind in ["command_post", "depot"]
		if not valid:
			continue
		var route := _route_until(from, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, building) == 1)
		if route.is_empty() and _distance_to_entity(from, building) != 1:
			continue
		if best_id == -1 or route.size() < best_route.size():
			best_id = id
			best_route = route
	return {"id": best_id, "route": best_route}

func _begin_delivery(e: Dictionary) -> void:
	if e.carry <= 0 or e.carry_resource not in RESOURCE_IDS:
		e.job = "idle"
		return
	var destination := _dropoff_for(e.side, e.carry_resource, e.pos)
	if destination.id == -1:
		e.job = "idle"
		e.path = []
		return
	e.target_id = int(destination.id)
	e.path = destination.route
	e.job = "deliver"

func _tick_gather(e: Dictionary) -> void:
	var resource_id: String = e.source_resource
	if resource_id not in RESOURCE_IDS:
		e.job = "idle"
		return
	var source: Dictionary = _ordered_source(e)
	if _distance(e.pos, source.pos) != 1:
		e.job = "idle"
	elif source.amount > 0 and e.carry < _carry_limit(e.side):
		if tick_number % int(content.factions[factions[e.side]].gather_ticks) == 0:
			source.amount -= 1
			e.carry += 1
			e.carry_resource = resource_id
	elif e.carry > 0:
		_begin_delivery(e)
	elif not _renew_field(e):
		e.job = "idle"

func renews_fields(side: int) -> bool:
	# The computer replants through _ai_plant_field, which keeps a reserve.
	return field_renewal[side] and not is_computer(side)

func _renew_field(e: Dictionary) -> bool:
	# The worker whose field ran out pays the usual price to plant it again.
	if not renews_fields(e.side) or e.source_resource != "comida":
		return false
	var field := _field_at(e.side, e.order_pos)
	if field.is_empty() or field.amount > 0:
		return false
	var needs_seed: bool = field.progress == FIELD_BUILD_TICKS
	if needs_seed and not _can_pay(e.side, FIELD_COST):
		return false
	var route := _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, field.pos) == 1)
	if route.is_empty() and _distance(e.pos, field.pos) != 1:
		return false
	if needs_seed:
		_pay(e.side, FIELD_COST)
		field.progress = 0
	e.path = route
	e.job = "plant"
	return true

func _tick_plant(e: Dictionary) -> void:
	var field := _field_at(e.side, e.order_pos)
	if field.is_empty():
		e.job = "idle"
		return
	if field.amount > 0:
		# Someone else finished planting it; there is food to pick.
		e.job = "gather"
		return
	if _distance(e.pos, field.pos) != 1:
		e.job = "idle"
		return
	field.progress += 1
	if field.progress >= FIELD_BUILD_TICKS:
		field.progress = FIELD_BUILD_TICKS
		field.amount = FIELD_YIELD
		e.job = "gather"
		if e.side == HUMAN:
			feedback = "Food field ready."

func _tick_deliver(e: Dictionary) -> void:
	var destination := _dropoff_for(e.side, e.carry_resource, e.pos)
	if destination.id == -1:
		e.job = "idle"
		e.path = []
		return
	if _distance_to_entity(e.pos, entities[destination.id]) != 1:
		e.path = destination.route
		e.target_id = int(destination.id)
		return
	_add_balance(e.side, e.carry_resource, e.carry)
	if e.carry_resource != "varos" and "street_exchange_i" in researched[e.side]:
		_add_balance(e.side, "varos", int(content.techs.street_exchange_i.effect.amount))
	e.carry = 0
	_resume_work(e)

func _resume_work(e: Dictionary) -> void:
	e.carry_resource = ""
	e.target_id = -1
	if e.kind == RAIDER_KIND:
		# Back to where the last haul came from, to look for another.
		e.path = _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, e.order_pos) <= 1)
		e.job = "steal"
	elif e.source_resource in RESOURCE_IDS and _ordered_source(e).amount > 0:
		var source: Dictionary = _ordered_source(e)
		e.path = _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, source.pos) == 1)
		e.job = "gather" if not e.path.is_empty() or _distance(e.pos, source.pos) == 1 else "idle"
	elif not _renew_field(e):
		e.path = []
		e.job = "idle"

func _nearest_enemy_worker(e: Dictionary, within: int) -> int:
	var best := -1
	var best_distance := within + 1
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		var other: Dictionary = entities[id]
		if other.kind != "worker" or other.hp <= 0 or not _is_enemy(e.side, other.side):
			continue
		var distance := _distance(e.pos, other.pos)
		if distance < best_distance and is_entity_visible(e.side, other):
			best = id
			best_distance = distance
	return best

func _track_prey(e: Dictionary) -> void:
	if e.target_id == -1:
		return
	if not entities.has(e.target_id) or entities[e.target_id].hp <= 0 or not is_entity_visible(e.side, entities[e.target_id]):
		# Ride on to where it was last seen, then look around.
		e.target_id = -1
		return
	var prey: Dictionary = entities[e.target_id]
	if _distance(e.pos, prey.pos) == 1:
		e.path.clear()
		e.blocked_ticks = 0
	elif not e.path.is_empty() and tick_number % 10 == 0 and _distance(e.path[-1], prey.pos) > 1:
		var route := _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, prey.pos) == 1)
		if not route.is_empty():
			e.path = route

func _tick_steal(e: Dictionary) -> void:
	if e.target_id == -1:
		e.target_id = _nearest_enemy_worker(e, PREY_TILES)
		if e.target_id == -1:
			e.job = "idle"
			return
	var prey: Dictionary = entities[e.target_id]
	if _distance(e.pos, prey.pos) != 1:
		e.path = _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, prey.pos) == 1)
		if e.path.is_empty():
			e.target_id = -1
			e.job = "idle"
		return
	if prey.carry <= 0:
		return
	var haul := mini(prey.carry, int(content.units[RAIDER_KIND].steal))
	prey.carry -= haul
	e.carry = haul
	e.carry_resource = prey.carry_resource
	e.order_pos = prey.pos
	if prey.carry == 0:
		if prey.job == "deliver":
			_resume_work(prey)
		else:
			prey.carry_resource = ""
	_begin_delivery(e)

func _most_hurt_ally(e: Dictionary, within: int) -> int:
	var best := -1
	var best_missing := 0
	var from: Vector2i = e.pos
	for id in entities:
		var other: Dictionary = entities[id]
		if absi(other.pos.x - from.x) + absi(other.pos.y - from.y) > within or id == e.id or other.hp <= 0 or other.kind not in content.units or _is_enemy(e.side, other.side):
			continue
		var missing: int = max_health(other) - int(other.hp)
		# Between two just as hurt, the lowest id.
		if missing > best_missing or missing == best_missing and missing > 0 and id < best:
			best = id
			best_missing = missing
	return best

func _tick_heal(e: Dictionary) -> bool:
	var rule: Dictionary = content.units[SUPPORT_KIND]
	var patient := _most_hurt_ally(e, int(rule.range))
	if patient == -1:
		return false
	if e.cooldown == 0:
		var other: Dictionary = entities[patient]
		other.hp = mini(max_health(other), int(other.hp) + int(rule.heal))
		e.cooldown = int(rule.cooldown_ticks)
	return true

func _seek_patient(e: Dictionary) -> void:
	var patient := _most_hurt_ally(e, PREY_TILES + 2)
	if patient == -1:
		return
	var reach := int(content.units[SUPPORT_KIND].range)
	var route := _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, entities[patient].pos) <= reach, true)
	if not route.is_empty():
		e.path = route
		e.order_pos = route[-1]
		e.job = "move"

func _tick_build(e: Dictionary) -> void:
	if not entities.has(e.target_id):
		e.job = "idle"
		return
	var building: Dictionary = entities[e.target_id]
	if building.complete:
		e.job = "idle"
		return
	if _distance_to_entity(e.pos, building) != 1:
		e.job = "idle"
		return
	if building.kind == "wonder":
		if wonder_built_this_tick.has(building.id):
			return
		wonder_built_this_tick[building.id] = true
		building.progress += 1
	else:
		building.progress += _construction_rate(e.side)
		if factions[e.side] == OAXAQUENOS:
			# Tequio: the second pair of hands adds one more, the third two more, and so on.
			building.progress += int(hands.get(building.id, 0)) * int(content.verbs.tequio.bonus)
		hands[building.id] = int(hands.get(building.id, 0)) + 1
	if building.progress >= int(content.buildings[building.kind].build_ticks):
		building.complete = true
		building.progress = int(content.buildings[building.kind].build_ticks)
		e.job = "idle"
		if e.side == HUMAN:
			feedback = "%s complete." % building.kind.replace("_", " ").capitalize()

func _tick_repair(e: Dictionary) -> void:
	if not entities.has(e.target_id):
		e.job = "idle"
		return
	var building: Dictionary = entities[e.target_id]
	if building.hp <= 0 or building.side != e.side or not building.complete or _distance_to_entity(e.pos, building) != 1:
		e.job = "idle"
		return
	var maximum := _starting_health(e.side, building.kind)
	if building.hp >= maximum or balance(e.side, "materiales") <= 0:
		e.job = "idle"
		return
	if tick_number % 5 == 0:
		_add_balance(e.side, "materiales", -1)
		building.hp = mini(maximum, building.hp + 2 * _construction_rate(e.side))

func _tick_production(e: Dictionary) -> void:
	if not e.complete or e.queue.is_empty():
		return
	var order: Dictionary = e.queue[0]
	if order.remaining > 0:
		if rent_late[e.side] and tick_number % 2 == 1:
			return
		order.remaining -= 1
		return
	match order.kind:
		"unit":
			if _population_alive(e.side) >= _population_cap(e.side):
				return
			for tile in _spawn_tiles(e.pos):
				if _walkable(tile) and _unit_at(tile) == -1:
					var recruit := _add_entity(e.side, order.role, tile)
					if e.rally != NO_TILE:
						_follow_rally(entities[recruit], e.rally)
					e.queue.pop_front()
					return
		"tech":
			if order.role not in researched[e.side]:
				researched[e.side].append(order.role)
				researched[e.side].sort()
			e.queue.pop_front()
		"age":
			if age_index[e.side] + 1 < content.ages.order.size() and content.ages.order[age_index[e.side] + 1] == card_age(order.role):
				age_index[e.side] += 1
				age_cards[e.side].append(order.role)
				if age_index[e.side] >= int(content.city.payday_age):
					city_busy = true
			e.queue.pop_front()

func _spawn_tiles(at: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for step in SPAWN_STEPS:
		tiles.append(at + step)
	return tiles

func _follow_rally(e: Dictionary, at: Vector2i) -> void:
	# Part of the building's standing order, so nothing new enters the log.
	var resource_id := _resource_at(e.side, at)
	if e.kind == "worker" and not resource_id.is_empty() and (not _is_map_site(at) or is_explored(e.side, at)):
		e.source_resource = resource_id
		e.order_pos = at
		if int(_source_for_tile(e.side, resource_id, at).amount) > 0:
			var work_route := _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, at) == 1)
			if not work_route.is_empty() or _distance(e.pos, at) == 1:
				e.path = work_route
				e.job = "gather"
				return
		elif _renew_field(e):
			return
	var destination := _free_move_destination(e, at) if can_stand(e, at) else NO_TILE
	var route: Array[Vector2i] = _route_until(e.pos, func(tile: Vector2i) -> bool: return tile == destination, true, e.side) if destination != NO_TILE \
		else _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance(tile, at) <= 2, true, e.side)
	if not route.is_empty():
		e.path = route
		e.order_pos = route[-1]
		e.job = "move"

func _tick_attack(e: Dictionary, damages: Dictionary) -> void:
	if not entities.has(e.target_id) or entities[e.target_id].hp <= 0:
		e.job = "idle"
		return
	var target: Dictionary = entities[e.target_id]
	if not is_entity_visible(e.side, target):
		e.job = "idle"
		e.path.clear()
		if e.side == HUMAN:
			feedback = "Target lost from sight. Scout before attacking again."
		return
	if _distance_to_entity(e.pos, target) > unit_range(e.kind):
		e.path = _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, target) <= unit_range(e.kind))
		if e.path.is_empty():
			e.job = "idle"
		return
	if in_truce(e.pos) or in_truce(target.pos):
		return
	if e.cooldown == 0 and _shot_misses(e):
		e.cooldown = _attack_ticks(e)
	elif e.cooldown == 0:
		var damage := _attack_damage(e, target)
		var travel := int(content.units[e.kind].projectile_ticks)
		if travel > 0:
			projectiles.append({"target_id": e.target_id, "tile": target.pos, "origin": e.pos, "damage": damage, "launch": tick_number, "arrival": tick_number + travel})
		else:
			damages[e.target_id] = int(damages.get(e.target_id, 0)) + damage
		e.cooldown = _attack_ticks(e)

func _tick_auto_attack(e: Dictionary, damages: Dictionary) -> bool:
	if e.kind not in COMBAT_KINDS or in_truce(e.pos):
		return false
	var target_id := -1
	# The lowest id within reach. Far away is the cheapest no, so it is asked first: this runs for everybody, every tick.
	var reach := unit_range(e.kind)
	var from: Vector2i = e.pos
	var units_only: bool = e.job == "idle"
	for id in entities:
		if target_id != -1 and id > target_id:
			continue
		var target: Dictionary = entities[id]
		# A building covers one more tile each way than its corner.
		if absi(target.pos.x - from.x) + absi(target.pos.y - from.y) > reach + 2 or target.hp <= 0 or not _is_enemy(e.side, target.side):
			continue
		# Idle fighters answer units only; tearing down a building takes an order.
		if units_only and target.kind in content.buildings:
			continue
		if _distance_to_entity(from, target) <= reach and is_entity_visible(e.side, target) and not in_truce(target.pos):
			target_id = id
	if target_id == -1:
		return false
	var old_job: String = e.job
	var old_target: int = e.target_id
	e.target_id = target_id
	_tick_attack(e, damages)
	e.target_id = old_target
	e.job = old_job
	return true

func _guard_nearby(e: Dictionary) -> void:
	# An idle fighter answers a threat it can see close by. It stays put inside
	# the center district, where leaving would give up the hold.
	if _in_district(e.pos):
		return
	var target := _nearest_enemy_unit(e, GUARD_TILES)
	if target == -1:
		return
	var reach := unit_range(e.kind)
	var route := _route_until(e.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, entities[target]) <= reach)
	if not route.is_empty():
		e.path = route
		e.job = "attack"
		e.target_id = target

func _nearest_enemy_unit(e: Dictionary, within: int) -> int:
	var best := -1
	var best_distance := within + 1
	for id in entities:
		var other: Dictionary = entities[id]
		var distance := _distance(e.pos, other.pos)
		if distance > best_distance or distance == best_distance and (best == -1 or id > best):
			continue
		if other.hp > 0 and other.kind in content.units and _is_enemy(e.side, other.side) and not in_truce(other.pos) and is_entity_visible(e.side, other):
			best = id
			best_distance = distance
	return best

func _attack_damage(attacker: Dictionary, target: Dictionary) -> int:
	var rule: Dictionary = content.units[attacker.kind]
	var armor := int(content.buildings[target.kind].armor) + _card_amount(target.side, "building_armor", 0) if target.kind in content.buildings else int(content.units[target.kind].armor)
	var bonus_key := "structure" if target.kind in content.buildings else str(target.kind)
	if target.kind in content.units and factions[target.side] == POBLANOS and _covered_by_talavera(target):
		armor += int(content.verbs.talavera.damage_cut)
	if target.kind in content.units and event_on("obra_eterna"):
		armor += int(content.events.obra_armor)
	var damage := maxi(1, _unit_damage(attacker.side, attacker.kind) + int(rule.bonuses.get(bonus_key, 0)) - armor)
	if march_ticks_left() > 0 and attacker.kind == "melee":
		return damage * int(_twist("march").get("damage_percent", content.events.marcha_damage)) / 100
	if attacker.kind == "ranged" and event_on("se_fue_la_luz"):
		return maxi(1, damage * int(content.events.luz_damage) / 100)
	return damage

## Someone in a Junta: not moving, not hitting, not working.
func is_stunned(entity: Dictionary) -> bool:
	return entity.stun > STUN_REST_TICKS

func _attack_ticks(e: Dictionary) -> int:
	var ticks := int(content.units[e.kind].cooldown_ticks)
	if factions[e.side] == VERACRUZANOS and _in_own_noise(e):
		ticks -= int(content.verbs.bocina.cooldown_cut)
	return maxi(1, ticks)

## How far a Bocina is heard right now. It gets louder the longer it stands: `progress`
## keeps counting after the building is done.
func bocina_radius(speaker: Dictionary) -> int:
	var rule: Dictionary = content.verbs.bocina
	if not speaker.complete:
		return 0
	return mini(int(rule.max_radius), int(rule.radius) + (int(speaker.progress) - int(content.buildings.bocina.build_ticks)) / int(rule.grow_ticks))

func _in_own_noise(e: Dictionary) -> bool:
	if event_on("se_fue_la_luz"):
		return false
	for other in entities.values():
		if other.kind == "bocina" and other.side == e.side and other.hp > 0 and other.complete and _distance_to_entity(e.pos, other) <= bocina_radius(other):
			return true
	return false

func _covered_by_talavera(e: Dictionary) -> bool:
	for other in entities.values():
		if other.kind == "talavera" and other.side == e.side and other.hp > 0 and other.complete and _distance_to_entity(e.pos, other) <= int(content.verbs.talavera.radius):
			return true
	return false

func _count_kind(side: int, kind: String) -> int:
	var count := 0
	for entity in entities.values():
		if entity.side == side and entity.kind == kind and entity.hp > 0:
			count += 1
	return count

func _posts_connected() -> bool:
	var home := _find(HUMAN, "command_post")
	var away := _find(COMPUTER, "command_post")
	if home == -1 or away == -1:
		return true
	for tile in _perimeter(entities[home].pos):
		if _walkable(tile):
			return not _route_until(tile, func(at: Vector2i) -> bool: return _distance_to_entity(at, entities[away]) == 1).is_empty()
	return false

## Varos one dollar costs or pays right now. The same wave for everybody, all match long.
func dollar_rate(steps_ahead: int = 0) -> int:
	var rates: Array = content.verbs.dollars.rates
	return int(rates[(tick_number / int(content.verbs.dollars.step_ticks) + steps_ahead) % rates.size()])

func ticks_to_next_rate() -> int:
	return int(content.verbs.dollars.step_ticks) - tick_number % int(content.verbs.dollars.step_ticks)

## Ticks until the mole is ready, 0 when nothing is on the stove.
func mole_cooking_left(side: int) -> int:
	return maxi(0, mole_lit[side] + int(content.verbs.mole.cook_ticks) - tick_number) if mole_lit[side] > 0 else 0

## Ticks of served mole left.
func mole_buff_left(side: int) -> int:
	if mole_lit[side] == 0 or mole_cooking_left(side) > 0:
		return 0
	return maxi(0, mole_lit[side] + int(content.verbs.mole.cook_ticks) + int(content.verbs.mole.buff_ticks) - tick_number)

func _tick_verbs() -> void:
	for entity in entities.values():
		if entity.kind == "bocina" and entity.complete:
			entity.progress = maxi(int(content.buildings.bocina.build_ticks), int(entity.progress)) + (1 if bocina_radius(entity) < int(content.verbs.bocina.max_radius) else 0)
	for side in _sides():
		if mole_lit[side] == 0 or mole_cooking_left(side) > 0:
			continue
		if mole_buff_left(side) == 0:
			mole_lit[side] = 0
		elif tick_number % int(content.verbs.mole.heal_ticks) == 0:
			for entity in entities.values():
				if entity.side == side and entity.kind in content.units and entity.hp > 0:
					entity.hp = mini(max_health(entity), int(entity.hp) + 1)

func lot_at(tile: Vector2i) -> Dictionary:
	for lot in lots:
		if _contains(lot.pos, tile):
			return lot
	return {}

func _trick_in_reach(entity: Dictionary, tile: Vector2i) -> bool:
	match entity.kind:
		"ranged": return _distance(tile, entity.order_pos) <= int(content.tricks.ranged.range)
		"armored":
			var lot := lot_at(entity.order_pos)
			return not lot.is_empty() and tile == lot.valet
		"siege": return entities.has(entity.target_id) and _distance_to_entity(tile, entities[entity.target_id]) <= int(content.tricks.siege.range)
	return tile == entity.order_pos

func _issue_trick(side: int, actor: Dictionary, target: Variant) -> Dictionary:
	if not content.tricks.has(actor.kind) or not target is Vector2i or target.x < 0 or target.y < 0 or target.x >= map_width or target.y >= map_height:
		return {"ok": false, "reason": "trick_unavailable"}
	var rule: Dictionary = content.tricks[actor.kind]
	if actor.id == mission_boss:
		return {"ok": false, "reason": "trick_unavailable"}
	if not _age_allows(side, rule.min_age):
		return {"ok": false, "reason": "age_required"}
	if actor.trick_wait > 0:
		return {"ok": false, "reason": "trick_resting"}
	if balance(side, "varos") < int(rule.varos):
		return {"ok": false, "reason": "insufficient_stockpile"}
	var target_id := -1
	match actor.kind:
		"ranged":
			if not is_visible(side, target):
				return {"ok": false, "reason": "target_not_visible"}
		"melee":
			if not is_avenue(target) or _in_district(target) or not _walkable(target) or _unit_at(target) not in [-1, actor.id]:
				return {"ok": false, "reason": "avenue_required"}
		"armored":
			var lot := lot_at(target)
			if lot.is_empty() or lot.building != -1:
				return {"ok": false, "reason": "neutral_building_required"}
			if _unit_at(lot.valet) not in [-1, actor.id] and is_visible(side, lot.valet):
				return {"ok": false, "reason": "valet_taken"}
		"siege":
			target_id = entity_at(target)
			if target_id == -1 or not _is_enemy(side, entities[target_id].side) or entities[target_id].kind not in CONVERTIBLE_KINDS or not entities[target_id].complete:
				return {"ok": false, "reason": "enemy_building_required"}
			if not is_entity_visible(side, entities[target_id]):
				return {"ok": false, "reason": "target_not_visible"}
	var before := {"order_pos": actor.order_pos, "target_id": actor.target_id}
	actor.order_pos = target
	actor.target_id = target_id
	var route := _route_until(actor.pos, func(tile: Vector2i) -> bool: return _trick_in_reach(actor, tile))
	if route.is_empty() and not _trick_in_reach(actor, actor.pos):
		actor.merge(before, true)
		return {"ok": false, "reason": "target_unreachable"}
	actor.path = route
	actor.job = "trick"
	return {"ok": true, "reason": rule.id}

func _drop_trick(e: Dictionary) -> void:
	e.job = "idle"
	e.progress = 0
	e.target_id = -1

func _tick_trick(e: Dictionary) -> void:
	var rule: Dictionary = content.tricks[e.kind]
	if not _trick_in_reach(e, e.pos):
		e.path = _direct_route(e)
		if e.path.is_empty():
			_drop_trick(e)
		return
	match e.kind:
		"ranged":
			for other in entities.values():
				if other.hp > 0 and other.kind in content.units and _is_enemy(e.side, other.side) and other.stun == 0 and other.id != mission_boss and _distance(other.pos, e.order_pos) <= int(rule.radius) and not in_truce(other.pos):
					other.stun = int(rule.ticks) + STUN_REST_TICKS
					if other.job == "trick":
						_drop_trick(other)
			e.trick_wait = int(rule.cooldown_ticks)
			_drop_trick(e)
		"melee":
			if e.progress == 0:
				e.trick_wait = int(rule.cooldown_ticks)
			e.progress += 1
			if e.progress > int(rule.ticks):
				_drop_trick(e)
		"armored":
			var lot := lot_at(e.order_pos)
			if lot.building != -1 or balance(e.side, "varos") < int(rule.varos):
				_drop_trick(e)
				return
			e.progress += 1
			if e.progress >= int(rule.ticks):
				_add_balance(e.side, "varos", -int(rule.varos))
				_claim_lot(lot, e.side)
				e.trick_wait = int(rule.cooldown_ticks)
				_drop_trick(e)
		"siege":
			var building: Dictionary = entities[e.target_id]
			if building.hp <= 0 or not _is_enemy(e.side, building.side) or not is_entity_visible(e.side, building) or balance(e.side, "varos") < int(rule.varos):
				_drop_trick(e)
				return
			e.progress += 1
			if e.progress >= int(rule.ticks):
				_add_balance(e.side, "varos", -int(rule.varos))
				_convert_building(building, e.side)
				e.trick_wait = int(rule.cooldown_ticks)
				_drop_trick(e)

func _claim_lot(lot: Dictionary, side: int) -> void:
	lot.building = _add_entity(side, "housing", lot.pos)
	lot.claim = 0
	lot.claim_side = -1

func _convert_building(building: Dictionary, side: int) -> void:
	var before := _starting_health(building.side, building.kind)
	building.side = side
	building.hp = clampi(int(building.hp) * _starting_health(side, building.kind) / before, 1, _starting_health(side, building.kind))
	building.queue.clear()
	building.rally = NO_TILE
	last_seen[side].erase(building.id)

func _find_plantones() -> void:
	plantones.clear()
	for entity in entities.values():
		if entity.job == "trick" and entity.kind == "melee" and entity.progress > 0 and entity.hp > 0:
			plantones.append({"side": entity.side, "pos": entity.pos})

## Whether a rival's planton holds this piece of avenue against `side`.
func _crowded(side: int, tile: Vector2i) -> bool:
	for planton in plantones:
		if _is_enemy(side, planton.side) and _distance(tile, planton.pos) <= int(content.tricks.melee.radius) and is_avenue(tile) and not _in_district(tile):
			return true
	return false

func _held_by_planton(entity: Dictionary) -> bool:
	# The order stands: go around if there is a way, otherwise wait for the street to open.
	if entity.kind == RAIDER_KIND or not _crowded(entity.side, entity.path[0]) or _crowded(entity.side, entity.pos):
		return false
	if tick_number % 6 == 0:
		detour_side = entity.side
		var around := _direct_route(entity)
		detour_side = -1
		if not around.is_empty():
			entity.path = around
			return false
	return true

func _ai_profile() -> Dictionary:
	return content.ai.levels[ai_difficulty]

func _ai_target_side(side: int) -> int:
	var target := HUMAN
	match side:
		ALLY: target = COMPUTER
		SECOND_OPPONENT: target = ALLY
		HUMAN: target = COMPUTER
	if team_mode and _find(target, "command_post") == -1:
		# That one is out of the match. Their friend is not.
		for other in _sides():
			if _team(other) == _team(target) and other != target:
				return other
	return target

func _ai_attack(side: int, id: int, target: int) -> bool:
	# Someone boxed in, or a target nobody can stand next to, is not worth an order.
	var reach := unit_range(entities[id].kind)
	if shut_out(entities[id].pos, entities[target].pos):
		return false
	if _distance_to_entity(entities[id].pos, entities[target]) > reach and _route_until(entities[id].pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, entities[target]) <= reach).is_empty():
		return false
	return issue(side, "attack", id, target).ok

func _load_team_ai(side: int) -> void:
	var state: Dictionary = team_ai_state[side]
	ai_next_role = state.next_role
	ai_opening = state.opening
	ai_plan = state.plan
	ai_stall_reason = state.stall_reason
	ai_rejections = state.rejections
	ai_last_rejection = state.last_rejection

func _save_team_ai(side: int) -> void:
	team_ai_state[side] = {"next_role": ai_next_role, "opening": ai_opening, "plan": ai_plan,
		"stall_reason": ai_stall_reason, "rejections": ai_rejections, "last_rejection": ai_last_rejection}

func _ai_observed_enemies(side: int = COMPUTER) -> Array[Dictionary]:
	var observed: Array[Dictionary] = []
	for id in _visible_enemy_ids(side):
		var e: Dictionary = entities[id]
		observed.append({"id": id, "kind": e.kind, "pos": e.pos, "hp": e.hp})
	return observed

func _ai_counter_role(observed: Array[Dictionary], side: int = COMPUTER) -> String:
	if not _ai_profile().counter:
		return ""
	for enemy in observed:
		match enemy.kind:
			"siege": return "melee"
			"armored": return "ranged"
			"ranged":
				if age_index[side] >= 1:
					return "armored"
			"melee": return "ranged"
	return ""

func _ai_goal(observed: Array[Dictionary] = [], side: int = COMPUTER) -> Dictionary:
	var profile := _ai_profile()
	var workers := 0
	for entity in entities.values():
		if entity.side == side and entity.hp > 0 and entity.kind == "worker":
			workers += 1
	if workers + _count_queued_role(side, "worker") < int(profile.workers) and _population_used(side) < _population_cap(side):
		return {"kind": "train", "id": "worker", "costs": _costs(side, "worker")}
	var opening_buildings := ["housing", "depot", "barracks"] if ai_opening == 1 else ["depot", "housing", "barracks"]
	for building_kind in opening_buildings:
		var building_id := _find(side, building_kind)
		if building_id == -1:
			return {"kind": "build", "id": building_kind, "costs": _costs(side, building_kind)}
		if not entities[building_id].complete:
			return {"kind": "wait", "id": building_id, "costs": {}}
	var barracks_id := _find(side, "barracks")
	if barracks_id != -1 and entities[barracks_id].complete and _count_fighters(side) + _queued_fighters(side) < 2:
		if _population_used(side) >= _population_cap(side) and _population_cap(side) < int(content.population.max_cap):
			return {"kind": "build", "id": "housing", "costs": _costs(side, "housing")}
		var role := _ai_counter_role(observed, side)
		if role.is_empty():
			role = ai_next_role
		return {"kind": "train", "id": role, "costs": _costs(side, role)}
	var helper := _ai_helper_role(side)
	if not helper.is_empty() and barracks_id != -1 and entities[barracks_id].complete and _population_used(side) < _population_cap(side):
		return {"kind": "train", "id": helper, "costs": _costs(side, helper)}
	if age_index[side] == 0 and not _queued(side, "age", "universitaria"):
		return {"kind": "advance", "id": _ai_card(side, "universitaria"), "costs": content.ages.transitions.universitaria.costs}
	if age_index[side] >= 1:
		var registry_id := _find(side, "registry")
		if registry_id == -1:
			return {"kind": "build", "id": "registry", "costs": _costs(side, "registry")}
		if not entities[registry_id].complete:
			return {"kind": "wait", "id": registry_id, "costs": {}}
	if age_index[side] >= 1 and "carry_capacity_i" not in researched[side] and not _queued(side, "tech", "carry_capacity_i"):
		return {"kind": "research", "id": "carry_capacity_i", "costs": tech_costs(side, "carry_capacity_i")}
	for faction_tech in ["cooperative_build_i", "street_exchange_i"]:
		if content.techs[faction_tech].requires_faction == factions[side] and faction_tech not in researched[side] and not _queued(side, "tech", faction_tech):
			return {"kind": "research", "id": faction_tech, "costs": tech_costs(side, faction_tech)}
	if age_index[side] == 1 and "carry_capacity_i" not in researched[side]:
		return {"kind": "hold", "id": "carry_capacity_i", "costs": {}}
	if age_index[side] == 1 and not _queued(side, "age", "godin"):
		return {"kind": "advance", "id": _ai_card(side, "godin"), "costs": content.ages.transitions.godin.costs}
	if objective_id == "wonder" and age_index[side] >= 2:
		var wonder_id := _find(side, "wonder")
		if wonder_id == -1:
			return {"kind": "build", "id": "wonder", "costs": _costs(side, "wonder")}
		if not entities[wonder_id].complete:
			return {"kind": "wait", "id": wonder_id, "costs": {}}
	if age_index[side] >= 2 and "construction_rate_i" not in researched[side] and not _queued(side, "tech", "construction_rate_i"):
		return {"kind": "research", "id": "construction_rate_i", "costs": tech_costs(side, "construction_rate_i")}
	if age_index[side] == 2 and "construction_rate_i" not in researched[side]:
		return {"kind": "hold", "id": "construction_rate_i", "costs": {}}
	if age_index[side] == 2 and not _queued(side, "age", "gentrificacion"):
		return {"kind": "advance", "id": _ai_card(side, "gentrificacion"), "costs": content.ages.transitions.gentrificacion.costs}
	if age_index[side] >= 3 and "combat_training_i" not in researched[side] and not _queued(side, "tech", "combat_training_i"):
		return {"kind": "research", "id": "combat_training_i", "costs": tech_costs(side, "combat_training_i")}
	if barracks_id != -1 and entities[barracks_id].complete and _count_fighters(side) + _queued_fighters(side) < int(profile.army_cap):
		if _population_used(side) >= _population_cap(side) and _population_cap(side) < int(content.population.max_cap):
			return {"kind": "build", "id": "housing", "costs": _costs(side, "housing")}
		var role := _ai_counter_role(observed, side)
		if role.is_empty():
			role = "siege" if age_index[side] >= 2 and _find(side, "siege") == -1 and _count_queued_role(side, "siege") == 0 else "armored" if age_index[side] >= 1 and _find(side, "armored") == -1 and _count_queued_role(side, "armored") == 0 else ai_next_role
		return {"kind": "train", "id": role, "costs": _costs(side, role)}
	return {}

func _ai_card(side: int, age_id: String) -> String:
	match age_id:
		"universitaria":
			# Half the openings study, the other half party.
			return "aguas_locas" if ai_opening == 1 else "fotocopias"
		"godin":
			return "horas_extra" if _count_fighters(side) < 3 else "vales"
	return "renta_congelada" if rented_buildings(side) >= 5 else "caseta"

func _ai_affords(side: int, costs: Dictionary) -> bool:
	# With rent day close, spend only what is left after the rent.
	return _can_pay(side, costs) and (ticks_to_rent() > int(content.city.ai_rent_notice) or int(costs.get("varos", 0)) == 0 or balance(side, "varos") - int(costs.varos) >= rent_due(side))

func _ai_rent_reserve(side: int) -> int:
	return rent_due(side) if ticks_to_rent() <= int(content.city.ai_rent_notice) else 0

func _ai_helper_role(side: int) -> String:
	# One Barista behind the crew, and one Bicitaxista to live off the rival.
	if age_index[side] < 1:
		return ""
	var fighters := _count_fighters(side)
	if fighters >= 2 and _find(side, SUPPORT_KIND) == -1 and _count_queued_role(side, SUPPORT_KIND) == 0:
		return SUPPORT_KIND
	if fighters >= 3 and rival_tick() >= int(_ai_profile().steal_tick) and _find(side, RAIDER_KIND) == -1 and _count_queued_role(side, RAIDER_KIND) == 0:
		return RAIDER_KIND
	return ""

func _ai_ride(side: int) -> void:
	var id := _find(side, RAIDER_KIND)
	if id == -1 or mission_definition.get("tutorial", false) or rival_tick() < int(_ai_profile().steal_tick) or entities[id].job != "idle":
		return
	var prey := _nearest_enemy_worker(entities[id], 7)
	if prey != -1:
		issue(side, "steal", id, prey)
		return
	var stall := _team_start_point("varos", _ai_target_side(side))
	if _distance(entities[id].pos, stall) > 3:
		_ai_issue_move(side, id, stall)

func _ai_brew(side: int) -> void:
	# The Barista keeps close to whoever is out working.
	var id := _find(side, SUPPORT_KIND)
	if id == -1:
		return
	var lead := -1
	var ids: Array = entities.keys()
	ids.sort()
	for other in ids:
		if entities[other].side != side or entities[other].hp <= 0 or entities[other].kind not in COMBAT_KINDS:
			continue
		if lead == -1 or entities[lead].job == "idle" and entities[other].job != "idle":
			lead = other
	if lead != -1 and _distance(entities[id].pos, entities[lead].pos) > 3 and (entities[id].job != "move" or _distance(entities[id].order_pos, entities[lead].pos) > 3):
		_ai_issue_move(side, id, entities[lead].pos)

## The four club verbs and the four street tricks, from the rival's side. Everything is
## checked before the order goes out, so a rival never gives one the rules refuse.
func _ai_verbs(side: int, observed: Array[Dictionary], goal: Dictionary) -> void:
	if mission_definition.get("tutorial", false) or not _age_allows(side, content.verbs.age):
		return
	var post := _find(side, "command_post")
	if post == -1:
		return
	match factions[side]:
		REGIOS: _ai_exchange(side, post, goal)
		POBLANOS:
			var fight_near := rival_tick() >= int(_ai_profile().district_tick) - int(content.verbs.mole.cook_ticks) or observed.any(func(enemy: Dictionary) -> bool: return enemy.kind in COMBAT_KINDS)
			if mole_lit[side] == 0 and fight_near and _count_fighters(side) >= 2 and _ai_affords(side, content.verbs.mole.costs):
				issue(side, "mole", post, "")
			_ai_club_building(side, "talavera", _team_start_point("barracks_positions", side))
		VERACRUZANOS:
			var home: Vector2i = entities[post].pos
			var lo := _point(content.map.district_min)
			var hi := _point(content.map.district_max)
			_ai_club_building(side, "bocina", Vector2i(lo.x - 4 if home.x < lo.x else hi.x + 3, lo.y - 4 if home.y < lo.y else hi.y + 3))
	_ai_tricks(side, observed.map(func(enemy: Dictionary) -> Dictionary: return entities[enemy.id]))

func _ai_exchange(side: int, post: int, goal: Dictionary) -> void:
	var bank: Dictionary = content.verbs.dollars
	var rate := dollar_rate()
	var needed := int(goal.get("costs", {}).get("varos", 0)) + _ai_rent_reserve(side)
	if dollars[side] > 0 and (rate == bank.rates.max() or balance(side, "varos") < needed and rate >= 5):
		issue(side, "exchange", post, "convert")
	elif rate == bank.rates.min() and dollars[side] + int(bank.lot) <= int(bank.max) and balance(side, "varos") >= needed + rate * int(bank.lot):
		issue(side, "exchange", post, "bank")

func _ai_club_building(side: int, kind: String, near: Vector2i) -> void:
	var standing := _find(side, kind)
	var hand := -1
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		var worker: Dictionary = entities[id]
		if worker.side != side or worker.kind != "worker" or worker.hp <= 0:
			continue
		if standing != -1 and worker.job in ["build", "assist"] and worker.target_id == standing:
			return
		if worker.job in ["idle", "gather"] and worker.carry == 0 and (hand == -1 or _distance(worker.pos, near) < _distance(entities[hand].pos, near)):
			hand = id
	if hand == -1:
		return
	if standing != -1:
		if not entities[standing].complete and not _route_until(entities[hand].pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, entities[standing]) == 1).is_empty():
			issue(side, "assist", hand, standing)
		return
	if not _ai_affords(side, content.buildings[kind].costs):
		return
	for radius in range(0, 7):
		for y in range(near.y - radius, near.y + radius + 1):
			for x in range(near.x - radius, near.x + radius + 1):
				var at := Vector2i(x, y)
				if _distance(at, near) != radius or not _clear_footprint(at, side):
					continue
				pending_footprint = at
				var open := _posts_connected()
				pending_footprint = NO_TILE
				if open and _ai_try_build(side, kind, hand, at):
					return

func _ai_tricks(side: int, observed: Array) -> void:
	var people := observed.filter(func(enemy: Dictionary) -> bool: return enemy.kind in content.units and enemy.id != mission_boss)
	var fighters := people.filter(func(enemy: Dictionary) -> bool: return enemy.kind in COMBAT_KINDS)
	var marching := false
	var spending := false
	for entity in entities.values():
		if entity.side == side and entity.job == "trick":
			marching = marching or entity.kind == "melee"
			spending = spending or entity.kind in ["armored", "siege"]
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		var unit: Dictionary = entities[id]
		if unit.side != side or not content.tricks.has(unit.kind) or unit.id == mission_boss or unit.trick_wait > 0 or unit.job == "trick" or is_stunned(unit) or not _age_allows(side, content.tricks[unit.kind].min_age):
			continue
		var rule: Dictionary = content.tricks[unit.kind]
		match unit.kind:
			"ranged":
				# Worth a meeting when at least two people would have to attend. The easy rival never calls one.
				if not _ai_profile().counter:
					continue
				var best := NO_TILE
				var most := 1
				for enemy in people:
					if _distance(unit.pos, enemy.pos) > int(rule.range) or not is_visible(side, enemy.pos):
						continue
					var caught := people.filter(func(other: Dictionary) -> bool: return other.stun == 0 and _distance(other.pos, enemy.pos) <= int(rule.radius)).size()
					if caught > most:
						most = caught
						best = enemy.pos
				if best != NO_TILE:
					issue(side, "trick", id, best)
			"melee":
				if not _ai_profile().counter or marching or _count_fighters(side) < 3:
					continue
				if fighters.any(func(enemy: Dictionary) -> bool: return _distance(enemy.pos, unit.pos) < 4) or not fighters.any(func(enemy: Dictionary) -> bool: return _distance(enemy.pos, unit.pos) <= 9):
					continue
				for offset in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(-2, 0), Vector2i(0, -2), Vector2i(2, 0), Vector2i(0, 2)]:
					var at: Vector2i = unit.pos + offset
					if is_avenue(at) and not _in_district(at) and _walkable(at) and _unit_at(at) in [-1, id] and (at == unit.pos or _has_route(unit.pos, at)):
						marching = issue(side, "trick", id, at).ok
						break
			"armored":
				if spending or unit.job != "idle" or balance(side, "varos") < int(rule.varos) + _ai_rent_reserve(side) or _population_cap(side) >= int(content.population.max_cap):
					continue
				var post: Vector2i = entities[_find(side, "command_post")].pos
				var pick := {}
				for lot in lots:
					if lot.building != -1 or not _nearer_to_home(side, lot.pos) or _unit_at(lot.valet) not in [-1, id] or not _has_route(unit.pos, lot.valet):
						continue
					if pick.is_empty() or _distance(post, lot.pos) < _distance(post, pick.pos):
						pick = lot
				if not pick.is_empty():
					spending = issue(side, "trick", id, pick.pos).ok
			"siege":
				if not _ai_profile().counter or spending or balance(side, "varos") < int(rule.varos) + _ai_rent_reserve(side) or fighters.any(func(enemy: Dictionary) -> bool: return _distance(enemy.pos, unit.pos) <= 5):
					continue
				for enemy in observed:
					if enemy.kind in CONVERTIBLE_KINDS and enemy.complete and _distance_to_entity(unit.pos, enemy) <= int(rule.range) and entity_at(enemy.pos) == enemy.id:
						spending = issue(side, "trick", id, enemy.pos).ok
						break

func _has_route(from: Vector2i, to: Vector2i) -> bool:
	return from == to or not _route_until(from, func(tile: Vector2i) -> bool: return tile == to).is_empty()

func _nearer_to_home(side: int, tile: Vector2i) -> bool:
	var own := 9999
	var other := 9999
	for rival in _sides():
		var away := _distance(tile, _team_start_point("command_posts", rival))
		if _is_enemy(side, rival):
			other = mini(other, away)
		else:
			own = mini(own, away)
	return own <= other

func _count_fighters(side: int) -> int:
	var count := 0
	for entity in entities.values():
		if entity.side == side and entity.hp > 0 and entity.kind in COMBAT_KINDS and entity.id != mission_boss:
			count += 1
	return count

func _queued_fighters(side: int) -> int:
	var count := 0
	for role in COMBAT_KINDS:
		count += _count_queued_role(side, role)
	return count

func _count_queued_role(side: int, role: String) -> int:
	var count := 0
	for entity in entities.values():
		if entity.side == side and entity.kind in content.buildings:
			for order in entity.queue:
				if order.kind == "unit" and order.role == role:
					count += 1
	return count

func _ai_shortage(costs: Dictionary, side: int = COMPUTER) -> String:
	var resource_id := "varos"
	var shortage := -1
	for id in RESOURCE_IDS:
		var reserve := _ai_rent_reserve(side) if id == "varos" else 0
		var missing: int = maxi(0, int(costs.get(id, 0)) + reserve - balance(side, id))
		if missing > shortage:
			shortage = missing
			resource_id = id
	return resource_id

func _ai_build(kind: String, side: int = COMPUTER) -> bool:
	var worker_ids: Array = []
	for id in entities:
		if entities[id].side == side and entities[id].kind == "worker" and entities[id].hp > 0 and entities[id].job not in ["build", "repair"]:
			worker_ids.append(id)
	if worker_ids.is_empty():
		return false
	var preferred := _team_start_point("barracks_positions", side)
	if kind == "barracks":
		for worker_id in worker_ids:
			if _ai_try_build(side, kind, worker_id, preferred):
				return true
	var post_id := _find(side, "command_post")
	if post_id == -1:
		return false
	var post: Dictionary = entities[post_id]
	if kind == "housing" and _ai_build_by_lot(side, worker_ids, post.pos):
		return true
	for radius in range(1, 15):
		for y in range(1, map_height - 1):
			for x in range(1, map_width - 1):
				var at := Vector2i(x, y)
				if _distance(at, post.pos) != radius or not _clear_footprint(at, side):
					continue
				for worker_id in worker_ids:
					if _ai_try_build(side, kind, worker_id, at):
						return true
	return false

## Once the base stands, new rooms go up next to an empty building: enough of them and it is ours.
func _ai_build_by_lot(side: int, worker_ids: Array, home: Vector2i) -> bool:
	if not _ai_profile().counter or rented_buildings(side) < 4 or _count_fighters(side) < 2:
		return false
	var wanted := lots.filter(func(lot: Dictionary) -> bool: return lot.building == -1 and is_explored(side, lot.pos) and _nearer_to_home(side, lot.pos) and value_side(lot.pos) == -1)
	wanted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _distance(a.pos, home) < _distance(b.pos, home))
	if wanted.is_empty():
		return false
	var lot: Dictionary = wanted[0]
	var tries := 0
	for radius in range(3, int(content.city.value_radius) + 1):
		for y in range(maxi(1, lot.pos.y - radius), mini(map_height - 1, lot.pos.y + radius + 1)):
			for x in range(maxi(1, lot.pos.x - radius), mini(map_width - 1, lot.pos.x + radius + 1)):
				var at := Vector2i(x, y)
				if _distance(at, lot.pos) != radius or is_avenue(at) or not is_explored(side, at) or not _clear_footprint(at, side):
					continue
				if _ai_try_build(side, "housing", worker_ids[0], at):
					return true
				tries += 1
				if tries >= 6:
					return false
	return false

func _ai_try_build(side: int, kind: String, worker_id: int, at: Vector2i) -> bool:
	# Candidate search is speculative. Check the future footprint and worker
	# approach before issuing a command so failed probes do not interrupt work.
	if not _clear_footprint(at, side):
		return false
	pending_footprint = at
	var routes_open := _build_preserves_worker_routes(side)
	var worker: Dictionary = entities[worker_id]
	var route := _route_until(worker.pos, func(tile: Vector2i) -> bool: return _distance_to_footprint(tile, at) == 1)
	if routes_open:
		routes_open = _ai_sites_stay_reachable(side)
	pending_footprint = Vector2i(-1, -1)
	if not routes_open or route.is_empty() and _distance_to_footprint(worker.pos, at) != 1:
		return false
	return issue(side, "build", worker_id, {"kind": kind, "pos": at}).ok

func _ai_sites_stay_reachable(side: int) -> bool:
	# Every worker must still reach every starter site around the new footprint.
	for other in entities.values():
		if other.side != side or other.kind != "worker" or other.hp <= 0 or gates_shut() and pitch.has(other.pos):
			continue
		for resource_id in RESOURCE_IDS:
			var site: Vector2i = resource_sources[side][resource_id].pos
			if _distance(other.pos, site) != 1 and _route_until(other.pos, func(tile: Vector2i) -> bool: return _distance(tile, site) == 1).is_empty():
				return false
	return true

func _ai_issue_waypoint(actor_id: int, preferred: Vector2i, side: int = COMPUTER) -> bool:
	if shut_out(entities[actor_id].pos, preferred):
		return false
	if _ai_take_metro(side, actor_id, preferred):
		return true
	for offset in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN,
		Vector2i(-2, 0), Vector2i(0, -2), Vector2i(2, 0), Vector2i(0, 2)]:
		var at: Vector2i = preferred + offset
		if _walkable(at) and not shut_out(entities[actor_id].pos, at) and issue(side, "attack_move", actor_id, at).ok:
			return true
	return false

func _ai_take_metro(side: int, actor_id: int, goal: Vector2i) -> bool:
	# Only when the ride clearly beats walking.
	if not _metro_open(side):
		return false
	var from: Vector2i = entities[actor_id].pos
	for station in metro_stations:
		if _distance(from, station) + _distance(metro_exit(station), goal) + 12 < _distance(from, goal):
			return issue(side, "metro", actor_id, station).ok
	return false

func _ai_scout_expansion(side: int = COMPUTER) -> void:
	if map_id not in RulesContent.EXPANSION_MAP_IDS:
		return
	var scout_id := _find(side, RAIDER_KIND)
	if scout_id == -1 or entities[scout_id].job != "idle":
		return
	# These geometric waypoints are map knowledge, not hidden enemy or source
	# state. Workers may use an expansion only after normal sight explores it.
	var waypoints: Array = {"la_roma_medium": [Vector2i(38, 30), Vector2i(35, 18), Vector2i(27, 27)],
		"insurgentes": [Vector2i(56, 17), Vector2i(40, 18), Vector2i(38, 38)],
		"estadio": [Vector2i(56, 16), Vector2i(41, 19), Vector2i(41, 38)],
		"castillo": [Vector2i(54, 27), Vector2i(39, 21), Vector2i(41, 38)],
		"xochimilco": [Vector2i(56, 11), Vector2i(42, 18), Vector2i(41, 37)]}.get(map_id, [Vector2i(62, 68), Vector2i(69, 55), Vector2i(47, 47)])
	for waypoint in waypoints:
		if not is_explored(side, waypoint):
			for offset in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
				var at: Vector2i = waypoint + offset
				if _walkable(at) and issue(side, "move", scout_id, at).ok:
					ai_plan = "scout"
					return
			return

func _ai_source(side: int, resource_id: String) -> Dictionary:
	var starter: Dictionary = resource_sources[side][resource_id]
	if starter.amount > 0:
		return starter
	if map_id in RulesContent.EXPANSION_MAP_IDS and expansion_sources[side].has(resource_id):
		var expansion: Dictionary = expansion_sources[side][resource_id]
		if expansion.amount > 0 and is_explored(side, expansion.pos):
			return expansion
	for source in map_sites:
		if source.resource_id == resource_id and source.amount > 0 and is_explored(side, source.pos):
			return source
	if resource_id == "comida":
		for field in food_fields[side]:
			if field.amount > 0:
				return field
	return {}

func _ai_plant_field(side: int) -> bool:
	# Spend on a field only after authored food has exhausted its refreshes.
	# Preserve a reserve for the current age, army and drop-off plan.
	if resource_sources[side].comida.refreshes_left > 0 or balance(side, "comida") >= 16:
		return false
	if balance(side, "materiales") < 16 or balance(side, "varos") < 10:
		return false
	for worker in entities.values():
		if worker.side == side and worker.kind == "worker" and worker.job == "plant":
			return false
	var workers: Array = entities.keys()
	workers.sort()
	var post_id := _find(side, "command_post")
	if post_id == -1:
		return false
	var home: Vector2i = entities[post_id].pos
	for id in workers:
		var worker: Dictionary = entities[id]
		if worker.side != side or worker.kind != "worker" or worker.hp <= 0 or worker.carry > 0 or worker.job not in ["idle", "gather"]:
			continue
		for field in food_fields[side]:
			if field.amount == 0 and (not _route_until(worker.pos, func(tile: Vector2i) -> bool: return _distance(tile, field.pos) == 1, true).is_empty() or _distance(worker.pos, field.pos) == 1) and issue(side, "plant", id, field.pos).ok:
				return true
		for radius in range(3, 9):
			for x in range(home.x - radius, home.x + radius + 1):
				for y in range(home.y - radius, home.y + radius + 1):
					var at := Vector2i(x, y)
					if _distance(at, home) == radius and _walkable(at) and _unit_at(at) == -1 and not _in_district(at):
						var route := _route_until(worker.pos, func(tile: Vector2i) -> bool: return _distance(tile, at) == 1, true)
						if route.is_empty() and _distance(worker.pos, at) != 1:
							continue
						source_tiles[at] = true
						var routes_open := _build_preserves_worker_routes(side)
						source_tiles.erase(at)
						if routes_open and issue(side, "plant", id, at).ok:
							return true
	return false

func _ai_step(side: int = COMPUTER) -> void:
	var profile := _ai_profile()
	var observed := _ai_observed_enemies(side)
	var goal := _ai_goal(observed, side)
	ai_stall_reason = ""
	ai_plan = str(goal.get("kind", "hold"))
	_ai_scout_expansion(side)
	_ai_ride(side)
	_ai_brew(side)
	if _ai_source(side, "comida").is_empty() and _ai_plant_field(side):
		ai_plan = "plant_food"
	if not goal.is_empty() and _ai_affords(side, goal.costs):
		var actor_id := -1
		match goal.kind:
			"build":
				if not _ai_build(goal.id, side):
					ai_stall_reason = "building_site_unreachable"
			"wait":
				for id in entities:
					var worker: Dictionary = entities[id]
					if worker.side == side and worker.kind == "worker" and worker.hp > 0 and worker.carry == 0 and worker.job in ["idle", "gather"]:
						issue(side, "assist", id, goal.id)
			"train":
				actor_id = _find(side, "command_post" if goal.id == "worker" else "barracks")
				if actor_id != -1 and entities[actor_id].queue.size() < 3 and issue(side, "train", actor_id, goal.id).ok and goal.id in COMBAT_KINDS:
					ai_next_role = "ranged" if goal.id == "melee" else "melee"
			"research":
				actor_id = _find(side, "registry")
				if actor_id != -1:
					issue(side, "research", actor_id, goal.id)
			"advance":
				actor_id = _find(side, "command_post")
				if actor_id != -1:
					issue(side, "advance", actor_id, goal.id)
	goal = _ai_goal(observed, side)
	_ai_verbs(side, observed, goal)
	var resource_id: String = _ai_shortage(goal.costs, side) if not goal.is_empty() else str(RESOURCE_IDS[int(tick_number / int(profile.step_ticks)) % RESOURCE_IDS.size()])
	var needed_resource := resource_id
	var needed_missing := maxi(0, int(goal.costs.get(needed_resource, 0)) - balance(side, needed_resource)) if not goal.is_empty() else 0
	if _ai_source(side, resource_id).is_empty():
		if needed_missing > 0:
			ai_stall_reason = "waiting_for_resource_refresh" if resource_sources[side][resource_id].refreshes_left > 0 else "needed_resource_exhausted"
		for alternate in RESOURCE_IDS:
			if not _ai_source(side, alternate).is_empty():
				resource_id = alternate
				break
		if _ai_source(side, resource_id).is_empty():
			var can_refresh := false
			for candidate in RESOURCE_IDS:
				if resource_sources[side][candidate].refreshes_left > 0:
					can_refresh = true
			if ai_stall_reason.is_empty():
				ai_stall_reason = "waiting_for_resource_refresh" if can_refresh else "all_sources_exhausted"
	var ids: Array = entities.keys()
	ids.erase(mission_boss)
	# Whoever is in the middle of a trick finishes it.
	ids = ids.filter(func(id: int) -> bool: return entities[id].job != "trick")
	ids.sort()
	var assigned_to_needed := false
	for id in ids:
		var assigned_source: Dictionary = _ai_source(side, resource_id)
		if entities[id].side == side and entities[id].kind == "worker" and entities[id].hp > 0 and entities[id].source_resource == resource_id and entities[id].job in ["gather", "deliver"] and (map_id not in RulesContent.EXPANSION_MAP_IDS or not assigned_source.is_empty() and entities[id].order_pos == assigned_source.pos):
			assigned_to_needed = true
			break
	var reassigned := false
	for id in ids:
		if not entities.has(id):
			continue
		var worker: Dictionary = entities[id]
		if worker.side != side or worker.kind != "worker" or worker.hp <= 0:
			continue
		if worker.carry > 0:
			continue
		var source: Dictionary = _ai_source(side, resource_id)
		var may_reassign: bool = worker.job == "gather" and (worker.source_resource != resource_id or map_id in RulesContent.EXPANSION_MAP_IDS and not source.is_empty() and worker.order_pos != source.pos) and not assigned_to_needed and not reassigned and tick_number % 80 == 0
		if worker.job == "idle" or may_reassign:
			if not source.is_empty():
				if issue(side, "gather", id, source.pos).ok:
					assigned_to_needed = true
					reassigned = true
	if _ai_raid(side, ids):
		return
	var fighters := _count_fighters(side)
	# Copilco's narrow approach also serves the Terrenos source. Early Wonder
	# scouting can park fighters there and prevent workers from reaching Godín.
	if fighters > 0 and age_index[side] >= 1 and rival_tick() >= int(profile.scout_tick) and rival_tick() < int(profile.district_tick) and not (objective_id == "wonder" and map_id == "copilco"):
		var lookout := Vector2i(map_width / 2, map_height / 2) if team_mode else _point(content.map.district_max) + Vector2i(2, 2)
		# One fighter keeps watch by the center; the rest stay home until it is time.
		var watched := false
		for id in ids:
			if entities.has(id) and entities[id].side == side and entities[id].kind in COMBAT_KINDS and (_distance(entities[id].pos, lookout) <= 3 or entities[id].job == "attack_move"):
				watched = true
		for id in ids:
			if not watched and entities.has(id) and entities[id].side == side and entities[id].kind in COMBAT_KINDS and entities[id].job == "idle":
				if _ai_issue_waypoint(id, lookout, side):
					ai_plan = "scout"
				break
	var human_post := -1
	var human_district := -1
	var human_wonder := -1
	for enemy in observed:
		if enemy.kind == "command_post":
			human_post = enemy.id
		if objective_id == "wonder" and enemy.kind == "wonder":
			human_wonder = enemy.id
		if objective_id == "la_roma" and enemy.kind in COMBAT_KINDS and _in_district(enemy.pos):
			human_district = enemy.id
	var own_post := _find(side, "command_post")
	var own_wonder := _find(side, "wonder") if objective_id == "wonder" else -1
	var nearby_threat := -1
	if own_post != -1:
		for enemy in observed:
			if enemy.kind in COMBAT_KINDS and (_distance(enemy.pos, entities[own_post].pos) <= 6 or own_wonder != -1 and _distance(enemy.pos, entities[own_wonder].pos) <= 6):
				nearby_threat = enemy.id
				break
	# Everyone can read the Cibeles clock. A rival who means it does not wait to be told.
	var losing_center: bool = objective_id == "la_roma" and profile.counter and district_side != -1 and _is_enemy(side, district_side) and district_progress >= int(content.objectives.district_vision_ticks) / 2
	if not losing_center and (rival_tick() < int(profile.attack_tick if objective_id in ["conquest", "wonder"] else profile.district_tick) or age_index[side] < (2 if objective_id in ["conquest", "wonder"] else 1)):
		# The easy rival lets you hold the center until its own time comes.
		var early_target := human_district if human_district != -1 and profile.counter else nearby_threat
		if early_target != -1:
			for id in ids:
				if entities.has(id) and entities[id].side == side and entities[id].kind in COMBAT_KINDS and (entities[id].job != "attack" or entities[id].target_id != early_target):
					if _ai_attack(side, id, early_target):
						ai_plan = "defend"
		return
	for id in ids:
		if not entities.has(id) or entities[id].side != side or entities[id].kind not in COMBAT_KINDS:
			continue
		var unit: Dictionary = entities[id]
		var defense_target := human_district if human_district != -1 else nearby_threat
		if defense_target != -1:
			if unit.job != "attack" or unit.target_id != defense_target:
				if _ai_attack(side, id, defense_target):
					ai_plan = "defend"
		elif rival_tick() >= int(profile.attack_tick) and (not moment or tick_number >= RulesContent.MOMENT_PEACE) and (objective_id in ["conquest", "wonder"] or not _in_district(unit.pos) or _other_computer_fighter_in_district(id, side)):
			var attack_target := human_wonder if human_wonder != -1 else human_post
			if attack_target != -1:
				if unit.job != "attack" or unit.target_id != attack_target:
					if _ai_attack(side, id, attack_target):
						ai_plan = "conquest"
			elif unit.job in ["idle", "move"]:
				var search_pos := _team_start_point("command_posts", _ai_target_side(side))
				for memory in last_seen[side].values():
					if memory.kind == "command_post" and tick_number - int(memory.tick) <= int(profile.memory_ticks):
						search_pos = memory.pos
				var approach := search_pos + Vector2i(2, 2)
				if _distance(unit.pos, approach) > 2 and _ai_issue_waypoint(id, approach, side):
					ai_plan = "search"
		elif objective_id == "la_roma" and unit.job == "idle" and not _in_district(unit.pos):
			if _ai_issue_move(side, id, _point(content.map.ai_district_target)):
				ai_plan = "district"

func _ai_raid(side: int, ids: Array) -> bool:
	# One short early raid on the rival's Varos stall, so the first fight happens
	# while both sides are still small. The window follows from the content and
	# the map alone, which keeps saves and replays free of extra AI state.
	if mission_definition.get("tutorial", false):
		return false
	var profile := _ai_profile()
	var target := _team_start_point("varos", _ai_target_side(side))
	var home := _team_start_point("barracks_positions", side)
	var ends := int(profile.raid_tick) + int(profile.raid_ticks) + 3 * _distance(home, target)
	if rival_tick() < int(profile.raid_tick) or rival_tick() >= ends + 10 * int(profile.step_ticks):
		return false
	var raiders := 0
	for id in ids:
		if not entities.has(id) or entities[id].side != side or entities[id].kind not in COMBAT_KINDS:
			continue
		var unit: Dictionary = entities[id]
		if rival_tick() >= ends:
			if _distance(unit.pos, target) < _distance(unit.pos, home) and unit.job != "move":
				_ai_issue_move(side, id, home)
			continue
		if raiders >= int(profile.raid_size):
			break
		var prey := _nearest_enemy_unit(unit, 5)
		if prey != -1:
			if (unit.job != "attack" or unit.target_id != prey) and _ai_attack(side, id, prey):
				ai_plan = "raid"
		elif unit.job != "move" and _distance(unit.pos, target) > 2:
			# Plain movement: advancing would stop the raid to batter the post.
			if not _ai_issue_move(side, id, target):
				# Boxed in by its own column: someone else rides.
				continue
			ai_plan = "raid"
		raiders += 1
	return raiders > 0

func _ai_issue_move(side: int, actor_id: int, preferred: Vector2i) -> bool:
	if shut_out(entities[actor_id].pos, preferred):
		return false
	for offset in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(-2, 0), Vector2i(0, -2), Vector2i(2, 0), Vector2i(0, 2)]:
		var at: Vector2i = preferred + offset
		if _walkable(at) and _unit_at(at) == -1 and not _route_until(entities[actor_id].pos, func(tile: Vector2i) -> bool: return tile == at, true, side).is_empty():
			return issue(side, "move", actor_id, at).ok
	return false

func _other_computer_fighter_in_district(except_id: int, side: int = COMPUTER) -> bool:
	for id in entities:
		if id != except_id and entities[id].side == side and entities[id].hp > 0 and entities[id].kind in COMBAT_KINDS and _in_district(entities[id].pos):
			return true
	return false

func _count_units(side: int) -> int:
	var count := 0
	for e in entities.values():
		if e.side == side and e.kind in content.units:
			count += 1
	return count

func balance(side: int, resource_id: String) -> int:
	if resource_id == "varos":
		return int(stockpile[side])
	return int(other_stockpiles[side].get(resource_id, 0))

func _add_balance(side: int, resource_id: String, amount: int) -> void:
	if resource_id == "varos":
		stockpile[side] = int(stockpile[side]) + amount
	else:
		other_stockpiles[side][resource_id] = balance(side, resource_id) + amount

func _costs(side: int, kind: String) -> Dictionary:
	var rule: Dictionary = content.units[kind] if kind in content.units else content.buildings[kind]
	var costs: Dictionary = rule.costs.duplicate(true)
	if kind in COMBAT_KINDS:
		costs.varos = int(costs.varos) + int(content.factions[factions[side]].combat_cost_extra)
	return costs

func _can_pay(side: int, costs: Dictionary) -> bool:
	for resource_id in RESOURCE_IDS:
		if balance(side, resource_id) < int(costs.get(resource_id, 0)):
			return false
	return true

func _pay(side: int, costs: Dictionary) -> void:
	assert(_can_pay(side, costs))
	for resource_id in RESOURCE_IDS:
		_add_balance(side, resource_id, -int(costs.get(resource_id, 0)))

func _refund(side: int, costs: Dictionary, percent: int) -> void:
	for resource_id in RESOURCE_IDS:
		_add_balance(side, resource_id, int(costs.get(resource_id, 0)) * percent / 100)

func _order_costs(side: int, order: Dictionary) -> Dictionary:
	match order.kind:
		"unit": return _costs(side, order.role)
		"tech": return tech_costs(side, order.role)
		"age": return content.ages.transitions[card_age(order.role)].costs
	return {}

func _age_allows(side: int, age_id: String) -> bool:
	var needed: int = content.ages.order.find(age_id)
	return needed >= 0 and age_index[side] >= needed

func _has_buildings(side: int, building_ids: Array) -> bool:
	for kind in building_ids:
		var found := false
		for entity in entities.values():
			if entity.side == side and entity.kind == kind and entity.hp > 0 and entity.complete:
				found = true
				break
		if not found:
			return false
	return true

func _has_techs(side: int, tech_ids: Array) -> bool:
	for tech_id in tech_ids:
		if tech_id not in researched[side]:
			return false
	return true

func _queued(side: int, kind: String, role: String) -> bool:
	for entity in entities.values():
		if entity.side == side and entity.kind in content.buildings:
			for order in entity.queue:
				if order.kind == kind and (card_age(order.role) if kind == "age" else order.role) == role:
					return true
	return false

func _population_alive(side: int) -> int:
	var count := 0
	for entity in entities.values():
		if entity.side == side and entity.hp > 0 and entity.kind in content.units:
			count += 1
	for rider in metro_riders:
		if rider.entity.side == side:
			count += 1
	return count

func _population_used(side: int) -> int:
	var count := _population_alive(side)
	for entity in entities.values():
		if entity.side == side and entity.kind in content.buildings:
			for order in entity.queue:
				if order.kind == "unit":
					count += 1
	return count

func _population_cap(side: int) -> int:
	var cap: int = int(content.population.base_cap)
	for entity in entities.values():
		if entity.side == side and entity.kind == "housing" and entity.hp > 0 and entity.complete:
			var block := value_side(entity.pos)
			# Nobody rents a room in the other club's block at full price.
			cap += int(content.city.value_housing) if block != -1 and _is_enemy(side, block) else int(content.population.housing_bonus)
	return mini(cap, int(content.population.max_cap))

func _construction_rate(side: int) -> int:
	return 1 + (int(content.techs.construction_rate_i.effect.amount) if "construction_rate_i" in researched[side] else 0) + (int(content.techs.cooperative_build_i.effect.amount) if "cooperative_build_i" in researched[side] else 0)

func _unit_damage(side: int, kind: String) -> int:
	return int(content.units[kind].damage) + (int(content.techs.combat_training_i.effect.amount) if "combat_training_i" in researched[side] else 0) + (int(content.verbs.mole.damage) if mole_buff_left(side) > 0 else 0)

func _cost(side: int, kind: String) -> int:
	return int(_costs(side, kind).varos)

func _carry_limit(side: int) -> int:
	return int(content.factions[factions[side]].carry_limit) + (int(content.techs.carry_capacity_i.effect.amount) if "carry_capacity_i" in researched[side] else 0)

func _starting_health(side: int, kind: String) -> int:
	if kind in content.buildings:
		return int(content.buildings[kind].health) * int(content.factions[factions[side]].building_health_percent) / 100
	return int(content.units[kind].health)

func _finish(outcome: String, reason: String) -> void:
	if result != "":
		return
	result = outcome
	result_reason = reason
	terminal_tick = tick_number
	district_state = "terminal"
	feedback = ("Center held. Victory!" if outcome == "win" else "Center lost. Defeat.") if reason == "district" else "Victory!" if outcome == "win" else "Defeat." if outcome == "loss" else "Draw."

func _log_target(target: Variant) -> Variant:
	if target is Vector2i:
		return [target.x, target.y]
	if target is Dictionary and target.get("pos") is Vector2i:
		return {"kind": target.kind, "pos": [target.pos.x, target.pos.y]}
	return target

func _point(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))

func _whole_number(value: Variant) -> bool:
	return (value is int or value is float) and float(value) == float(int(value))

func _next_random() -> int:
	# A local, integer-only stream. No current skirmish rule draws from it.
	rng_state = int((int(rng_state) * 48271) % 2147483647)
	if rng_state == 0:
		rng_state = 1
	return rng_state

func _wall(tile: Vector2i) -> bool:
	return blocked_tiles.has(tile) or cliff_tiles.has(tile)

func is_visible(side: int, tile: Vector2i) -> bool:
	if visible_tiles[side].has(tile):
		return true
	return team_mode and visible_tiles[ALLY if side == HUMAN else HUMAN if side == ALLY else SECOND_OPPONENT if side == COMPUTER else COMPUTER].has(tile)

func is_entity_visible(side: int, entity: Dictionary) -> bool:
	# Everybody hears the Developer coming.
	if mission_boss != -1 and side == HUMAN and int(entity.get("id", -1)) == mission_boss:
		return true
	if entity.kind in content.buildings:
		for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
			if is_visible(side, entity.pos + offset):
				return true
		return false
	return is_visible(side, entity.pos)

func is_explored(side: int, tile: Vector2i) -> bool:
	if explored_tiles[side].has(tile):
		return true
	return team_mode and explored_tiles[ALLY if side == HUMAN else HUMAN if side == ALLY else SECOND_OPPONENT if side == COMPUTER else COMPUTER].has(tile)

func _watch_center(observer: int, side: int) -> void:
	if observer_sight.has(observer):
		return
	var plaza := (_point(content.map.district_min) + _point(content.map.district_max)) / 2
	var view: Dictionary = _sight_for(plaza, PLAZA_SIGHT)
	for tile in view:
		visibility_counts[side][tile] = int(visibility_counts[side].get(tile, 0)) + 1
		visible_tiles[side][tile] = true
		explored_tiles[side][tile] = true
	observer_sight[observer] = {"side": side, "pos": plaza, "radius": PLAZA_SIGHT, "sight": view}

func _refresh_visibility() -> void:
	var ids: Array = entities.keys()
	ids.sort()
	var live_observers: Dictionary = {}
	for id in ids:
		var observer: Dictionary = entities[id]
		if observer.hp <= 0:
			continue
		live_observers[id] = true
		var radius := int(content.units.bicitaxi.sight) if observer.kind == RAIDER_KIND else (7 if elevated_tiles.has(observer.pos) else 5)
		if observer.kind in content.buildings:
			radius = 6
		if observer_sight.has(id):
			var prior: Dictionary = observer_sight[id]
			if prior.pos == observer.pos and prior.radius == radius and prior.side == observer.side:
				continue
			_remove_observer_sight(prior)
		var side: int = observer.side
		var sight: Dictionary = _sight_for(observer.pos, radius)
		for tile in sight:
			visibility_counts[side][tile] = int(visibility_counts[side].get(tile, 0)) + 1
			visible_tiles[side][tile] = true
			explored_tiles[side][tile] = true
		observer_sight[id] = {"side": side, "pos": observer.pos, "radius": radius, "sight": sight}
	if objective_id == "la_roma" and district_side != -1 and district_progress >= int(content.objectives.district_vision_ticks):
		# From the top of the fountain you can see who is coming.
		live_observers[PLAZA_OBSERVER] = true
		if observer_sight.has(PLAZA_OBSERVER) and observer_sight[PLAZA_OBSERVER].side != district_side:
			_remove_observer_sight(observer_sight[PLAZA_OBSERVER])
			observer_sight.erase(PLAZA_OBSERVER)
		_watch_center(PLAZA_OBSERVER, district_side)
	if moment:
		# Half the city is filming it: both sides see the center from the first second.
		for side in _sides():
			live_observers[PLAZA_OBSERVER - 1 - side] = true
			_watch_center(PLAZA_OBSERVER - 1 - side, side)
	for id in observer_sight.keys():
		if not live_observers.has(id):
			_remove_observer_sight(observer_sight[id])
			observer_sight.erase(id)
	for side in _sides():
		for id in ids:
			var e: Dictionary = entities[id]
			if _is_enemy(side, e.side) and e.hp > 0 and is_entity_visible(side, e):
				last_seen[side][id] = {"pos": e.pos, "kind": e.kind, "tick": tick_number}

func _remove_observer_sight(prior: Dictionary) -> void:
	var side: int = prior.side
	for tile in prior.sight:
		var remaining := int(visibility_counts[side].get(tile, 0)) - 1
		if remaining <= 0:
			visibility_counts[side].erase(tile)
			visible_tiles[side].erase(tile)
		else:
			visibility_counts[side][tile] = remaining

func _visible_enemy_ids(side: int) -> Array:
	var observed: Array = []
	var ids: Array = entities.keys()
	ids.sort()
	for id in ids:
		var e: Dictionary = entities[id]
		if _is_enemy(side, e.side) and e.hp > 0 and is_entity_visible(side, e):
			observed.append(id)
	return observed

## Sight is a circle that covers about the ground of a diamond with this radius:
## (2r^2 + 2r + 1) / pi, rounded, in whole numbers so every device agrees.
static func sight_reach_squared(radius: int) -> int:
	return ((2 * radius * radius + 2 * radius + 1) * 100 + 157) / 314

func _sight_for(origin: Vector2i, radius: int) -> Dictionary:
	var key := Vector3i(origin.x, origin.y, radius)
	if sight_cache.has(key):
		return sight_cache[key]
	var reach := sight_reach_squared(radius)
	var points: Dictionary = {}
	for y in range(maxi(0, origin.y - radius), mini(map_height, origin.y + radius + 1)):
		for x in range(maxi(0, origin.x - radius), mini(map_width, origin.x + radius + 1)):
			var tile := Vector2i(x, y)
			if (tile - origin).length_squared() <= reach and _line_visible(origin, tile):
				points[tile] = true
	sight_cache[key] = points
	return points

func _line_visible(from: Vector2i, to: Vector2i) -> bool:
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	if steps == 0:
		return true
	for index in range(1, steps):
		var fraction := float(index) / float(steps)
		var tile := Vector2i(roundi(lerpf(from.x, to.x, fraction)), roundi(lerpf(from.y, to.y, fraction)))
		if _wall(tile) and not canal_tiles.has(tile) or (elevated_tiles.has(tile) and not elevated_tiles.has(from)):
			return false
	return true

## Written out ten times a second online, and it only changes when somebody walks somewhere new: a street once seen stays seen.
var _explored_written := {}

func _explored_points(side: int) -> Array:
	var written: Array = _explored_written.get(side, [])
	if written.size() != explored_tiles[side].size():
		written = _sorted_points(explored_tiles[side])
		_explored_written[side] = written
	return written.duplicate()

func _sorted_points(points: Dictionary) -> Array:
	var keys: Array = points.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	return keys.map(func(p: Vector2i) -> Array: return [p.x, p.y])

func _sorted_sight_memory(side: int) -> Array:
	var ids: Array = last_seen[side].keys()
	ids.sort()
	return ids.map(func(id: int) -> Dictionary:
		var memory: Dictionary = last_seen[side][id]
		return {"id": id, "pos": [memory.pos.x, memory.pos.y], "kind": memory.kind, "tick": memory.tick})

func _in_district(tile: Vector2i) -> bool:
	var low := _point(content.map.district_min)
	var high := _point(content.map.district_max)
	return tile.x >= low.x and tile.x <= high.x and tile.y >= low.y and tile.y <= high.y

func _walkable(tile: Vector2i) -> bool:
	if tile.x < 0 or tile.y < 0 or tile.x >= map_width or tile.y >= map_height or _wall(tile):
		return false
	if pending_footprint.x >= 0 and _contains(pending_footprint, tile):
		return false
	if source_tiles.has(tile):
		return false
	if building_tiles.has(tile):
		return false
	return not (gates.has(tile) and event_on("match_day"))

## A trajinera takes the canals, on the maps that have them. The Developer runs the same errands on foot.
func _floats(unit: Dictionary) -> bool:
	return not canal_tiles.is_empty() and unit.kind == "siege" and factions[unit.side] == VERACRUZANOS and int(unit.get("id", -1)) != mission_boss

func can_stand(unit: Dictionary, tile: Vector2i) -> bool:
	return _walkable(tile) or canal_tiles.has(tile) and _floats(unit)

## Whether the way from here may go by water: only when everybody standing here floats.
func _sails_from(from: Vector2i) -> bool:
	if canal_tiles.is_empty():
		return false
	var sails := false
	for unit in entities.values():
		if unit.pos == from and unit.hp > 0 and unit.kind in content.units:
			if not _floats(unit):
				return false
			sails = true
	return sails

## Free ground for a building. Given a side, its own idle people do not count:
## they step off the site when the building starts.
func _clear_footprint(at: Vector2i, side: int = -1) -> bool:
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
		var tile: Vector2i = at + offset
		if _in_district(tile) or not _walkable(tile):
			return false
		var unit_id := _unit_at(tile)
		if unit_id == -1:
			continue
		var unit: Dictionary = entities[unit_id]
		if unit.side != side or unit.job != "idle" or unit.cooldown > 0 or _way_off_site(unit.pos, at).is_empty():
			return false
	return true

func _way_off_site(from: Vector2i, at: Vector2i) -> Array[Vector2i]:
	return _route_until(from, func(tile: Vector2i) -> bool: return not _contains(at, tile) and _walkable(tile) and _unit_at(tile) == -1)

func _off_building(from: Vector2i) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	return _route_until(from, func(tile: Vector2i) -> bool: return _walkable(tile) and _unit_at(tile) == -1) if building_tiles.has(from) else none

func _leave_site(at: Vector2i) -> void:
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
		var unit_id := _unit_at(at + offset)
		if unit_id != -1 and entities[unit_id].job == "idle":
			entities[unit_id].path = _way_off_site(entities[unit_id].pos, at)
			entities[unit_id].blocked_ticks = 0

func _build_preserves_worker_routes(side: int) -> bool:
	var post_id := _find(side, "command_post")
	if post_id == -1:
		return false
	var post: Dictionary = entities[post_id]
	for worker in entities.values():
		if worker.side != side or worker.kind != "worker" or worker.hp <= 0 or gates_shut() and pitch.has(worker.pos):
			continue
		if _distance_to_entity(worker.pos, post) == 1:
			continue
		var route := _route_until(worker.pos, func(tile: Vector2i) -> bool: return _distance_to_entity(tile, post) == 1)
		if route.is_empty():
			return false
	return true

func _contains(at: Vector2i, tile: Vector2i) -> bool:
	return tile.x >= at.x and tile.x < at.x + 2 and tile.y >= at.y and tile.y < at.y + 2

func _distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

func _distance_to_footprint(tile: Vector2i, at: Vector2i) -> int:
	var nearest := 999
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
		nearest = mini(nearest, _distance(tile, at + offset))
	return nearest

func _distance_to_entity(tile: Vector2i, e: Dictionary) -> int:
	return _distance_to_footprint(tile, e.pos) if e.kind in content.buildings else _distance(tile, e.pos)

func _unit_at(tile: Vector2i) -> int:
	for id in entities:
		var e: Dictionary = entities[id]
		if e.hp > 0 and e.kind in content.units and e.pos == tile:
			return id
	return -1

func entity_at(tile: Vector2i) -> int:
	var unit_id := _unit_at(tile)
	if unit_id != -1:
		return unit_id
	for id in entities:
		var e: Dictionary = entities[id]
		if e.hp > 0 and e.kind in content.buildings and _contains(e.pos, tile):
			return id
	return -1

func _perimeter(at: Vector2i) -> Array[Vector2i]:
	return [at + Vector2i.LEFT, at + Vector2i(-1, 1), at + Vector2i.UP,
		at + Vector2i(1, -1), at + Vector2i(2, 0), at + Vector2i(2, 1),
		at + Vector2i(0, 2), at + Vector2i(1, 2)]

func _route_to(from: Vector2i, target: Vector2i) -> Array[Vector2i]:
	var key := Vector4i(from.x, from.y, target.x, target.y + (map_height if _sails_from(from) else 0))
	if move_route_cache.has(key):
		return move_route_cache[key].duplicate()
	var route := _route_until(from, func(tile: Vector2i) -> bool: return tile == target)
	move_route_cache[key] = route
	return route.duplicate()

## With avoid_occupied the route goes around everybody, or, given a side, around
## everybody but that side's own people who will step aside.
func _route_until(from: Vector2i, condition: Callable, avoid_occupied: bool = false, friends_of: int = -1) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if condition.call(from):
		return empty
	var sails := _sails_from(from)
	var occupied_tiles: Dictionary = {}
	if avoid_occupied:
		for unit in entities.values():
			if unit.hp > 0 and unit.kind in content.units and (unit.side != friends_of or _stays_put(unit)):
				occupied_tiles[unit.pos] = true
	var queue: Array[Vector2i] = [from]
	var parent: Dictionary = {from: from}
	var index := 0
	while index < queue.size():
		var tile: Vector2i = queue[index]
		index += 1
		for step in ROUTE_STEPS:
			var next: Vector2i = tile + step
			if not parent.has(next) and (_walkable(next) or sails and canal_tiles.has(next)) and (not avoid_occupied or not occupied_tiles.has(next)) and (detour_side == -1 or not _crowded(detour_side, next)):
				parent[next] = tile
				if condition.call(next):
					var route: Array[Vector2i] = []
					var cursor := next
					while cursor != from:
						route.push_front(cursor)
						cursor = parent[cursor]
					return route
				queue.append(next)
	return empty
