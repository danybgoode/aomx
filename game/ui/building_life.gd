extends RefCounted
## What a building does besides standing there, in pixel art: a calm loop, a busier one while something is being
## made inside, a puff where it is hit, smoke when it is badly hurt, and the way it comes down.
## View only. It reads the match and never changes it.

const BEAT := 190.0
const FALL := 120.0
const DUST := 130.0
const PUFF := 80.0
const FALL_MS := 1200.0

var falls: Array[Dictionary] = []
var puffs: Array[Dictionary] = []
var busy_depots: Dictionary = {}
var _standing: Dictionary = {}
var _hp: Dictionary = {}

func clear() -> void:
	falls.clear()
	puffs.clear()
	busy_depots.clear()
	_standing.clear()
	_hp.clear()

## `view` answers art_of(entity), club_of(entity), ground_of(entity) and seen(entity); `quiet` leaves out what flies about.
func step(sim: RefCounted, clock: float, view: Dictionary, quiet: bool) -> void:
	busy_depots.clear()
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.kind not in sim.content.buildings:
			if e.job == "deliver" and int(e.carry) > 0:
				_deliver(sim, e)
			continue
		if not view.seen.call(e):
			_hp[id] = int(e.hp)
			continue
		var ground: Vector2 = view.ground_of.call(e)
		if not quiet and _hp.has(id) and int(e.hp) < int(_hp[id]):
			# Where it lands differs from hit to hit, and is the same for everybody watching.
			var spot := (int(id) * 7 + int(e.hp) * 13) % 60 - 30
			puffs.append({"at": ground + Vector2(spot, -10 - absi(int(e.hp) * 5) % 30), "start": clock})
		if not quiet and e.complete and _standing.has(id) and not _standing[id].complete:
			for x in [-30, 0, 30]:
				puffs.append({"at": ground + Vector2(x, -absi(x) / 2 + 4), "start": clock})
		_hp[id] = int(e.hp)
		_standing[id] = {"ground": ground, "art": view.art_of.call(e), "kind": str(e.kind), "club": view.club_of.call(e) if view.has("club_of") else "", "tile": e.pos, "complete": bool(e.complete)}
	for id in _standing.keys():
		if sim.entities.has(id):
			continue
		var gone: Dictionary = _standing[id]
		if gone.complete:
			falls.append({"ground": gone.ground, "kind": gone.kind, "club": gone.club, "tile": gone.tile, "start": clock, "depth": gone.tile.x + gone.tile.y})
		_standing.erase(id)
		_hp.erase(id)
	falls = falls.filter(func(fall: Dictionary) -> bool: return clock - fall.start < FALL_MS)
	puffs = puffs.filter(func(puff: Dictionary) -> bool: return clock - puff.start < PUFF * 5)

func _deliver(sim: RefCounted, worker: Dictionary) -> void:
	for id in sim.entities:
		var depot: Dictionary = sim.entities[id]
		if depot.kind == "depot" and depot.side == worker.side and maxi(absi(depot.pos.x - worker.pos.x), absi(depot.pos.y - worker.pos.y)) <= 4:
			busy_depots[id] = true

## Whether something is going on inside. Only a team's own: the others would be giving away what they train.
func is_busy(e: Dictionary, ours: bool) -> bool:
	return ours and e.get("complete", true) and (not e.get("queue", []).is_empty() or busy_depots.has(e.get("id", -1)))

func pose(e: Dictionary, ours: bool, clock: float, still: bool) -> String:
	if still:
		return "idle"
	# Every building starts its loop somewhere else, so a street never sways in step.
	var beat := int(clock / BEAT + int(e.get("id", 0)) * 2.7) % 6
	return "%s_%d" % ["busy" if is_busy(e, ours) and e.kind in ["command_post", "barracks", "depot", "registry"] else "calm", beat]

static func fall_art(kind: String, club: String = "") -> String:
	return "px_building_%s%s_fall" % ["roma_command_post" if kind == "command_post" else kind, "" if club == "" else "_" + club]
