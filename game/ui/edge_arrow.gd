extends Button
## Something happened off the screen: which way, and a tap to go there.

const HudSkin = preload("res://ui/hud_skin.gd")
const SIDE := 48.0
var toward := Vector2.RIGHT

func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	size = Vector2(SIDE, SIDE)
	custom_minimum_size = size
	tooltip_text = "Move the camera there"
	hide()

## `street` is what can be seen of the city; `busy` are the panels to stay off.
func point_to(at: Vector2, street: Rect2, busy: Array[Rect2]) -> void:
	visible = not street.has_point(at)
	if not visible:
		return
	var room := street.grow(-SIDE * 0.5 - 6.0)
	var middle := street.get_center()
	toward = (at - middle).normalized()
	var reach := INF
	for axis in 2:
		if absf(toward[axis]) > 0.001:
			reach = minf(reach, room.size[axis] * 0.5 / absf(toward[axis]))
	position = middle + toward * reach - size * 0.5
	for other in busy:
		if other.grow(4.0).intersects(Rect2(position, size)):
			position.y = other.end.y + 6.0
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 20.0, HudSkin.INK)
	draw_circle(c, 17.0, HudSkin.RED)
	var side := toward.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + toward * 25.0, c + toward * 12.0 + side * 10.0, c + toward * 12.0 - side * 10.0]), HudSkin.TEXT)
	draw_texture_rect(HudSkin.ICONS.attack, Rect2(c - Vector2(10, 10), Vector2(20, 20)), false)
