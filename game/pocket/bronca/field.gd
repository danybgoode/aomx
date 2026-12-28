extends Control
## Draws the duel: two lanes, the avenue, both Cibeles and everyone walking. Looks only;
## the rules live in duel.gd. Seen from `seat`'s end, so your side is always the bottom.

signal tapped(at: Vector2i) # street coordinates

const Kit = preload("res://pocket/kit.gd")
const Duel = preload("res://pocket/bronca/duel.gd")

var hub: Control
var duel: RefCounted
var seat := 0
var arena: Dictionary = {}
var blend := 1.0
var before: Dictionary = {} # uid -> position a tick ago
var floats: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var falls: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var swing: Dictionary = {}
var flash: Dictionary = {}
var clock := 0.0
var banner := ""
var banner_left := 0.0
var note := "" # a small line above your hand: why a card can't go there
var note_left := 0.0
var aim := "" # card being placed
var aim_at := Vector2.INF
var sent: Array[Dictionary] = [] # plays on their way to the host: {id, at, left}
var spoke := 0.0

func _init(owner_hub: Control = null) -> void:
	hub = owner_hub
	name = "Field"
	clip_contents = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hub.art.style == "maqueta" else CanvasItem.TEXTURE_FILTER_NEAREST

func begin(match_duel: RefCounted, view_seat: int, place: Dictionary) -> void:
	duel = match_duel
	seat = view_seat
	arena = place
	for list in [floats, bubbles, shots, falls, bursts, sent]:
		list.clear()
	for table in [swing, flash, before]:
		table.clear()
	remember()

func remember() -> void:
	before.clear()
	for f in duel.people:
		before[f.uid] = Vector2(f.x, f.y)

func spot(x: float, y: float) -> Vector2:
	var u := x / Duel.W
	var v := y / Duel.H
	if seat == 1:
		u = 1.0 - u
		v = 1.0 - v
	return Vector2(u * size.x, v * size.y)

func street(at: Vector2) -> Vector2i:
	var u := at.x / size.x
	var v := at.y / size.y
	if seat == 1:
		u = 1.0 - u
		v = 1.0 - v
	return Vector2i(roundi(u * Duel.W), roundi(v * Duel.H))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		tapped.emit(street(event.position))

func shout(text: String, seconds: float = 2.2) -> void:
	banner = text
	banner_left = seconds

func hint(text: String) -> void:
	note = text
	note_left = 1.4

func _process(delta: float) -> void:
	clock += delta
	note_left -= delta
	banner_left -= delta
	spoke -= delta
	for list in [floats, bubbles, shots, falls, bursts, sent]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	for table in [swing, flash]:
		for key in table.keys():
			table[key] -= delta
			if table[key] <= 0.0:
				table.erase(key)
	queue_redraw()

