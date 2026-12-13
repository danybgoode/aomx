extends RefCounted
## La Mudanza: the packing puzzle. Pure logic, no nodes: the truck is an 8 × 8 grid seen
## from the back doors, floor at the bottom. Drop moving boxes from a tray of three; a full
## row or column gets loaded and leaves the truck. Every change goes through act(), which
## records it, so the same level and the same taps always end the same way.
##
## Specials, each with one rule:
## - garrafón: heavy. It sits on the floor or on top of something.
## - bocina: when its line is loaded it blasts its row and its column too.
## - planta: fragile. Nothing goes right on top of it; load it with its row.
##
## Boosters, earned by playing, are actions too: a small box anywhere [-1, x, y], the
## hammer takes one box out [-2, x, y]. When nothing in the tray fits the truck is
## "stuck": a booster can save it, or giving up [-3, 0, 0] ends it. Undo replays the
## level without its last action, so a recording is always just what's in the truck.

const SIZE := 8
const TRAY := 3
const EMPTY := 0
const BOX := 1
const CLUTTER := 2
const GARRAFON := 3
const BOCINA := 4
const PLANTA := 5
const MAX_ACTIONS := 200
const LINE_POINTS := 10
const PLANT_POINTS := 25
const LEFT_POINTS := 5
const BOX_BOOST := -1
const HAMMER := -2
const GIVE_UP := -3
const BOOSTERS := ["undo", "box", "hammer"]

static var _content: Dictionary
static var _pieces: Dictionary

static func content() -> Dictionary:
	if _content.is_empty():
		_content = JSON.parse_string(FileAccess.get_file_as_string("res://content/mudanza.v1.json"))
	return _content

static func rules() -> String:
	return str(content().rules)

static func piece(id: String) -> Dictionary:
	if _pieces.is_empty():
		for entry in content().pieces:
			_pieces[str(entry.id)] = entry
	return _pieces.get(id, {})

static func levels() -> Array:
	return content().get("levels", [])

## Levels are numbered from 1.
static func level_of(number: int) -> Dictionary:
	var all := levels()
	return all[number - 1] if number >= 1 and number <= all.size() else {}

## The cell a piece kind leaves in the truck.
static func cell_of(id: String) -> int:
	match str(piece(id).get("kind", "box")):
		"garrafon":
			return GARRAFON
		"bocina":
			return BOCINA
	return BOX

## The width and height of a piece, in cells.
static func extent(id: String) -> Vector2i:
	var out := Vector2i.ZERO
	for c in piece(id).get("cells", []):
		out.x = maxi(out.x, int(c[0]) + 1)
		out.y = maxi(out.y, int(c[1]) + 1)
	return out

var number := 0
var def: Dictionary
var grid := PackedInt32Array()
var queue: Array = []
var next := 0
var tray: Array = []
var actions: Array = []
var lines := 0
var goal_lines := 0
var plants_total := 0
var plants_loaded := 0
var score := 0
var phase := "play" # play, stuck (nothing in the tray fits), won, lost
var lost_reason := "" # room: gave up stuck · boxes: the tray ran out
var placed := 0
var boosted := 0 # boosters used, undo included
## What the last act did, for the view to animate: cells, rows, cols, blasts, plants, points.
var last: Dictionary = {}

## `level` is a level number from the content, or a whole level definition (the generator's).
func _init(level: Variant = 1) -> void:
	def = level if level is Dictionary else level_of(int(level))
	_reset()

func _reset() -> void:
	number = int(def.get("id", 0))
	next = 0
	actions = []
	lines = 0
	plants_loaded = 0
	score = 0
	phase = "play"
	lost_reason = ""
	placed = 0
	last = {}
	grid = PackedInt32Array()
	grid.resize(SIZE * SIZE)
	grid.fill(EMPTY)
	for c in def.get("clutter", []):
		grid[int(c[1]) * SIZE + int(c[0])] = CLUTTER
	for c in def.get("plants", []):
		grid[int(c[1]) * SIZE + int(c[0])] = PLANTA
	plants_total = def.get("plants", []).size()
	goal_lines = int(def.get("goal", 0))
	queue = def.get("pieces", []).duplicate()
	_refill()

func _refill() -> void:
	tray = []
	for i in TRAY:
		tray.append(str(queue[next]) if next < queue.size() else "")
		next += 1 if next < queue.size() else 0

