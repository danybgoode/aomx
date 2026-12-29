extends TextureRect

# The picture on a campaign card. In pixel art it is a short loop, shown only at whole multiples of
# its size so every pixel stays square; the other look has one still picture that fills the width.
const STEP := 0.17

var frames: Array = []
var still := false
var clock := 0.0

func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func show_frames(pictures: Array, stay_still: bool) -> void:
	frames = pictures
	still = stay_still
	clock = 0.0
	visible = not frames.is_empty()
	texture = frames[0] if visible else null
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_pixel() else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if is_pixel() else TextureRect.STRETCH_KEEP_ASPECT_COVERED

func is_pixel() -> bool:
	return frames.size() > 1

## The size to show it at, in a space this wide and no taller than this.
func fit(width: float, height: float) -> Vector2:
	if not is_pixel():
		return Vector2(0.0, minf(height, 90.0 if width < 560.0 else 150.0))
	var own: Vector2 = frames[0].get_size()
	var times := floorf(minf(width / own.x, height / own.y))
	return own * times if times >= 1.0 else own * minf(width / own.x, height / own.y)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or still or not is_pixel():
		return
	clock = fmod(clock + delta, STEP * frames.size())
	texture = frames[mini(int(clock / STEP), frames.size() - 1)]
