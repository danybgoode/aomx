extends ColorRect
## Shows what is under a finger, beside the finger.

const SIDE := 116.0
const Glass := preload("res://ui/loupe.gdshader")

func _init() -> void:
	size = Vector2(SIDE, SIDE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass := ShaderMaterial.new()
	glass.shader = Glass
	material = glass
	hide()

func look_at_finger(finger: Vector2, view: Vector2) -> void:
	# Above the finger, or beside it when there is no room above.
	var at := finger + Vector2(0, -98)
	if at.y < SIDE * 0.5 + 34.0:
		at = finger + Vector2(104 if finger.x < view.x * 0.5 else -104, 0)
	at = at.clamp(Vector2.ONE * SIDE * 0.5, view - Vector2.ONE * SIDE * 0.5)
	position = at - Vector2.ONE * SIDE * 0.5
	(material as ShaderMaterial).set_shader_parameter("view", view)
	(material as ShaderMaterial).set_shader_parameter("to_finger", finger - at)
	show()
