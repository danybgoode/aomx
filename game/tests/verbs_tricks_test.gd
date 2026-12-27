extends SceneTree

## City depth, sprint 1: what each club does that nobody else does, and the street trick of
## each fighter. Rules only; the client side is in verbs_client_test.gd.
const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
const Mirror = preload("res://multiplayer_state.gd")
const Bare = preload("res://tests/support/bare_start.gd")
const ME := Skirmish.HUMAN
const THEM := Skirmish.COMPUTER
const MATCH := "solo_0123456789abcdef0123456789abcdef"
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func _initialize() -> void:
	_tequio()
	_talavera()
	_mole()
	_bocina()
	_exchange()
	_junta()
	_planton()
	_tarjetazo()
	_render()
	_gates()
	_records()
	_rivals()
	if failures == 0:
		print("Club verbs and street tricks: all checks passed.")
	quit(1 if failures > 0 else 0)

func quiet(club: String, other: String = "", age: int = 2) -> RefCounted:
	var sim = Bare.strip(Skirmish.new(club, {}, 1, "standard", "la_roma", other))
	sim.ai_enabled = false
	for side in [ME, THEM]:
		sim.age_index[side] = age
		sim.age_cards[side] = ["fotocopias", "vales", "caseta"].slice(0, age)
		for id in Skirmish.RESOURCE_IDS:
			sim._add_balance(side, id, 300)
	return sim

func run(sim: RefCounted, ticks: int) -> void:
	for i in ticks:
		sim.tick()

func _tequio() -> void:
	var gained := {}
	for club in [Skirmish.OAXAQUENOS, Skirmish.REGIOS]:
		for crew in [1, 2, 3]:
			var sim = quiet(club)
			var site: int = sim._add_entity(ME, "housing", Vector2i(18, 5))
			sim.entities[site].complete = false
			sim.entities[site].hp = 1
			sim.entities[site].progress = 0
			for spot in [Vector2i(17, 5), Vector2i(17, 6), Vector2i(20, 5)].slice(0, crew):
				check(sim.issue(ME, "assist", sim._add_entity(ME, "worker", spot), site).ok, "worker joins the site")
			run(sim, 3)
			gained["%s%d" % [club, crew]] = int(sim.entities[site].progress)
	check(gained.oaxaquenos1 == gained.regios1, "one pair of hands builds the same for everybody: %s" % gained)
	check(gained.regios3 == 3 * gained.regios1, "elsewhere three workers are three workers: %s" % gained)
	check(gained.oaxaquenos2 == 3 * gained.oaxaquenos1 and gained.oaxaquenos3 == 6 * gained.oaxaquenos1, "with tequio two count as three and three as six: %s" % gained)

func _talavera() -> void:
	var sim = quiet(Skirmish.POBLANOS, Skirmish.REGIOS)
	var worker: int = sim._find(ME, "worker")
	check(not sim.issue(ME, "build", worker, {"kind": "bocina", "pos": Vector2i(8, 8)}).ok, "Poblanos have no Bocina")
	var before: int = sim.rent_due(ME)
	check(sim.issue(ME, "build", worker, {"kind": "talavera", "pos": Vector2i(11, 5)}).ok, "a talavera wall goes up")
	for i in 400:
		sim.tick()
		if sim.entities[sim._find(ME, "talavera")].complete:
			break
	check(sim.entities[sim._find(ME, "talavera")].complete, "the wall finishes")
	check(sim.rent_due(ME) == before, "walls pay no rent")
	var near: int = sim._add_entity(ME, "melee", Vector2i(13, 5))
	var far: int = sim._add_entity(ME, "melee", Vector2i(16, 12))
	var foe: int = sim._add_entity(THEM, "melee", Vector2i(14, 5))
	check(sim._attack_damage(sim.entities[foe], sim.entities[far]) - sim._attack_damage(sim.entities[foe], sim.entities[near]) == 1, "people beside the wall take one less")
	for i in 3:
		sim._add_entity(ME, "talavera", Vector2i(20 + 3 * i, 2))
	check(sim.issue(ME, "build", worker, {"kind": "talavera", "pos": Vector2i(6, 11)}).reason == "building_limit", "four walls and no more")
	# Close every way across but one gap: a house may take the last gap, a wall may not.
	var sealed = quiet(Skirmish.POBLANOS, Skirmish.REGIOS)
	for x in range(0, 40):
		if x not in [20, 21]:
			sealed.building_tiles[Vector2i(x, 27)] = 1
	check(sealed._posts_connected(), "one gap left")
	var mason: int = sealed._add_entity(ME, "worker", Vector2i(20, 25))
	check(sealed.issue(ME, "build", mason, {"kind": "talavera", "pos": Vector2i(20, 27)}).reason == "blocked_worker_route", "a wall cannot seal the city in two")