func show_events(events: Array[Dictionary]) -> void:
	for event in events:
		match event.kind:
			"arrive":
				for f in duel.people:
					if f.uid == event.uid:
						if f.side == seat:
							for i in range(sent.size() - 1, -1, -1):
								if sent[i].id == f.id:
									sent.remove_at(i)
						_say(f, "select" if randi() % 2 == 0 else "order")
				hub.cue("hire")
			"attack":
				swing[event.uid] = 0.22
				if event.ranged:
					for f in duel.people:
						if f.uid == event.uid:
							shots.append({"from": Vector2(f.x, f.y - 300), "to": Vector2(event.x, event.y - 200), "left": 0.18, "mine": f.side == seat})
			"shot":
				shots.append({"from": Vector2(event.from_x, event.from_y - 500), "to": Vector2(event.x, event.y - 200), "left": 0.18, "mine": event.side == seat})
			"hurt":
				flash[event.uid] = 0.12
			"heal":
				for f in duel.people:
					if f.uid == event.uid:
						_float(Vector2(f.x, f.y), "+%d" % event.amount, Kit.GREEN)
			"stun":
				for f in duel.people:
					if f.uid == event.uid:
						_float(Vector2(f.x, f.y), tr("Stunned"), Kit.GOLD)
			"coin":
				for f in duel.people:
					if f.uid == event.uid and f.side == seat:
						_float(Vector2(f.x, f.y), "+$1", Kit.GOLD)
						hub.cue("coin")
			"payday":
				if event.side == seat:
					hub.cue("coin")
				shout(tr("Payday!") if event.side == seat else tr("Your rival got paid"), 1.4)
				for i in range(sent.size() - 1, -1, -1):
					if sent[i].id == "quincena" and event.side == seat:
						sent.remove_at(i)
			"march":
				hub.cue("wave")
				bursts.append({"at": Vector2(event.x, event.y), "radius": 1700.0, "left": 0.5})
				for i in range(sent.size() - 1, -1, -1):
					if sent[i].id == "marcha" and event.side == seat:
						sent.remove_at(i)
			"fall":
				falls.append({"at": Vector2(event.x, event.y), "id": event.id, "side": event.side, "left": 0.45})
				if randi() % 4 == 0:
					_bubble(Vector2(event.x, event.y), Canon.fresh(Canon.archetype(event.id), "defeat"))
			"stand_hurt":
				flash["s%d,%d" % [event.x, event.y]] = 0.1
				_float(Vector2(event.x, event.y), "-%d" % event.amount, Color("ff9a8a") if event.side == seat else Kit.CREAM)
			"stand_fall":
				hub.cue("boss")
				bursts.append({"at": Vector2(event.x, event.y), "radius": 1500.0, "left": 0.6})
				if not event.king:
					shout(tr("They took one of your stands") if event.side == seat else tr("You took a stand! You can start from there now"))

func _say(f: Dictionary, moment: String) -> void:
	if spoke > 0.0:
		return
	spoke = 3.5
	var line := Canon.fresh(Canon.archetype(f.id), moment)
	_bubble(Vector2(f.x, f.y), line)
	if f.side == seat:
		hub.say_line(line)

func _bubble(at: Vector2, text: String) -> void:
	if bubbles.is_empty() and not text.is_empty():
		bubbles.append({"at": at, "text": text, "left": 1.9})

func _float(at: Vector2, text: String, color: Color) -> void:
	if floats.size() < 18:
		floats.append({"at": at + Vector2(randf_range(-250, 250), 0), "text": text, "color": color, "left": 0.75})

func _draw() -> void:
	if duel == null:
		return
	_draw_street()
	_draw_zones()
	_draw_aim()
	var order: Array = []
	for stand in duel.stands:
		order.append([spot(stand.x, stand.y).y, stand, true])
	for f in duel.people:
		var was: Vector2 = before.get(f.uid, Vector2(f.x, f.y))
		var at := was.lerp(Vector2(f.x, f.y), blend)
		order.append([spot(at.x, at.y).y, f, false, at])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for entry in order:
		if entry[2]:
			_draw_stand(entry[1])
		else:
			_draw_person(entry[1], entry[3])
	for ghost in sent:
		_draw_ghost(ghost.id, ghost.at, 0.45)
	for item in falls:
		var at := spot(item.at.x, item.at.y)
		var sprite := "%s_%s" % [Canon.archetype(item.id).art.sprite, "blue" if item.side == seat else "red"]
		var fade: float = item.left / 0.45
		draw_set_transform(at, (1.0 - fade) * 1.3, Vector2.ONE * _scale())
		draw_texture(hub.art.frame(sprite, "idle"), -hub.art.pivot(sprite), Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
	for shot in shots:
		var t: float = 1.0 - shot.left / 0.18
		var from := spot(shot.from.x, shot.from.y)
		var to := spot(shot.to.x, shot.to.y)
		draw_line(from.lerp(to, maxf(0.0, t - 0.3)), from.lerp(to, t), Color("bfe3ff") if shot.mine else Color("ffc0b0"), 3.0)
	for burst in bursts:
		var grow: float = 1.2 - burst.left
		draw_set_transform(spot(burst.at.x, burst.at.y), 0.0, Vector2(1, float(size.y) / Duel.H / (float(size.x) / Duel.W)))
		draw_circle(Vector2.ZERO, burst.radius / Duel.W * size.x * grow, Color(1.0, 0.75, 0.35, burst.left * 0.8))
		draw_set_transform(Vector2.ZERO)
	for item in floats:
		var at := spot(item.at.x, item.at.y) + Vector2(-50, -44.0 - (0.75 - item.left) * 30.0)
		var shade := Color(item.color, clampf(item.left * 3.0, 0.0, 1.0))
		draw_string_outline(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, 5, Color(0, 0, 0, shade.a * 0.8))
		draw_string(ThemeDB.fallback_font, at, item.text, HORIZONTAL_ALIGNMENT_CENTER, 100, 14, shade)
	for bubble in bubbles:
		_draw_bubble(bubble)
	if note_left > 0.0:
		var fade := clampf(note_left * 3.0, 0.0, 1.0)
		draw_rect(Rect2(0, size.y - 26.0, size.x, 26), Color(Kit.NIGHT, 0.85 * fade))
		draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 8.0), note, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, 15, Color(Kit.CREAM, fade))
	if banner_left > 0.0:
		var alpha := clampf(banner_left * 3.0, 0.0, 1.0)
		var font := Kit.display()
		var fit := 26
		while fit > 15 and font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > size.x - 24.0:
			fit -= 1
		var y := size.y * 0.5 - 40.0
		draw_rect(Rect2(0, y - 32.0, size.x, 46), Color(Kit.NIGHT, 0.72 * alpha))
		draw_string(font, Vector2(8, y), banner, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, fit, Color(Kit.GOLD, alpha))

