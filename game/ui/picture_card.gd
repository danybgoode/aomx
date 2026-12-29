extends Button

# One choice as a picture: the picture, its name and a few words. Everything scales with the
# button's font size, so the HUD's text setting reaches it without extra wiring.
const HudSkin = preload("res://ui/hud_skin.gd")
const PAD := 8.0

var pictures: Array = []
var title := ""
var caption := ""
var picture_height := 64.0
var title_size := 15.0
var translated := true
var chosen := false

func _init() -> void:
	HudSkin.apply_button(self, "card")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = true

func set_chosen(value: bool) -> void:
	chosen = value
	HudSkin.set_kind(self, "chosen" if value else "card")
	# A choice that is made for you stays yellow, but flat.
	var fixed := HudSkin.button("chosen" if value else "card", "disabled")
	if value:
		fixed.bg_color = HudSkin.BUTTONS.chosen[0]
	add_theme_stylebox_override("disabled", fixed)
	queue_redraw()

func factor() -> float:
	return get_theme_font_size("font_size") / 16.0

func words(value: String) -> String:
	return tr(value) if translated else value

func wanted_height(width: float) -> float:
	var k := factor()
	var high := PAD * 2.0 + HudSkin.LIP + title_size * 1.35 * k
	if not pictures.is_empty():
		high += (picture_height + 4.0) * k
	if not caption.is_empty():
		high += get_theme_font("font").get_multiline_string_size(words(caption), HORIZONTAL_ALIGNMENT_CENTER, width - PAD * 2.0, _caption_size()).y
	return maxf(44.0, high)

func _caption_size() -> int:
	return roundi(13.0 * factor())

func _draw() -> void:
	var k := factor()
	var room := size.x - PAD * 2.0
	var ink := HudSkin.PAPER_MUTED if disabled and not chosen else HudSkin.PAPER_INK
	var y := PAD
	if not pictures.is_empty():
		_draw_pictures(Rect2(PAD, y, room, picture_height * k))
		y += (picture_height + 4.0) * k
	var name_text := words(title).to_upper()
	var font: Font = HudSkin.SIGN
	var name_size := title_size * k
	var wide := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(name_size)).x
	if wide > room:
		name_size = maxf(9.0, name_size * room / wide)
	if pictures.is_empty() and caption.is_empty():
		y = (size.y - HudSkin.LIP - name_size * 1.2) * 0.5
	draw_string(font, Vector2(PAD, y + name_size), name_text, HORIZONTAL_ALIGNMENT_CENTER, room, floori(name_size), ink)
	y += title_size * 1.35 * k
	if not caption.is_empty():
		var small := _caption_size()
		var plain := get_theme_font("font")
		draw_multiline_string(plain, Vector2(PAD, y + plain.get_ascent(small)), words(caption), HORIZONTAL_ALIGNMENT_CENTER, room, small, -1, ink)

func _draw_pictures(box: Rect2) -> void:
	var total := 0.0
	for picture: Texture2D in pictures:
		total += box.size.y * picture.get_width() / picture.get_height()
	var shrink := minf(1.0, box.size.x / maxf(1.0, total))
	var x := box.get_center().x - total * shrink * 0.5
	for picture: Texture2D in pictures:
		var part := Vector2(box.size.y * picture.get_width() / picture.get_height(), box.size.y) * shrink
		draw_texture_rect(picture, Rect2(Vector2(x, box.end.y - part.y - (box.size.y - part.y) * 0.5), part), false, Color(1, 1, 1, 0.45) if disabled and not chosen else Color.WHITE)
		x += part.x