## Boxes still to place: the tray plus what's still on the sidewalk.
func left() -> int:
	return tray.filter(func(id: String) -> bool: return not id.is_empty()).size() + queue.size() - next

func supply() -> int:
	return queue.size()

func goal_met() -> bool:
	return lines >= goal_lines and plants_loaded >= plants_total

## Stars for a finished level: one for loading the truck, more for boxes to spare.
func stars() -> int:
	if phase != "won":
		return 0
	var bands: Array = def.get("stars", [1, 1])
	return 3 if left() >= int(bands[1]) else 2 if left() >= int(bands[0]) else 1

static func fits_on(cells: PackedInt32Array, id: String, x: int, y: int) -> bool:
	var shape: Dictionary = piece(id)
	if shape.is_empty():
		return false
	for c in shape.cells:
		var cx := x + int(c[0])
		var cy := y + int(c[1])
		if cx < 0 or cy < 0 or cx >= SIZE or cy >= SIZE or cells[cy * SIZE + cx] != EMPTY:
			return false
		# Nothing goes right on top of a plant.
		if cy + 1 < SIZE and cells[(cy + 1) * SIZE + cx] == PLANTA:
			return false
	if shape.get("kind") == "garrafon":
		var gx := x + int(shape.cells[0][0])
		var gy := y + int(shape.cells[0][1])
		if gy + 1 < SIZE and cells[(gy + 1) * SIZE + gx] == EMPTY:
			return false
	return true

## Places a piece on a copy of the grid and loads what's full. Empty when it doesn't fit.
## Returns {grid, rows, cols, blasts, cleared, plants}: rows and cols are the full lines.
static func settle(cells: PackedInt32Array, id: String, x: int, y: int) -> Dictionary:
	if not fits_on(cells, id, x, y):
		return {}
	var out := cells.duplicate()
	var kind := cell_of(id)
	for c in piece(id).cells:
		out[(y + int(c[1])) * SIZE + x + int(c[0])] = kind
	var rows: Array = []
	var cols: Array = []
	for i in SIZE:
		var row_full := true
		var col_full := true
		for j in SIZE:
			row_full = row_full and out[i * SIZE + j] != EMPTY
			col_full = col_full and out[j * SIZE + i] != EMPTY
		if row_full:
			rows.append(i)
		if col_full:
			cols.append(i)
	var clear := {}
	for r in rows:
		for j in SIZE:
			clear[r * SIZE + j] = true
	for c in cols:
		for j in SIZE:
			clear[j * SIZE + c] = true
	# A loaded speaker blasts its row and column; a blast that reaches another speaker sets it off.
	var blasts: Array = []
	var fired := {}
	var going := true
	while going:
		going = false
		for at in clear.keys():
			if out[at] == BOCINA and not fired.has(at):
				fired[at] = true
				blasts.append(at)
				going = true
				var bx: int = at % SIZE
				var by: int = at / SIZE
				for j in SIZE:
					clear[by * SIZE + j] = true
					clear[j * SIZE + bx] = true
	var plants := 0
	var cleared: Array = clear.keys()
	cleared.sort()
	for at in cleared:
		plants += 1 if out[at] == PLANTA else 0
		out[at] = EMPTY
	return {"grid": out, "rows": rows, "cols": cols, "blasts": blasts, "cleared": cleared, "plants": plants}

func fits(id: String, x: int, y: int) -> bool:
	return fits_on(grid, id, x, y)

func can_place(id: String) -> bool:
	if id.is_empty():
		return false
	for y in SIZE:
		for x in SIZE:
			if fits_on(grid, id, x, y):
				return true
	return false

## Places tray slot `slot` with its top-left cell at (x, y), or plays a booster (a
## negative slot). Returns "" or why not.
func act(slot: int, x: int, y: int) -> String:
	if slot < 0:
		return _boost(slot, x, y)
	if phase != "play":
		return "over"
	if slot >= tray.size() or str(tray[slot]).is_empty():
		return "slot"
	var id: String = tray[slot]
	var result := settle(grid, id, x, y)
	if result.is_empty():
		return "no_room"
	actions.append([slot, x, y])
	grid = result.grid
	placed += 1
	var full: int = result.rows.size() + result.cols.size()
	lines += full
	plants_loaded += int(result.plants)
	var points: int = piece(id).cells.size() + LINE_POINTS * full * full + PLANT_POINTS * int(result.plants) + LINE_POINTS * result.blasts.size()
	score += points
	var cells: Array = piece(id).cells.map(func(c: Array) -> Vector2i: return Vector2i(x + int(c[0]), y + int(c[1])))
	last = {"id": id, "cells": cells, "rows": result.rows, "cols": result.cols, "blasts": result.blasts, "cleared": result.cleared, "plants": result.plants, "points": points}
	tray[slot] = ""
	if tray.all(func(entry: String) -> bool: return entry.is_empty()):
		_refill()
	_after()
	return ""

