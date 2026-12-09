extends RefCounted
## One-time tips: a small bubble the first time something happens (the first leak, the
## first pair), never again on this device. Settings can bring them back.

const Kit = preload("res://pocket/kit.gd")

static func seen(hub: Control) -> Array:
	var value: Variant = hub.profile.data.extra.get("tips_seen", [])
	return value if value is Array else []

## Shows the tip `id` once, near `near` when given. Returns true when it showed.
static func once(host: Control, hub: Control, id: String, text: String, near: Control = null) -> bool:
	var done := seen(hub)
	if id in done or not is_instance_valid(host) or not host.is_inside_tree():
		return false
	# Never over a sheet: try again the next time it comes up.
	if host.get_children().any(func(node: Node) -> bool: return node is ColorRect and node.z_index >= 50):
		return false
	done.append(id)
	hub.profile.data.extra.tips_seen = done
	hub.profile.save()
	# One at a time: a newer tip replaces an older one still on screen.
	for old in host.get_children().filter(func(node: Node) -> bool: return node.has_meta("tip")):
		old.queue_free()
	var bubble := Kit.panel(Color("2b2414"), Kit.GOLD, 14, 10)
	bubble.name = "Tip_" + id
	bubble.set_meta("tip", id)
	bubble.z_index = 45
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	var column := Kit.column(2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(column)
	var head := Kit.label("TIP", 12, Kit.GOLD, true)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	var wide := minf(host.size.x - 24.0, 340.0)
	var words := Kit.paragraph(text, 15, Kit.CREAM)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.custom_minimum_size.x = wide - 20.0 # wrap at the bubble's width, not one letter wide
	column.add_child(words)
	host.add_child(bubble)
	hub.cue("tip")
	bubble.size = bubble.get_combined_minimum_size()
	var y := host.size.y * 0.35
	if near != null and is_instance_valid(near):
		var rect := near.get_global_rect()
		var top := rect.position.y - host.global_position.y
		y = top + rect.size.y + 8.0 if top < host.size.y * 0.5 else top - bubble.get_combined_minimum_size().y - 8.0
	bubble.position = Vector2((host.size.x - wide) * 0.5, clampf(y, 8.0, maxf(8.0, host.size.y - 140.0)))
	bubble.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			bubble.queue_free())
	var fade := bubble.create_tween()
	fade.tween_interval(6.0)
	fade.tween_property(bubble, "modulate:a", 0.0, 0.5)
	fade.tween_callback(bubble.queue_free)
	return true

static func reset(hub: Control) -> void:
	hub.profile.data.extra.tips_seen = []
	hub.profile.save()
