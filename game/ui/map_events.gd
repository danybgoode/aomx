extends RefCounted
## Who comes to match day at the stadium, to the school visit at the castle and to the roundabout, and what they do, second by second.
## View only: the rules know the packed tunnels and the truce, never the ball. Everything follows from the clock,
## so a pause, a save or a replay shows the same match and the same children. `second` 0 is when the event starts.

const LASTS := 45.0
const CREDITS := 14.0  # how long after the whistle there is still somebody to see leaving
# --- the match: eight by six tiles, Engineering (gold) plays to the right ---
const FORMATION := [Vector2(0.4, 2.5), Vector2(1.9, 1.1), Vector2(1.9, 3.9), Vector2(3.9, 1.6), Vector2(4.4, 3.6)]
const PASS := 1.5  # seconds from one touch to the next
const TOUCH := 0.4  # how long the ball stays at somebody's feet
const GOAL_AT := 19  # the touch that is a shot
const KICK_OFF := Vector2(3.5, 2.5)
# --- the visit ---
const CHILDREN := 12
const BUS_IN := -7.0
const HOP := 0.45  # seconds between two children getting off
const STROLL := 1.7  # tiles a second
const GOING_AT := 32.0
const KIDS := ["nina", "nino", "nina2", "nino2"]

static func _chance(a: int, b: int) -> float:
	var mixed := (a * 374761393 + b * 668265263 + 1274126177) & 0x7fffffff
	mixed = ((mixed ^ (mixed >> 13)) * 1103515245) & 0x7fffffff
	return float((mixed >> 7) & 1023) / 1023.0

static func _smooth(from: float, to: float, at: float) -> float:
	var part := clampf((at - from) / (to - from), 0.0, 1.0)
	return part * part * (3.0 - 2.0 * part)

static func _base(team: int, number: int) -> Vector2:
	var spot: Vector2 = FORMATION[number]
	return spot if team == 0 else Vector2(7.0 - spot.x, 5.0 - spot.y)

## Who has the ball at touch `index`: [team, number].
static func holder(index: int) -> Array:
	if index <= 0:
		return [0, 3]
	if index == GOAL_AT:
		return [0, 4]
	if index == GOAL_AT + 1:
		return [1, 0]
	return [0 if _chance(index / 3, 5) < 0.55 else 1, 1 + int(_chance(index, 9) * 3.99)]

static func touch(index: int) -> Vector2:
	if index <= 0:
		return KICK_OFF
	if index == GOAL_AT:
		return Vector2(5.4, 2.9)
	if index == GOAL_AT + 1:
		return Vector2(7.7, 2.5)  # in the net
	if index == GOAL_AT + 3:
		return KICK_OFF
	if index == GOAL_AT + 2:
		return Vector2(7.2, 2.5)
	var who := holder(index)
	var away := Vector2(_chance(index, 1) - 0.5, _chance(index, 2) - 0.5) * Vector2(2.6, 2.2)
	return (_base(who[0], who[1]) + away).clamp(Vector2(0.3, 0.3), Vector2(6.7, 4.7))

static func ball(second: float) -> Vector2:
	if second < 0.0 or second >= LASTS:
		return KICK_OFF
	var index := int(second / PASS)
	return touch(index).lerp(touch(index + 1), clampf((second - index * PASS - TOUCH) / (PASS - TOUCH) * (2.2 if index == GOAL_AT else 1.0), 0.0, 1.0))

static func goal_second() -> float:
	return GOAL_AT * PASS + TOUCH

