extends RefCounted
## The one-thumb kit: colors, type and controls every Pocket screen shares.
## Sizes are logical points on a 390-wide phone; nothing you tap is under 44.

const NIGHT := Color("121926")
const PANEL := Color("1d2736")
const RAISED := Color("2a3749")
const LINE := Color("46566c")
const CREAM := Color("f6ecd6")
const MUTED := Color("a9b3c1")
const GOLD := Color("f1c765")
const CHILI := Color("d93a52")
const JACARANDA := Color("a58be8")
const GREEN := Color("7fce8f")
const SKY := Color("63b3ee")
const COST := {1: Color("8d99a8"), 2: Color("7fce8f"), 3: Color("63b3ee"), 4: Color("c792f0")}
const TAP := 44.0

static var _display: FontFile

static func display() -> FontFile:
	if _display == null:
		_display = load("res://assets/fonts/anton-latin.woff2")
		_display.fallbacks = [ThemeDB.fallback_font]
	return _display

## Browsers give Godot no system font to fall back on, so stars and hearts ship with us.
static func prepare_fonts() -> void:
	var symbols: FontFile = load("res://assets/fonts/noto-symbols-subset.woff2")
	var base: Font = ThemeDB.fallback_font
	if symbols not in base.fallbacks:
		base.fallbacks = base.fallbacks + [symbols]

static func box(fill: Color, border: Color = Color.TRANSPARENT, radius: int = 12, width: int = 2, margin: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	style.anti_aliasing = true
	return style

static func label(text: String, size: int = 15, color: Color = CREAM, title: bool = false) -> Label:
	var out := Label.new()
	out.text = text
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	if title:
		out.add_theme_font_override("font", display())
	return out

## The largest size at which the longest word still fits one line.
static func fit_words(text: String, width: float, wanted: int, least: int = 9) -> int:
	var size := wanted
	for word in text.split(" "):
		while size > least and ThemeDB.fallback_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			size -= 1
	return size

static func paragraph(text: String, size: int = 15, color: Color = CREAM) -> Label:
	var out := label(text, size, color)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out

static func button(text: String, kind: String = "plain", size: int = 16) -> Button:
	var out := Button.new()
	out.text = text
	out.custom_minimum_size = Vector2(TAP, 48)
	out.focus_mode = Control.FOCUS_NONE
	out.clip_text = false
	var fill: Color = {"go": CHILI, "gold": GOLD, "plain": RAISED}.get(kind, RAISED)
	var ink := NIGHT if kind == "gold" else CREAM
	out.add_theme_stylebox_override("normal", box(fill, Color(1, 1, 1, 0.12)))
	out.add_theme_stylebox_override("hover", box(fill.lightened(0.06), Color(1, 1, 1, 0.2)))
	out.add_theme_stylebox_override("pressed", box(fill.darkened(0.2), Color(1, 1, 1, 0.3)))
	out.add_theme_stylebox_override("disabled", box(Color(fill, 0.35), Color(1, 1, 1, 0.05)))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		out.add_theme_color_override(state, ink)
	out.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	out.add_theme_font_size_override("font_size", size)
	if kind == "go":
		out.add_theme_font_override("font", display())
	return out

static func panel(fill: Color = PANEL, border: Color = LINE, radius: int = 14, margin: int = 12) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", box(fill, border, radius, 1, margin))
	return out

static func column(gap: int = 8) -> VBoxContainer:
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", gap)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out

static func row(gap: int = 8) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", gap)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out

## A picture inside a rounded frame that clips it, so art never spills over a card's corners.
static func framed_picture(texture: Texture2D, size: Vector2, radius: int = 10, cover: bool = true) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shape := StyleBoxFlat.new()
	shape.bg_color = Color(1, 1, 1, 1)
	shape.set_corner_radius_all(radius)
	frame.add_theme_stylebox_override("panel", shape)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var pic := picture(texture, Vector2.ZERO, cover)
	frame.add_child(pic)
	return frame

static func picture(texture: Texture2D, size: Vector2, cover: bool = false, pixel: bool = false) -> TextureRect:
	var out := TextureRect.new()
	out.texture = texture
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.custom_minimum_size = size
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if texture != null and texture.has_meta("maqueta") else CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
	return out

## A sheet that slides over the bottom of the screen. Tapping the dimmed area closes
## it when `closable`. Returns the column to fill; the sheet is its meta "sheet".
static func sheet(host: Control, closable: bool = true, centered: bool = false) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.z_index = 50
	host.add_child(shade)
	var card := panel(PANEL, LINE, 20, 18)
	card.name = "Card"
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# The phone's browser resizes the page after load and as its bars collapse, so the sheet
	# re-centres and re-clamps on every resize instead of keeping the width it opened with.
	var center := func() -> void:
		var half := minf(host.size.x, 460.0) * 0.5 - 8.0
		card.offset_left = -half
		card.offset_right = half
	center.call()
	host.resized.connect(center)
	shade.tree_exiting.connect(func() -> void:
		if host.resized.is_connected(center):
			host.resized.disconnect(center))
	card.anchor_top = 0.5 if centered else 1.0
	card.anchor_bottom = card.anchor_top
	card.grow_vertical = Control.GROW_DIRECTION_BOTH if centered else Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = 0.0 if centered else -10.0
	shade.add_child(card)
	# Tall sheets scroll instead of running off the screen.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	card.add_child(scroll)
	var body := column(12)
	scroll.add_child(body)
	body.set_meta("sheet", shade)
	var fit := func() -> void:
		var room := maxf(200.0, host.size.y - 56.0)
		scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, room)
	body.minimum_size_changed.connect(fit)
	host.resized.connect(fit)
	shade.tree_exiting.connect(func() -> void:
		if host.resized.is_connected(fit):
			host.resized.disconnect(fit))
	if closable:
		shade.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed:
				shade.queue_free())
	return body

## How to play: closes by tapping outside, by ✕ or by its big button. `closed` runs
## however it closes (remembering that the player has seen it, say).
static func help_sheet(host: Control, title: String, closed: Callable = Callable()) -> VBoxContainer:
	var body := sheet(host, true, true)
	var shade: Control = body.get_meta("sheet")
	if closed.is_valid():
		shade.tree_exiting.connect(closed)
	var head := row(8)
	var name := label(title, 27, GOLD, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(name)
	var x := button("×", "plain", 26)
	x.name = "HelpClose"
	x.custom_minimum_size = Vector2(TAP, TAP)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(func() -> void: close_sheet(body))
	head.add_child(x)
	body.add_child(head)
	return body

static func close_sheet(body: Control) -> void:
	if is_instance_valid(body) and body.has_meta("sheet") and is_instance_valid(body.get_meta("sheet")):
		body.get_meta("sheet").queue_free()

static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
