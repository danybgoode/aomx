extends RefCounted
## Where the phone's own things cover the glass: the notch, the round corners, the home bar.
## The city is drawn under them; nothing to read or press goes there.

## Left, top, right and bottom in the view's units. A test sets it to pretend to be such a phone.
static var pretend := Vector4.ZERO

static func edges(view: Vector2) -> Vector4:
	if pretend != Vector4.ZERO:
		return pretend
	if view.x <= 0.0 or view.y <= 0.0:
		return Vector4.ZERO
	if OS.has_feature("web"):
		var read := str(JavaScriptBridge.eval("window.laRomaEdges ? window.laRomaEdges() : ''", true)).split_floats(",")
		if read.size() != 6 or read[4] <= 0.0 or read[5] <= 0.0:
			return Vector4.ZERO
		return _kept(Vector4(read[0], read[1], read[2], read[3]), Vector2(read[4], read[5]), view)
	if OS.has_feature("mobile"):
		var window := DisplayServer.window_get_size()
		var safe := Rect2i(DisplayServer.get_display_safe_area()).intersection(Rect2i(Vector2i.ZERO, window))
		if not safe.has_area():
			return Vector4.ZERO
		return _kept(Vector4(safe.position.x, safe.position.y, window.x - safe.end.x, window.y - safe.end.y), Vector2(window), view)
	return Vector4.ZERO

## From the screen's units to the view's. A strange answer never eats the game: at most a sixth of each side.
static func _kept(raw: Vector4, screen: Vector2, view: Vector2) -> Vector4:
	var units := view / screen
	return Vector4(raw.x * units.x, raw.y * units.y, raw.z * units.x, raw.w * units.y).clamp(Vector4.ZERO, Vector4(view.x, view.y, view.x, view.y) / 6.0)

static func inside(view: Vector2) -> Rect2:
	var edge := edges(view)
	return Rect2(edge.x, edge.y, view.x - edge.x - edge.z, view.y - edge.y - edge.w)
