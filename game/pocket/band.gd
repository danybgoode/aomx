extends Container
## A fixed-height strip of a match screen. Whatever is inside can change (a longer event,
## a visitor coming, the hire shelf opening) without the strip asking for more room, so
## the rows around it, and the board above all, never move or change size.
##
## Every child is fitted to the whole band; hide the ones that shouldn't show. The band
## clips anything that doesn't fit, and pocket_layout_test checks that nothing has to.

var height := 0.0:
	set(value):
		height = value
		update_minimum_size()

func _init(band_height: float = 0.0) -> void:
	height = band_height
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN

func _get_minimum_size() -> Vector2:
	return Vector2(0, height)

func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for child in get_children():
			if child is Control and child.visible and not child.top_level:
				fit_child_in_rect(child, Rect2(Vector2.ZERO, size))

## How much taller than the band its visible content wants to be (0 when it fits).
func overflow() -> float:
	var most := 0.0
	for child in get_children():
		if child is Control and child.visible:
			most = maxf(most, child.get_combined_minimum_size().y - height)
	return most
