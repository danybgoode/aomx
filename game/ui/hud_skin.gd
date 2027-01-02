extends RefCounted

const PixelBox = preload("res://ui/pixel_box.gd")

# One interface skin for both art styles. Two rules hold it together:
#   1. Only something you can press has a lip (the thick lower edge).
#   2. Each button color has one job: cream is an action, pink starts something,
#      yellow is the chosen one, red destroys something.
const INK := Color("110c22")
const BOARD := Color("241b3f")
const WELL := Color("332857")
const BRONZE := Color("a78451")
const GOLD := Color("f1cf88")
const TEXT := Color("fff3dc")
const MUTED := Color("bdb4d3")
const GREEN := Color("81bb8a")
const RED := Color("ff8f80")
const LIP := 4
# kind: [face, lip, ink]
const BUTTONS := {
	"plain": [Color("fff3dc"), Color("c9ab72"), Color("1b1712")],
	"go": [Color("e4007c"), Color("8f004e"), Color("ffffff")],
	"chosen": [Color("ffc72c"), Color("b57f00"), Color("1b1712")],
	"danger": [Color("cf3323"), Color("7d1a10"), Color("ffffff")],
	# On paper (home, setup, settings) an action is a white card; switches are green or gray.
	"card": [Color("ffffff"), Color("d3bd92"), Color("1b1712")],
	"on": [Color("008a57"), Color("00573a"), Color("ffffff")],
	"off": [Color("c4b69f"), Color("8f836f"), Color("1b1712")]}
const PAPER := Color("fff3dc")
const PAPER_FLAT := Color("e6d9bd")
const PAPER_INK := Color("1b1712")
const PAPER_MUTED := Color("65594a")
const PAPER_RED := Color("a3200f")
# Each home section is a Metro station with its own color.
const STATIONS := {"quick": Color("e4007c"), "campaign": Color("cf3323"), "multiplayer": Color("1f4bb8"), "tabla": Color("a85f00"),
	"help": Color("008a57"), "settings": Color("7a45c6"), "full": Color("0a7f9c"), "exit": Color("5b5470")}
# Pixel letters for names, buttons and numbers. Whole sentences keep the plain font: they are for reading.
const DISPLAY := preload("res://assets/fonts/jersey-15-roma.woff2")
const SIGN := DISPLAY
# A picture already has its colors. A button that can't be pressed shows it faded.
const FADED := Color(1, 1, 1, 0.45)
const FLAT := Color("a9a1bd")
const FLAT_INK := Color("2b2344")

const ICONS := {
	"play": preload("res://assets/render/menu/icon_play.png"), "campaign": preload("res://assets/render/menu/icon_campaign.png"),
	"tabla": preload("res://assets/render/menu/icon_tabla.png"), "online": preload("res://assets/render/menu/icon_online.png"), "howto": preload("res://assets/render/menu/icon_howto.png"),
	"settings": preload("res://assets/render/menu/icon_settings.png"), "exit": preload("res://assets/render/menu/icon_exit.png"), "full": preload("res://assets/render/menu/icon_full.png"),
	"move": preload("res://assets/render/menu/icon_move.png"), "attack": preload("res://assets/render/menu/icon_attack.png"),
	"advance": preload("res://assets/render/menu/icon_advance.png"), "stop": preload("res://assets/render/menu/icon_stop.png"),
	"hold": preload("res://assets/render/menu/icon_hold.png"), "gather": preload("res://assets/render/menu/icon_gather.png"),
	"plant": preload("res://assets/render/menu/icon_plant.png"), "build": preload("res://assets/render/menu/icon_build.png"),
	"repair": preload("res://assets/render/menu/icon_repair.png"), "assist": preload("res://assets/render/menu/icon_assist.png"),
	"steal": preload("res://assets/render/menu/icon_steal.png"), "metro": preload("res://assets/render/menu/icon_metro.png"),
	"research": preload("res://assets/render/menu/icon_research.png"), "age_up": preload("res://assets/render/menu/icon_age_up.png"),
	"meet": preload("res://assets/render/menu/icon_meet.png"), "replant": preload("res://assets/render/menu/icon_replant.png"),
	"cancel": preload("res://assets/render/menu/icon_cancel.png"), "people": preload("res://assets/render/menu/icon_people.png"),
	"time": preload("res://assets/render/menu/icon_time.png"), "rent": preload("res://assets/render/menu/icon_rent.png"),
	"payday": preload("res://assets/render/menu/icon_payday.png"), "rush": preload("res://assets/render/menu/icon_rush.png"),
	"goal": preload("res://assets/render/menu/icon_goal.png"), "idle": preload("res://assets/render/menu/icon_idle.png"),
	"alert": preload("res://assets/render/menu/icon_alert.png"), "pause": preload("res://assets/render/menu/icon_pause.png"),
	"resume": preload("res://assets/render/menu/icon_resume.png"), "menu": preload("res://assets/render/menu/icon_menu.png"),
	"mole": preload("res://assets/render/menu/icon_mole.png"), "bank": preload("res://assets/render/menu/icon_bank.png"),
	"convert": preload("res://assets/render/menu/icon_convert.png"), "junta": preload("res://assets/render/menu/icon_junta.png"),
	"planton": preload("res://assets/render/menu/icon_planton.png"), "tarjetazo": preload("res://assets/render/menu/icon_tarjetazo.png"),
	"render": preload("res://assets/render/menu/icon_render.png"),
	"marcha": preload("res://assets/render/menu/icon_planton.png"), "lluvia": preload("res://assets/render/menu/icon_lluvia.png"),
	"match_day": preload("res://assets/render/menu/icon_match_day.png"), "school_visit": preload("res://assets/render/menu/icon_school_visit.png"), "emos_punks": preload("res://assets/render/menu/icon_emos_punks.png"), "axolotl": preload("res://assets/render/menu/icon_axolotl.png"),
	"obra_eterna": preload("res://assets/render/menu/icon_obra_eterna.png"), "se_fue_la_luz": preload("res://assets/render/menu/icon_se_fue_la_luz.png"),
	"reset": preload("res://assets/render/menu/icon_reset.png"), "sound": preload("res://assets/render/menu/icon_sound.png")}