func _mole() -> void:
	var sim = quiet(Skirmish.POBLANOS, Skirmish.REGIOS)
	var post: int = sim._find(ME, "command_post")
	var fighter: int = sim._add_entity(ME, "melee", Vector2i(8, 8))
	var base: int = sim._unit_damage(ME, "melee")
	var food: int = sim.balance(ME, "comida")
	check(sim.issue(ME, "mole", post, "").ok, "the mole goes on")
	check(sim.balance(ME, "comida") == food - int(sim.content.verbs.mole.costs.comida), "and costs food")
	check(sim.issue(ME, "mole", post, "").reason == "mole_already_on", "one pot at a time")
	run(sim, int(sim.content.verbs.mole.cook_ticks) - 5)
	check(sim._unit_damage(ME, "melee") == base and sim.mole_cooking_left(ME) > 0, "nothing until it is ready")
	run(sim, 10)
	sim.entities[fighter].hp = 5
	check(sim._unit_damage(ME, "melee") == base + 1 and sim.mole_buff_left(ME) > 0, "then everyone hits harder")
	run(sim, 100)
	check(int(sim.entities[fighter].hp) >= 8, "and heals slowly: %d" % sim.entities[fighter].hp)
	run(sim, int(sim.content.verbs.mole.buff_ticks))
	check(sim._unit_damage(ME, "melee") == base and sim.mole_lit[ME] == 0, "until the pot is empty")
	var other = quiet(Skirmish.REGIOS)
	check(not other.issue(ME, "mole", other._find(ME, "command_post"), "").ok, "nobody else has the recipe")

func _bocina() -> void:
	var sim = quiet(Skirmish.VERACRUZANOS, Skirmish.REGIOS)
	var rule: Dictionary = sim.content.verbs.bocina
	var speaker: int = sim._add_entity(ME, "bocina", Vector2i(10, 26))
	var fighter: int = sim._add_entity(ME, "melee", Vector2i(12, 26))
	var edge: int = sim._add_entity(ME, "melee", Vector2i(11 + int(rule.max_radius), 27))
	sim.tick()
	var normal := int(sim.content.units.melee.cooldown_ticks)
	check(sim.bocina_radius(sim.entities[speaker]) == int(rule.radius), "starts small")
	check(sim._attack_ticks(sim.entities[fighter]) == normal - int(rule.cooldown_cut) and sim._attack_ticks(sim.entities[edge]) == normal, "only who hears it speeds up")
	run(sim, int(rule.grow_ticks) * 5)
	check(sim.bocina_radius(sim.entities[speaker]) == int(rule.max_radius), "spreads to its limit and stops")
	check(sim._attack_ticks(sim.entities[edge]) == normal - int(rule.cooldown_cut), "and reaches further people")
	sim.entities[speaker].hp = 0
	sim.tick()
	check(sim._attack_ticks(sim.entities[fighter]) == normal, "knock it down and the party ends")

