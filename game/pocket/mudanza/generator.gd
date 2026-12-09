extends RefCounted
## Makes La Mudanza levels from a level number and a seed. A level is only kept when the
## packer bot finishes it; the supply is what the bot needed plus a spare that shrinks as
## the levels climb, so the difficulty curve is the spare. The bot's taps ship with the
## level as proof that it can be finished.

const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
const Bot = preload("res://pocket/mudanza/bot.gd")
const N := Puzzle.SIZE
const DRAW := 70 # boxes drawn before trimming to the supply
const MAX_USED := 44 # a level the bot needs more boxes for is too long for a bus ride
const MAIN := 60 # the climbing levels; the rest are the endless boxes
const CURATE_FROM := 25 # from here on, a level a careless player wins easily is thrown out

## The shape of level `n` on the curve: goal, clutter, plants, spare, piece tier.
## The first MAIN levels climb; after them the endless boxes cycle through the hard half
## of the curve in waves of ten, so no two in a row feel the same.
static func params(n: int, count: int = MAIN) -> Dictionary:
	var d := clampf(float(n - 1) / float(maxi(1, count - 1)), 0.0, 1.0)
	if n > count:
		d = 0.5 + 0.5 * float((n - count - 1) % 10) / 9.0
	var plants := 0
	var plant_from := int(Puzzle.content().plant.from)
	if n >= plant_from and (n == plant_from or n % 3 == 2):
		plants = 2 if n >= 40 and n % 6 == 2 else 1
	return {"goal": 3 + int(round(d * 9.0)), "clutter": 0 if n <= 3 else int(round(3.0 + d * 13.0)),
		"plants": plants, "spare": int(round(lerpf(8.0, 2.0, d))), "tier": 1 if n <= 8 else 2 if n <= 24 else 3}

class Dice:
	var state := 1
	func _init(seed: int) -> void:
		state = maxi(1, posmod(seed, 2147483647))
	func roll(sides: int) -> int:
		state = state * 48271 % 2147483647
		return state % maxi(1, sides)

static func _bag(n: int, tier: int) -> Array:
	var bag: Array = []
	for entry in Puzzle.content().pieces:
		var open: bool = int(entry.get("from", 0)) <= n if entry.has("from") else int(entry.get("tier", 1)) <= tier
		if open:
			for i in int(entry.weight):
				bag.append(str(entry.id))
	return bag

## One attempt at level `n` with `seed`. Empty when the bot can't finish it well.
static func make(n: int, seed: int, count: int = MAIN) -> Dictionary:
	var p := params(n, count)
	var dice := Dice.new(seed)
	var bag := _bag(n, int(p.tier))
	var pieces: Array = []
	for i in DRAW:
		pieces.append(bag[dice.roll(bag.size())])
	var taken := {}
	var plants: Array = []
	for i in int(p.plants):
		for tries in 20:
			var at := Vector2i(dice.roll(N), N - 1 - dice.roll(3))
			if not taken.has(at) and not taken.has(at + Vector2i(0, -1)) and not plants.any(func(q: Array) -> bool: return int(q[1]) == at.y):
				taken[at] = true
				taken[at + Vector2i(0, -1)] = true # stays empty: nothing on top of the plant
				plants.append([at.x, at.y])
				break
	var clutter: Array = []
	var rows := {}
	var cols := {}
	for i in int(p.clutter):
		for tries in 20:
			# Old boxes lie on the floor more than near the roof.
			var at := Vector2i(dice.roll(N), N - 1 - mini(dice.roll(N), dice.roll(N)))
			if taken.has(at) or int(rows.get(at.y, 0)) >= N - 2 or int(cols.get(at.x, 0)) >= N - 2:
				continue
			taken[at] = true
			rows[at.y] = int(rows.get(at.y, 0)) + 1
			cols[at.x] = int(cols.get(at.x, 0)) + 1
			clutter.append([at.x, at.y])
			break
	var level := {"id": n, "seed": seed, "goal": int(p.goal), "clutter": clutter, "plants": plants, "pieces": pieces}
	var trial := Bot.play(Puzzle.new(level))
	if trial.phase != "won" or trial.placed > MAX_USED or trial.placed < int(p.goal):
		return {}
	var used := trial.placed
	# The tray shows three at a time, so the supply ends on a whole tray where it can.
	level.pieces = pieces.slice(0, used + int(p.spare))
	var proof := Bot.play(Puzzle.new(level))
	if proof.phase != "won":
		return {}
	var spare := proof.left()
	level.stars = [maxi(1, int(ceil(spare / 2.0))), maxi(1, spare)]
	# Curation: someone dropping every box in the first place it fits shouldn't win with stars to spare.
	if n >= CURATE_FROM:
		var careless := Bot.first_fit(Puzzle.new(level))
		if careless.phase == "won" and careless.left() >= int(level.stars[0]):
			return {}
	level.solution = proof.actions
	return level