func _scale() -> float:
	return clampf(size.y / 560.0, 0.72, 1.1)

func _draw_street() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(arena.base).darkened(0.25))
	for i in 170:
		var speck := Vector2(posmod(i * 73, int(size.x)), posmod(i * 131, int(size.y)))
		draw_rect(Rect2(speck, Vector2(2 + i % 3, 1 + i % 2)), Color(0, 0, 0, 0.16) if i % 2 == 0 else Color(1, 1, 1, 0.07))
	var middle := size.y * 0.5
	# Whose half is whose, then the two lanes.
	draw_rect(Rect2(0, 0, size.x, middle), Color(Color(arena.theirs), 0.13))
	draw_rect(Rect2(0, middle, size.x, middle), Color(Color(arena.mine), 0.15))
	for x in Duel.LANES:
		var lane := spot(x, 0).x
		var wide := size.x * 0.19
		draw_rect(Rect2(lane - wide * 0.5, 0, wide, size.y), Color(arena.base).lightened(0.12))
		for y in range(6, int(size.y), 34):
			draw_rect(Rect2(lane - 1.5, y, 3, 16), Color(1, 1, 1, 0.16))
	# The avenue across the middle, with the roundabout where the lanes don't go.
	var tall := size.y * 0.075
	draw_rect(Rect2(0, middle - tall * 0.5, size.x, tall), Color(arena.base).darkened(0.38))
	for x in range(0, int(size.x), 30):
		draw_rect(Rect2(x, middle - 1.5, 17, 3), Color("e9dfbd", 0.75))
	var plaza: Texture2D = hub.art.texture("prop_plaza_medallion")
	var side := size.x * 0.24
	draw_texture_rect(plaza, Rect2(Vector2(size.x * 0.5 - side * 0.5, middle - side * 0.32), Vector2(side, side * plaza.get_height() / plaza.get_width())), false, Color(1, 1, 1, 0.85))

func _draw_zones() -> void:
	var squash := (size.y / Duel.H) / (size.x / Duel.W)
	for zone in duel.zones:
		var at := spot(zone.x, zone.y)
		var wide: float = float(zone.radius) / Duel.W * size.x
		var color := Kit.SKY if zone.side == seat else Kit.CHILI
		draw_set_transform(at, 0.0, Vector2(1, squash))
		draw_circle(Vector2.ZERO, wide, Color(color, 0.2))
		draw_arc(Vector2.ZERO, wide, 0, TAU, 48, Color(color, 0.8), 2.0)
		draw_set_transform(Vector2.ZERO)
		# People with signs, going round and round.
		for i in 6:
			var turn := TAU * i / 6.0 + (0.0 if Kit.calm else clock * 0.5)
			var foot := at + Vector2(cos(turn) * wide * 0.62, sin(turn) * wide * 0.62 * squash)
			draw_line(foot, foot + Vector2(0, -20), Kit.CREAM, 2.0)
			draw_rect(Rect2(foot + Vector2(-9, -31), Vector2(18, 12)), Kit.CREAM)
			draw_rect(Rect2(foot + Vector2(-6, -27), Vector2(12, 2)), color)

