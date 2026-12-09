extends Control
## Your block: stars from La Mudanza renovate it, one step at a time, and every step
## raises the rent and empties a window next door. The joke is that you're the
## gentrifier. The static half keeps the score in the profile; the drawing tells the
## story without text: paint, jacarandas, a café awning, a doorman, a loft sign.

const Kit = preload("res://pocket/kit.gd")
const Puzzle = preload("res://pocket/mudanza/puzzle.gd")

var built: Array = []

static func state(hub: Control) -> Dictionary:
	var value: Variant = hub.profile.data.extra.get("mudanza")
	if not value is Dictionary:
		value = {}
	if not value.get("stars") is Dictionary:
		value.stars = {}
	if not value.get("built") is Array:
		value.built = []
	if not value.get("boosters") is Dictionary:
		# Everyone starts with one of each, so the first stuck truck teaches them.
		value.boosters = {"undo": 1, "box": 1, "hammer": 1}
	if not value.get("weeks") is Dictionary:
		value.weeks = {}
	if not value.get("weeks_paid") is Array:
		value.weeks_paid = []
	hub.profile.data.extra.mudanza = value
	return value

# ---- boosters: earned by playing, never sold (D8) ------------------------------------

const BOOSTER_NAMES := {"undo": "Undo", "box": "Small box", "hammer": "Hammer"}
const WEEKLY := 5 # levels in the week's move
const WEEKLY_REWARD := 1 # of each booster for finishing the week's move

static func boosters(hub: Control, kind: String) -> int:
	return int(state(hub).boosters.get(kind, 0))

static func any_boosters(hub: Control) -> bool:
	return Puzzle.BOOSTERS.any(func(kind: String) -> bool: return boosters(hub, kind) > 0)

static func spend(hub: Control, kind: String) -> bool:
	if boosters(hub, kind) <= 0:
		return false
	state(hub).boosters[kind] = boosters(hub, kind) - 1
	hub.profile.save()
	return true

static func give(hub: Control, kind: String, amount: int = 1) -> void:
	state(hub).boosters[kind] = boosters(hub, kind) + amount
	hub.profile.save()

## The booster the first win of a level pays: they take turns.
static func prize_for(level: int) -> String:
	return Puzzle.BOOSTERS[level % Puzzle.BOOSTERS.size()]

# ---- the week's move: five endless levels, the same for everyone that week --------------

## Weeks start on Monday (UTC). 1970-01-05 was a Monday, day 4.
static func week(unix: int) -> int:
	return int(floor((float(unix) / 86400.0 - 4.0) / 7.0))

static func week_levels(w: int) -> Array:
	var pool := Puzzle.levels().size() - 60
	if pool < WEEKLY:
		return []
	var out: Array = []
	for i in WEEKLY:
		out.append(61 + posmod(w * WEEKLY + i * 101, pool))
	return out

static func week_done(hub: Control, w: int) -> Array:
	var value: Variant = state(hub).weeks.get(str(w), [])
	return value.map(func(v: Variant) -> int: return int(v)) if value is Array else []

## Marks a weekly level loaded. Returns true when that finished the week's move for the
## first time (and pays the reward).
static func week_mark(hub: Control, w: int, level: int) -> bool:
	var done := week_done(hub, w)
	if level not in week_levels(w) or level in done:
		return false
	done.append(level)
	state(hub).weeks[str(w)] = done
	# Only the last few weeks are worth keeping.
	for key in state(hub).weeks.keys():
		if int(key) < w - 4:
			state(hub).weeks.erase(key)
	var finished: bool = done.size() >= WEEKLY and str(w) not in state(hub).weeks_paid.map(func(v: Variant) -> String: return str(v))
	if finished:
		state(hub).weeks_paid.append(str(w))
		state(hub).weeks_paid = state(hub).weeks_paid.slice(-8)
		for kind in Puzzle.BOOSTERS:
			give(hub, kind, WEEKLY_REWARD)
	hub.profile.save()
	return finished

static func steps() -> Array:
	return Puzzle.content().block.steps

static func stars_of(hub: Control, level: int) -> int:
	return int(state(hub).stars.get(str(level), 0))

## Keeps the best stars per level. Returns the stars that were new.
static func record(hub: Control, level: int, stars: int) -> int:
	var before := stars_of(hub, level)
	if stars > before:
		state(hub).stars[str(level)] = stars
		hub.profile.save()
	return maxi(0, stars - before)

