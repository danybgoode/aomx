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
	_boosters()
	_verify()
	if failed:
		quit(1)
	else:
		print("La Mudanza checks passed")
		quit(0)

func _content() -> void:
	var content := Puzzle.content()
	check(Puzzle.rules() == "mudanza-2", "the rules version is mudanza-2")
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
	check(total <= Generator.MAIN * 2, "the whole block costs no more than two stars a level of the climb (%d)" % total)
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
	check(all.size() >= 560, "560 levels ship: 60 to climb and 500 endless (%d)" % all.size())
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
		if i < Generator.MAIN:
			check(int(level.goal) >= goal_before, "level %d: the goal never drops on the climb" % (i + 1))
			check(int(p.spare) <= spare_before, "level %d: the spare never grows on the climb" % (i + 1))
			goal_before = int(level.goal)
			spare_before = int(p.spare)
		else:
			check(int(level.goal) >= 7 and int(p.spare) <= 5, "level %d: endless boxes stay in the hard half" % (i + 1))
		if i + 1 >= Generator.CURATE_FROM:
			var careless := Bot.first_fit(Puzzle.new(i + 1))
			check(not (careless.phase == "won" and careless.left() >= int(level.stars[0])), "level %d: a careless packer can't win it with stars to spare" % (i + 1))
		check(level.pieces.size() <= Generator.MAX_USED + 8, "level %d: short enough for a bus ride" % (i + 1))
	check(all.filter(func(l: Dictionary) -> bool: return not l.plants.is_empty()).size() >= 100, "plants show up in at least a hundred levels")
	var seen := {}
	for level in all:
		seen[JSON.stringify([level.pieces, level.clutter])] = true
	check(seen.size() == all.size(), "no two levels are the same truck")
	check(all.any(func(l: Dictionary) -> bool: return "bocina" in l.pieces) and all.any(func(l: Dictionary) -> bool: return "garrafon" in l.pieces), "garrafones and speakers show up")
	check(not all.slice(0, 5).any(func(l: Dictionary) -> bool: return "garrafon" in l.pieces or "bocina" in l.pieces), "the first five levels are plain boxes")
	# The generator is deterministic: the same number and seed make the same level.
	var again := Generator.make(7, int(all[6].seed))
	check(JSON.stringify(JSON.parse_string(JSON.stringify([again.pieces, again.clutter, again.solution]))) == JSON.stringify([all[6].pieces, all[6].clutter, all[6].solution]), "the generator makes level 7 the same way twice")

func _boosters() -> void:
	# The small box fills any gap and loads its line.
	var g := _game(["........", "........", "........", "........", "........", "........", "........", "#######."], ["o3", "o3", "o3"])
	check(g.act(Puzzle.BOX_BOOST, 7, 7).is_empty() and g.lines == 1 and g.boosted == 1, "the small box goes anywhere free and loads its line")
	check(g.act(Puzzle.BOX_BOOST, 7, 7).is_empty(), "the small box can go where the line just left")
	check(g.act(Puzzle.BOX_BOOST, 7, 7) == "no_room", "the small box needs a free spot")
	# The hammer knocks out a box, never a plant or a gap.
	var h := _game(["........", "........", "........", "........", "........", "........", "........", "P#......"], ["c1", "c1", "c1"])
	check(h.act(Puzzle.HAMMER, 1, 7).is_empty() and h.grid[7 * N + 1] == Puzzle.EMPTY, "the hammer knocks a box out")
	check(h.act(Puzzle.HAMMER, 0, 7) == "no_box" and h.act(Puzzle.HAMMER, 3, 3) == "no_box", "the hammer leaves plants and gaps alone")
	# Stuck isn't lost: a booster can save it, or you give up.
	var s := Puzzle.new({"id": 0, "goal": 9, "clutter": [], "plants": [], "pieces": ["o3", "o3", "o3", "o3"], "stars": [1, 2]})
	for y in N:
		for x in N:
			if (x + y) % 2 == 0 and not (x < 3 and y < 3):
				s.grid[y * N + x] = Puzzle.CLUTTER
	for y in 3:
		for x in 3:
			s.grid[y * N + x] = Puzzle.CLUTTER if (x + y) % 2 == 0 else Puzzle.EMPTY
	s._after()
	check(s.phase == "stuck", "a tray that fits nowhere leaves the truck stuck, not lost")
	for at in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(2, 2)]:
		s.act(Puzzle.HAMMER, at.x, at.y)
	check(s.phase == "play", "the hammer can make room again")
	check(s.act(Puzzle.GIVE_UP, 0, 0).is_empty() and s.phase == "lost" and s.stars() == 0, "giving up ends the level, no stars")
	# Undo replays the level without the last action.
	var u := Puzzle.new(5)
	for i in 4:
		var move := Bot.next(u)
		u.act(move[0], move[1], move[2])
	var before := [u.grid, u.tray.duplicate(), u.score, u.lines]
	var move := Bot.next(u)
	u.act(move[0], move[1], move[2])
	check(u.undo() and u.actions.size() == 4 and [u.grid, u.tray, u.score, u.lines] == before and u.boosted == 1, "undo puts the truck back exactly as it was")
	var empty := Puzzle.new(5)
	check(not empty.undo(), "nothing to undo on an empty truck")
	# A run with boosters verifies.
	var b := Puzzle.new(9)
	b.act(Puzzle.BOX_BOOST, 0, 0)
	Bot.play(b)
	var record: Dictionary = JSON.parse_string(JSON.stringify(b.recording()))
	check(int(record.actions[0][0]) == Puzzle.BOX_BOOST and Puzzle.verify(record).ok, "a level played with a booster verifies")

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
	record.rules = "mudanza-1"
	check(Puzzle.verify(record).reason == "version_mismatch", "another rules version is refused")
	var lost := Puzzle.new({"id": 0, "goal": 50, "clutter": [], "plants": [], "pieces": ["o3", "o3", "o3", "o3", "o3", "o3", "o3", "o3"], "stars": [1, 2]})
	Bot.play(lost)
	check(lost.phase == "lost" and lost.stars() == 0, "a truck that can't take more ends the level, no stars")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: " + label)
