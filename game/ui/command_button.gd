extends Button

# One control for every match order: a small glyph button, a train button with
# its art and cost, or a full build card with a plain-language line.
const HudSkin = preload("res://ui/hud_skin.gd")
const COST_TINTS := {"comida": Color("9bdc89"), "materiales": Color("d1d8e0"), "varos": Color("ffd06f"), "terrenos": Color("c8a4ee")}
const COST_ICONS := {
	"comida": preload("res://assets/ui/res-comida.webp"), "materiales": preload("res://assets/ui/res-materiales.webp"),
	"varos": preload("res://assets/ui/res-varos.webp"), "terrenos": preload("res://assets/ui/res-terrenos.webp")}
var glyph := "move":
	set(value):
		if glyph != value:
			glyph = value
			queue_redraw()
var active := false:
	set(value):
		if active != value:
			active = value
			queue_redraw()
var caption := "":
	set(value):
		if caption != value:
			caption = value
			queue_redraw()
var art: Texture2D = null:
	set(value):
		if art != value:
			art = value
			queue_redraw()
var costs: Dictionary = {}:
	set(value):
		if costs != value:
			costs = value.duplicate()
			queue_redraw()
var missing: Array = []:
	set(value):
		if missing != value:
			missing = value.duplicate()
			queue_redraw()
var card_text := ""
var card_reason := ""
var card_joke := ""
var caption_scale := 1.0

func _ready() -> void:
	HudSkin.apply_button(self)
	if custom_minimum_size == Vector2(44, 44):
		custom_minimum_size = Vector2(76, 64)
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	pressed.connect(queue_redraw)
	button_up.connect(queue_redraw)

func _tint() -> Color:
	return HudSkin.MUTED if disabled else (HudSkin.GOLD if active or is_hovered() else HudSkin.TEXT)

