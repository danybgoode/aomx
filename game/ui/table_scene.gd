extends Control

# The table before a 2 v 2: the taquería of the opening, a crate for each chair, and whoever has already arrived is eating.
# Your team sits on the left in blue, the others on the right in red. View only: the cards under it do the asking.
const PixelActor = preload("res://pixel_actor.gd")
const WHO := ["foraneo", "barista", "broker", "asambleista"]
const PLACES := [Vector2(119, 157), Vector2(147, 162), Vector2(203, 162), Vector2(231, 157)]
const HIGH := 92.0   # of the street, in its own pixels
const TOP := 82.0

var art: RefCounted
var actors := PixelActor.new()
var chairs := [true, false, false, false]   # taken: your two, then theirs
var still := false
var clock := 0.0

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	custom_minimum_size.y = HIGH * 2.0

func _process(delta: float) -> void:
	if is_visible_in_tree() and not still:
		clock += delta
		queue_redraw()

func _beat(seconds: float, count: int) -> int:
	return int(clock / seconds) % count

func _draw() -> void:
	if art == null:
		return
	var k := maxf(1.0, floorf(size.y / HIGH))
	var wide := size.x / k
	draw_set_transform(Vector2(0, -TOP * k), 0.0, Vector2(k, k))
	var eye := roundf(175.0 - wide * 0.5)
	draw_rect(Rect2(0, TOP, wide, HIGH + 2.0), Color("3c3854"))
	for x in range(-int(fposmod(eye, 320.0)), int(wide), 320):
		draw_texture(art.texture("px_intro_ground"), Vector2(x, 118))
	draw_texture(art.texture("px_intro_street"), Vector2(-200.0 - eye, 6.0))
	var cook := actors.pose("taquero", "blue", "serve", Vector2(1, 0.5), clock * 1000.0)
	draw_texture(cook.texture, (Vector2(174, 136) - Vector2(eye, 0) - cook.origin).round())
	draw_rect(Rect2(139.0 - eye, 129, 70, 9), Color("fffdf4"))
	for tile in 12:
		draw_rect(Rect2(138.0 + tile * 6.0 - eye, 132, 6, 6), Color("d8323f") if tile % 2 else Color("fffdf4"))
	draw_texture(art.frame("px_intro_shutter", "f5"), Vector2(138.0 - eye, 104))
	for i in 4:
		var at: Vector2 = PLACES[i] - Vector2(eye, 0)
		draw_rect(Rect2(at + Vector2(-10, 0), Vector2(20, 2)), Color(0.1, 0.06, 0.16, 0.3))
		if chairs[i]:
			draw_texture(art.frame("px_intro_sit_%s_%s" % [WHO[i], "blue" if i < 2 else "red"], "f%d" % ((_beat(0.42, 6) + i * 2) % 6)), (at - Vector2(20, 38)).round())
		else:
			_draw_crate(at)
	draw_set_transform(Vector2.ZERO)

func _draw_crate(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-9, -8), Vector2(16, 10)), Color("1b1028"))
	draw_rect(Rect2(at + Vector2(-8, -7), Vector2(14, 8)), Color("bd6d20"))
	draw_rect(Rect2(at + Vector2(-8, -7), Vector2(14, 1)), Color("ffd04f"))
	for x in [-5, -1, 3]:
		draw_rect(Rect2(at + Vector2(x, -6), Vector2(1, 6)), Color("60362e"))
