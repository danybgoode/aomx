extends RefCounted
## The packer: a plain bot for La Mudanza. It tries every order of the boxes in the tray,
## places each one where the truck looks tidiest afterwards, and plays the first move of
## the best order. The level generator uses it to prove a level can be finished.

const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
const N := Puzzle.SIZE

## The next [slot, x, y] for `game`, or [] when nothing fits.
static func next(game: Puzzle) -> Array:
	var slots: Array = []
	for i in game.tray.size():
		if not str(game.tray[i]).is_empty():
			slots.append(i)
	var best_value := -INF
	var best_move: Array = []
	var best_count := -1
	for order in _orders(slots):
		var cells := game.grid
		var value := 0.0
		var first: Array = []
		var count := 0
		var plants_left := game.plants_total - game.plants_loaded
		for slot in order:
			var pick := _best(cells, str(game.tray[slot]), plants_left > 0)
			if pick.is_empty():
				break
			if first.is_empty():
				first = [slot, pick.x, pick.y]
			value += pick.gain
			plants_left -= int(pick.result.plants)
			cells = pick.result.grid
			count += 1
		if first.is_empty():
			continue
		value += shape(cells, plants_left > 0)
		if count > best_count or (count == best_count and value > best_value):
			best_count = count
			best_value = value
			best_move = first
	return best_move

static func _orders(slots: Array) -> Array:
	if slots.size() <= 1:
		return [slots]
	var out: Array = []
	for i in slots.size():
		var rest := slots.duplicate()
		var head: Variant = rest.pop_at(i)
		for tail in _orders(rest):
			out.append([head] + tail)
	return out

static func _best(cells: PackedInt32Array, id: String, want_plants: bool) -> Dictionary:
	var best: Dictionary = {}
	for y in N:
		for x in N:
			var result := Puzzle.settle(cells, id, x, y)
			if result.is_empty():
				continue
			var gain: float = 100.0 * (result.rows.size() + result.cols.size()) + 160.0 * int(result.plants) + 10.0 * result.blasts.size()
			var value: float = gain + shape(result.grid, want_plants)
			if best.is_empty() or value > best.value:
				best = {"x": x, "y": y, "gain": gain, "value": value, "result": result}
	return best

## How tidy a truck is: nearly full lines are good, boxed-in gaps and blocked plants are bad.
static func shape(cells: PackedInt32Array, want_plants: bool) -> float:
	var value := 0.0
	var free := 0
	for i in N:
		var row := 0
		var col := 0
		for j in N:
			row += 1 if cells[i * N + j] != Puzzle.EMPTY else 0
			col += 1 if cells[j * N + i] != Puzzle.EMPTY else 0
		value += 0.6 * (row * row + col * col)
	for y in N:
		for x in N:
			var at := y * N + x
			if cells[at] != Puzzle.EMPTY:
				if cells[at] == Puzzle.PLANTA and want_plants:
					# A plant's row is the way out: reward filling it.
					var row_fill := 0
					for j in N:
						row_fill += 1 if cells[y * N + j] != Puzzle.EMPTY else 0
					value += 4.0 * row_fill
				continue
			free += 1
			var walls := 0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				walls += 1 if nx < 0 or ny < 0 or nx >= N or ny >= N or cells[ny * N + nx] != Puzzle.EMPTY else 0
			value -= 14.0 if walls == 4 else 5.0 if walls == 3 else 0.0
	# Room to move matters more than anything once the truck fills up.
	value += 1.5 * free
	return value

## Plays a whole level; returns the finished game.
static func play(game: Puzzle) -> Puzzle:
	while game.phase == "play":
		var move := next(game)
		if move.is_empty() or not game.act(move[0], move[1], move[2]).is_empty():
			break
	if game.phase == "stuck":
		game.act(Puzzle.GIVE_UP, 0, 0)
	return game

## A careless packer: every box goes in the first place it fits, in tray order. The
## generator throws out late levels this one wins with stars to spare.
static func first_fit(game: Puzzle) -> Puzzle:
	while game.phase == "play":
		var moved := false
		for slot in game.tray.size():
			var id := str(game.tray[slot])
			if id.is_empty() or moved:
				continue
			for at in N * N:
				if game.fits(id, at % N, at / N):
					game.act(slot, at % N, at / N)
					moved = true
					break
		if not moved:
			break
	if game.phase == "stuck":
		game.act(Puzzle.GIVE_UP, 0, 0)
	return game