static func earned(hub: Control) -> int:
	var total := 0
	for value in state(hub).stars.values():
		total += int(value)
	return total

static func spent(hub: Control) -> int:
	var total := 0
	for entry in steps():
		if entry.id in state(hub).built:
			total += int(entry.cost)
	return total

static func available(hub: Control) -> int:
	return earned(hub) - spent(hub)

## The next renovation, or {} when the block is done.
static func next_step(hub: Control) -> Dictionary:
	for entry in steps():
		if entry.id not in state(hub).built:
			return entry
	return {}

static func can_build(hub: Control) -> bool:
	var entry := next_step(hub)
	return not entry.is_empty() and available(hub) >= int(entry.cost)

static func build(hub: Control) -> Dictionary:
	if not can_build(hub):
		return {}
	var entry := next_step(hub)
	state(hub).built.append(entry.id)
	hub.profile.save()
	return entry

static func rent(hub: Control) -> int:
	var total := int(Puzzle.content().block.rent_start)
	for entry in steps():
		if entry.id in state(hub).built:
			total += int(entry.rent)
	return total

## The highest level you can play: one past the last level you've loaded.
static func open_up_to(hub: Control) -> int:
	var n := 1
	while n < Puzzle.levels().size() and stars_of(hub, n) > 0:
		n += 1
	return n

static func money(amount: int) -> String:
	var digits := str(amount)
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return "$" + digits + out

## Small pixel icons for help panels and chips, drawn from the same colors as the truck.
static func icon(kind: int) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match kind:
		Puzzle.BOX:
			img.fill_rect(Rect2i(1, 3, 14, 12), Color("9c7246"))
			img.fill_rect(Rect2i(2, 4, 12, 10), Color("c99a63"))
			img.fill_rect(Rect2i(7, 4, 2, 10), Color("e8d3a0"))
		Puzzle.GARRAFON:
			img.fill_rect(Rect2i(6, 1, 4, 3), Color("5a9cc5"))
			img.fill_rect(Rect2i(3, 4, 10, 11), Color("7cc4ef"))
			img.fill_rect(Rect2i(3, 8, 10, 2), Color("d8eefa"))
		Puzzle.BOCINA:
			img.fill_rect(Rect2i(2, 1, 12, 14), Color("2c313b"))
			img.fill_rect(Rect2i(5, 5, 6, 6), Color("59606e"))
			img.fill_rect(Rect2i(7, 7, 2, 2), Color("f1c765"))
			img.fill_rect(Rect2i(6, 2, 4, 2), Color("59606e"))
		Puzzle.PLANTA:
			img.fill_rect(Rect2i(4, 9, 8, 6), Color("c8673f"))
			img.fill_rect(Rect2i(6, 2, 4, 7), Color("6fbf73"))
			img.fill_rect(Rect2i(3, 4, 4, 4), Color("6fbf73"))
			img.fill_rect(Rect2i(9, 4, 4, 4), Color("5aa35e"))
	return ImageTexture.create_from_image(img)

func has(id: String) -> bool:
	return id in built

