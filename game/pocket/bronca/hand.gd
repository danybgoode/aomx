extends Control
## The four cards in your hand, the next one and your Varos. Press a card and drag it onto the
## street, or tap it and then tap the street.

signal aimed(id: String, at: Vector2) # global position while dragging
signal dropped(id: String, at: Vector2)

const Kit = preload("res://pocket/kit.gd")
const Duel = preload("res://pocket/bronca/duel.gd")
const BAR := 24.0
const GAP := 6.0

var hub: Control
var duel: RefCounted
var seat := 0
var picked := "" # tapped, waiting for a spot on the street
var held := ""
var pressed_at := Vector2.ZERO
var dragging := false
var smooth := 0.0

func _init(owner_hub: Control = null) -> void:
	hub = owner_hub
	name = "Hand"
	custom_minimum_size.y = 142
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func card_rect(slot: int) -> Rect2:
	var next := 46.0
	var wide := (size.x - next - GAP * 4.0) / 4.0
	return Rect2(next + GAP + slot * (wide + GAP), 0, wide, size.y - BAR - 6.0)

func _slot(at: Vector2) -> int:
	for slot in 4:
		if card_rect(slot).has_point(at):
			return slot
	return -1

func _gui_input(event: InputEvent) -> void:
	if duel == null or duel.winner != -1:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var slot := _slot(event.position)
			held = duel.hands[seat][slot] if slot >= 0 else ""
			pressed_at = event.position
			dragging = false
		elif not held.is_empty():
			var id := held
			held = ""
			if dragging:
				dragging = false
				picked = ""
				dropped.emit(id, get_global_transform() * event.position)
			else:
				picked = "" if picked == id else id
				aimed.emit(picked, Vector2.INF)
	elif event is InputEventMouseMotion and not held.is_empty():
		if not dragging and event.position.distance_to(pressed_at) > 10.0:
			dragging = true
			picked = ""
		if dragging:
			aimed.emit(held, get_global_transform() * event.position)

func _process(delta: float) -> void:
	if duel == null:
		return
	# A card that left the hand (another tap, a slow line) can't stay picked.
	if not picked.is_empty() and picked not in duel.hands[seat]:
		picked = ""
		aimed.emit("", Vector2.INF)
	var now := float(duel.varos[seat]) / 1000.0
	smooth = now if now < smooth else move_toward(smooth, now, delta * 4.0)
	queue_redraw()

func _draw() -> void:
	if duel == null:
		return
	var font := ThemeDB.fallback_font
	var mine: Array = duel.hands[seat]
	var next_rect := Rect2(0, size.y - BAR - 6.0 - 66.0, 46, 62)
	draw_string(font, Vector2(0, next_rect.position.y - 6.0), tr("Next"), HORIZONTAL_ALIGNMENT_CENTER, 46, 12, Kit.MUTED)
	_card(next_rect, str(duel.queues[seat][0]), false, true)
	for slot in 4:
		var id: String = mine[slot]
		var rect := card_rect(slot)
		if id == picked:
			rect.position.y -= 0.0
		_card(rect, id, id == picked or (id == held and dragging), false)
	var bar := Rect2(0, size.y - BAR, size.x, BAR)
	draw_style_box(Kit.box(Kit.PANEL, Kit.LINE, 10, 1, 0), bar)
	var most := float(Duel.content().varos.max) / 1000.0
	var inner := bar.grow(-3.0)
	inner.position.x += 42.0
	inner.size.x -= 42.0
	draw_rect(Rect2(inner.position, Vector2(inner.size.x * smooth / most, inner.size.y)), Kit.GOLD if not duel.rushing() else Color("ff9d3c"))
	for i in range(1, int(most)):
		var x := inner.position.x + inner.size.x * i / most
		draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(Kit.NIGHT, 0.6), 1.5)
	draw_string(Kit.display(), Vector2(6, size.y - 6.0), "$%d" % int(smooth), HORIZONTAL_ALIGNMENT_LEFT, 40, 18, Kit.GOLD)

func _card(rect: Rect2, id: String, lifted: bool, small: bool) -> void:
	var entry := Duel.card(id)
	var cost := int(entry.cost)
	var ready: bool = duel.varos[seat] >= cost * 1000
	draw_style_box(Kit.box(Kit.RAISED, Kit.GOLD if lifted else Kit.CREAM if ready and not small else Kit.LINE, 10, 3 if lifted else 2, 0), rect)
	var face: Texture2D = hub.art.texture(portrait(id))
	var inside := rect.grow(-4.0)
	if not small:
		inside.size.y -= 18.0
	# Cover the frame, keeping the face: crop the bottom, not the top.
	var scale := maxf(inside.size.x / face.get_width(), inside.size.y / face.get_height())
	var crop := inside.size / scale
	draw_texture_rect_region(face, inside, Rect2(Vector2((face.get_width() - crop.x) * 0.5, 0), crop), Color.WHITE if ready or small else Color(0.42, 0.44, 0.52))
	if not small and not ready:
		# Fills up as the Varos come in.
		var share := clampf(float(duel.varos[seat]) / (cost * 1000.0), 0.0, 1.0)
		draw_rect(Rect2(inside.position + Vector2(0, inside.size.y * (1.0 - share)), Vector2(inside.size.x, inside.size.y * share)), Color(1, 1, 1, 0.14))
	if not small:
		var words := card_name(id)
		var fit := Kit.fit_words(words, rect.size.x - 6.0, 12, 8)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 2.0, rect.end.y - 7.0), words, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4.0, fit, Kit.CREAM if ready else Kit.MUTED)
	var badge := rect.position + Vector2(11, 11)
	draw_circle(badge, 12.0 if not small else 9.0, Kit.NIGHT)
	draw_circle(badge, 10.5 if not small else 7.5, Kit.GOLD if ready or small else Kit.MUTED)
	draw_string(Kit.display(), badge + Vector2(-10, 6 if not small else 5), str(cost), HORIZONTAL_ALIGNMENT_CENTER, 20, 15 if not small else 12, Kit.NIGHT)

static func portrait(id: String) -> String:
	return Canon.event(id).art.icon if Duel.card(id).kind == "event" else Canon.archetype(id).art.portrait

## The short name on a card: "Godín de Excel" is "Godín" here.
static func card_name(id: String) -> String:
	if Duel.card(id).kind == "event":
		return {"marcha": TranslationServer.translate("March"), "quincena": TranslationServer.translate("Payday")}[id]
	return String(TranslationServer.translate(Canon.archetype(id).name)).split(" ")[0]
