extends SceneTree

const Skirmish = preload("res://skirmish.gd")
const Bare = preload("res://tests/support/bare_start.gd")
var failed := false

func _initialize() -> void:
	var game = Bare.strip(Skirmish.new())
	check(game.entities.size() == 4, "mirrored posts and workers boot")
	var worker: int = game._find(Skirmish.HUMAN, "worker")
	var post: int = game._find(Skirmish.HUMAN, "command_post")
	check(not game.issue(Skirmish.HUMAN, "train", post, "worker").ok, "unaffordable worker rejected")
	check(not game.issue(Skirmish.HUMAN, "move", game._find(Skirmish.COMPUTER, "worker"), Vector2i(4, 4)).ok, "enemy ownership rejected")
	check(game.issue(Skirmish.HUMAN, "gather", worker, Skirmish.RESOURCE_POS[Skirmish.HUMAN]).ok, "gather order accepted")
	for i in range(450):
		game.tick()
		if game.stockpile[Skirmish.HUMAN] >= 12:
			break
	check(game.stockpile[Skirmish.HUMAN] >= 12, "worker delivered resource")
	game._add_balance(Skirmish.HUMAN, "materiales", 40)
	game._add_balance(Skirmish.HUMAN, "comida", 20)
	game._add_balance(Skirmish.HUMAN, "varos", 20)
	var before: int = game.stockpile[Skirmish.HUMAN]
	var material_before: int = game.balance(Skirmish.HUMAN, "materiales")
	check(game.issue(Skirmish.HUMAN, "build", worker, Vector2i(10, 2)).reason == "blocked_footprint", "wall footprint rejected")
	check(game.stockpile[Skirmish.HUMAN] == before and game.balance(Skirmish.HUMAN, "materiales") == material_before,
		"rejected build spends nothing")
	check(game.issue(Skirmish.HUMAN, "build", worker, Skirmish.BARRACKS_POS[Skirmish.HUMAN]).ok, "recruitment post placed")
	check(game.stockpile[Skirmish.HUMAN] == before - game._cost(Skirmish.HUMAN, "barracks") and game.balance(Skirmish.HUMAN, "materiales") == material_before - int(game.content.buildings.barracks.costs.materiales),
		"construction cost charged once across resources")
	var barracks: int = game._find(Skirmish.HUMAN, "barracks")
	if barracks == -1:
		quit(1)
		return
	check(not game.issue(Skirmish.HUMAN, "train", barracks, "melee").ok, "incomplete barracks cannot train")
	for i in range(130):
		game.tick()
		check(not game._contains(Skirmish.BARRACKS_POS[Skirmish.HUMAN], game.entities[worker].pos), "builder avoids footprint")
		if game.entities[barracks].complete:
			break
	check(game.entities[barracks].complete, "worker completed recruitment post")
	game.stockpile[Skirmish.HUMAN] = 40
	check(game.issue(Skirmish.HUMAN, "train", barracks, "melee").ok, "melee queued")
	check(game.issue(Skirmish.HUMAN, "train", barracks, "ranged").ok, "ranged queued")
	for i in range(150):
		game.tick()
	check(game._find(Skirmish.HUMAN, "melee") != -1, "melee produced")
	check(game._find(Skirmish.HUMAN, "ranged") != -1, "ranged produced")
	var melee: int = game._find(Skirmish.HUMAN, "melee")
	var enemy_worker: int = game._find(Skirmish.COMPUTER, "worker")
	check(not game.issue(Skirmish.HUMAN, "attack", melee, worker).ok, "friendly attack rejected")
	check(game.issue(Skirmish.HUMAN, "attack", melee, enemy_worker).reason == "target_not_visible", "hidden target rejected")
	game.entities[melee].pos = Vector2i(14, 17)
	game.entities[enemy_worker].pos = Vector2i(15, 17)
	game._refresh_visibility()
	check(game.issue(Skirmish.HUMAN, "attack", melee, enemy_worker).ok, "enemy attack accepted")
	var melee_fight = Bare.strip(Skirmish.new())
	var melee_post: int = melee_fight._find(Skirmish.COMPUTER, "command_post")
	var nearby_melee: int = melee_fight._add_entity(Skirmish.HUMAN, "melee", Vector2i(15, 17))
	melee_fight._refresh_visibility()
	check(melee_fight.issue(Skirmish.HUMAN, "attack", nearby_melee, melee_post).ok, "melee post attack accepted")
	var post_hp: int = melee_fight.entities[melee_post].hp
	melee_fight.tick()
	check(melee_fight.entities[melee_post].hp == post_hp - 2, "adjacent melee applies armor-adjusted damage")
	var ranged_fight = Bare.strip(Skirmish.new())
	var ranged_post: int = ranged_fight._find(Skirmish.COMPUTER, "command_post")
	var nearby_ranged: int = ranged_fight._add_entity(Skirmish.HUMAN, "ranged", Vector2i(14, 17))
	ranged_fight._refresh_visibility()
	check(ranged_fight.issue(Skirmish.HUMAN, "attack", nearby_ranged, ranged_post).ok, "ranged post attack accepted")
	var ranged_hp: int = ranged_fight.entities[ranged_post].hp
	ranged_fight.tick()
	check(ranged_fight.entities[ranged_post].hp == ranged_hp and ranged_fight.projectiles.size() == 1, "ranged projectile travels from distance")
	for i in range(3):
		ranged_fight.tick()
	check(ranged_fight.entities[ranged_post].hp == ranged_hp - 1, "ranged projectile applies armor-adjusted damage")
	var cleared = Bare.strip(Skirmish.new())
	var blocker: int = cleared._add_entity(Skirmish.COMPUTER, "barracks", Vector2i(13, 11))
	cleared.entities[blocker].hp = 2
	var attacker: int = cleared._add_entity(Skirmish.HUMAN, "melee", Vector2i(12, 11))
	cleared._refresh_visibility()
	check(not cleared.issue(Skirmish.HUMAN, "move", attacker, Vector2i(13, 11)).ok, "living building blocks path")
	check(cleared.issue(Skirmish.HUMAN, "attack", attacker, blocker).ok, "building attack accepted")
	cleared.tick()
	check(not cleared.entities.has(blocker), "destroyed building removed")
	check(cleared.issue(Skirmish.HUMAN, "move", attacker, Vector2i(13, 11)).ok, "destroyed footprint opens path")
	var rerouted = Bare.strip(Skirmish.new())
	var reroute_worker: int = rerouted._find(Skirmish.HUMAN, "worker")
	var origin: Vector2i = rerouted.entities[reroute_worker].pos
	var destination := Vector2i(15, 8)
	var first_route: Array[Vector2i] = rerouted._route_to(origin, destination)
	check(first_route.size() > 2, "route fixture reaches distant tile")
	if first_route.size() > 2:
		var blocked_tile: Vector2i = first_route[1]
		rerouted._add_entity(Skirmish.HUMAN, "barracks", blocked_tile)
		var alternate: Array[Vector2i] = rerouted._route_to(origin, destination)
		check(not alternate.is_empty() and blocked_tile not in alternate,
			"new building invalidates a same-tick move route")
	var replay_a = Bare.strip(Skirmish.new())
	var replay_b = Bare.strip(Skirmish.new())
	for copy in [replay_a, replay_b]:
		copy.issue(Skirmish.HUMAN, "gather", copy._find(Skirmish.HUMAN, "worker"), Skirmish.RESOURCE_POS[Skirmish.HUMAN])
		for i in range(300):
			copy.tick()
	check(replay_a.snapshot() == replay_b.snapshot(), "replay state equal")
	check(replay_a.state_hash() == replay_b.state_hash(), "replay final state hash equal")
	check(replay_a.command_log == replay_b.command_log, "replay command log equal")
	var opponent = Skirmish.new()
	for i in range(6000):
		opponent.tick()
		if opponent.result != "":
			break
	var ai_melee: bool = opponent.command_log.any(func(order: Dictionary) -> bool: return order.side == Skirmish.COMPUTER and order.kind == "train" and order.target == "melee")
	var ai_ranged: bool = opponent.command_log.any(func(order: Dictionary) -> bool: return order.side == Skirmish.COMPUTER and order.kind == "train" and order.target == "ranged")
	var ai_objective: bool = opponent.command_log.any(func(order: Dictionary) -> bool: return order.side == Skirmish.COMPUTER and order.kind in ["move", "attack", "attack_move"])
	check(ai_melee and ai_ranged and ai_objective and opponent.result == "loss", "opponent trains mixed roles, issues objective orders and finishes an idle match")
	var win = Bare.strip(Skirmish.new())
	var enemy_post: int = win._find(Skirmish.COMPUTER, "command_post")
	win.entities[enemy_post].hp = 0
	win.tick()
	check(win.result == "win", "opponent post destruction wins")
	var terminal_tick: int = win.terminal_tick
	win.tick()
	check(win.terminal_tick == terminal_tick and not win.issue(Skirmish.HUMAN, "move", win._find(Skirmish.HUMAN, "worker"), Vector2i(5, 2)).ok, "terminal result freezes commands")
	var loss = Bare.strip(Skirmish.new())
	loss.entities[loss._find(Skirmish.HUMAN, "command_post")].hp = 0
	loss.tick()
	check(loss.result == "loss", "own post destruction loses")
	var draw = Bare.strip(Skirmish.new())
	draw.tick_number = Skirmish.DRAW_TICK - 1
	draw.tick()
	check(draw.result == "draw", "15-minute limit draws")
	var simultaneous = Bare.strip(Skirmish.new())
	simultaneous.entities[simultaneous._find(Skirmish.HUMAN, "command_post")].hp = 0
	simultaneous.entities[simultaneous._find(Skirmish.COMPUTER, "command_post")].hp = 0
	simultaneous.tick()
	check(simultaneous.result == "draw", "simultaneous post destruction draws")
	if not failed:
		print("Solo skirmish checks passed: economy, production, combat orders, replay, win/loss/draw")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failed = true
