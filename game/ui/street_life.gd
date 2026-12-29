extends RefCounted
## Who passes by, and when. Everything comes from the match clock and the map, so a pause, a save
## or a replay shows the same street. View only: nobody bumps into a truck and no rule knows it is there.

const PixelActor = preload("res://pixel_actor.gd")
## `cry` is said (and heard) `cry_at` seconds after the start. A truck drives past home; a stand stays `stay` seconds.
const DAY := [
	{"id": "basura", "at": 25.0, "speed": 1.1, "sound": "campana", "cry_at": 1.0, "cry": "Garbage truck! Bring it out!"},
	{"id": "gas", "at": 100.0, "speed": 1.5, "sound": "gas", "cry_at": 2.0, "cry": "Gaaas! Cooking gas!"},
	{"id": "fierro", "at": 190.0, "speed": 1.2, "sound": "fierro", "cry_at": 2.0, "cry": "Mattresses, washers, old iron: we buy it all!"},
	{"id": "tortas", "at": 220.0, "stay": 65.0, "sound": "tortas", "cry_at": 1.0, "cry": "Tortas! Sandwiches with everything!"},
	{"id": "pesero", "at": 317.0, "sound": "pesero", "cry_at": 0.0},
	{"id": "quesas", "at": 480.0, "stay": 340.0, "sound": "quesadilla", "cry_at": 1.0, "cry": "With cheese, or without cheese?"},
]
const CRY_SECONDS := 4.0
const STOP_SECONDS := 4.0
const BELL_AHEAD := 3.4  # tiles between the bell man and his truck
const WAYS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var roads: Dictionary = {}
var size := Vector2i.ZERO
var home := Vector2i.ZERO
var routes: Dictionary = {}

func _init(map_size: Vector2i, open_roads: Array, home_tile: Vector2i) -> void:
	size = map_size
	home = home_tile
	for tile: Vector2i in open_roads:
		roads[tile] = true

## In from the edge of the map, past home, and out by another street. Empty if the map has no such way.
func route(index: int) -> Dictionary:
	if routes.has(index):
		return routes[index]
	routes[index] = {}
	var hub := Vector2i(-1, -1)
	for tile: Vector2i in roads:
		if hub.x < 0 or tile.distance_squared_to(home + Vector2i.ONE) < hub.distance_squared_to(home + Vector2i.ONE):
			hub = tile
	if hub.x < 0:
		return {}
	var steps := _flood(hub, {})
	var doors: Array = steps.keys().filter(func(tile: Vector2i) -> bool: return tile.x == 0 or tile.y == 0 or tile.x == size.x - 1 or tile.y == size.y - 1)
	doors.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return steps[a].far < steps[b].far or steps[a].far == steps[b].far and (a.x < b.x or a.x == b.x and a.y < b.y))
	var far: Array = doors.filter(func(tile: Vector2i) -> bool: return steps[tile].far >= 10 and steps[tile].far <= 40)
	if far.is_empty():
		far = doors.slice(-1)
	for attempt in far.size():
		var way_in := _walk_back(steps, far[(index * 2 + attempt) % far.size()])
		var used := {}
		for tile in way_in.slice(0, -1):
			used[tile] = true
		var rest := _flood(hub, used)
		for door in doors:
			if rest.has(door) and not used.has(door) and door != hub:
				var way_out := _walk_back(rest, door)
				way_out.reverse()
				var tiles: Array = way_in + way_out.slice(1)
				var corner := way_in.size() - 1
				# Every other one drives it the other way round, and always stops on the long street, not at your door.
				if index % 2 == 1:
					tiles.reverse()
					corner = tiles.size() - 1 - corner
				routes[index] = {"tiles": tiles, "stop": clampf(corner + (3.0 if index % 2 == 1 else -3.0), 1.0, tiles.size() - 1.0)}
				return routes[index]
	return {}

func _flood(from: Vector2i, closed: Dictionary) -> Dictionary:
	var found := {from: {"far": 0, "back": from}}
	var line: Array[Vector2i] = [from]
	var next := 0
	while next < line.size():
		var tile := line[next]
		next += 1
		for way: Vector2i in WAYS:
			var near: Vector2i = tile + way
			if roads.has(near) and not closed.has(near) and not found.has(near):
				found[near] = {"far": found[tile].far + 1, "back": tile}
				line.append(near)
	return found

## From the far end back to where the flood began.
func _walk_back(steps: Dictionary, from: Vector2i) -> Array:
	var tiles := [from]
	while steps[tiles[-1]].far > 0:
		tiles.append(steps[tiles[-1]].back)
	return tiles

static func _along(tiles: Array, at: float) -> Vector2:
	var step := clampf(at, 0.0, tiles.size() - 1.0)
	var low := floori(step)
	return Vector2(tiles[low]).lerp(Vector2(tiles[mini(low + 1, tiles.size() - 1)]), step - low)

## Where a truck is, in tiles, and which of the eight ways it faces (0 is east, clockwise).
func drive(index: int, since: float) -> Dictionary:
	var way := route(index)
	if way.is_empty() or since < 0.0:
		return {}
	var speed := float(DAY[index].speed)
	var stop_at := float(way.stop) / speed
	var rolling := since - clampf(since - stop_at, 0.0, STOP_SECONDS)
	var gone := rolling * speed
	if gone > way.tiles.size() - 1:
		return {}
	var result := _place(way.tiles, gone)
	result.moving = since < stop_at or since > stop_at + STOP_SECONDS
	if DAY[index].id == "basura" and gone + BELL_AHEAD < way.tiles.size() - 1:
		result.bell = _place(way.tiles, gone + BELL_AHEAD)
	return result

static func _place(tiles: Array, at: float) -> Dictionary:
	# Between a little behind and a little ahead: they cut the corner over the kerb, like everybody.
	var behind := _along(tiles, at - 1.2)
	var ahead := _along(tiles, at + 1.2)
	var heading := ahead - behind
	return {"tile": (behind + ahead) * 0.5, "way": PixelActor.turn(Vector2(heading.x - heading.y, (heading.x + heading.y) * 0.5))}

## A cry that starts between two moments of the match, or -1.
static func cry_between(before: float, now: float) -> int:
	if now <= before or now - before > 1.5:
		return -1
	for index in DAY.size():
		var at: float = DAY[index].at + DAY[index].cry_at
		if at > before and at <= now:
			return index
	return -1
