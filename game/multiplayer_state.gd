extends RefCounted

const Save = preload("res://skirmish_persistence.gd")

## The board as one player may know it: a team shares its eyes and its books, and knows nothing of the others'.
static func view_for_side(game: RefCounted, side: int, board: Dictionary) -> Dictionary:
	# Only what is changed below is copied: with four players the copies cost more than the match.
	var state: Dictionary = board.duplicate()
	for key in ["balances", "resource_sources", "expansion_sources", "researched", "field_renewal", "rent_late", "dollars", "mole_lit", "explored", "last_seen", "lots"]:
		if state.has(key):
			state[key] = board[key].duplicate(key == "lots" or key.ends_with("_sources"))
	var enemies: Array = game._sides().filter(func(other: int) -> bool: return game._is_enemy(side, other))
	var visible: Array = []
	for entity in state.entities:
		if int(entity.side) not in enemies or game.is_entity_visible(side, game.entities[int(entity.id)]):
			if entity.side != side:
				entity = entity.duplicate()
				entity.rally = [-1, -1]
			visible.append(entity)
	state.entities = visible
	for enemy in enemies:
		state.balances[enemy] = {"comida": 0, "materiales": 0, "varos": 0, "terrenos": 0}
		for source in state.resource_sources[enemy]:
			state.resource_sources[enemy][source] = {"amount": 0, "refresh_remaining": 0, "refreshes_left": 0}
		if state.has("expansion_sources"):
			for source in state.expansion_sources[enemy]:
				state.expansion_sources[enemy][source] = {"amount": 0, "refresh_remaining": 0, "refreshes_left": 0}
		state.researched[enemy] = []
		state.field_renewal[enemy] = true
		state.rent_late[enemy] = false
		state.dollars[enemy] = 0
		state.mole_lit[enemy] = 0
		state.explored[enemy] = []
		state.last_seen[enemy] = []
	var seen := {}
	for entity in visible:
		seen[int(entity.id)] = true
	for index in state.lots.size():
		var lot: Dictionary = state.lots[index]
		if not seen.has(int(lot.building)):
			lot.building = -1
		if int(lot.claim_side) in enemies and not game.is_visible(side, game.lots[index].pos):
			lot.claim = 0
			lot.claim_side = -1
	state.metro_riders = state.metro_riders.filter(func(rider: Dictionary) -> bool: return int(rider.entity.side) not in enemies)
	state.projectiles = state.projectiles.filter(func(projectile: Dictionary) -> bool:
		return game.is_visible(side, Vector2i(int(projectile.tile[0]), int(projectile.tile[1]))))
	if state.has("team_ai_state"):
		# What the computer is planning in somebody's seat is nobody's business.
		var nothing := {"next_role": "melee", "opening": 0, "plan": "", "stall_reason": "", "rejections": 0, "last_rejection": ""}
		state.team_ai_state = [nothing, nothing]
		state.merge({"ai_next_role": "melee", "ai_opening": 0, "ai_plan": "", "ai_stall_reason": "", "ai_rejections": 0, "ai_last_rejection": ""}, true)
	return state

## The host's board, renumbered so whoever sits in `side` is HUMAN and their friend ALLY (see Skirmish.seat).
static func restore_for_side(state: Dictionary, match_id: String, side: int) -> Dictionary:
	var count := 4 if state.get("team_mode", false) == true else 2
	if side < 0 or side >= count:
		return {"ok": false, "reason": "invalid_slot"}
	var local_state: Dictionary = state.duplicate(true)
	if side != 0:
		var side_arrays := ["factions", "balances", "resource_sources", "age_index", "age_cards", "rent_late", "researched", "explored", "last_seen", "dollars", "mole_lit"]
		if local_state.has("expansion_sources"):
			side_arrays.append("expansion_sources")
		if local_state.has("food_fields"):
			side_arrays.append("food_fields")
		side_arrays.append("field_renewal")
		for key in side_arrays:
			if not local_state.get(key) is Array or local_state[key].size() != count:
				return {"ok": false, "reason": "network_state_invalid"}
			var theirs: Array = local_state[key]
			local_state[key] = range(count).map(func(at: int) -> Variant: return theirs[at ^ side])
		var riders: Variant = local_state.get("metro_riders")
		if not riders is Array or not riders.all(func(rider: Variant) -> bool: return rider is Dictionary):
			return {"ok": false, "reason": "network_state_invalid"}
		for entity in local_state.get("entities", []) + riders.map(func(rider: Dictionary) -> Variant: return rider.get("entity")):
			if not entity is Dictionary or not _whole(entity.get("side")) or int(entity.side) < 0 or int(entity.side) >= count:
				return {"ok": false, "reason": "network_state_invalid"}
			entity.side = int(entity.side) ^ side
		for lot in local_state.get("lots", []):
			if not lot is Dictionary or not _whole(lot.get("claim_side")) or int(lot.claim_side) >= count:
				return {"ok": false, "reason": "network_state_invalid"}
			if int(lot.claim_side) >= 0:
				lot.claim_side = int(lot.claim_side) ^ side
	if side % 2 == 1:
		if _whole(local_state.get("district_side")) and int(local_state.district_side) in [0, 1]:
			local_state.district_side = 1 - int(local_state.district_side)
		if local_state.get("district_state") == "human_hold":
			local_state.district_state = "computer_hold"
		elif local_state.get("district_state") == "computer_hold":
			local_state.district_state = "human_hold"
		if local_state.get("result") == "win":
			local_state.result = "loss"
		elif local_state.get("result") == "loss":
			local_state.result = "win"
	return Save.restore_network(local_state, match_id, side)

static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and float(value) == float(int(value))
