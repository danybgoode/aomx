extends VBoxContainer
## One leaderboard name on two devices: give a code here or type the other one's. It lives in Settings.

signal taken()
const HudSkin = preload("res://ui/hud_skin.gd")

var tabla: Node
var give: Button
var given: Label
var take: Button
var code: LineEdit
var take_note: Label

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_words("Your name on the leaderboard", 17)
	give = _button("Use this name on another device")
	give.pressed.connect(_give)
	given = _words("", 16)
	given.hide()
	take = _button("I have a code from my other device")
	take.pressed.connect(_take)
	code = LineEdit.new()
	code.custom_minimum_size.y = 48
	code.max_length = 9
	code.placeholder_text = "The 8 letters and numbers"
	HudSkin.field(code)
	code.text_submitted.connect(_take.unbind(1))
	add_child(code)
	code.hide()
	take_note = _words("", 15, HudSkin.PAPER_RED)
	take_note.hide()

func _words(value: String, size_: int, color: Color = HudSkin.PAPER_INK) -> Label:
	var words := Label.new()
	words.text = value
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudSkin.label(words, size_, color)
	add_child(words)
	return words

func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudSkin.apply_button(button, "card")
	button.custom_minimum_size.y = 48
	add_child(button)
	return button

func _give() -> void:
	give.disabled = true
	var answer: Dictionary = await tabla.give_name()
	give.disabled = false
	given.text = tr("On your other device open Settings, choose «I have a code» and type %s. It works once, for 10 minutes.") % (str(answer.code).insert(4, " ")) if answer.get("ok") == true else tr("There is no connection right now. Try again in a moment.")
	given.show()

func _take() -> void:
	if not code.visible:
		code.show()
		take.text = "Use that name here"
		take_note.text = "This device's own points stay with its old name."
		take_note.show()
		code.grab_focus()
		return
	if code.text.strip_edges().is_empty():
		return
	take.disabled = true
	var answer: Dictionary = await tabla.take_name(code.text)
	take.disabled = false
	take_note.show()
	if answer.get("ok") == true:
		code.text = ""
		code.hide()
		take.text = "I have a code from my other device"
		take_note.text = tr("Done. Here you are %s too.") % str(answer.alias)
		taken.emit()
	else:
		take_note.text = "That code doesn't work. Ask for a new one on your other device." if answer.get("reason") == "code_unknown" else "There is no connection right now. Try again in a moment."