func _fit_text(at: Vector2, text: String, width: float, wanted: int, color: Color) -> void:
	# Shrink a long word before clipping it; Spanish labels run longer.
	var font := ThemeDB.fallback_font
	var font_size := wanted
	while font_size > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _draw_costs(center_y: float, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	var shown := COST_TINTS.keys().filter(func(id: String) -> bool: return int(costs.get(id, 0)) > 0)
	if shown.size() > 2 and size.x < 130.0:
		font_size = roundi(float(font_size) * 0.8)
	var entries: Array = []
	var total := 0.0
	# Four prices only fit a narrow button as tinted numbers.
	var icon := float(font_size) * 1.25 if shown.size() <= 2 or size.x >= 130.0 else 0.0
	for id in COST_TINTS:
		var amount := int(costs.get(id, 0))
		if amount > 0:
			var label := str(amount)
			var width := icon + 1.0 + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			entries.append([id, label, width])
			total += width + 5.0
	var x := (size.x - total + 5.0) * 0.5
	for entry in entries:
		if icon > 0.0:
			draw_texture_rect(COST_ICONS[entry[0]], Rect2(x, center_y - icon * 0.5, icon, icon), false, Color(1, 1, 1, 0.5 if disabled else 1.0))
		draw_string(font, Vector2(x + icon + 1.0, center_y + float(font_size) * 0.36), entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			HudSkin.RED if entry[0] in missing else COST_TINTS[entry[0]])
		x += float(entry[2]) + 5.0

func _draw() -> void:
	var c := _tint()
	var caption_size := roundi(13.0 * caption_scale)
	if active:
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), HudSkin.GOLD, false, 2)
	if not card_text.is_empty():
		_draw_card(c)
		return
	if size.y < 44.0 and not caption.is_empty():
		_fit_text(Vector2(4, size.y * 0.5 + 5.0), tr(caption).to_upper(), size.x - 8, roundi(14.0 * caption_scale), c)
		return
	var has_cost := not costs.is_empty() and size.y >= 80.0
	var text_rows := float(caption_size) * (1.3 + (1.5 if has_cost else 0.0)) + 5.0
	var icon_area := Rect2(4, 4, size.x - 8, size.y - text_rows - 4.0)
	if art != null and icon_area.size.y >= 30.0:
		var ratio := minf(icon_area.size.x / art.get_size().x, icon_area.size.y / art.get_size().y)
		var fitted := art.get_size() * ratio
		draw_texture_rect(art, Rect2(icon_area.get_center() - fitted * 0.5, fitted), false, Color(1, 1, 1, 0.45 if disabled else 1.0))
	else:
		var k := clampf(icon_area.size.y / 34.0, 0.55, 1.7)
		draw_set_transform(icon_area.get_center(), 0.0, Vector2.ONE * k)
		_draw_glyph(c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not caption.is_empty():
		_fit_text(Vector2(3, size.y - 6.0 - (float(caption_size) * 1.5 if has_cost else 0.0)), tr(caption).to_upper(), size.x - 6, caption_size, c)
	if has_cost:
		_draw_costs(size.y - 4.0 - float(caption_size) * 0.6, caption_size)

func _draw_card(c: Color) -> void:
	var k := caption_scale
	var art_area := Rect2(8, 8, size.x - 16, 88.0 * k)
	draw_rect(art_area, Color("39443a"))
	if art != null:
		var ratio := minf(art_area.size.x / art.get_size().x, art_area.size.y / art.get_size().y)
		var fitted := art.get_size() * ratio
		draw_texture_rect(art, Rect2(art_area.get_center() - fitted * 0.5, fitted), false, Color(0.55, 0.55, 0.55, 1) if disabled else Color.WHITE)
	_fit_text(Vector2(6, 114.0 * k), tr(caption), size.x - 12, roundi(16.0 * k), HudSkin.GOLD if not disabled else HudSkin.MUTED)
	if not costs.is_empty():
		_draw_costs(130.0 * k, roundi(14.0 * k))
	var note := tr(card_reason) if disabled and not card_reason.is_empty() else tr(card_text)
	draw_multiline_string(ThemeDB.fallback_font, Vector2(8, 156.0 * k), note, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, roundi(12.0 * k), 4,
		HudSkin.RED if disabled and not card_reason.is_empty() else HudSkin.TEXT)
	if not card_joke.is_empty():
		draw_multiline_string(ThemeDB.fallback_font, Vector2(8, 214.0 * k), tr(card_joke), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, roundi(11.0 * k), 4, HudSkin.MUTED)

func _draw_glyph(c: Color) -> void:
	# Every shape is centered on the origin inside roughly 34x34.
	match glyph:
		"stop":
			draw_rect(Rect2(-11, -11, 22, 22), c)
		"hold":
			poly([Vector2(-12, -14), Vector2(12, -14), Vector2(10, 5), Vector2(0, 14), Vector2(-10, 5)], c)
		"attack_move":
			poly([Vector2(16, 0), Vector2(0, -14), Vector2(0, -5), Vector2(-15, -5), Vector2(-15, 5), Vector2(0, 5), Vector2(0, 14)], c)
			draw_line(Vector2(-15, 13), Vector2(-3, 13), HudSkin.RED, 3)
		"move":
			poly([Vector2(16, 0), Vector2(0, -14), Vector2(0, -5), Vector2(-15, -5), Vector2(-15, 5), Vector2(0, 5), Vector2(0, 14)], c)
		"attack":
			draw_line(Vector2(-13, -12), Vector2(12, 13), c, 4)
			draw_line(Vector2(13, -12), Vector2(-12, 13), c, 4)
			draw_line(Vector2(-16, -9), Vector2(-9, -16), c, 3)
			draw_line(Vector2(16, -9), Vector2(9, -16), c, 3)
		"gather":
			poly([Vector2(-13, -2), Vector2(13, -2), Vector2(9, 13), Vector2(-9, 13)], c)
			draw_arc(Vector2(0, -2), 10, PI, TAU, 14, c, 3)
		"plant":
			draw_line(Vector2(0, 14), Vector2(0, -4), c, 3)
			poly([Vector2(0, -2), Vector2(-13, -5), Vector2(-9, -14), Vector2(0, -8)], c)
			poly([Vector2(0, -5), Vector2(13, -8), Vector2(10, -16), Vector2(1, -11)], c)
		"build", "repair":
			draw_line(Vector2(-11, 14), Vector2(5, -8), c, 5)
			poly([Vector2(-5, -15), Vector2(12, -15), Vector2(16, -6), Vector2(-1, -5)], c)
			if glyph == "repair":
				draw_line(Vector2(4, 9), Vector2(14, 9), HudSkin.GREEN, 3)
				draw_line(Vector2(9, 4), Vector2(9, 14), HudSkin.GREEN, 3)
		"assist":
			for x in [-8, 8]:
				draw_circle(Vector2(x, -8), 5, c)
				poly([Vector2(x - 7, 12), Vector2(x - 6, -1), Vector2(x + 6, -1), Vector2(x + 7, 12)], c)
		"group_select":
			draw_rect(Rect2(-14, -12, 28, 24), c, false, 2)
			draw_line(Vector2(0, -6), Vector2(0, 6), c, 3)
			draw_line(Vector2(-6, 0), Vector2(6, 0), c, 3)
		"advance":
			poly([Vector2(0, -15), Vector2(13, 0), Vector2(5, 0), Vector2(5, 14), Vector2(-5, 14), Vector2(-5, 0), Vector2(-13, 0)], HudSkin.GOLD if not disabled else c)
		"research":
			draw_rect(Rect2(-13, -11, 12, 22), c, false, 2)
			draw_rect(Rect2(1, -11, 12, 22), c, false, 2)
			for y in [-5, 0, 5]:
				draw_line(Vector2(4, y), Vector2(10, y), c, 2)
		"train_worker", "train_melee", "train_ranged", "train_armored", "train_siege", "train_bicitaxi", "train_support":
			draw_circle(Vector2(0, -9), 6, c)
			draw_rect(Rect2(-10, -1, 20, 14), c)
		"steal":
			draw_rect(Rect2(-12, -3, 16, 14), c)
			draw_line(Vector2(-4, -3), Vector2(-4, 11), HudSkin.INK, 2)
			draw_line(Vector2(3, -11), Vector2(15, -11), HudSkin.GOLD if not disabled else c, 3)
			poly([Vector2(17, -11), Vector2(9, -17), Vector2(9, -5)], HudSkin.GOLD if not disabled else c)
		"rally":
			draw_line(Vector2(-7, -15), Vector2(-7, 14), c, 3)
			poly([Vector2(-6, -15), Vector2(13, -8), Vector2(-6, -1)], c)
			draw_line(Vector2(-14, 14), Vector2(2, 14), c, 3)
		"metro":
			draw_rect(Rect2(-13, -14, 26, 21), c, false, 3)
			draw_polyline(PackedVector2Array([Vector2(-7, 3), Vector2(-7, -9), Vector2(0, -2), Vector2(7, -9), Vector2(7, 3)]), c, 3)
			draw_line(Vector2(0, 7), Vector2(0, 16), c, 3)
		"auto_renew":
			draw_arc(Vector2.ZERO, 14, -0.4, 4.4, 25, c, 3)
			poly([Vector2(8, -13), Vector2(18, -4), Vector2(7, -1)], c)
			poly([Vector2(0, 7), Vector2(-7, -1), Vector2(0, -9), Vector2(5, -1)], c)
		"cancel":
			draw_arc(Vector2.ZERO, 13, 0, TAU, 24, c, 3)
			draw_line(Vector2(-9, -9), Vector2(9, 9), c, 3)
		"pause":
			draw_rect(Rect2(-9, -13, 6, 26), c)
			draw_rect(Rect2(3, -13, 6, 26), c)
		"play":
			poly([Vector2(-8, -14), Vector2(12, 0), Vector2(-8, 14)], c)
		"reset":
			draw_arc(Vector2.ZERO, 13, -1.9, 3.7, 25, c, 3)
			poly([Vector2(-14, -12), Vector2(-3, -13), Vector2(-9, -3)], c)
		"objective":
			draw_arc(Vector2.ZERO, 13, 0, TAU, 28, c, 2)
			draw_arc(Vector2.ZERO, 5, 0, TAU, 20, c, 2)
		"menu":
			for y in [-9, 0, 9]:
				draw_line(Vector2(-13, y), Vector2(13, y), c, 3)

func poly(points: Array[Vector2], color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)
