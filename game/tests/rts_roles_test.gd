extends SceneTree

## Front-door spawns, meeting points, fields that replant themselves, and the two new
## roles: the Bicitaxista who steals cargo and the Barista who heals.
const Skirmish = preload("res://skirmish.gd")
const Replay = preload("res://skirmish_replay.gd")
const Persistence = preload("res://skirmish_persistence.gd")
const ME := Skirmish.HUMAN
const THEM := Skirmish.COMPUTER
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: " + label)

func _quiet(faction := "regios") -> RefCounted:
	var sim = Skirmish.new(faction)
	sim.ai_enabled = false
	for side in [ME, THEM]:
		for id in Skirmish.RESOURCE_IDS:
			sim._add_balance(side, id, 200)
	return sim

func _until(sim: RefCounted, limit: int, done: Callable) -> bool:
	for i in limit:
		if done.call():
			return true
		sim.tick()
	return done.call()

func _initialize() -> void:
	_spawns()
	_rally()
	_renewal()
	_stealing()
	_healing()
	_records()
	_opponent()
	if not failed:
		print("RTS roles, meeting points and replanting checks passed.")
	quit(1 if failed else 0)

func _spawns() -> void:
	for faction in Skirmish.FACTION_IDS:
		var sim = _quiet(faction)
		for side in [ME, THEM]:
			var post: Vector2i = sim.entities[sim._find(side, "command_post")].pos
			var front := 0
			for e in sim.entities.values():
				if e.side == side and e.kind == "worker" and e.pos.x + e.pos.y > post.x + post.y:
					front += 1
			check(front >= 2, "opening workers stand in front of the Vecindad: %s %d" % [faction, side])
	var sim = _quiet()
	var hq: int = sim._find(ME, "command_post")
	for id in sim.entities.keys():
		if sim.entities[id].kind == "worker":
			sim.entities.erase(id)
	check(sim.issue(ME, "train", hq, "worker").ok, "worker queued")
	check(_until(sim, 400, func() -> bool: return sim._find(ME, "worker") != -1), "worker arrives")
	check(sim.entities[sim._find(ME, "worker")].pos == sim.entities[hq].pos + Vector2i(2, 1), "a new worker comes out the front")

func _rally() -> void:
	var sim = _quiet()
	var hq: int = sim._find(ME, "command_post")
	var stall: Vector2i = sim.resource_sources[ME].materiales.pos
	check(sim.issue(ME, "rally", hq, stall).reason == "rally_set", "meeting point on a resource")
	var before: Array = sim.entities.keys()
	check(sim.issue(ME, "train", hq, "worker").ok, "worker queued")
	check(_until(sim, 400, func() -> bool: return sim.entities.size() > before.size()), "worker arrives")
	var recruit: int = sim.entities.keys().filter(func(id: int) -> bool: return id not in before)[0]
	check(sim.entities[recruit].job == "gather" and sim.entities[recruit].source_resource == "materiales", "the new worker goes straight to work")
	var banked: int = sim.balance(ME, "materiales")
	check(_until(sim, 800, func() -> bool: return sim.balance(ME, "materiales") > banked), "and brings it home")
	var ground := Vector2i(6, 6)
	check(sim.issue(ME, "rally", hq, ground).ok, "meeting point on the ground")
	before = sim.entities.keys()
	sim.issue(ME, "train", hq, "worker")
	_until(sim, 400, func() -> bool: return sim.entities.size() > before.size())
	recruit = sim.entities.keys().filter(func(id: int) -> bool: return id not in before)[0]
	check(_until(sim, 300, func() -> bool: return sim._distance(sim.entities[recruit].pos, ground) <= 2 and sim.entities[recruit].job == "idle"), "people gather at the meeting point")
	check(sim.issue(ME, "rally", hq, sim.entities[hq].pos).reason == "rally_cleared" and sim.entities[hq].rally == Skirmish.NO_TILE, "the building itself clears it")
	check(not sim.issue(ME, "rally", recruit, ground).ok, "a person has no meeting point")
	check(not sim.issue(THEM, "rally", hq, ground).ok, "and nobody sets a rival's")

func _field(sim: RefCounted) -> Dictionary:
	var hq: Dictionary = sim.entities[sim._find(ME, "command_post")]
	var farmer: int = sim._find(ME, "worker")
	for offset in [Vector2i(3, 0), Vector2i(3, 1), Vector2i(0, 3), Vector2i(1, 3), Vector2i(3, 3)]:
		if sim.issue(ME, "plant", farmer, hq.pos + offset).ok:
			var field: Dictionary = sim._field_at(ME, hq.pos + offset)
			_until(sim, 600, func() -> bool: return field.amount > 0)
			return {"field": field, "farmer": farmer}
	check(false, "a field can be planted")
	return {}