func _draw_aim() -> void:
	if aim.is_empty():
		return
	var entry := Duel.card(aim)
	var anywhere: bool = entry.kind == "event" or Canon.archetype(aim).ability.id == "shortcut"
	if not anywhere:
		# Shade where it can't go: their half, except behind a stand you took.
		for lane in 2:
			var top := 6900
			for stand in duel.stands:
				if stand.side != seat and not stand.king and stand.health <= 0 and stand.lane_x == (lane if seat == 0 else 1 - lane):
					top = 4600
			draw_rect(Rect2(size.x * 0.5 * lane, 0, size.x * 0.5, size.y * top / Duel.H), Color(Kit.CHILI, 0.22))
	if aim_at == Vector2.INF:
		return
	var at := street(aim_at)
	var why: String = duel.refuse(seat, aim, at.x, at.y)
	var good := why.is_empty() or why == "varos"
	var color := Kit.SKY if why.is_empty() else Kit.MUTED if good else Kit.CHILI
	var squash := (size.y / Duel.H) / (size.x / Duel.W)
	var wide := (float(entry.radius) if entry.has("radius") else 650.0) / Duel.W * size.x
	draw_set_transform(aim_at, 0.0, Vector2(1, squash))
	draw_circle(Vector2.ZERO, wide, Color(color, 0.25))
	draw_arc(Vector2.ZERO, wide, 0, TAU, 40, color, 3.0)
	draw_set_transform(Vector2.ZERO)
	if good and entry.kind == "person":
		_draw_ghost(aim, at, 0.7)

func _draw_ghost(id: String, at: Vector2i, alpha: float) -> void:
	if Duel.card(id).kind == "event":
		var icon: Texture2D = hub.art.texture(Canon.event(id).art.icon)
		draw_texture_rect(icon, Rect2(spot(at.x, at.y) - Vector2(20, 20), Vector2(40, 40)), false, Color(1, 1, 1, alpha))
		return
	var count := int(Duel.card(id).count)
	for i in count:
		_sprite(id, true, spot(at.x + (i * 2 - count + 1) * 330, at.y), "idle", Vector2(0, -1), Color(1, 1, 1, alpha))

func _sprite(id: String, mine: bool, at: Vector2, pose: String, heading: Vector2, tint: Color) -> void:
	var sprite := "%s_%s" % [Canon.archetype(id).art.sprite, "blue" if mine else "red"]
	var look: Dictionary = hub.art.facing(sprite, heading)
	var flip: bool = look.flip != hub.art.faces_left(look.id)
	var big := _scale()
	draw_set_transform(at, 0.0, Vector2(-big if flip else big, big))
	draw_texture(hub.art.frame(look.id, pose), -hub.art.pivot(look.id), tint)
	draw_set_transform(Vector2.ZERO)

