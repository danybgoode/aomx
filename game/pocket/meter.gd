extends Control
## A bar that follows a number as it changes during play: patience, a deposit.
## A drop flashes, shakes a little and leaves a pale trail that drains away slowly,
## so you see each hit land instead of a number jumping after the fact.

const Kit = preload("res://pocket/kit.gd")

var mark := "♥"
var color := Kit.CHILI
var value := 0.0 # what it is now
var trail := 0.0 # what it was a moment ago, draining toward value
var top := 1.0 # what a full bar means
var flash := 0.0
var shake := 0.0
var calm := false # Less motion: no shake

func _init(symbol: String = "♥", tint: Color = Kit.CHILI) -> void:
	mark = symbol
	color = tint
	custom_minimum_size = Vector2(0, 26)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Jump straight to a value (a new run, a new wave's starting point).
func reset(next: float, full: float = -1.0) -> void:
	top = maxf(1.0, full if full > 0.0 else next)
	value = next
	trail = next
	flash = 0.0
	shake = 0.0
	queue_redraw()

## Move to a value as it happens. A drop flashes and leaves the trail behind.
func move_to(next: float) -> void:
	if next < value:
		flash = 0.35
		shake = 0.0 if calm else 0.3
	else:
		trail = next
	value = next
	top = maxf(top, next)
	queue_redraw()

func _process(delta: float) -> void:
	if trail > value:
		# Drains slowly at first, then catches up, so a big hit reads as a big hit.
		trail = move_toward(trail, value, maxf(top * 0.08, (trail - value) * 1.6) * delta)
	elif trail < value:
		trail = value
	flash = maxf(0.0, flash - delta)
	shake = maxf(0.0, shake - delta)
	if flash > 0.0 or shake > 0.0 or trail != value:
		queue_redraw()

func _draw() -> void:
	var jolt := Vector2(sin(float(Time.get_ticks_msec()) * 0.09) * 4.0 * shake / 0.3, 0.0)
	var area := Rect2(jolt + Vector2(0, 2), Vector2(size.x, size.y - 4))
	draw_style_box(Kit.box(Color(color.darkened(0.75), 0.9), Color(color, 0.5), 9, 1, 0), area)
	var inner := area.grow(-3)
	var pale := clampf(trail / top, 0.0, 1.0)
	var full := clampf(value / top, 0.0, 1.0)
	if pale > 0.0:
		draw_style_box(Kit.box(Color(Kit.CREAM, 0.55), Color.TRANSPARENT, 6, 0, 0), Rect2(inner.position, Vector2(inner.size.x * pale, inner.size.y)))
	if full > 0.0:
		var fill := color.lerp(Color.WHITE, flash / 0.35 * 0.7)
		draw_style_box(Kit.box(fill, Color.TRANSPARENT, 6, 0, 0), Rect2(inner.position, Vector2(inner.size.x * full, inner.size.y)))
	var font := ThemeDB.fallback_font
	var text := "%s %d" % [mark, int(round(maxf(0.0, value)))]
	var at := inner.position + Vector2(8, inner.size.y * 0.5 + 6)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.75))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.CREAM)
