extends RefCounted
## A pixel art character that turns to eight directions. Art and timing come from
## assets/pixel-pack.json (made by art/pixel/hoja.py); this picks the drawing for an action,
## a heading and a moment. View only: nothing here reaches the simulation.

const PACK := "res://assets/pixel-pack.json"
const CAST := ["foraneo", "asambleista", "godin", "mirrey", "broker", "barista", "bicitaxista", "taquero", "cocinera", "alebrije", "trajinera", "avion", "aviso", "molcajete", "nota"]
const LOOPS := ["idle", "walk", "work", "carry", "party", "serve", "sail"]
# Clockwise from east. The left-facing three are mirrors of the right-facing ones.
const SIDES := ["E", "SE", "S", "SE", "E", "NE", "N", "NE"]

var actors: Dictionary = {}
var sheets: Dictionary = {}
var cells: Dictionary = {}  # who -> color -> act -> side -> index -> picture
var lengths: Dictionary = {}
var together: Texture2D
var spots: Dictionary = {}
var mark: Dictionary = {}

func _init() -> void:
	actors = JSON.parse_string(FileAccess.get_file_as_string(PACK)).actors

## Everybody who fights, their shadows, their marks and a white dot for the bars, all on one sheet: a crowd that shares
## its picture is drawn in a few goes instead of several per person. `marks` is name -> Image.
func gather(marks: Dictionary) -> void:
	var images: Dictionary = {}
	for who: String in CAST:
		for color: String in ["blue", "red"]:
			var path := "res://assets/render/pixel/%s_%s.png" % [who, color]
			if ResourceLoader.exists(path):
				images[path] = (load(path) as Texture2D).get_image()
	for name: String in marks:
		images[name] = marks[name]
	var order: Array = images.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return images[a].get_height() > images[b].get_height() if images[a].get_height() != images[b].get_height() else a < b)
	# Three columns of 1024, always the shortest one next: no phone takes a picture past 4096 either way.
	var tall := [1, 1, 1]
	var across := [0, 0, 0]
	var row := [0, 0, 0]
	spots.clear()
	for name: String in order:
		var size: Vector2i = images[name].get_size()
		var column := 0
		for other in [1, 2]:
			if tall[other] + row[other] < tall[column] + row[column]:
				column = other
		if across[column] + size.x + 2 > 1026:
			tall[column] += row[column] + 2
			across[column] = 0
			row[column] = 0
		spots[name] = Vector2i(1 + column * 1026 + across[column], tall[column])
		across[column] += size.x + 2
		row[column] = maxi(row[column], size.y)
	var sheet := Image.create_empty(3078, maxi(maxi(tall[0] + row[0], tall[1] + row[1]), tall[2] + row[2]) + 1, false, Image.FORMAT_RGBA8)
	for name: String in order:
		var image: Image = images[name]
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), spots[name])
	together = ImageTexture.create_from_image(sheet)
	cells.clear()
	sheets.clear()
	for name: String in marks:
		mark[name] = _cut(together, Rect2(Vector2(spots[name]), images[name].get_size()))

func _cut(from: Texture2D, region: Rect2) -> AtlasTexture:
	var piece := AtlasTexture.new()
	piece.atlas = from
	piece.region = region
	return piece

static func turn(heading: Vector2) -> int:
	# The ground is drawn half as tall as it is wide, so stretch it back before measuring.
	return posmod(roundi(Vector2(heading.x, heading.y * 2.0).angle() / (PI / 4.0)), 8)

func length(who: String, act: String) -> float:
	var acts: Dictionary = actors[who].acts
	if not lengths.has(who):
		lengths[who] = {}
	if not lengths[who].has(act):
		var total := 0.0
		for cell in acts[act].S:
			total += float(cell[6])
		lengths[who][act] = total
	return lengths[who][act]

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
	var cell: Array = strip[index]
	# This runs for everybody in every frame, so a picture that is known is found without building any text.
	var drawn: Dictionary = cells
	for step: String in [who, color, act, side]:
		if not drawn.has(step):
			drawn[step] = {}
		drawn = drawn[step]
	if not drawn.has(index):
		var sheet := "res://assets/render/pixel/%s_%s.png" % [who, color]
		if spots.has(sheet):
			drawn[index] = _cut(together, Rect2(spots[sheet].x + cell[0], spots[sheet].y + cell[1], cell[2], cell[3]))
		else:
			if not sheets.has(sheet):
				sheets[sheet] = load(sheet)
			drawn[index] = _cut(sheets[sheet], Rect2(cell[0], cell[1], cell[2], cell[3]))
	return {"texture": drawn[index], "origin": Vector2(cell[4], cell[5]), "flip": way in [3, 4, 5]}