func _after() -> void:
	if goal_met():
		phase = "won"
		score += LEFT_POINTS * left()
	elif left() == 0:
		phase = "lost"
		lost_reason = "boxes"
	else:
		phase = "play" if tray.any(can_place) else "stuck"

func _boost(kind: int, x: int, y: int) -> String:
	if kind == GIVE_UP:
		if phase != "stuck" and phase != "play":
			return "over"
		actions.append([GIVE_UP, 0, 0])
		phase = "lost"
		lost_reason = "room"
		return ""
	if phase != "play" and phase != "stuck":
		return "over"
	if x < 0 or y < 0 or x >= SIZE or y >= SIZE:
		return "no_room"
	if kind == BOX_BOOST:
		var result := settle(grid, "c1", x, y)
		if result.is_empty():
			return "no_room"
		grid = result.grid
		var full: int = result.rows.size() + result.cols.size()
		lines += full
		plants_loaded += int(result.plants)
		var points: int = 1 + LINE_POINTS * full * full + PLANT_POINTS * int(result.plants) + LINE_POINTS * result.blasts.size()
		score += points
		last = {"id": "c1", "cells": [Vector2i(x, y)], "rows": result.rows, "cols": result.cols, "blasts": result.blasts, "cleared": result.cleared, "plants": result.plants, "points": points}
	elif kind == HAMMER:
		var at := y * SIZE + x
		if grid[at] == EMPTY or grid[at] == PLANTA:
			return "no_box"
		grid[at] = EMPTY
		last = {"id": "hammer", "cells": [Vector2i(x, y)], "rows": [], "cols": [], "blasts": [], "cleared": [at], "plants": 0, "points": 0}
	else:
		return "slot"
	actions.append([kind, x, y])
	boosted += 1
	_after()
	return ""

## Takes the last action back by replaying the level without it.
func undo() -> bool:
	if actions.is_empty() or phase == "won" or phase == "lost":
		return false
	var keep: Array = actions.slice(0, -1)
	var used := boosted + 1
	_reset()
	for step in keep:
		act(int(step[0]), int(step[1]), int(step[2]))
	boosted = used
	last = {}
	return true

func recording() -> Dictionary:
	return {"mode": "mudanza", "rules": rules(), "level": number, "actions": actions.duplicate(true),
		"result": {"won": phase == "won", "score": score, "stars": stars(), "left": left(), "lines": lines, "boosted": boosted}}

## Rebuilds a recorded level and says whether its claimed result is true.
static func verify(record: Variant) -> Dictionary:
	if not record is Dictionary or record.get("rules") != rules():
		return {"ok": false, "reason": "version_mismatch"}
	var at: Variant = record.get("level")
	if not (at is int or at is float) or level_of(int(at)).is_empty() or not record.get("actions") is Array or record.actions.size() > MAX_ACTIONS or not record.get("result") is Dictionary:
		return {"ok": false, "reason": "recording_invalid"}
	var game = new(int(at))
	for i in record.actions.size():
		var step: Variant = record.actions[i]
		if not step is Array or step.size() != 3 or not step.all(func(v: Variant) -> bool: return v is int or v is float):
			return {"ok": false, "reason": "recording_invalid", "index": i}
		if not game.act(int(step[0]), int(step[1]), int(step[2])).is_empty():
			return {"ok": false, "reason": "illegal_action", "index": i}
	if game.phase == "play" or game.phase == "stuck":
		return {"ok": false, "reason": "unfinished"}
	if game.score != int(record.result.get("score", -1)) or (game.phase == "won") != bool(record.result.get("won", false)):
		return {"ok": false, "reason": "result_mismatch"}
	return {"ok": true, "won": game.phase == "won", "score": game.score, "stars": game.stars(), "boosted": game.boosted}