static func _player(team: int, number: int, second: float) -> Vector2:
	var spot := _base(team, number)
	spot += (ball(second) - KICK_OFF) * (0.1 if number == 0 else 0.3)
	spot += Vector2(sin(second * 0.7 + number * 2.1 + team), cos(second * 0.9 + number * 1.3 + team * 2.0)) * 0.3
	var index := int(maxf(0.0, second) / PASS)
	for turn in [index, index + 1]:
		var at: float = turn * PASS
		var who := holder(turn)
		if turn > GOAL_AT and turn < GOAL_AT + 3:
			continue  # they are busy hugging
		if who[0] == team and who[1] == number:
			spot = spot.lerp(touch(turn) + Vector2(-0.25 if team == 0 else 0.25, 0.0), _smooth(at - PASS, at, second) * (1.0 - _smooth(at + TOUCH, at + PASS, second)))
		elif who[0] != team and number == 1 + turn % 4:
			spot = spot.lerp(touch(turn) + Vector2(0.7 if who[0] == 0 else -0.7, 0.35), 0.8 * _smooth(at - PASS, at, second) * (1.0 - _smooth(at + TOUCH, at + PASS, second)))
	var after := second - goal_second() - 0.5
	if after > 0.0 and after < 6.0 and team == 0 and number > 0:
		spot = spot.lerp(Vector2(5.9, 1.0) + Vector2.from_angle(number * 1.6) * 0.5, _smooth(0.0, 1.0, after) * (1.0 - _smooth(4.4, 6.0, after)))
	return spot.clamp(Vector2(0.0, 0.0), Vector2(7.2, 5.0))

static func _referee(second: float) -> Vector2:
	var near := KICK_OFF.lerp(ball(second - 0.6), 0.6)
	return near + Vector2(-0.8, 0.9)

## In from the south tunnel before kick-off, out the same way after the whistle.
static func _on_the_way(spot: Vector2, second: float, order: int) -> Vector2:
	var walk := -1.0
	if second < 0.0:
		walk = clampf((-second - 1.0 - order * 0.25) / 5.0, 0.0, 1.0)
	elif second > LASTS:
		walk = clampf((second - LASTS - 3.0 - order * 0.35) / 5.0, 0.0, 1.0)
	if walk <= 0.0:
		return spot
	var tunnel := Vector2(3.5, 6.5)
	return spot.lerp(tunnel, walk * 2.0) if walk < 0.5 else tunnel.lerp(Vector2(3.5, 11.5), walk * 2.0 - 1.0)

## Everybody on the grass: {who, act, ms, tile, heading}, and the ball last.
static func players(second: float, corner: Vector2) -> Array:
	var out: Array = []
	if second < -9.0 or second > LASTS + CREDITS:
		return out
	for order in 11:
		var team := order % 2
		var number := order / 2
		var place := func(at: float) -> Vector2:
			var during := clampf(at, 0.0, LASTS)
			return _on_the_way(_referee(during) if order == 10 else _player(team, number, during), at, order)
		var here: Vector2 = place.call(second)
		if here.y > 11.4:
			continue
		var step: Vector2 = (place.call(second + 0.12) - place.call(second - 0.12)) / 0.24
		var act := "walk" if step.length() > 0.35 else "idle"
		var ms := second * 1000.0 + order * 130.0
		var since := fposmod(second, PASS) - TOUCH + 0.12
		if order < 10 and second > 0.0 and second < LASTS and holder(int(second / PASS)) == [team, number] and since >= 0.0 and since < 0.3:
			act = "kick"
			ms = since * 1000.0
			step = touch(int(second / PASS) + 1) - here
		var party := second - goal_second() - 1.4
		if team == 0 and order < 10 and (party > 0.0 and party < 3.6 or second > LASTS and second < LASTS + 3.0):
			act = "cheer"
			ms = fposmod(second * 1000.0 + order * 90.0, 680.0)
			step = Vector2(1, 1)
		elif act == "idle":
			step = ball(second) - here
		out.append({"who": "arbitro" if order == 10 else ["once", "doce"][team], "act": act, "ms": ms, "tile": corner + here, "heading": step})
	if second > -4.0 and second < LASTS + 1.0:
		out.append({"who": "", "act": "", "ms": 0.0, "tile": corner + ball(second), "heading": Vector2.ZERO,
			"up": sin(clampf((fposmod(second, PASS) - TOUCH) / (PASS - TOUCH), 0.0, 1.0) * PI) * (9.0 if _chance(int(maxf(0.0, second) / PASS), 21) > 0.6 else 1.5) if second > 0.0 else 0.0, "roll": int(second * 9.0) % 2})
	return out

