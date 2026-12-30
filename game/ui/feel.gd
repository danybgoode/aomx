extends Node
## What a blow, an order and a loss feel like: a sound, a spark, a buzz in the hand, a shake when a building goes down.
## View only. It reads the match and never changes it. Whatever buzzes also shows and sounds, because an iPhone's browser
## cannot vibrate at all and no player should miss anything for it.

const BLOW_MS := 190.0
const VOICES := 5
const SOUNDS := ["golpe-a", "golpe-b", "golpe-c", "papel", "sello", "muro", "cae", "order-attack"]

var vibration := true
var loudness := 0.0
var muted := false
var shake := 0.0
var blows: Array[Dictionary] = []
var streams: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var heard: Array[String] = []  # what the last step of the match sounded like, loudest first
var buzzes := 0
var _next_voice := 0
var _hp: Dictionary = {}
var _match := 0
var _tick := -1
var _shots: Array = []
var _quiet_until := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	for id: String in SOUNDS:
		streams[id] = load("res://assets/audio/%s.wav" % id)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

## Only some browsers can: every Android one, no iPhone.
static func can_vibrate() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("typeof navigator.vibrate === 'function' && navigator.maxTouchPoints > 0", true))
	return OS.has_feature("mobile")

func buzz(ms: int, rest := 0) -> void:
	var now := Time.get_ticks_msec()
	if not vibration or rest > 0 and now < _quiet_until:
		return
	_quiet_until = now + rest
	buzzes += 1
	Input.vibrate_handheld(ms)

func play(id: String, quieter := 0.0, pitch := 1.0) -> void:
	if muted or not streams.has(id):
		return
	var voice := voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = streams[id]
	voice.volume_db = loudness - quieter
	voice.pitch_scale = pitch
	voice.play()

## Looks at what changed since the last step of the match. `on_screen` is the part of the city you can see.
func step(sim: RefCounted, board: int, clock: float, on_screen: Rect2, ground_of: Callable, hands: bool, plain: bool) -> void:
	blows = blows.filter(func(blow: Dictionary) -> bool: return clock - float(blow.start) < BLOW_MS)
	if sim.tick_number == _tick and board == _match:
		return
	var fresh: bool = board == _match and sim.tick_number > _tick and sim.tick_number - _tick < 10
	_match = board
	_tick = sim.tick_number
	heard.clear()
	var landed: Array = []
	var now_hp: Dictionary = {}
	for id: int in sim.entities:
		var e: Dictionary = sim.entities[id]
		var building: bool = e.kind in sim.content.buildings
		now_hp[id] = [int(e.hp), building, int(e.side), ground_of.call(e), e.pos]
		if not fresh or not _hp.has(id) or int(e.hp) >= int(_hp[id][0]):
			continue
		if sim._is_enemy(0, e.side) and not sim.is_entity_visible(0, e):
			continue
		landed.append({"id": id, "at": now_hp[id][3], "sound": "muro" if building else _what_hit(id), "mine": sim._team(e.side) == 0})
	if fresh:
		for id: int in _hp:
			var gone: Array = _hp[id]
			if sim.entities.has(id) or sim.metro_riders.any(func(rider: Dictionary) -> bool: return int(rider.entity.id) == id):
				continue
			if on_screen.has_point(gone[3]) and (sim._team(gone[2]) == 0 or sim.is_visible(0, gone[4])):
				landed.append({"id": id, "at": gone[3], "sound": "cae", "mine": sim._team(gone[2]) == 0, "fell": true, "building": gone[1]})
	_hp = now_hp
	_shots = sim.projectiles.map(func(shot: Dictionary) -> Array: return [int(shot.target_id), int(shot.arrival), int(shot.arrival) - int(shot.launch) >= int(sim.content.units.siege.projectile_ticks)])
	var middle := on_screen.get_center()
	landed = landed.filter(func(blow: Dictionary) -> bool: return on_screen.has_point(blow.at))
	landed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.has("fell") and not b.has("fell") if a.has("fell") != b.has("fell") else middle.distance_squared_to(a.at) < middle.distance_squared_to(b.at))
	for blow: Dictionary in landed:
		if not plain and not blow.has("fell") and blows.size() < 24:
			blows.append({"at": blow.at, "start": clock, "turn": int(blow.id) % 2})
		if blow.get("building", false):
			shake = 0.0 if plain else 1.0
			if hands:
				buzz(60, 250)
		elif hands and blow.mine:
			buzz(24 if blow.has("fell") else 9, 420)
		# Three at once is already a brawl. More would only be noise.
		if heard.size() < 3 and blow.sound not in heard:
			heard.append(blow.sound)
			var id: String = blow.sound
			if id == "golpe":
				id = ["golpe-a", "golpe-b", "golpe-c"][_rng.randi() % 3]
			play(id, 4.0 + 3.0 * (heard.size() - 1), _rng.randf_range(0.9, 1.12))

func _process(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 3.2)

## Where the whole street is this instant while something heavy lands.
func jolt() -> Vector2:
	if shake <= 0.0:
		return Vector2.ZERO
	var t := float(Time.get_ticks_msec()) * 0.06
	return (Vector2(sin(t), cos(t * 1.31)) * 5.0 * shake * shake).round()

func _what_hit(id: int) -> String:
	for shot: Array in _shots:
		if shot[0] == id and shot[1] <= _tick:
			return "sello" if shot[2] else "papel"
	return "golpe"
