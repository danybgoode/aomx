extends Control
## The top of the hub: the player's own block, from the rooftop room to the rooftop pool as the flat
## moves up, with the city going round it. Pocket's own pictures; nothing here is painted for the menu.

const Kit = preload("res://pocket/kit.gd")
const LOGO := preload("res://assets/brand/logo.svg")
const HIGH := 214.0
## The block picture is 480 x 320; at this size the whole block fits under the logo's shoulder.
const SIZE := Vector2(384, 256)
## How far each block sits above the edge: the taller the building, the more roof there is to show.
const LIFT := [36.0, 34.0, 22.0, 4.0]
## The street in front, in the picture's own pixels, and who goes down it.
const FROM := Vector2(80, 217)
const TO := Vector2(232, 293)
const TRAFFIC := ["actor_gas", "actor_pesero", "actor_tamalero"]
const LAP := 7.0

var art: RefCounted
var stage := 0
var clock := 0.0

static func make(catalog: RefCounted, at: int) -> Control:
	var out: Control = new()
	out.name = "HomeStreet"
	out.art = catalog
	out.stage = clampi(at, 0, LIFT.size() - 1)
	out.custom_minimum_size.y = HIGH
	out.clip_contents = true
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sign := Kit.column(-8)
	# On our website the way home and full screen float over this corner.
	sign.position = Vector2(12, 60 if OS.has_feature("web") else 12)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(sign)
	var logo := Kit.picture(LOGO, Vector2(172, 88))
	logo.name = "HomeLogo"
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sign.add_child(logo)
	var name_label := Kit.label("POCKET", 30, Kit.CREAM, true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_constant_override("outline_size", 12)
	name_label.add_theme_color_override("font_outline_color", Kit.NIGHT)
	sign.add_child(name_label)
	return out

func _process(delta: float) -> void:
	if not Kit.calm and is_visible_in_tree():
		clock += delta
		queue_redraw()

func _draw() -> void:
	var picture: Texture2D = art.texture("stage_%d" % (stage + 1))
	var full := picture.get_size()
	var corner := Vector2(minf(size.x - SIZE.x * 0.83, size.x * 0.5 - SIZE.x * 0.33), -LIFT[stage]).round()
	# The sky and the far city go on to both edges.
	draw_texture_rect_region(picture, Rect2(0, corner.y, maxf(0.0, corner.x + 1.0), SIZE.y), Rect2(0, 0, 1, full.y))
	draw_texture_rect_region(picture, Rect2(corner.x + SIZE.x - 1.0, corner.y, maxf(0.0, size.x - corner.x - SIZE.x + 1.0), SIZE.y), Rect2(full.x - 1.0, 0, 1, full.y))
	draw_texture_rect(picture, Rect2(corner, SIZE), false)
	var turn := int(clock / LAP)
	var share := fposmod(clock, LAP) / LAP if not Kit.calm else 0.42
	var who: String = TRAFFIC[turn % TRAFFIC.size()]
	var car: Texture2D = art.frame(who, "drive_a" if int(clock / 0.16) % 2 == 0 else "drive_b")
	var at := corner + (FROM.lerp(TO, share) * SIZE.x / 480.0)
	var pale := clampf(minf(share, 1.0 - share) * 12.0, 0.0, 1.0)
	draw_texture_rect(car, Rect2((at - art.pivot(who) * 0.8), car.get_size() * 0.8), false, Color(1, 1, 1, pale))
	for step in 28:
		draw_rect(Rect2(0, size.y - 28.0 + step, size.x, 1), Color(Kit.NIGHT, step / 27.0))
