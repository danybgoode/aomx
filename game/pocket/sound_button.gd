extends Button
## The speaker in every match bar: one tap mutes or unmutes Pocket, the same switch as Settings.
## Drawn, not a glyph, because browsers give Godot no emoji font.

const Kit = preload("res://pocket/kit.gd")

var hub: Control

func _init(owner_hub: Control = null) -> void:
	hub = owner_hub
	name = "Sound"
	custom_minimum_size = Vector2(Kit.TAP, 46)
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Sound"
	for state in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, Kit.box(Kit.RAISED if state != "pressed" else Kit.PANEL, Color(1, 1, 1, 0.12), 12, 1, 0))
	pressed.connect(_toggle)

func on() -> bool:
	return hub == null or bool(hub.profile.data.settings.get("sound", true))

func _toggle() -> void:
	if hub == null:
		return
	hub.profile.set_setting("sound", not on())
	if hub.has_method("sound_changed"):
		hub.sound_changed()
	if on():
		hub.cue("order-confirm")
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5 + Vector2(-4, 0)
	var ink := Kit.CREAM if on() else Kit.MUTED
	draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -4), c + Vector2(-4, -4), c + Vector2(2, -10), c + Vector2(2, 10), c + Vector2(-4, 4), c + Vector2(-9, 4)]), ink)
	if on():
		draw_arc(c + Vector2(3, 0), 6.0, -0.9, 0.9, 10, ink, 2.0)
		draw_arc(c + Vector2(3, 0), 11.0, -0.9, 0.9, 12, ink, 2.0)
	else:
		draw_line(c + Vector2(6, -6), c + Vector2(16, 6), Kit.CHILI, 2.5)
		draw_line(c + Vector2(16, -6), c + Vector2(6, 6), Kit.CHILI, 2.5)