func _draw() -> void:
	var w := size.x
	var h := size.y
	var ground := h * 0.86
	# Sky goes from afternoon to the purple of a pricey evening as the block fills up.
	var late := float(built.size()) / float(maxi(1, steps().size()))
	draw_rect(Rect2(0, 0, w, ground), Color("2f4560").lerp(Color("4a2f5c"), late))
	draw_rect(Rect2(0, ground, w, h - ground), Color("5a5f68"))
	draw_rect(Rect2(0, ground, w, 3), Color("8a8f98"))
	var lots := [Rect2(w * 0.02, h * 0.3, w * 0.28, ground - h * 0.3), Rect2(w * 0.32, h * 0.14, w * 0.36, ground - h * 0.14), Rect2(w * 0.70, h * 0.26, w * 0.28, ground - h * 0.26)]
	var gone := built.filter(func(id: String) -> bool:
		for entry in steps():
			if entry.id == id:
				return not str(entry.gone).is_empty()
		return false).size()
	# The neighbors: their lit windows go dark, one per neighbor who leaves.
	var lit := 8 - gone
	var window_index := 0
	for side in [0, 2]:
		var lot: Rect2 = lots[side]
		draw_rect(lot, Color("8c7b6a") if side == 0 else Color("7a8a8c"))
		for row in 2:
			for col in 2:
				var win := Rect2(lot.position + Vector2(lot.size.x * (0.14 + col * 0.46), lot.size.y * (0.1 + row * 0.3)), Vector2(lot.size.x * 0.3, lot.size.y * 0.18))
				var on := window_index < lit
				draw_rect(win, Color("f3d48a") if on else Color("232a35"))
				if not on and window_index == lit and lit < 8:
					_sign(win.get_center() + Vector2(0, win.size.y * 0.1), tr("FOR RENT"))
				window_index += 1
	var ours: Rect2 = lots[1]
	draw_rect(ours, Color("e7a3a8") if has("paint") else Color("a39a8e"))
	for row in 3:
		for col in 3:
			var win := Rect2(ours.position + Vector2(ours.size.x * (0.1 + col * 0.3), ours.size.y * (0.08 + row * 0.2)), Vector2(ours.size.x * 0.2, ours.size.y * 0.12))
			draw_rect(win, Color("bfe3f0") if has("lofts") else Color("f3d48a"))
	var door := Rect2(ours.position + Vector2(ours.size.x * 0.4, ours.size.y * 0.72), Vector2(ours.size.x * 0.2, ours.size.y * 0.28))
	draw_rect(door, Color("5b3a22") if has("door") else Color("7b5a4a"))
	draw_circle(door.position + Vector2(door.size.x * 0.8, door.size.y * 0.55), 2.0, Kit.GOLD if has("door") else Color("3a3a3a"))
	if has("coffee"):
		var awning := Rect2(ours.position + Vector2(0, ours.size.y * 0.64), Vector2(ours.size.x * 0.36, ours.size.y * 0.08))
		for i in 6:
			draw_rect(Rect2(awning.position + Vector2(awning.size.x * i / 6.0, 0), Vector2(awning.size.x / 6.0, awning.size.y)), Color("2f6b4f") if i % 2 == 0 else Color("f6ecd6"))
	if has("rooftop"):
		for i in 5:
			draw_circle(ours.position + Vector2(ours.size.x * (0.1 + i * 0.2), -4), 7.0, Color("6fbf73"))
	if has("coworking"):
		var lot: Rect2 = lots[0]
		draw_rect(Rect2(lot.position + Vector2(lot.size.x * 0.1, lot.size.y * 0.72), Vector2(lot.size.x * 0.8, lot.size.y * 0.2)), Color("63b3ee"))
		draw_line(lot.position + Vector2(lot.size.x * 0.15, lot.size.y * 0.7), lot.position + Vector2(lot.size.x * 0.85, lot.size.y * 0.7), Color("ff7ad9"), 2.0)
	if has("mezcal"):
		var lot: Rect2 = lots[2]
		draw_rect(Rect2(lot.position + Vector2(lot.size.x * 0.1, lot.size.y * 0.7), Vector2(lot.size.x * 0.8, lot.size.y * 0.3)), Color("1b1520"))
		var guard := lot.position + Vector2(lot.size.x * 0.5, lot.size.y)
		draw_rect(Rect2(guard + Vector2(-4, -18), Vector2(8, 18)), Color("0d0d10"))
		draw_circle(guard + Vector2(0, -22), 4.0, Color("c9a27a"))
	if has("lockboxes"):
		for i in 3:
			draw_rect(Rect2(door.position + Vector2(-10, 6 + i * 9), Vector2(7, 7)), Color("c0c6cf"))
	if has("bikes"):
		for i in 4:
			draw_arc(Vector2(w * (0.06 + i * 0.05), ground + (h - ground) * 0.5), 5.0, PI, TAU, 8, Color("c0c6cf"), 2.0)
	if has("jacarandas"):
		for x in [w * 0.17, w * 0.83]:
			draw_rect(Rect2(x - 2, ground - h * 0.16, 4, h * 0.16), Color("5b3a22"))
			for blob in [Vector2(0, -0.2), Vector2(-0.05, -0.16), Vector2(0.05, -0.16)]:
				draw_circle(Vector2(x + blob.x * w, ground + blob.y * h), h * 0.07, Color("a58be8"))
	if has("lofts"):
		var font := Kit.display()
		var text := "ROMA LOFTS"
		var at := ours.position + Vector2(ours.size.x * 0.5 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x * 0.5, -10)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Kit.NIGHT)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.GOLD)

func _sign(center: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 6.0
	draw_rect(Rect2(center - Vector2(wide * 0.5, 7), Vector2(wide, 12)), Kit.CHILI)
	draw_string(font, center + Vector2(-wide * 0.5 + 3, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Kit.CREAM)