func _renewal() -> void:
	var sim = _quiet()
	var crop := _field(sim)
	check(crop.field.amount > 0, "field ready")
	crop.field.amount = 1
	var paid: int = sim.balance(ME, "materiales")
	check(_until(sim, 1200, func() -> bool: return crop.field.amount > 1), "an empty field is planted again on its own")
	check(paid - sim.balance(ME, "materiales") == int(Skirmish.FIELD_COST.materiales), "for the usual price, once")
	check(_until(sim, 200, func() -> bool: return sim.entities[crop.farmer].job in ["gather", "deliver"]), "and the worker goes back to picking")
	var hq: int = sim._find(ME, "command_post")
	check(sim.issue(ME, "auto_renew", hq, "off").ok and not sim.field_renewal[ME] and sim.field_renewal[THEM], "replanting turns off for one side only")
	crop.field.amount = 1
	paid = sim.balance(ME, "materiales")
	for i in 900:
		sim.tick()
	check(crop.field.amount == 0 and sim.balance(ME, "materiales") == paid, "off means the field stays empty and nothing is paid")
	var broke = _quiet()
	crop = _field(broke)
	broke._add_balance(ME, "materiales", -broke.balance(ME, "materiales"))
	crop.field.amount = 1
	for i in 900:
		broke.tick()
	check(crop.field.amount == 0 and broke.balance(ME, "materiales") == 0, "no money, no replanting and no debt")

func _stealing() -> void:
	var sim = _quiet()
	var hq: Vector2i = sim.entities[sim._find(ME, "command_post")].pos
	var rider: int = sim._add_entity(ME, Skirmish.RAIDER_KIND, hq + Vector2i(4, 4))
	var victim: int = sim._add_entity(THEM, "worker", hq + Vector2i(6, 4))
	sim.entities[victim].carry = 4
	sim.entities[victim].carry_resource = "varos"
	sim.entities[victim].job = "hold"
	sim._refresh_visibility()
	var mine: int = sim.balance(ME, "varos")
	check(sim.issue(ME, "steal", rider, victim).ok, "steal accepted")
	check(_until(sim, 60, func() -> bool: return sim.entities[rider].carry == 3), "the Bicitaxista takes three")
	check(sim.entities[victim].carry == 1 and sim.entities[rider].carry_resource == "varos", "the worker keeps the rest")
	check(_until(sim, 200, func() -> bool: return sim.balance(ME, "varos") == mine + 3), "the haul is banked at home")
	check(sim.entities[rider].job == "steal", "and it goes back for more")
	check(not sim.issue(ME, "steal", rider, sim._find(ME, "worker")).ok, "nobody steals from their own")
	check(not sim.issue(ME, "steal", sim._find(ME, "worker"), victim).ok, "only a Bicitaxista steals")
	check(not sim.issue(ME, "attack", rider, victim).ok, "a Bicitaxista does not fight")

func _healing() -> void:
	var sim = _quiet()
	var spot := Vector2i(7, 7)
	var barista: int = sim._add_entity(ME, Skirmish.SUPPORT_KIND, spot)
	var hurt: int = sim._add_entity(ME, "worker", spot + Vector2i(1, 0))
	var rival: int = sim._add_entity(THEM, "worker", spot + Vector2i(0, 1))
	var full: int = sim.entities[hurt].hp
	sim.entities[hurt].hp = full - 5
	sim.entities[rival].hp = 1
	sim.tick()
	check(sim.entities[hurt].hp == full - 3, "the Barista heals 2 at once")
	check(_until(sim, 80, func() -> bool: return sim.entities[hurt].hp == full), "until the friend is whole")
	for i in 60:
		sim.tick()
	check(sim.entities[hurt].hp == full and sim.entities[rival].hp == 1, "never above full health, never a rival")
	sim.entities[hurt].pos = spot + Vector2i(5, 0)
	sim.entities[hurt].hp = full - 2
	check(_until(sim, 200, func() -> bool: return sim.entities[hurt].hp == full), "an idle Barista walks over to help")
	check(not sim.issue(ME, "attack", barista, rival).ok, "a Barista does not fight")

func _records() -> void:
	var sim = Skirmish.new("regios")
	var hq: int = sim._find(ME, "command_post")
	check(sim.issue(ME, "rally", hq, Vector2i(6, 6)).ok and sim.issue(ME, "auto_renew", hq, "off").ok and sim.issue(ME, "train", hq, "worker").ok, "orders logged")
	for i in 500:
		sim.tick()
	check(Replay.verify(Replay.record(sim)).ok, "the replay matches")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Persistence.capture(sim, "solo_" + "a1".repeat(16))))
	var loaded: Dictionary = Persistence.restore(saved)
	check(loaded.ok, "the save loads: " + str(loaded.get("reason", "")))
	if loaded.ok:
		check(loaded.game.state_hash() == sim.state_hash() and loaded.game.entities[hq].rally == Vector2i(6, 6) and not loaded.game.field_renewal[ME], "with the same meeting point and setting")

func _opponent() -> void:
	var sim = Skirmish.new("poblanos", {}, 1, "challenger")
	var used := {}
	for i in 6000:
		sim.tick()
		for e in sim.entities.values():
			if e.side == THEM and e.kind in [Skirmish.SUPPORT_KIND, Skirmish.RAIDER_KIND]:
				used[e.kind] = true
				if e.job == "steal":
					used["steal"] = true
		if used.size() == 3 or not sim.result.is_empty():
			break
	check(used.has(Skirmish.SUPPORT_KIND), "the opponent recruits a Barista")
	check(used.has(Skirmish.RAIDER_KIND), "the opponent recruits a Bicitaxista")
