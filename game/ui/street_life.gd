extends RefCounted
## Who passes by, and when. Everything comes from the match clock and the map, so a pause, a save
## or a replay shows the same street. View only: nobody bumps into a truck and no rule knows it is there.

const PixelActor = preload("res://pixel_actor.gd")
## `cry` is said (and heard) `cry_at` seconds after the start. A truck drives past home; a stand stays `stay` seconds.
## The two influencers walk in, stop in the middle of the avenue for their pictures, and walk off. `cry_at` counts from that stop.
const DAY := [
	{"id": "basura", "at": 25.0, "speed": 1.1, "sound": "campana", "cry_at": 1.0, "cry": "Garbage truck! Bring it out!"},
	{"id": "gas", "at": 100.0, "speed": 1.5, "sound": "gas", "cry_at": 2.0, "cry": "Gaaas! Cooking gas!"},
	{"id": "ella", "with": "el", "at": 145.0, "speed": 0.8, "pause": SHOOT_SECONDS, "sound": "toma", "cry_at": 0.0, "cry": "One more take. My eyes were closed."},
	{"id": "fierro", "at": 190.0, "speed": 1.2, "sound": "fierro", "cry_at": 2.0, "cry": "Mattresses, washers, old iron: we buy it all!"},
	{"id": "tortas", "at": 220.0, "stay": 65.0, "sound": "tortas", "cry_at": 1.0, "cry": "Tortas! Sandwiches with everything!"},
	{"id": "el", "with": "ella", "at": 290.0, "speed": 0.8, "pause": SHOOT_SECONDS, "sound": "dorada", "cry_at": 0.0, "cry": "Nobody move! It's golden hour!"},
	{"id": "quesas", "at": 480.0, "stay": 340.0, "sound": "quesadilla", "cry_at": 1.0, "cry": "With cheese, or without cheese?"},
]
const CRY_SECONDS := 4.0
const STOP_SECONDS := 4.0
const SHOOT_SECONDS := 22.0
const APART := 1.7  # tiles between the two of them
const BELL_AHEAD := 3.4  # tiles between the bell man and his truck
const WAYS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var roads: Dictionary = {}
var size := Vector2i.ZERO
var home := Vector2i.ZERO
var routes: Dictionary = {}
var busy: Array = []  # what already stands near home: nobody takes a picture behind the taco stand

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
				if DAY[index].has("with"):
					routes[index].stop = _clear_stretch(tiles, corner)
				return routes[index]
	return {}

## In from the edge of the map to `hub`, and out by another street: {tiles, stop}. For whoever comes on business.
func trip(hub: Vector2i) -> Dictionary:
	var steps := _flood(hub, {})
	var doors: Array = steps.keys().filter(func(tile: Vector2i) -> bool: return steps[tile].far > 8 and (tile.x == 0 or tile.y == 0 or tile.x == size.x - 1 or tile.y == size.y - 1))
	doors.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return steps[a].far < steps[b].far or steps[a].far == steps[b].far and (a.x < b.x or a.x == b.x and a.y < b.y))
	for door: Vector2i in doors:
		var way_in := _walk_back(steps, door)
		var used := {}
		for tile in way_in.slice(0, -1):
			used[tile] = true
		var rest := _flood(hub, used)
		for other: Vector2i in doors:
			if rest.has(other) and not used.has(other):
				var way_out := _walk_back(rest, other)
				way_out.reverse()
				return {"tiles": way_in + way_out.slice(1), "stop": way_in.size() - 1}
	return {}

## Where the two of them have room for a picture: near the corner, away from everything in `busy`.
func _clear_stretch(tiles: Array, corner: int) -> float:
	var best := clampf(corner - 3.0, 1.0, tiles.size() - 3.0)
	var best_room := -1.0
	for away in [3, 4, 5, 6, 7, 8]:
		for step: int in [corner - away, corner + away]:
			if step < 2 or step > tiles.size() - 4:
				continue
			var room := 4.0
			for thing: Vector2i in busy:
				room = minf(room, minf(thing.distance_to(tiles[step]), thing.distance_to(tiles[step + 1])))
			if room > best_room + 0.01:
				best_room = room
				best = step
	return best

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
	var pause := float(DAY[index].get("pause", STOP_SECONDS))
	var rolling := since - clampf(since - stop_at, 0.0, pause)
	var gone := rolling * speed
	if gone > way.tiles.size() - 1:
		return {}
	var result := _place(way.tiles, gone)
	result.moving = since < stop_at or since > stop_at + pause
	result.stopped = since - stop_at if not result.moving else -1.0
	if DAY[index].id == "basura" and gone + BELL_AHEAD < way.tiles.size() - 1:
		result.bell = _place(way.tiles, gone + BELL_AHEAD)
	if DAY[index].has("with") and gone + APART < way.tiles.size() - 1:
		result.friend = _place(way.tiles, gone + APART)
	return result

static func _place(tiles: Array, at: float) -> Dictionary:
	# Between a little behind and a little ahead: they cut the corner over the kerb, like everybody.
	var behind := _along(tiles, at - 1.2)
	var ahead := _along(tiles, at + 1.2)
	var heading := ahead - behind
	return {"tile": (behind + ahead) * 0.5, "way": PixelActor.turn(Vector2(heading.x - heading.y, (heading.x + heading.y) * 0.5))}

## What an influencer does `seconds` into the stop: the pictures, a look at them, a video, more pictures.
static func shoot(seconds: float, friend: bool) -> Array:
	var part := seconds
	for scene: Array in [["film", 5.0], ["pose", 5.6], ["check", 2.6], ["pose", SHOOT_SECONDS]] if friend else [["pose", 7.5], ["check", 2.6], ["pose", 5.6], ["film", SHOOT_SECONDS]]:
		if part < float(scene[1]):
			return [scene[0], part * 1000.0]
		part -= float(scene[1])
	return ["idle", part * 1000.0]

## When it is said. The pictures begin where they stop, and how far that is depends on the map.
func said_at(index: int) -> float:
	var at: float = DAY[index].at + DAY[index].cry_at
	return at + float(route(index).get("stop", 0.0)) / float(DAY[index].speed) if DAY[index].has("with") else at

## Whether this cry starts between two moments of the match. A match just loaded stays quiet.
func is_said(index: int, before: float, now: float) -> bool:
	if now <= before or now - before > 1.5 or now < float(DAY[index].at):
		return false
	var at := said_at(index)
	return at > before and at <= now
