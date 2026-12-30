extends Button

# One control for every match order: a small glyph button, a train button with
# its art and cost, or a full build card with a plain-language line.
const HudSkin = preload("res://ui/hud_skin.gd")
const COST_TINTS := {"comida": Color("2b6e27"), "materiales": Color("47505a"), "varos": Color("855400"), "terrenos": Color("6a3da3")}
const SHORT := Color("b3180d")
const PAPER := Color("ecdcb8")
# What each order looks like. Anything not listed uses the icon of the same name.
const GLYPHS := {"attack_move": "advance", "advance": "age_up", "rally": "meet", "auto_renew": "replant", "group_select": "people", "trick": "junta",
	"objective": "goal", "play": "resume"}
const COST_ICONS := HudSkin.GOODS
var glyph := "move":
	set(value):
		if glyph != value:
			glyph = value
			_dress()
			queue_redraw()
var active := false:
	set(value):
		if active != value:
			active = value
			_dress()
			queue_redraw()
var caption := "":
	set(value):
		if caption != value:
			caption = value
			queue_redraw()
## How long a finger has been resting on it, from 0 to 1.
var held := 0.0:
	set(value):
		if held != value:
			held = value
			queue_redraw()
## How many people answer this button.
var tally := 0:
	set(value):
		if tally != value:
			tally = value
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
# In the command bar: a fixed place with its key, its line of people and its lock.
var slotted := false
var touch := false
var key_hint := ""
var locked := false:
	set(value):
		if locked != value:
			locked = value
			_dress()
			queue_redraw()
var count := 0:
	set(value):
		if count != value:
			count = value
			queue_redraw()
var progress := 0.0:
	set(value):
		if not is_equal_approx(progress, value):
			progress = value
			queue_redraw()
var card_text := ""
var card_reason := ""
var card_joke := ""
var caption_scale := 1.0

func _ready() -> void:
	HudSkin.apply_button(self)
	_dress()
	if custom_minimum_size == Vector2(44, 44):
		custom_minimum_size = Vector2(76, 64)
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	pressed.connect(queue_redraw)
	button_up.connect(queue_redraw)

## Moving up an age is the big step, so it wears the color that starts things.
func _kind() -> String:
	return "chosen" if active else "go" if glyph == "advance" and not locked else "plain"

func _dress() -> void:
	if is_node_ready():
		HudSkin.set_kind(self, _kind())

func _tint() -> Color:
	return HudSkin.ink(_kind(), disabled)

func _cost_tint(id: String) -> Color:
	if id in missing:
		return Color("ffd9d3") if _kind() == "go" and not disabled else SHORT
	return _tint() if disabled or _kind() == "go" else COST_TINTS[id]

func _fit_text(at: Vector2, text: String, width: float, wanted: int, color: Color) -> void:
	# Shrink a long word before clipping it; Spanish labels run longer.
	var font := HudSkin.SIGN
	var font_size := wanted
	while font_size > (7 if touch else 9) and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _draw_costs(center_y: float, font_size: int) -> void:
	var font := HudSkin.SIGN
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
			_cost_tint(entry[0]))
		x += float(entry[2]) + 5.0

