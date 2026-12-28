extends RefCounted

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
const STATIONS := {"quick": Color("e4007c"), "campaign": Color("cf3323"), "multiplayer": Color("1f4bb8"),
	"help": Color("008a57"), "settings": Color("7a45c6"), "exit": Color("5b5470")}
const DISPLAY := preload("res://assets/fonts/anton-latin.woff2")
const SIGN := preload("res://assets/fonts/bungee-regular.ttf")
const FLAT := Color("a9a1bd")
const FLAT_INK := Color("2b2344")

const ICONS := {
	"play": preload("res://assets/brand/icons/play.svg"), "campaign": preload("res://assets/brand/icons/campaign.svg"),
	"online": preload("res://assets/brand/icons/online.svg"), "howto": preload("res://assets/brand/icons/howto.svg"),
	"settings": preload("res://assets/brand/icons/settings.svg"), "exit": preload("res://assets/brand/icons/exit.svg"),
	"move": preload("res://assets/brand/icons/move.svg"), "attack": preload("res://assets/brand/icons/attack.svg"),
	"advance": preload("res://assets/brand/icons/advance.svg"), "stop": preload("res://assets/brand/icons/stop.svg"),
	"hold": preload("res://assets/brand/icons/hold.svg"), "gather": preload("res://assets/brand/icons/gather.svg"),
	"plant": preload("res://assets/brand/icons/plant.svg"), "build": preload("res://assets/brand/icons/build.svg"),
	"repair": preload("res://assets/brand/icons/repair.svg"), "assist": preload("res://assets/brand/icons/assist.svg"),
	"steal": preload("res://assets/brand/icons/steal.svg"), "metro": preload("res://assets/brand/icons/metro.svg"),
	"research": preload("res://assets/brand/icons/research.svg"), "age_up": preload("res://assets/brand/icons/age_up.svg"),
	"meet": preload("res://assets/brand/icons/meet.svg"), "replant": preload("res://assets/brand/icons/replant.svg"),
	"cancel": preload("res://assets/brand/icons/cancel.svg"), "people": preload("res://assets/brand/icons/people.svg"),
	"time": preload("res://assets/brand/icons/time.svg"), "rent": preload("res://assets/brand/icons/rent.svg"),
	"payday": preload("res://assets/brand/icons/payday.svg"), "rush": preload("res://assets/brand/icons/rush.svg"),
	"goal": preload("res://assets/brand/icons/goal.svg"), "idle": preload("res://assets/brand/icons/idle.svg"),
	"alert": preload("res://assets/brand/icons/alert.svg"), "pause": preload("res://assets/brand/icons/pause.svg"),
	"resume": preload("res://assets/brand/icons/resume.svg"), "menu": preload("res://assets/brand/icons/menu.svg"),
	"mole": preload("res://assets/brand/icons/mole.svg"), "bank": preload("res://assets/brand/icons/bank.svg"),
	"convert": preload("res://assets/brand/icons/convert.svg"), "junta": preload("res://assets/brand/icons/junta.svg"),
	"planton": preload("res://assets/brand/icons/planton.svg"), "tarjetazo": preload("res://assets/brand/icons/card.svg"),
	"render": preload("res://assets/brand/icons/render.svg"),
	"marcha": preload("res://assets/brand/icons/planton.svg"), "lluvia": preload("res://assets/brand/icons/lluvia.svg"),
	"obra_eterna": preload("res://assets/brand/icons/obra_eterna.svg"), "se_fue_la_luz": preload("res://assets/brand/icons/se_fue_la_luz.svg"),
	"reset": preload("res://assets/brand/icons/reset.svg"), "sound": preload("res://assets/brand/icons/sound.svg")}
const CRESTS := {
	"regios": preload("res://assets/brand/crests/regios.svg"), "poblanos": preload("res://assets/brand/crests/poblanos.svg"),
	"oaxaquenos": preload("res://assets/brand/crests/oaxaquenos.svg"), "veracruzanos": preload("res://assets/brand/crests/veracruzanos.svg")}
const LOGO := preload("res://assets/brand/logo.svg")

## A board that holds things. Never pressable, so never a lip.
static func panel(padding: int = 10, stronger: bool = false) -> StyleBoxFlat:
	return bar(BOARD if stronger else WELL, padding)

static func bar(fill: Color, padding: int = 0, radius: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(padding)
	return s

## A sheet of paper with its station's color along the top.
static func page(strip: Color) -> StyleBoxFlat:
	var s := bar(PAPER, 0, 12)
	s.border_width_top = 10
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

static func button(kind: String = "plain", state: String = "normal") -> StyleBoxFlat:
	var look: Array = BUTTONS[kind]
	var s := bar(look[0], 0)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 3
	s.content_margin_bottom = 3 + LIP
	s.border_width_bottom = LIP
	s.border_color = look[1]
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
			s.expand_margin_bottom = -LIP
	return s

static func ink(kind: String, disabled: bool = false) -> Color:
	return FLAT_INK if disabled else BUTTONS[kind][2]

## Paper for what people on the board say.
static func bubble(paper: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = paper
	s.set_corner_radius_all(9)
	s.anti_aliasing = true
	return s

static func apply_button(b: Button, kind: String = "plain") -> void:
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 44.0)
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 44.0)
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
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color",
		"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(state, ink(kind))
	b.add_theme_color_override("font_disabled_color", FLAT_INK)
	b.add_theme_color_override("icon_disabled_color", FLAT_INK)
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