func _exchange() -> void:
	var sim = quiet(Skirmish.REGIOS)
	var post: int = sim._find(ME, "command_post")
	var bank: Dictionary = sim.content.verbs.dollars
	var varos: int = sim.balance(ME, "varos")
	var rate: int = sim.dollar_rate()
	check(sim.issue(ME, "exchange", post, "bank").ok and sim.dollars[ME] == int(bank.lot) and sim.balance(ME, "varos") == varos - rate * int(bank.lot), "dollars bought at today's price")
	while sim.dollars[ME] + int(bank.lot) <= int(bank.max):
		sim.issue(ME, "exchange", post, "bank")
	check(sim.issue(ME, "exchange", post, "bank").reason == "dollars_full", "the mattress has a limit")
	varos = sim.balance(ME, "varos")
	var held: int = sim.dollars[ME]
	check(sim.issue(ME, "exchange", post, "convert").ok and sim.dollars[ME] == 0 and sim.balance(ME, "varos") == varos + held * rate, "and sold at today's price")
	check(sim.issue(ME, "exchange", post, "convert").reason == "no_dollars", "nothing to sell twice")
	var seen := {}
	for i in bank.rates.size():
		seen[sim.dollar_rate(i)] = true
	check(seen.size() > 2, "the rate moves")
	run(sim, sim.ticks_to_next_rate())
	check(sim.dollar_rate() == int(bank.rates[1]), "one step at a time, on the clock")

func _junta() -> void:
	var sim = quiet(Skirmish.REGIOS, Skirmish.POBLANOS)
	var boss: int = sim._add_entity(ME, "ranged", Vector2i(12, 26))
	var one: int = sim._add_entity(THEM, "melee", Vector2i(16, 26))
	var two: int = sim._add_entity(THEM, "melee", Vector2i(17, 27))
	var away: int = sim._add_entity(THEM, "melee", Vector2i(23, 30))
	sim._refresh_visibility()
	sim.issue(THEM, "move", one, Vector2i(22, 26))
	check(sim.issue(ME, "trick", boss, Vector2i(16, 26)).ok, "a Junta is called")
	sim.tick()
	check(sim.is_stunned(sim.entities[one]) and sim.is_stunned(sim.entities[two]) and not sim.is_stunned(sim.entities[away]), "everyone in the circle attends, nobody else")
	var at: Vector2i = sim.entities[one].pos
	run(sim, 15)
	check(sim.entities[one].pos == at, "and stays put")
	check(sim.issue(ME, "trick", boss, Vector2i(16, 26)).reason == "trick_resting", "no back to back meetings")
	sim.entities.erase(boss)
	run(sim, 30)
	check(not sim.is_stunned(sim.entities[one]) and sim.entities[one].pos != at, "then the order goes on")
	var second: int = sim._add_entity(ME, "ranged", sim.entities[two].pos + Vector2i(-3, 0))
	sim._refresh_visibility()
	sim.issue(ME, "trick", second, sim.entities[two].pos)
	sim.tick()
	check(not sim.is_stunned(sim.entities[two]), "a second Godín cannot chain them")

func _planton() -> void:
	var sim = quiet(Skirmish.REGIOS, Skirmish.POBLANOS)
	# La Roma's row 15 is an avenue.
	var stand := Vector2i(30, 15)
	check(sim.is_avenue(stand), "row 15 is an avenue")
	var leader: int = sim._add_entity(ME, "melee", stand)
	check(sim.issue(ME, "trick", leader, Vector2i(30, 12)).reason == "avenue_required", "only on an avenue")
	check(sim.issue(ME, "trick", leader, stand).ok, "the street closes")
	run(sim, 2)
	check(sim._crowded(THEM, Vector2i(32, 15)) and not sim._crowded(ME, Vector2i(32, 15)), "for the others only")
	check(sim._walkable(Vector2i(32, 15)), "orders across it are still good orders")
	sim.issue(ME, "stop", leader, "")
	sim.tick()
	check(not sim._crowded(THEM, Vector2i(32, 15)), "going home opens it")
	# Someone with the only way ahead closed waits; the order stands.
	var held = quiet(Skirmish.REGIOS, Skirmish.POBLANOS)
	var guard: int = held._add_entity(ME, "melee", stand)
	held.issue(ME, "trick", guard, stand)
	run(held, 2)
	var walker := {"side": THEM, "kind": "worker", "pos": Vector2i(34, 15), "path": [Vector2i(33, 15)] as Array[Vector2i]}
	check(held._held_by_planton(walker) or walker.path[0] != Vector2i(33, 15), "a worker waits or goes around")
	walker.kind = "bicitaxi"
	walker.path = [Vector2i(33, 15)] as Array[Vector2i]
	check(not held._held_by_planton(walker), "a Bicitaxista squeezes through")
	run(held, int(held.content.tricks.melee.ticks) + 5)
	check(held.entities[guard].job != "trick" and held.plantones.is_empty(), "it lasts twenty seconds")

