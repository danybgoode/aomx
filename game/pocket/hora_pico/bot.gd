extends RefCounted
## A plain Hora Pico player for tests and balance: it fills the corners that see the
## most street, mixes its neighbors, upgrades once the corners are full, and takes
## the first card it's offered.

const Run = preload("res://pocket/hora_pico/run.gd")
const MIX := ["taquero", "godin", "asambleista", "bicitaxista", "barista", "godin", "taquero", "bicitaxista", "asambleista"]

static func play(seed: int, map_id: String, skill: int = 1, level: int = 1) -> Run:
	var run := Run.new(seed, map_id, level)
	while run.phase != "over":
		if run.phase == "pick":
			run.act({"a": "pick", "i": 0})
			continue
		if run.phase == "card":
			run.act({"a": "card", "i": 0})
			continue
		spend(run, skill)
		run.act({"a": "wave"})
	return run

## Corners ranked by how much street they see from a melee reach.
static func ranked_slots(run: Run) -> Array:
	var tiles := {}
	var path: Array = run.street().path
	for i in range(1, path.size()):
		var a := Vector2i(int(path[i - 1][0]), int(path[i - 1][1]))
		var b := Vector2i(int(path[i][0]), int(path[i][1]))
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var at := a
		while at != b:
			tiles[at] = true
			at += step
		tiles[b] = true
	var order: Array = range(run.street().slots.size())
	var seen := func(slot: int) -> int:
		var s: Array = run.street().slots[slot]
		return tiles.keys().filter(func(t: Vector2i) -> bool: return absi(t.x - int(s[0])) <= 1 and absi(t.y - int(s[1])) <= 1).size()
	order.sort_custom(func(a: int, b: int) -> bool: return seen.call(a) > seen.call(b) if seen.call(a) != seen.call(b) else a < b)
	return order

static func spend(run: Run, skill: int) -> void:
	var order := ranked_slots(run)
	var placed := 0
	for slot in order:
		if run.towers.has(slot):
			placed += 1
	for slot in order:
		if run.towers.has(slot):
			continue
		var id: String = MIX[placed % MIX.size()] if skill > 0 else "bicitaxista"
		if run.act({"a": "build", "slot": slot, "id": id}).is_empty():
			placed += 1
	if skill > 0:
		var upgraded := true
		while upgraded:
			upgraded = false
			for slot in order:
				if run.towers.has(slot) and run.act({"a": "up", "slot": slot}).is_empty():
					upgraded = true
					break