## Which drawing of the full stadium a piece shows: 0 filling up, 1 sitting, 2 and 3 the wave going round. -1 with nobody in it.
static func stand_state(piece: Vector2, second: float, still: bool) -> int:
	if second < -14.0 or second > LASTS + 9.0:
		return -1
	if second < -5.0 or second > LASTS + 4.0:
		return 0
	if second < 0.0 or still:
		return 1
	var turn := fposmod(piece.angle() / TAU, 1.0)
	var roar := second - goal_second() - 0.5
	if roar > 0.0 and roar < 5.0 or second > LASTS:
		return 3 if fposmod(second * 2.2 + _chance(int(piece.x) + 40, int(piece.y) + 40), 1.0) < 0.6 else 2
	var behind := fposmod(second / 6.5 - turn, 1.0)  # once round the bowl in six seconds and a half
	return 3 if behind < 0.1 else 2 if behind < 0.17 or behind > 0.94 else 1

## --- the school visit ---
## Where child `number` (0 is the teacher) is on the way from the bus to `spot`. `path` goes from the bus to the monument.
static func _walked(path: Array, spot: Vector2, gone: float) -> Vector2:
	var tiles := path + [Vector2i(spot.round())]
	var low := clampi(int(gone), 0, tiles.size() - 1)
	var high := mini(low + 1, tiles.size() - 1)
	var from: Vector2 = spot if low == tiles.size() - 1 else Vector2(tiles[low])
	var to: Vector2 = spot if high == tiles.size() - 1 else Vector2(tiles[high])
	return from.lerp(to, clampf(gone - low, 0.0, 1.0))

static func class_out(second: float, paths: Array, spots: Array) -> Array:
	var out: Array = []
	for number in mini(paths.size(), spots.size()):
		var path: Array = paths[number]
		var starts := BUS_IN + number * HOP
		# The last one there is the first one back.
		var goes := GOING_AT + number * HOP * 0.7
		var place := func(at: float) -> Vector2:
			var gone := minf(at - starts, 1000.0) * STROLL
			if at > goes:
				gone = float(path.size()) - (at - goes) * STROLL
			var here := _walked(path, spots[number], clampf(gone, 0.0, path.size()))
			if number > 0 and number % 6 == 0 and gone >= path.size() and at < goes:
				# This one was told not to run.
				var run: float = at * 1.9 + number
				here += Vector2(cos(run), sin(run)) * 0.75 * minf(1.0, (goes - at) * 0.8)
			return here
		var left: float = float(path.size()) - (second - goes) * STROLL if second > goes else (second - starts) * STROLL
		if second < starts or left <= 0.0:
			continue
		var here: Vector2 = place.call(second)
		var step: Vector2 = (place.call(second + 0.1) - place.call(second - 0.1)) / 0.2
		var act := "walk"
		if step.length() < 0.3:
			var turn := int(second / 5.0 + _chance(number, 3) * 4.0)
			act = "call" if number == 0 and turn % 2 == 0 else "idle" if number == 0 else ["write", "point", "write", "jump", "idle"][int(_chance(number, turn) * 4.99)]
			step = Vector2(1, 0) if number % 2 else Vector2(0, 1)
		var ms := second * 1000.0 + number * 170.0
		var loops := {"write": 1020.0, "point": 720.0, "jump": 600.0, "call": 600.0}
		out.append({"who": "maestra" if number == 0 else KIDS[number % 4], "act": act, "ms": fposmod(ms, loops[act]) if loops.has(act) else ms, "tile": here, "heading": step,
			"line": act == "walk" and (second < starts + path.size() / STROLL or second > goes), "number": number})
	return out

# --- emos against punks: nobody touches anybody. The singers come up from the Metro and it turns into a party ---
const BAND_SPOTS := [Vector2(32.2, 16.0), Vector2(31.2, 15.5), Vector2(31.5, 16.7), Vector2(30.3, 15.1), Vector2(30.5, 16.2), Vector2(29.6, 15.6)]
const SING_SPOTS := [Vector2(33.0, 15.0), Vector2(33.5, 15.5), Vector2(34.1, 15.9), Vector2(33.9, 14.9)]
const STATION_DOOR := Vector2(32.6, 14.7)
const SONG_AT := 17.0  # the first singer is up the stairs
const DANCE_AT := 24.0
const BAND_STROLL := 1.9