func _tarjetazo() -> void:
	var sim = Skirmish.new(Skirmish.REGIOS)
	sim.ai_enabled = false
	for side in [ME, THEM]:
		sim.age_index[side] = 1
		sim.age_cards[side] = ["fotocopias"]
		sim._add_balance(side, "varos", 200)
	var lot: Dictionary = sim.lots[0]
	check(not sim._walkable(lot.pos) and sim._walkable(lot.valet), "a neutral building stands with a free valet spot")
	var mirrey: int = sim._add_entity(ME, "armored", lot.valet + Vector2i(0, 3))
	var cap: int = sim._population_cap(ME)
	var varos: int = sim.balance(ME, "varos")
	check(sim.issue(ME, "trick", mirrey, Vector2i(3, 3)).reason == "neutral_building_required", "not just any door")
	var friend: int = sim._add_entity(ME, "melee", lot.valet)
	sim._refresh_visibility()
	check(sim.issue(ME, "trick", mirrey, lot.pos).reason == "valet_taken", "no parking, no purchase")
	sim.entities.erase(friend)
	check(sim.issue(ME, "trick", mirrey, lot.pos).ok, "the card comes out")
	run(sim, 80)
	check(lot.building != -1 and sim.entities[lot.building].kind == "housing" and sim.entities[lot.building].side == ME, "the building is mine")
	check(sim.balance(ME, "varos") == varos - int(sim.content.tricks.armored.varos), "and was paid for")
	check(sim._population_cap(ME) == cap + 4, "with room for four")
	sim.entities[lot.building].hp = 0
	sim.tick()
	check(lot.building == -1 and not sim._walkable(lot.pos), "lose it and it is anybody's again, still standing")

func _render() -> void:
	var sim = quiet(Skirmish.REGIOS, Skirmish.POBLANOS)
	var broker: int = sim._add_entity(ME, "siege", Vector2i(12, 26))
	var target: int = sim._add_entity(THEM, "barracks", Vector2i(15, 27))
	sim.entities[target].queue.append({"kind": "unit", "role": "melee", "remaining": 900})
	sim._refresh_visibility()
	check(not sim.issue(ME, "trick", broker, sim.entities[sim._find(THEM, "command_post")].pos).ok, "never the Vecindad")
	check(sim.issue(ME, "trick", broker, Vector2i(15, 27)).ok, "the render goes up")
	run(sim, 40)
	sim.entities[broker].hp += 5
	var foe: int = sim._add_entity(THEM, "ranged", Vector2i(10, 26))
	run(sim, 25)
	check(sim.entities[broker].job != "trick" and sim.entities[target].side == THEM, "hit the Broker and the deal falls through")
	sim.entities.erase(foe)
	sim.entities[broker].trick_wait = 0
	check(sim.issue(ME, "trick", broker, Vector2i(15, 27)).ok, "try again")
	run(sim, int(sim.content.tricks.siege.ticks) + 3)
	check(sim.entities[target].side == ME and sim.entities[target].queue.is_empty(), "mixed use: it changes hands with an empty line")
	check(int(sim.entities[target].hp) <= sim._starting_health(ME, "barracks"), "at its new owner's health")
	run(sim, 30)
	check(int(sim.entities[target].hp) > 0 and sim.entities[target].side == ME, "and nobody keeps shooting at their own building")

