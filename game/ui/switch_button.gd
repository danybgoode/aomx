extends Button

# A switch that says what it is: green ON, gray OFF. `inverted` is for "mute" stored as sound on.
const HudSkin = preload("res://ui/hud_skin.gd")
var inverted := false

func _init(is_inverted: bool = false) -> void:
	inverted = is_inverted
	toggle_mode = true
	HudSkin.apply_button(self, "off")
	add_theme_font_override("font", HudSkin.SIGN)
	custom_minimum_size = Vector2(92, 44)
	toggled.connect(func(_on: bool) -> void: show_state())
	show_state()

func set_quietly(on: bool) -> void:
	set_pressed_no_signal(on)
	show_state()

func show_state() -> void:
	var on := button_pressed != inverted
	text = "ON" if on else "OFF"
	HudSkin.set_kind(self, "on" if on else "off")
	# Being on is a state, not a finger on the button: it doesn't look pushed in.
	for state in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, HudSkin.button("on" if on else "off", "normal"))
