extends SceneTree

const Skirmish = preload("res://skirmish.gd")
const Bare = preload("res://tests/support/bare_start.gd")
var failed := false

func _initialize() -> void:
	for faction in [Skirmish.REGIOS, Skirmish.POBLANOS]:
		var game = Bare.strip(Skirmish.new(faction))
		game.ai_enabled = false
		check(not game._wall(Vector2i(20, 19)) and not game._wall(Vector2i(20, 21)), "three open center lanes")
		check(not game._clear_footprint(Vector2i(18, 19)), "construction cannot overlap La Roma")
		var worker: int = game._find(Skirmish.HUMAN, "worker")
		game.entities[worker].pos = Vector2i(19, 20)
		game.tick()
		check(game.district_state == "neutral" and game.district_progress == 0, "workers cannot hold the district")
		game.entities[worker].pos = Vector2i(4, 2)
		var fighter: int = game._add_entity(Skirmish.HUMAN, "melee", Vector2i(19, 20))
		game.tick()
		check(game.district_state == "human_hold" and game.district_progress == 1, "human hold starts at one tick")
		var enemy: int = game._add_entity(Skirmish.COMPUTER, "ranged", Vector2i(21, 20))
		game.tick()
		check(game.district_state == "contested" and game.district_progress == 1, "a contest freezes the hold where it was")
		game.entities[enemy].pos = Vector2i(22, 20)
		game.tick()
		check(game.district_progress == 2, "the hold goes on after the contest")
		game.entities[enemy].pos = Vector2i(30, 32)
		game.entities[fighter].pos = Vector2i(17, 20)
		game.district_progress = 5
		game.tick()
		check(game.district_state == "draining" and game.district_progress == 2 and game.district_side == Skirmish.HUMAN, "an empty center runs out three times faster")
		game.tick()
		check(game.district_state == "neutral" and game.district_progress == 0 and game.district_side == -1, "until it is nobody's")
		game.district_side = Skirmish.HUMAN
		game.district_progress = 4
		game.entities[enemy].pos = Vector2i(21, 20)
		game.tick()
		check(game.district_state == "draining" and game.district_progress == 1, "a rival alone inside undoes your hold first")
		game.tick()
		check(game.district_state == "computer_hold" and game.district_side == Skirmish.COMPUTER and game.district_progress == 1, "and only then starts its own")
		game.entities[enemy].pos = Vector2i(30, 32)
		game.district_side = -1
		game.district_progress = 0
		game.entities[fighter].pos = Vector2i(19, 20)
		for i in range(Skirmish.HOLD_TICKS - 1):
			game.tick()
		check(game.result == "" and game.district_progress == Skirmish.HOLD_TICKS - 1, "hold needs every configured tick")
		game.tick()
		check(game.result == "win" and game.result_reason == "district", "exact configured district win")
		var terminal: int = game.terminal_tick
		game.tick()
		check(game.terminal_tick == terminal and not game.issue(Skirmish.HUMAN, "move", fighter, Vector2i(19, 19)).ok,
			"district finish freezes match")
		var threatened = Bare.strip(Skirmish.new(faction))
		threatened.ai_enabled = false
		threatened._add_entity(Skirmish.COMPUTER, "melee", Vector2i(21, 20))
		for i in range(Skirmish.HOLD_TICKS):
			threatened.tick()
		check(threatened.result == "loss" and threatened.result_reason == "district", "computer district win")
		var precedence = Bare.strip(Skirmish.new(faction))
		precedence.ai_enabled = false
		precedence._add_entity(Skirmish.HUMAN, "melee", Vector2i(19, 20))
		precedence.district_side = Skirmish.HUMAN
		precedence.district_progress = Skirmish.HOLD_TICKS - 1
		precedence.entities[precedence._find(Skirmish.HUMAN, "command_post")].hp = 0
		precedence.tick()
		check(precedence.result == "loss" and precedence.result_reason == "command_post", "post defeat precedes hold")
		var both = Bare.strip(Skirmish.new(faction))
		both.ai_enabled = false
		both._add_entity(Skirmish.HUMAN, "melee", Vector2i(19, 20))
		both.district_side = Skirmish.HUMAN
		both.district_progress = Skirmish.HOLD_TICKS - 1
		both.entities[both._find(Skirmish.HUMAN, "command_post")].hp = 0
		both.entities[both._find(Skirmish.COMPUTER, "command_post")].hp = 0
		both.tick()
		check(both.result == "draw" and both.result_reason == "simultaneous_posts", "simultaneous posts precede hold")
		var replay_a = Bare.strip(Skirmish.new(faction))
		var replay_b = Bare.strip(Skirmish.new(faction))
		for copy in [replay_a, replay_b]:
			copy._add_entity(Skirmish.HUMAN, "melee", Vector2i(19, 20))
			for i in range(400):
				copy.tick()
		check(replay_a.state_hash() == replay_b.state_hash() and replay_a.command_log == replay_b.command_log,
			"district and AI replay deterministically")
		var counter = Bare.strip(Skirmish.new(faction))
		counter._add_entity(Skirmish.HUMAN, "melee", Vector2i(19, 20))
		counter._add_entity(Skirmish.COMPUTER, "ranged", Vector2i(23, 20))
		counter.age_index[Skirmish.COMPUTER] = 3
		counter.tick_number = int(Skirmish.new().content.ai.levels.standard.district_tick) + 19
		counter.tick()
		var ai_order: bool = counter.command_log.any(func(order: Dictionary) -> bool:
			return order.side == Skirmish.COMPUTER and order.kind == "attack" and order.target == counter._find(Skirmish.HUMAN, "melee"))
		check(ai_order, "computer counters human presence through a validated attack order")
		var open_center = Bare.strip(Skirmish.new(faction))
		open_center._add_entity(Skirmish.COMPUTER, "ranged", Vector2i(23, 20))
		open_center.age_index[Skirmish.COMPUTER] = 3
		open_center.tick_number = int(Skirmish.new().content.ai.levels.standard.district_tick) + 19
		open_center.tick()
		var move_order: bool = open_center.command_log.any(func(order: Dictionary) -> bool:
			return order.side == Skirmish.COMPUTER and order.kind == "move" and order.target == [20, 19])
		check(move_order, "computer moves toward district through validated order")
		check(not open_center.entities[open_center._find(Skirmish.COMPUTER, "ranged")].path.is_empty(), "computer has a center route")
		var sole_guard = Bare.strip(Skirmish.new(faction))
		var guard_id: int = sole_guard._add_entity(Skirmish.COMPUTER, "melee", Vector2i(21, 20))
		sole_guard.age_index[Skirmish.COMPUTER] = 3
		sole_guard.tick_number = int(Skirmish.new().content.ai.levels.standard.attack_tick) - 1
		sole_guard.district_side = Skirmish.COMPUTER
		sole_guard.district_progress = 450
		sole_guard.tick()
		check(sole_guard.entities[guard_id].job != "attack" and sole_guard.district_progress == 451,
			"lone melee guard keeps an established district hold")
		var covered_guard = Bare.strip(Skirmish.new(faction))
		covered_guard._add_entity(Skirmish.COMPUTER, "melee", Vector2i(21, 20))
		covered_guard._add_entity(Skirmish.COMPUTER, "ranged", Vector2i(21, 19))
		covered_guard.age_index[Skirmish.COMPUTER] = 3
		covered_guard.tick_number = int(Skirmish.new().content.ai.levels.standard.attack_tick) - 1
		covered_guard.tick()
		check(covered_guard.command_log.any(func(order: Dictionary) -> bool:
			return order.side == Skirmish.COMPUTER and order.kind == "attack_move" and order.target == [4, 4]),
			"covered melee scouts toward the command post without hidden targeting")
		var idle_player = Skirmish.new(faction)
		for i in range(6000):
			idle_player.tick()
			if idle_player.result != "":
				break
		check(idle_player.result == "loss" and idle_player.tick_number > idle_player.hold_unlock_tick(), "active opponent beats an idle human, and only after the center opens")
		check(idle_player.command_log.any(func(order: Dictionary) -> bool:
			return order.side == Skirmish.COMPUTER and order.kind in ["move", "attack_move"]),
			"opponent issues a legal objective route in a normal match")
	if not failed:
		print("District checks passed: hold, contest, drain, precedence, AI counter, replay")
	quit(1 if failed else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL: ", label)
		failed = true
