extends Panel
## The first match: one idea at a time, and each one is done by doing it. It watches, it never gives orders.
signal skipped
signal looked(tile: Vector2i)
const HudSkin = preload("res://ui/hud_skin.gd")
const STEPS := ["pick", "gather", "call", "recruit", "march", "more", "hold"]
# What each step says: with a finger, and with a mouse.
const WORDS := {
	"pick": ["Your workers bring in everything. Tap the one under the arrow.", "Your workers bring in everything. Click the one under the arrow."],
	"gather": ["Now tap the food. They go and bring it home.", "Now right-click the food. They go and bring it home."],
	"call": ["Need something else? Tap the numbers at the top and choose what you need more of.", "Need something else? Click the numbers at the top and choose what you need more of."],
	"recruit": ["More people for the fight: tap your Cantina and choose somebody.", "More people for the fight: click your Cantina and choose somebody."],
	"march": ["Tap FIGHTERS below, then tap the plaza in the middle.", "Drag a box around your fighters, then right-click the plaza in the middle."],
	"more": ["While it opens, recruit three more in the Cantina and send them there too.", "While it opens, recruit three more in the Cantina and send them there too."],
	"hold": ["Stay there. When the plaza opens, hold it for %d seconds and you win.", "Stay there. When the plaza opens, hold it for %d seconds and you win."],
}

var step := -1  # -1 when there is nothing to teach
var done_for := 0.0
var count: Label
var words: Label
var show_me: Button
var skip: Button
var by_finger := false
var hold_seconds := 75
var spot := Vector2i(-1, -1)

func _init() -> void:
	z_index = 21
	add_theme_stylebox_override("panel", HudSkin.panel(8, true))
	count = _line(13, HudSkin.GOLD)
	words = _line(16, HudSkin.TEXT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	show_me = _press("Show me")
	show_me.pressed.connect(func() -> void: looked.emit(spot))
	skip = _press("I know this")
	skip.pressed.connect(func() -> void: skipped.emit())
	hide()

func _line(size_: int, color: Color) -> Label:
	var line := Label.new()
	HudSkin.label(line, size_, color)
	add_child(line)
	return line

func _press(value: String) -> Button:
	var b := Button.new()
	b.text = value
	HudSkin.apply_button(b)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	add_child(b)
	return b

func begin(finger: bool, seconds: int) -> void:
	by_finger = finger
	hold_seconds = seconds
	step = 0
	done_for = 0.0
	_write()
	show()

func finish() -> void:
	step = -1
	hide()

func teaching() -> bool:
	return step >= 0

func now() -> String:
	return STEPS[step] if step >= 0 else ""

## `done` says whether the current step has been done; the next one waits a moment, so the tick is seen.
func advance(done: bool, delta: float) -> bool:
	if step < 0 or now() == "hold":
		return false
	if done_for > 0.0:
		done_for += delta
		if done_for > 0.9:
			step += 1
			done_for = 0.0
			_write()
	elif done:
		done_for = 0.001
		_write()
		return true
	return false

func _write() -> void:
	count.text = tr("%d of %d") % [step + 1, STEPS.size()] if done_for == 0.0 else tr("%d of %d · Done!") % [step + 1, STEPS.size()]
	count.add_theme_color_override("font_color", HudSkin.GOLD if done_for == 0.0 else HudSkin.GREEN)
	var line := tr(WORDS[now()][0 if by_finger else 1])
	words.text = line % hold_seconds if now() == "hold" else line

func place(at: Vector2, wide: float) -> void:
	var inner := wide - 20.0
	count.position = Vector2(10, 6)
	count.size = Vector2(inner, 18)
	words.position = Vector2(10, 25)
	words.size = Vector2(inner, 0)
	var tall := HudSkin.SIGN.get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, inner, 16).y
	tall = maxf(tall, words.get_line_count() * float(words.get_line_height()))
	words.size = Vector2(inner, tall)
	var low := 25.0 + tall + 6.0
	show_me.visible = spot.x >= 0
	show_me.position = Vector2(10, low)
	show_me.size = Vector2((inner - 6.0) * 0.5, 40)
	skip.position = Vector2(10.0 + (inner + 6.0) * 0.5 if show_me.visible else 10.0, low)
	skip.size = Vector2((inner - 6.0) * 0.5, 40)
	position = at
	size = Vector2(wide, low + 50.0)
