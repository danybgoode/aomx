extends StyleBox
## A box made of whole pixels: stepped corners, one dark line around, light on the top edge.
## It answers to the same names as StyleBoxFlat, so the skin and its tests don't care which one they hold.

const PX := 2.0  # one art pixel of the interface

var bg_color := Color.WHITE
var border_color := Color.BLACK
var line := Color(0, 0, 0, 0)       # the dark line around it; none by default
var shine := Color(0, 0, 0, 0)      # one row of light under the top edge
var awning := Color(0, 0, 0, 0)     # a market awning hangs from the top
var draw_center := true
var cut := 2                        # steps in each corner
var border_width_top := 0
var border_width_bottom := 0
var border_width_left := 0
var expand_margin_top := 0.0
var expand_margin_bottom := 0.0
var expand_margin_left := 0.0
var expand_margin_right := 0.0

func set_corner_radius_all(radius: int) -> void:
	cut = 2 if radius >= 8 else 1 if radius >= 3 else 0

func set_border_width_all(width: int) -> void:
	border_width_top = width
	border_width_bottom = width
	border_width_left = width

func set_expand_margin_all(margin: float) -> void:
	expand_margin_top = margin
	expand_margin_bottom = margin
	expand_margin_left = margin
	expand_margin_right = margin

## The same box without its corners: row by row, each step one art pixel in.
func _slab(item: RID, box: Rect2, color: Color, steps: int) -> void:
	if color.a <= 0.0 or box.size.x <= 0.0 or box.size.y <= 0.0:
		return
	steps = mini(steps, int(minf(box.size.x, box.size.y) / (PX * 2.0)))
	for step in steps:
		var inset := (steps - step) * PX
		var row := Vector2(box.size.x - inset * 2.0, PX)
		RenderingServer.canvas_item_add_rect(item, Rect2(box.position + Vector2(inset, step * PX), row), color)
		RenderingServer.canvas_item_add_rect(item, Rect2(Vector2(box.position.x + inset, box.end.y - (step + 1) * PX), row), color)
	RenderingServer.canvas_item_add_rect(item, box.grow_individual(0, -steps * PX, 0, -steps * PX), color)

func _draw(item: RID, rect: Rect2) -> void:
	var box := rect.grow_individual(expand_margin_left, expand_margin_top, expand_margin_right, expand_margin_bottom)
	box = Rect2(box.position.round(), box.size.round())
	if not draw_center:
		_ring(item, box)
		return
	if line.a > 0.0:
		_slab(item, box, line, cut)
		box = box.grow(-PX)
	var steps := maxi(0, cut - (1 if line.a > 0.0 else 0))
	if border_width_left > 0:
		# A frame all around, as in a place to type.
		_slab(item, box, border_color, steps)
		_slab(item, box.grow(-border_width_left), bg_color, maxi(0, steps - 1))
		return
	if border_width_bottom > 0:
		_slab(item, box, border_color, steps)
		box.size.y -= border_width_bottom
	_slab(item, box, bg_color, steps)
	if shine.a > 0.0 and box.size.y > PX * 4.0:
		RenderingServer.canvas_item_add_rect(item, Rect2(box.position + Vector2(steps * PX, 0), Vector2(box.size.x - steps * PX * 2.0, PX)), shine)
	if awning.a > 0.0:
		_awning(item, box)

func _ring(item: RID, box: Rect2) -> void:
	var w := float(border_width_left)
	var inset := cut * PX
	for side: Rect2 in [Rect2(inset, 0, box.size.x - inset * 2.0, w), Rect2(inset, box.size.y - w, box.size.x - inset * 2.0, w),
			Rect2(0, inset, w, box.size.y - inset * 2.0), Rect2(box.size.x - w, inset, w, box.size.y - inset * 2.0)]:
		RenderingServer.canvas_item_add_rect(item, Rect2(box.position + side.position, side.size), border_color)
	for corner: Vector2 in [Vector2(PX, PX), Vector2(box.size.x - PX - w, PX), Vector2(PX, box.size.y - PX - w), Vector2(box.size.x - PX - w, box.size.y - PX - w)]:
		RenderingServer.canvas_item_add_rect(item, Rect2(box.position + corner, Vector2(w, w)), border_color)

## Striped cloth in the section's colour, like every stand in the tianguis.
func _awning(item: RID, box: Rect2) -> void:
	var wide := 9.0 * PX
	var count := maxi(1, roundi(box.size.x / wide))
	count += 1 - count % 2  # the same colour at both ends
	for i in count:
		var from := roundf(box.size.x * i / count / PX) * PX
		var to := roundf(box.size.x * (i + 1) / count / PX) * PX
		var cloth := awning if i % 2 == 0 else Color("fffdf4")
		var dark := awning.darkened(0.3) if i % 2 == 0 else Color("d9cbb0")
		var at := box.position + Vector2(from, 0)
		var room := to - from
		var tall := float(border_width_top)
		var left := PX if i == 0 else 0.0
		var right := PX if i == count - 1 else 0.0
		RenderingServer.canvas_item_add_rect(item, Rect2(at + Vector2(left, 0), Vector2(room - left - right, PX)), cloth.lightened(0.35) if i % 2 == 0 else cloth)
		RenderingServer.canvas_item_add_rect(item, Rect2(at + Vector2(0, PX), Vector2(room, tall - PX * 3.0)), cloth)
		RenderingServer.canvas_item_add_rect(item, Rect2(at + Vector2(0, tall - PX * 2.0), Vector2(room, PX)), dark)
		RenderingServer.canvas_item_add_rect(item, Rect2(at + Vector2(PX, tall - PX), Vector2(room - PX * 2.0, PX)), dark)
		RenderingServer.canvas_item_add_rect(item, Rect2(at + Vector2(PX * 2.0, tall), Vector2(room - PX * 4.0, PX)), Color(0.24, 0.13, 0.2, 0.16))