func _draw() -> void:
	var c := _tint()
	var caption_size := roundi(13.0 * caption_scale)
	# The face sits above the lip and drops with it when pressed.
	var sink := Vector2(0, HudSkin.LIP - 1.0) if is_pressed() and not disabled else Vector2.ZERO
	var face := size - Vector2(0, HudSkin.LIP)
	draw_set_transform(sink)
	if not card_text.is_empty():
		_draw_card(c)
		return
	if slotted:
		_draw_slot(c, face)
		return
	if size.x > size.y * 3.5 and not caption.is_empty():
		# A wide button reads as one line: icon, then words.
		var side := minf(face.y * 0.62, 26.0)
		draw_texture_rect(_glyph_icon(), Rect2(10, (face.y - side) * 0.5, side, side), false, HudSkin.FADED if disabled else Color.WHITE)
		var font_size := roundi(14.0 * caption_scale)
		_fit_text(Vector2(side + 16.0, face.y * 0.5 + float(font_size) * 0.36), tr(caption).to_upper(), size.x - side - 24.0, font_size, c)
		return
	if size.y < 44.0 and not caption.is_empty():
		_fit_text(Vector2(4, face.y * 0.5 + 5.0), tr(caption).to_upper(), size.x - 8, roundi(14.0 * caption_scale), c)
		return
	var has_cost := not costs.is_empty() and size.y >= 80.0
	var text_rows := float(caption_size) * (1.3 + (1.5 if has_cost else 0.0)) + 5.0 if not caption.is_empty() else 0.0
	var icon_area := Rect2(4, 4, size.x - 8, face.y - text_rows - 4.0)
	if art != null and icon_area.size.y >= 30.0:
		var ratio := minf(icon_area.size.x / art.get_size().x, icon_area.size.y / art.get_size().y)
		var fitted := art.get_size() * ratio
		draw_texture_rect(art, Rect2(icon_area.get_center() - fitted * 0.5, fitted), false, Color(1, 1, 1, 0.45 if disabled else 1.0))
	else:
		var side := clampf(minf(icon_area.size.y, icon_area.size.x) * 0.9, 18.0, 56.0)
		draw_texture_rect(_glyph_icon(), Rect2(icon_area.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, HudSkin.FADED if disabled else Color.WHITE)
	if not caption.is_empty():
		_fit_text(Vector2(3, face.y - 5.0 - (float(caption_size) * 1.5 if has_cost else 0.0)), tr(caption).to_upper(), size.x - 6, caption_size, c)
	if held > 0.0:
		# The whole button fills: a finger covers anything smaller.
		draw_rect(Rect2(2, 2.0 + (face.y - 4.0) * (1.0 - held), face.x - 4.0, (face.y - 4.0) * held), Color("3fae5a", 0.55))
	if tally > 0:
		draw_string(HudSkin.SIGN, Vector2(face.x * 0.5, 15.0), str(tally), HORIZONTAL_ALIGNMENT_RIGHT, face.x * 0.5 - 5.0, 13, c)
	if has_cost:
		_draw_costs(face.y - 3.0 - float(caption_size) * 0.6, caption_size)

func _draw_picture(area: Rect2, c: Color) -> void:
	if art != null:
		var ratio := minf(area.size.x / art.get_size().x, area.size.y / art.get_size().y)
		var fitted := art.get_size() * ratio
		draw_texture_rect(art, Rect2(area.get_center() - fitted * 0.5, fitted), false, Color(1, 1, 1, 0.45 if disabled else 1.0))
	else:
		var side := clampf(minf(area.size.y, area.size.x) * 0.92, 14.0, 64.0)
		draw_texture_rect(_glyph_icon(), Rect2(area.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, HudSkin.FADED if disabled else Color.WHITE)

func _draw_slot(c: Color, face: Vector2) -> void:
	# Picture on the left, price beside it, name underneath.
	var k := caption_scale
	var font := HudSkin.SIGN
	var words := roundi(12.0 * k)
	var picture := Rect2(4, 3, face.x - 8.0, face.y - float(words) * 1.35 - 4.0)
	var prices := COST_TINTS.keys().filter(func(id: String) -> bool: return int(costs.get(id, 0)) > 0)
	if not prices.is_empty():
		var left := picture.size.x * (0.46 if prices.size() <= 2 else 0.36)
		var cell := Vector2((picture.size.x - left) * 0.5, picture.size.y * 0.5)
		var small := roundi(minf((14.0 if prices.size() <= 2 else 12.0) * k, cell.y * 0.8))
		var columns := 1 if prices.size() <= 2 else 2
		for index in prices.size():
			var id: String = prices[index]
			var at := Vector2(4.0 + left + float(index % columns) * cell.x + (4.0 if columns == 1 else 0.0), picture.position.y + (float(index / columns) + 0.5) * cell.y)
			var icon := minf(float(small) * 1.15, cell.x * 0.45) if columns == 2 else float(small) * 1.35
			draw_texture_rect(COST_ICONS[id], Rect2(at.x, at.y - icon * 0.5, icon, icon), false, Color(1, 1, 1, 0.5 if disabled else 1.0))
			draw_string(font, Vector2(at.x + icon + 1.0, at.y + float(small) * 0.36), str(int(costs[id])), HORIZONTAL_ALIGNMENT_LEFT, -1, small, _cost_tint(id))
		picture.size.x = left
	_draw_picture(picture, c)
	_fit_text(Vector2(3, face.y - float(words) * 0.35 - 1.0), tr(caption), face.x - 6.0, words, c)
	if not touch and not key_hint.is_empty():
		draw_string(font, Vector2(5, 11.0 * k + 1.0), key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(11.0 * k), Color(c, 0.7))
	if count > 0:
		var radius := 10.0 * k
		var middle := Vector2(picture.end.x - radius * 0.6, picture.end.y - radius * 0.8)
		draw_circle(middle, radius, HudSkin.INK)
		draw_string(font, Vector2(middle.x - radius, middle.y + 5.0 * k), str(count), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, roundi(14.0 * k), HudSkin.TEXT)
		draw_rect(Rect2(6, face.y - 3.0, face.x - 12.0, 5.0), HudSkin.INK)
		draw_rect(Rect2(6, face.y - 3.0, (face.x - 12.0) * clampf(progress, 0.0, 1.0), 5.0), Color("3fae5a"))

func _glyph_icon() -> Texture2D:
	return HudSkin.ICONS["people" if glyph.begins_with("train_") else "build" if glyph.begins_with("build_") else GLYPHS.get(glyph, glyph)]

func _draw_card(c: Color) -> void:
	var k := caption_scale
	var art_area := Rect2(8, 8, size.x - 16, 88.0 * k)
	draw_rect(art_area, PAPER)
	if art != null:
		var ratio := minf(art_area.size.x / art.get_size().x, art_area.size.y / art.get_size().y)
		var fitted := art.get_size() * ratio
		draw_texture_rect(art, Rect2(art_area.get_center() - fitted * 0.5, fitted), false, Color(0.55, 0.55, 0.55, 1) if disabled else Color.WHITE)
	_fit_text(Vector2(6, 114.0 * k), tr(caption), size.x - 12, roundi(16.0 * k), c)
	if not costs.is_empty():
		_draw_costs(130.0 * k, roundi(14.0 * k))
	var note := tr(card_reason) if disabled and not card_reason.is_empty() else tr(card_text)
	draw_multiline_string(ThemeDB.fallback_font, Vector2(8, 156.0 * k), note, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, roundi(12.0 * k), 4,
		SHORT.darkened(0.35) if disabled and not card_reason.is_empty() else c)
	if not card_joke.is_empty():
		draw_multiline_string(ThemeDB.fallback_font, Vector2(8, 214.0 * k), tr(card_joke), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, roundi(11.0 * k), 4, Color(c, 0.75))
