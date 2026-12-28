extends RefCounted
## A pixel art character that turns to eight directions. Art and timing come from
## assets/pixel-pack.json (made by art/pixel/hoja.py); this picks the drawing for an action,
## a heading and a moment. View only: nothing here reaches the simulation.

const PACK := "res://assets/pixel-pack.json"
const LOOPS := ["idle", "walk", "work", "carry", "party", "serve"]
# Clockwise from east. The left-facing three are mirrors of the right-facing ones.
const SIDES := ["E", "SE", "S", "SE", "E", "NE", "N", "NE"]

var actors: Dictionary = {}
var sheets: Dictionary = {}
var cells: Dictionary = {}

func _init() -> void:
	actors = JSON.parse_string(FileAccess.get_file_as_string(PACK)).actors

static func turn(heading: Vector2) -> int:
	# The ground is drawn half as tall as it is wide, so stretch it back before measuring.
	return posmod(roundi(Vector2(heading.x, heading.y * 2.0).angle() / (PI / 4.0)), 8)

func length(who: String, act: String) -> float:
	var total := 0.0
	for cell in actors[who].acts[act].S:
		total += float(cell[6])
	return total

## {texture, origin, flip} for `who` in `color` doing `act` for `ms` milliseconds.
func pose(who: String, color: String, act: String, heading: Vector2, ms: float) -> Dictionary:
	var way := turn(heading)
	var side: String = SIDES[way]
	var strip: Array = actors[who].acts[act][side]
	var left := fposmod(ms, length(who, act)) if act in LOOPS else maxf(0.0, ms)
	var index := 0
	while index < strip.size() - 1 and left >= float(strip[index][6]):
		left -= float(strip[index][6])
		index += 1
	var key := "%s/%s/%s/%s/%d" % [who, color, act, side, index]
	var cell: Array = strip[index]
	if not cells.has(key):
		var sheet := "res://assets/render/pixel/%s_%s.png" % [who, color]
		if not sheets.has(sheet):
			sheets[sheet] = load(sheet)
		var piece := AtlasTexture.new()
		piece.atlas = sheets[sheet]
		piece.region = Rect2(cell[0], cell[1], cell[2], cell[3])
		cells[key] = piece
	return {"texture": cells[key], "origin": Vector2(cell[4], cell[5]), "flip": way in [3, 4, 5]}
