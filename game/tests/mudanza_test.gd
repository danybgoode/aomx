extends SceneTree

# La Mudanza: the rules hold, every level ships with a proof it can be finished, the
# curve climbs, recordings verify, and the block meta adds up.
const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
const Bot = preload("res://pocket/mudanza/bot.gd")
const Generator = preload("res://pocket/mudanza/generator.gd")
const N := Puzzle.SIZE
var failed := false

func _initialize() -> void:
	_content()
	_rules()
	_levels()
	_verify()
	if failed:
		quit(1)
	else:
		print("La Mudanza checks passed")
		quit(0)

func _content() -> void:
	var content := Puzzle.content()
	check(Puzzle.rules() == "mudanza-1", "the rules version is mudanza-1")
	var ids := {}
	for entry in content.pieces:
		check(not ids.has(entry.id), "piece %s is listed once" % entry.id)
		ids[entry.id] = true
		var ext := Puzzle.extent(entry.id)
		check(ext.x >= 1 and ext.x <= 5 and ext.y >= 1 and ext.y <= 5 and int(entry.weight) >= 1, "piece %s has a sensible shape" % entry.id)
		var cells: Array = entry.cells
		check(cells.any(func(c: Array) -> bool: return int(c[0]) == 0) and cells.any(func(c: Array) -> bool: return int(c[1]) == 0), "piece %s starts at its top-left" % entry.id)
	var total := 0
	var rent := int(content.block.rent_start)
	for entry in content.block.steps:
		total += int(entry.cost)
		rent += int(entry.rent)
		check(not str(entry.name).is_empty() and not str(entry.note).is_empty(), "renovation %s has a name and a note" % entry.id)
	check(total <= Puzzle.levels().size() * 2, "the whole block costs no more than two stars a level (%d)" % total)
	check(rent > int(content.block.rent_start), "renovating raises the rent")

func _game(rows: Array, tray: Array) -> Puzzle:
	# A tiny level from a picture: . empty, # old box, P plant.
	var clutter: Array = []
	var plants: Array = []
	for y in rows.size():
		for x in str(rows[y]).length():
			var ch: String = rows[y][x]
			if ch == "#":
				clutter.append([x, y])
			elif ch == "P":
				plants.append([x, y])
	return Puzzle.new({"id": 0, "goal": 99, "clutter": clutter, "plants": plants, "pieces": tray + ["c1", "c1", "c1", "c1", "c1", "c1"], "stars": [1, 2]})

func _rules() -> void:
	# A full row loads and leaves the truck.
	var g := _game(["........", "........", "........", "........", "........", "........", "........", "######.."], ["d2h", "c1", "c1"])
	check(g.act(0, 6, 7).is_empty() and g.lines == 1 and g.grid[7 * N] == Puzzle.EMPTY, "a full row is loaded and leaves")
	check(g.score == 2 + Puzzle.LINE_POINTS, "a line scores ten plus the cells")
	# Two lines at once score four times one.
	var g2 := _game(["#######.", "#######.", "........", "........", "........", "........", "........", "........"], ["d2v", "c1", "c1"])
	check(g2.act(0, 7, 0).is_empty() and g2.lines == 2 and g2.score == 2 + 4 * Puzzle.LINE_POINTS, "two lines at once score four times one")
	# Boxes can't overlap or leave the truck.
	var g3 := _game(["#.......", "........", "........", "........", "........", "........", "........", "........"], ["d2h", "i3h", "c1"])
	check(g3.act(0, 0, 0) == "no_room", "a box can't go on top of another")
	check(g3.act(1, 6, 3) == "no_room", "a box can't stick out of the truck")
	check(g3.act(5, 0, 1) == "slot", "only the three tray slots can be played")
	# The garrafón sits on the floor or on something.
	var g4 := _game(["........", "........", "........", "........", "........", "........", "...#....", "........"], ["garrafon", "garrafon", "garrafon"])
	check(g4.act(0, 0, 3) == "no_room", "a garrafón can't float")
	check(g4.act(0, 0, 7).is_empty(), "a garrafón goes on the floor")
	check(g4.act(1, 3, 5).is_empty(), "a garrafón goes on top of a box")
	# Nothing right on top of a plant; its row loads it.
	var g5 := _game(["........", "........", "........", "........", "........", "........", "........", "P######."], ["c1", "c1", "o2"])
	check(g5.act(0, 0, 6) == "no_room", "nothing goes right on top of a plant")
	check(g5.act(0, 7, 7).is_empty() and g5.plants_loaded == 1 and g5.score == 1 + Puzzle.LINE_POINTS + Puzzle.PLANT_POINTS, "a plant's row loads it")
	# A loaded speaker blasts its row and column.
	var g6 := _game(["........", "........", "........", "...#....", "........", "........", "........", "###.####"], ["bocina", "c1", "c1"])
	check(g6.act(0, 3, 7).is_empty() and g6.lines == 1 and g6.last.blasts.size() == 1 and g6.grid[3 * N + 3] == Puzzle.EMPTY, "a speaker blasts its column too")
	# Out of room ends the level.
	var full: Array = []
	for y in N:
		full.append("########".substr(0, N - 1) + "." if y % 2 == 0 else ".#######")
	var g7 := Puzzle.new({"id": 0, "goal": 9, "clutter": [], "plants": [], "pieces": ["o2", "o2", "o2"], "stars": [1, 2]})
	for y in N:
		for x in N:
			if (x + y) % 2 == 0:
				g7.grid[y * N + x] = Puzzle.CLUTTER
	check(not g7.can_place("o2"), "a 2 × 2 box finds no room in a checkerboard")
	var g8 := _game(["........"], ["c1", "c1", "c1"])
	g8.goal_lines = 99
	check(g8.left() == 9, "the tray and the sidewalk count as boxes left")

