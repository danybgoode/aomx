extends RefCounted
## How to play as pictures: numbered panels drawn from the game's own art, one idea each,
## with a short title and one line. Text is the caption, not the lesson.

const Kit = preload("res://pocket/kit.gd")

## panels: [{"pics": [Texture2D or a short mark like "→" (drawn as », which the bundled fonts have)], "title": String, "line": String}].
static func strip(panels: Array, columns: int = 2) -> VBoxContainer:
	# Rows of equal panels: nothing inside a panel asks for width, so each gets the same share.
	var grid := Kit.column(8)
	grid.name = "HowTo"
	var line: HBoxContainer
	for i in panels.size():
		if i % columns == 0:
			line = Kit.row(8)
			grid.add_child(line)
		line.add_child(_panel(i + 1, panels[i]))
	return grid

static func _panel(number: int, entry: Dictionary) -> Control:
	var box := Kit.panel(Kit.RAISED, Kit.LINE, 12, 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Kit.column(3)
	box.add_child(column)
	var head := Kit.row(6)
	var badge := Kit.panel(Kit.CHILI, Color.TRANSPARENT, 11, 0)
	badge.custom_minimum_size = Vector2(22, 22)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var digit := Kit.label(str(number), 13, Kit.CREAM, true)
	digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	digit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	digit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	badge.add_child(digit)
	head.add_child(badge)
	var title := Kit.label(entry.title, 14, Kit.GOLD, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 40
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	column.add_child(head)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, 60)
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pics := Kit.row(2)
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	pics.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(pics)
	for pic in entry.pics:
		if pic is Texture2D:
			pics.add_child(Kit.picture(pic, Vector2(38, 58), false, true))
		else:
			var mark := Kit.label("»" if str(pic) == "→" else str(pic), 22, Kit.GOLD, true)
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			pics.add_child(mark)
	column.add_child(frame)
	column.add_child(Kit.paragraph(entry.line, 12, Kit.CREAM))
	return box

## The long version, folded away behind a link.
static func more(body: VBoxContainer, lines: Array) -> void:
	var toggle := Kit.button("More detail", "plain", 14)
	toggle.name = "MoreDetail"
	var folded := Kit.column(6)
	folded.visible = false
	for text in lines:
		folded.add_child(Kit.paragraph(text, 13, Kit.MUTED))
	toggle.pressed.connect(func() -> void:
		folded.visible = not folded.visible
		toggle.text = "Less detail" if folded.visible else "More detail")
	body.add_child(toggle)
	body.add_child(folded)