func _gates() -> void:
	var sim = quiet(Skirmish.REGIOS, "", 0)
	for kind in ["melee", "ranged", "armored", "siege"]:
		var id: int = sim._add_entity(ME, kind, Vector2i(5 + sim.next_id % 7, 24))
		check(not sim.issue(ME, "trick", id, sim.entities[id].pos).ok, "%s has no trick in the first age" % kind)
	check(not sim.issue(ME, "exchange", sim._find(ME, "command_post"), "bank").ok, "nor any club verb")
	check(not sim.issue(ME, "trick", sim._find(ME, "worker"), Vector2i(5, 24)).ok, "workers have none at all")

func _records() -> void:
	var sim = quiet(Skirmish.POBLANOS, Skirmish.REGIOS, 1)
	sim = Skirmish.new(Skirmish.POBLANOS, {}, 1, "standard", "la_roma", Skirmish.REGIOS)
	sim.ai_enabled = false
	for side in [ME, THEM]:
		sim.age_index[side] = 1
		sim.age_cards[side] = ["fotocopias"]
		for id in Skirmish.RESOURCE_IDS:
			sim._add_balance(side, id, 200)
	sim.issue(ME, "mole", sim._find(ME, "command_post"), "")
	sim.issue(THEM, "exchange", sim._find(THEM, "command_post"), "bank")
	var mirrey: int = sim._add_entity(ME, "armored", sim.lots[0].valet)
	sim.issue(ME, "trick", mirrey, sim.lots[0].pos)
	run(sim, 45)
	var leader: int = sim._add_entity(ME, "melee", Vector2i(30, 15))
	sim.issue(ME, "trick", leader, Vector2i(30, 15))
	var boss: int = sim._add_entity(THEM, "ranged", Vector2i(33, 17))
	sim._refresh_visibility()
	check(sim.issue(THEM, "trick", boss, Vector2i(30, 15)).ok, "a meeting for the record")
	run(sim, 3)
	var loaded: Dictionary = Save.restore(JSON.parse_string(JSON.stringify(Save.capture(sim, MATCH))))
	check(loaded.ok, "a match in the middle of everything loads back: %s" % loaded.get("reason", ""))
	if loaded.ok:
		run(sim, 700)
		run(loaded.game, 700)
		check(sim.state_hash() == loaded.game.state_hash(), "and goes on exactly the same")
	var state: Dictionary = JSON.parse_string(JSON.stringify(sim.snapshot()))
	var mirrored: Dictionary = Mirror.restore_for_side(state, "online_0123456789abcdef0123456789abcdef", 1)
	check(mirrored.ok and mirrored.game.dollars[ME] == sim.dollars[THEM] and mirrored.game.mole_lit[THEM] == sim.mole_lit[ME], "the other seat sees its own money")
	var broken: Dictionary = Save.capture(sim, MATCH)
	broken.state.lots[0].building = 99999
	check(not Save.restore(broken).ok, "a lot cannot point at a building that never was")

func _rivals() -> void:
	# Every club as the rival: its verb gets used, nothing is refused, the replay matches.
	var tricks := 0
	for club in Skirmish.FACTION_IDS:
		var sim = Skirmish.new(Skirmish.REGIOS if club != Skirmish.REGIOS else Skirmish.POBLANOS, {}, 1, "challenger", "la_roma", club)
		while sim.result == "" and sim.tick_number < 3600:
			sim.tick()
		var used := {}
		for command in sim.command_log:
			var name := str(command.target.kind) if command.kind == "build" and command.target is Dictionary else str(command.kind)
			used[name] = int(used.get(name, 0)) + 1
		tricks += int(used.get("trick", 0))
		var verb: String = {"regios": "exchange", "poblanos": "mole", "veracruzanos": "bocina"}.get(club, "assist")
		check(used.has(verb), "%s rival uses its verb: %s" % [club, used])
		check(sim.ai_rejections == 0, "%s rival gives no refused order: %s" % [club, sim.ai_last_rejection])
		var replay: Dictionary = Replay.verify(Replay.record(sim))
		check(replay.ok, "%s replay matches: %s" % [club, replay.get("reason", "")])
	check(tricks > 0, "rivals use street tricks")