func _levels() -> void:
	var all := Puzzle.levels()
	check(all.size() == 60, "60 levels ship (%d)" % all.size())
	var spare_before := 99
	var goal_before := 0
	for i in all.size():
		var level: Dictionary = all[i]
		check(int(level.id) == i + 1, "level %d is numbered in order" % (i + 1))
		var g := Puzzle.new(i + 1)
		var plants_ok: bool = level.plants.all(func(p: Array) -> bool: return int(p[1]) == 0 or g.grid[(int(p[1]) - 1) * N + int(p[0])] == Puzzle.EMPTY)
		check(plants_ok, "level %d: nothing starts on top of a plant" % (i + 1))
		for step in level.solution:
			if not g.act(int(step[0]), int(step[1]), int(step[2])).is_empty():
				break
		check(g.phase == "won", "level %d: the shipped solution loads the truck" % (i + 1))
		check(g.left() == int(level.stars[1]) and g.stars() == 3, "level %d: the solution earns three stars" % (i + 1))
		var p := Generator.params(i + 1)
		check(int(level.goal) >= goal_before, "level %d: the goal never drops" % (i + 1))
		check(int(p.spare) <= spare_before, "level %d: the spare never grows" % (i + 1))
		goal_before = int(level.goal)
		spare_before = int(p.spare)
		check(level.pieces.size() <= Generator.MAX_USED + 8, "level %d: short enough for a bus ride" % (i + 1))
	check(all.filter(func(l: Dictionary) -> bool: return not l.plants.is_empty()).size() >= 10, "plants show up in at least ten levels")
	check(all.any(func(l: Dictionary) -> bool: return "bocina" in l.pieces) and all.any(func(l: Dictionary) -> bool: return "garrafon" in l.pieces), "garrafones and speakers show up")
	check(not all.slice(0, 5).any(func(l: Dictionary) -> bool: return "garrafon" in l.pieces or "bocina" in l.pieces), "the first five levels are plain boxes")
	# The generator is deterministic: the same number and seed make the same level.
	var again := Generator.make(7, int(all[6].seed))
	check(JSON.stringify(JSON.parse_string(JSON.stringify([again.pieces, again.clutter, again.solution]))) == JSON.stringify([all[6].pieces, all[6].clutter, all[6].solution]), "the generator makes level 7 the same way twice")

func _verify() -> void:
	var g := Bot.play(Puzzle.new(3))
	var record: Dictionary = JSON.parse_string(JSON.stringify(g.recording()))
	check(record.mode == "mudanza" and Puzzle.verify(record).ok, "a played level verifies")
	record.result.score += 1
	check(Puzzle.verify(record).reason == "result_mismatch", "a changed score doesn't verify")
	record.result.score -= 1
	record.actions[0] = [0, 9, 9]
	check(not Puzzle.verify(record).ok, "an impossible tap doesn't verify")
	record = JSON.parse_string(JSON.stringify(g.recording()))
	record.rules = "mudanza-0"
	check(Puzzle.verify(record).reason == "version_mismatch", "another rules version is refused")
	var lost := Puzzle.new({"id": 0, "goal": 50, "clutter": [], "plants": [], "pieces": ["o3", "o3", "o3", "o3", "o3", "o3", "o3", "o3"], "stars": [1, 2]})
	Bot.play(lost)
	check(lost.phase == "lost" and lost.stars() == 0, "a truck that can't take more ends the level, no stars")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: " + label)