func _draw_person(f: Dictionary, at: Vector2) -> void:
	var mine: bool = f.side == seat
	var foot := spot(at.x, at.y)
	var moved: Vector2 = Vector2(f.x, f.y) - before.get(f.uid, Vector2(f.x, f.y))
	var heading := spot(at.x + moved.x, at.y + moved.y) - foot
	var pose := "idle"
	if swing.has(f.uid):
		pose = "attack"
	elif moved.length() > 8.0:
		pose = "walk_a" if int(clock * 8.0 + f.uid) % 2 == 0 else "walk_b"
	if heading.length() < 0.5:
		heading = Vector2(0, -1 if mine else 1)
	var big := _scale()
	var color := Kit.SKY if mine else Kit.CHILI
	draw_set_transform(foot, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 15.0 * big, Color(0, 0, 0, 0.35))
	draw_arc(Vector2.ZERO, 15.0 * big, 0, TAU, 24, Color(color, 0.95), 2.5)
	draw_set_transform(Vector2.ZERO)
	var tint := Color(1.6, 1.5, 1.4) if flash.has(f.uid) else Color.WHITE
	if f.still > 0:
		# Just arrived: getting their bearings for a second.
		tint = Color(1, 1, 1, 0.65)
		draw_arc(foot + Vector2(0, -58.0 * big), 7.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - f.still / 10.0), 20, Kit.CREAM, 3.0)
	_sprite(f.id, mine, foot, pose, heading, tint)
	if f.health < f.max or f.max >= 700:
		var wide := 24.0 if f.max < 700 else 34.0
		var top := foot + Vector2(-wide * 0.5, -52.0 * big)
		draw_rect(Rect2(top - Vector2(1, 1), Vector2(wide + 2, 6)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top, Vector2(wide * clampf(float(f.health) / float(f.max), 0.0, 1.0), 4)), color)
	if f.stun > 0:
		for star in 3:
			draw_circle(foot + Vector2(cos(clock * 6.0 + star * 2.1) * 12.0, -56.0 * big + sin(clock * 6.0 + star * 2.1) * 4.0), 2.6, Kit.GOLD)

func _draw_stand(stand: Dictionary) -> void:
	var mine: bool = stand.side == seat
	var foot := spot(stand.x, stand.y)
	var color := Kit.SKY if mine else Kit.CHILI
	var wide := size.x * (0.29 if stand.king else 0.2)
	draw_set_transform(foot, 0.0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, wide * 0.52, Color(0, 0, 0, 0.3))
	draw_arc(Vector2.ZERO, wide * 0.52, 0, TAU, 40, Color(color, 0.95), 4.0)
	draw_set_transform(Vector2.ZERO)
	var picture: Texture2D = hub.art.texture("mq_prop_rubble" if stand.health <= 0 else "prop_cdmx_cibeles" if stand.king else "prop_gold_cart")
	if stand.health <= 0:
		wide *= 0.8
	var tall := wide * picture.get_height() / picture.get_width()
	var lit := Color(1.5, 1.4, 1.35) if flash.has("s%d,%d" % [stand.x, stand.y]) else Color.WHITE
	draw_texture_rect(picture, Rect2(foot + Vector2(-wide * 0.5, wide * 0.22 - tall), Vector2(wide, tall)), false, lit)
	if stand.health <= 0:
		return
	var bar := 56.0 if stand.king else 44.0
	# The number sits under your buildings and over theirs, away from the fight.
	var top := foot + Vector2(-bar * 0.5, wide * 0.3 if mine else minf(wide * 0.22 - tall, -30.0) - 6.0)
	top.y = clampf(top.y, 2.0, size.y - 16.0)
	draw_rect(Rect2(top - Vector2(1.5, 1.5), Vector2(bar + 3, 15)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(top, Vector2(bar * float(stand.health) / float(stand.max), 12)), color.darkened(0.25))
	draw_string(ThemeDB.fallback_font, top + Vector2(0, 10.5), str(stand.health), HORIZONTAL_ALIGNMENT_CENTER, bar, 11, Kit.CREAM)

func _draw_bubble(bubble: Dictionary) -> void:
	var font := ThemeDB.fallback_font
	var width := minf(190.0, font.get_string_size(bubble.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20.0)
	var height := font.get_multiline_string_size(bubble.text, HORIZONTAL_ALIGNMENT_LEFT, width - 18.0, 13, 3).y + 10.0
	var anchor := spot(bubble.at.x, bubble.at.y) + Vector2(0, -50)
	var corner := Vector2(clampf(anchor.x - width * 0.5, 4.0, size.x - width - 4.0), clampf(anchor.y - height, 2.0, size.y - height - 10.0))
	draw_style_box(Kit.box(Kit.CREAM, Kit.NIGHT, 9, 2, 0), Rect2(corner, Vector2(width, height)))
	draw_multiline_string(font, corner + Vector2(9, 18), bubble.text, HORIZONTAL_ALIGNMENT_LEFT, width - 18.0, 13, 3, Kit.NIGHT)