## The punks stand exactly where the emos would if the roundabout were folded in half.
static func _across(spot: Vector2) -> Vector2:
	return Vector2(spot.y + 18.0, spot.x - 18.0)

static func _along(from: Vector2, to: Vector2, gone: float) -> Vector2:
	return from.move_toward(to, maxf(0.0, gone))

static func _band_place(number: int, second: float) -> Vector2:
	var spot: Vector2 = BAND_SPOTS[number]
	var starts := -16.0 + number * 0.7
	var here := _along(Vector2(22.0, 14.6 + (number % 3) * 0.5), Vector2(28.6, 14.8 + (number % 2) * 0.6), (second - starts) * BAND_STROLL)
	var door := starts + 6.6 / BAND_STROLL
	if second > door:
		here = _along(here, spot, (second - door) * BAND_STROLL)
	# Both crowds step up and step back, like the sea.
	var heat := _smooth(0.0, 3.0, second) * (1.0 - _smooth(SONG_AT, SONG_AT + 2.0, second))
	here += Vector2(0.35, -0.35) * sin(second * 1.3) * heat * (1.0 if number < 3 else 0.4)
	# Then they mix.
	var mix := _smooth(DANCE_AT, DANCE_AT + 5.0, second)
	here += Vector2(1.0, -1.0) * mix * [0.15, 0.7, 0.5, 0.3, 0.75, 0.6][number]
	return here

static func roundabout(second: float) -> Array:
	var out: Array = []
	if second < -16.0 or second > LASTS + CREDITS:
		return out
	for order in BAND_SPOTS.size() * 2 + SING_SPOTS.size():
		var sings := order >= BAND_SPOTS.size() * 2
		var number := order - BAND_SPOTS.size() * 2 if sings else order / 2
		var punk := order % 2 == 1
		# Everybody goes home the same way: down the stairs, one behind the other.
		var goes := LASTS + 0.6 + order * 0.45
		var starts := SONG_AT + number * 0.8 if sings else -16.0 + number * 0.7
		var place := func(at: float) -> Vector2:
			var during := minf(at, goes)
			var here: Vector2
			if sings:
				here = _along(STATION_DOOR, SING_SPOTS[number], (during - starts) * 0.8)
			else:
				here = _band_place(number, during)
				if punk:
					here = _across(here)
			if at <= goes:
				return here
			var step_out := Vector2(33.0, 15.0)
			var first := here.distance_to(step_out)
			var gone := (at - goes) * BAND_STROLL
			return _along(here, step_out, gone) if gone < first else _along(step_out, STATION_DOOR, gone - first)
		if second < starts or second > goes and place.call(second).distance_to(STATION_DOOR) < 0.05:
			continue
		var here: Vector2 = place.call(second)
		var step: Vector2 = (place.call(second + 0.12) - place.call(second - 0.12)) / 0.24
		var act := "walk"
		var ms := second * 1000.0 + order * 137.0
		if step.length() < 0.75:
			step = Vector2(1, 0) if sings and number % 2 else Vector2(0, 1) if sings or punk and number % 2 else Vector2(1, 0)
			if sings:
				act = "play"
				ms = fposmod(second * 1000.0, 760.0)
			elif second > DANCE_AT:
				act = "dance"
				ms = fposmod(second * 1000.0 + number * 80.0, 640.0 if punk else 880.0)
			elif second > SONG_AT + 2.0 or second < 0.0:
				act = "idle"  # what is that noise
				step = Vector2(0, -1) if second > 0.0 and number > 2 and not punk else step
			else:
				if not punk:
					step = Vector2(1, 0)  # across the square, at them
				else:
					step = Vector2(0, 1)
				var turn := int(second / 2.2 + _chance(order, 4) * 3.0)
				act = ["yell", "pose", "yell", "idle"][int(_chance(order, turn) * 3.99)]
				ms = fposmod(ms, {"yell": 560.0, "pose": 1000.0 if not punk else 680.0}.get(act, 1000000.0))
		out.append({"who": (["canto", "canto2"][number % 2]) if sings else ["emo", "punk"][order % 2] + ("2" if number % 2 else ""), "act": act, "ms": ms,
			"tile": here, "heading": step, "order": order})
	return out