const CRESTS := {
	"regios": preload("res://assets/render/menu/crest_regios.png"), "poblanos": preload("res://assets/render/menu/crest_poblanos.png"),
	"oaxaquenos": preload("res://assets/render/menu/crest_oaxaquenos.png"), "veracruzanos": preload("res://assets/render/menu/crest_veracruzanos.png")}
## What you gather.
const GOODS := {
	"comida": preload("res://assets/render/menu/res_comida.png"), "materiales": preload("res://assets/render/menu/res_materiales.png"),
	"varos": preload("res://assets/render/menu/res_varos.png"), "terrenos": preload("res://assets/render/menu/res_terrenos.png")}
const LOGO := preload("res://assets/brand/logo.svg")

## A board that holds things. Never pressable, so never a lip.
static func panel(padding: int = 10, stronger: bool = false) -> PixelBox:
	var s := bar(BOARD if stronger else WELL, padding)
	s.line = INK
	s.shine = Color("4b3a78") if stronger else Color("5a4a8c")
	return s

static func bar(fill: Color, padding: int = 0, radius: int = 8) -> PixelBox:
	var s := PixelBox.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(padding)
	return s

## A sheet of paper under an awning in its station's color.
static func page(strip: Color) -> PixelBox:
	var s := bar(PAPER, 0, 12)
	s.line = INK
	s.border_width_top = 16
	s.awning = strip
	s.border_color = strip
	return s

## A place to type: sunken, never a lip.
static func field(input: LineEdit) -> void:
	for state in ["normal", "focus", "read_only"]:
		var s := bar(Color("ffffff"), 10)
		s.set_border_width_all(2)
		s.border_color = Color("5ad1ff") if state == "focus" else Color("a78451")
		input.add_theme_stylebox_override(state, s)
	input.add_theme_color_override("font_color", PAPER_INK)
	input.add_theme_color_override("caret_color", PAPER_INK)
	input.add_theme_color_override("font_placeholder_color", PAPER_MUTED)
	input.add_theme_font_size_override("font_size", 18)

static func title(l: Label, size: int, color: Color) -> Label:
	l.add_theme_font_override("font", DISPLAY)
	return label(l, size, color)

static func button(kind: String = "plain", state: String = "normal") -> PixelBox:
	var look: Array = BUTTONS[kind]
	var s := bar(look[0], 0)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 3
	s.content_margin_bottom = 3 + LIP
	s.border_width_bottom = LIP
	s.border_color = look[1]
	s.line = INK
	s.shine = Color(1, 1, 1, 0.55)
	match state:
		"hover":
			s.bg_color = Color(look[0]).lightened(0.12) if kind != "plain" else Color("ffffff")
		"pressed":
			# The face drops onto its lip.
			s.border_width_bottom = 1
			s.expand_margin_top = 1 - LIP
			s.content_margin_top = 2 + LIP
			s.content_margin_bottom = 4
		"disabled":
			s.bg_color = FLAT if kind not in ["card", "on", "off"] else PAPER_FLAT
			s.border_width_bottom = 0
			s.line = Color(INK, 0.35)
			s.shine = Color(0, 0, 0, 0)
			s.expand_margin_bottom = -LIP
	return s

static func ink(kind: String, disabled: bool = false) -> Color:
	return FLAT_INK if disabled else BUTTONS[kind][2]

## Paper for what people on the board say.
static func bubble(paper: Color) -> PixelBox:
	var s := bar(paper)
	s.line = Color(INK, paper.a)
	return s

static func apply_button(b: Button, kind: String = "plain") -> void:
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 44.0)
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 44.0)
	b.add_theme_font_override("font", SIGN)
	b.add_theme_font_size_override("font_size", 16)
	set_kind(b, kind)

## Change a button's job without touching its size.
static func set_kind(b: Button, kind: String) -> void:
	if b.get_meta("kind", "") == kind:
		return
	b.set_meta("kind", kind)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, button(kind, state))
	b.add_theme_stylebox_override("hover_pressed", button(kind, "pressed"))
	var ring := bar(Color(0, 0, 0, 0), 0, 10)
	ring.draw_center = false
	ring.border_color = Color("5ad1ff")
	ring.set_border_width_all(3)
	ring.set_expand_margin_all(2)
	b.add_theme_stylebox_override("focus", ring)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, ink(kind))
	b.add_theme_color_override("font_disabled_color", FLAT_INK)
	b.add_theme_color_override("icon_disabled_color", FADED)
	if b is OptionButton:
		# The arrow follows the ink; its default white disappears on cream.
		b.add_theme_constant_override("modulate_arrow", 1)

static func set_icon(b: Button, icon: String, width: int) -> void:
	b.icon = ICONS[icon]
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_theme_constant_override("icon_max_width", width)
	b.add_theme_constant_override("h_separation", maxi(6, width / 3))

static func label(l: Label, size: int = 14, color: Color = TEXT) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
