extends RefCounted

const INK := Color("171b21")
const STONE := Color("252a2c")
const STONE_LIGHT := Color("34383a")
const BRONZE := Color("a78451")
const GOLD := Color("f1cf88")
const TEXT := Color("f1ead9")
const MUTED := Color("b8b9b1")
const GREEN := Color("81bb8a")
const RED := Color("dc8072")
# Rótulo: the sign-painter skin that goes with the Maqueta art. Dark sign boards with cream
# lettering lines, rounded corners and a hard offset shadow; text colors stay as they are.
const R_PANEL := Color("231a3d")
const R_BUTTON := Color("3a2f5c")
const R_CREAM := Color("fff3dc")
const R_PINK := Color("ff4fa3")
const R_SHADOW := Color("0b0716")
static var rotulo := false

static func panel(padding: int = 10, stronger: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = INK if stronger else STONE
	s.border_color = BRONZE
	s.set_border_width_all(2)
	s.set_corner_radius_all(3)
	s.shadow_color = Color(0, 0, 0, 0.38)
	s.shadow_size = 4
	s.set_content_margin_all(padding)
	return _rotulo_box(s) if rotulo else s

static func button(fill: Color, border: Color = BRONZE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(3)
	return _rotulo_box(s) if rotulo else s

## Paper for what people on the board say.
static func bubble(paper: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = paper
	s.set_corner_radius_all(9)
	s.anti_aliasing = true
	return s

static func apply_button(b: Button) -> void:
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 44.0)
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 44.0)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", button(STONE_LIGHT))
	b.add_theme_stylebox_override("hover", button(Color("4b483b"), GOLD))
	b.add_theme_stylebox_override("pressed", button(Color("6a5232"), GOLD))
	b.add_theme_stylebox_override("focus", button(Color(0, 0, 0, 0), GOLD))
	b.add_theme_stylebox_override("disabled", button(Color("222528"), Color("54534a")))
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_disabled_color", MUTED)

static func label(l: Label, size: int = 14, color: Color = TEXT) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## Switch every flat stylebox under `node` between Classic and Rótulo, keeping the Classic values
## on the stylebox so switching back is exact. New boxes follow `rotulo`.
static func restyle(node: Node, on: bool) -> void:
	rotulo = on
	_restyle(node, on)

static func _restyle(node: Node, on: bool) -> void:
	if node is Control:
		for name in ["panel", "normal", "hover", "pressed", "focus", "disabled"]:
			if node.has_theme_stylebox_override(name):
				var box: StyleBox = node.get_theme_stylebox(name)
				if box is StyleBoxFlat:
					if on:
						_rotulo_box(box)
					else:
						_classic_box(box)
	for child in node.get_children():
		_restyle(child, on)

static func _rotulo_box(s: StyleBoxFlat) -> StyleBoxFlat:
	if not s.has_meta("classic"):
		s.set_meta("classic", [s.bg_color, s.border_color, s.get_corner_radius(CORNER_TOP_LEFT), s.shadow_color, s.shadow_size, s.shadow_offset])
	var classic: Array = s.get_meta("classic")
	var fill: Color = classic[0]
	s.bg_color = _rotulo_fill(fill)
	s.border_color = _rotulo_line(classic[1])
	s.set_corner_radius_all(maxi(8, int(classic[2])))
	s.shadow_color = Color(R_SHADOW, 0.95 if fill.a > 0.5 else 0.0)
	s.shadow_size = 1
	s.shadow_offset = Vector2(3, 3)
	return s

static func _classic_box(s: StyleBoxFlat) -> void:
	if not s.has_meta("classic"):
		return
	var classic: Array = s.get_meta("classic")
	s.bg_color = classic[0]
	s.border_color = classic[1]
	s.set_corner_radius_all(int(classic[2]))
	s.shadow_color = classic[3]
	s.shadow_size = int(classic[4])
	s.shadow_offset = classic[5]

static func _rotulo_fill(c: Color) -> Color:
	if c.a == 0.0 or c.s > 0.3 or c.get_luminance() > 0.35:
		return c
	var dark := R_PANEL.lerp(R_BUTTON, clampf((c.get_luminance() - 0.08) / 0.2, 0.0, 1.0))
	return Color(dark, c.a)

static func _rotulo_line(c: Color) -> Color:
	if c.a == 0.0:
		return c
	if c.is_equal_approx(GOLD) or c.get_luminance() > 0.7:
		return R_PINK
	return R_CREAM if c.s < 0.6 else c
