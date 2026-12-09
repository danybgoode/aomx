extends Control
## "You own this many": three dots on a market card. Two filled means one more
## of the same person joins them into a ★2, and the empty dot pulses gold.

const Kit = preload("res://pocket/kit.gd")

var owned := 0
var clock := 0.0

func _init(count: int = 0) -> void:
	owned = count
	custom_minimum_size = Vector2(32, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if owned >= 2:
		clock += delta
		queue_redraw()

func _draw() -> void:
	for i in 3:
		var at := Vector2(5.0 + i * 11.0, size.y * 0.5)
		draw_circle(at, 5.5, Color(Kit.NIGHT, 0.85))
		if i < owned:
			draw_circle(at, 4.0, Kit.GOLD)
		elif owned >= 2:
			draw_circle(at, 4.0, Color(Kit.GOLD, 0.35 + 0.35 * sin(clock * 6.0)))
		else:
			draw_arc(at, 3.5, 0, TAU, 12, Color(Kit.GOLD, 0.7), 1.5)
