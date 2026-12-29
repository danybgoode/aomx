extends RefCounted
## What five o'clock rain does to the street, in pixel art: it comes on, puddles fill and dry again, workers open
## umbrellas and the stands put up a tarp. The rule (nobody shoots as far) belongs to the match; this only looks at it.

const COMES := 2.5  # seconds from the first drop to all of it
const FILLS := 9.0
const DRIES := 24.0
const BEAT := 130.0
const TARPED := ["comida", "materiales"]

var pour := 0.0  # how hard it is raining, 0 to 1
var wet := 0.0  # how much of it is still on the ground

func clear() -> void:
	pour = 0.0
	wet = 0.0

func step(raining: bool, seconds: float) -> void:
	pour = move_toward(pour, 1.0 if raining else 0.0, seconds / COMES)
	wet = move_toward(wet, 1.0 if raining else 0.0, seconds / (FILLS if raining else DRIES))

## Which puddle lies on this tile, and how big it is right now: {} for none. The same tiles every time.
func puddle(tile: Vector2i) -> Dictionary:
	var lot := posmod(tile.x * 7349 + tile.y * 9151 + tile.x * tile.y * 31, 97)
	if wet <= 0.0 or lot >= 15:
		return {}
	var full := wet * 1.5 - float(lot) / 30.0  # the deep ones fill first and dry last
	if full <= 0.0:
		return {}
	return {"shape": lot % 3, "size": mini(int(full * 3.0), 2), "off": Vector2(lot % 5 * 3 - 6, lot % 4 * 2 - 3)}

func puddle_frame(size: int, tile: Vector2i, clock: float, still: bool) -> String:
	return "s%d_%s" % [size, "dry" if still or pour < 0.3 else str(posmod(int(clock / BEAT) + tile.x + tile.y * 2, 4))]

## Nobody opens theirs at the same moment. -1 is no umbrella at all.
func umbrella(who: int, clock: float, still: bool) -> int:
	var open := pour * 1.5 - float(posmod(who * 37, 50)) / 100.0
	if open <= 0.0:
		return -1
	if open < 0.7:
		return int(open / 0.35)
	return 2 if still else 2 + int(clock / 420.0 + who) % 2

func tarp(at: Vector2i, clock: float, still: bool) -> int:
	var up := pour * 1.6 - float(posmod(at.x * 5 + at.y * 3, 6)) / 12.0
	if up <= 0.0:
		return -1
	if up < 0.8:
		return int(up / 0.4)
	return 2 if still else 2 + int(clock / 300.0 + at.x) % 4
