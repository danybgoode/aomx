extends Panel
## "What do we need?": the four resources, how many people are on each, and one tap to send one more.
## It opens from the numbers on the top line. Who goes is decided in skirmish_main.gd.
signal called(resource: String)
signal closed
const HudSkin = preload("res://ui/hud_skin.gd")
const IDS := ["comida", "materiales", "varos", "terrenos"]
const HEAD := 30.0
const CELL_H := 66.0

class Cell extends Button:
	var goods: Texture2D
	var caption := ""
	var hands := 0
	var empty := false
	var pop := 0.0

	func _draw() -> void:
		var sunk := 2.0 if get_draw_mode() == DRAW_PRESSED else 0.0
		var side := 30.0 + 6.0 * pop
		draw_texture_rect(goods, Rect2(Vector2(8.0 - 3.0 * pop, 8.0 + sunk - 3.0 * pop), Vector2(side, side)), false, HudSkin.FADED if empty else Color.WHITE)
		var ink := HudSkin.INK
		draw_texture_rect(HudSkin.ICONS.people, Rect2(size.x - 50.0, 10.0 + sunk, 22, 22), false)
		draw_string(HudSkin.SIGN, Vector2(size.x - 29.0, 30.0 + sunk), str(hands), HORIZONTAL_ALIGNMENT_LEFT, 28, 22, ink)
		var letters := 15
		while letters > 10 and HudSkin.SIGN.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > size.x - 6.0:
			letters -= 1
		draw_string(HudSkin.SIGN, Vector2(3.0, size.y - 11.0 + sunk), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6.0, letters, ink)

var cells: Dictionary = {}
var heading: Label
var close: Button

func _init() -> void:
	z_index = 23
	add_theme_stylebox_override("panel", HudSkin.panel(8, true))
	heading = Label.new()
	HudSkin.label(heading, 15, HudSkin.GOLD)
	heading.clip_text = true
	add_child(heading)
	close = Button.new()
	HudSkin.apply_button(close)
	HudSkin.set_icon(close, "cancel", 18)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void:
		hide()
		closed.emit())
	add_child(close)
	for id: String in IDS:
		var cell := Cell.new()
		HudSkin.apply_button(cell, "card")
		cell.focus_mode = Control.FOCUS_NONE
		cell.goods = HudSkin.GOODS[id]
		cell.pressed.connect(func() -> void: called.emit(id))
		add_child(cell)
		cells[id] = cell
	hide()

func place(room: Vector2, top: float) -> void:
	size = Vector2(minf(room.x - 12.0, 460.0), HEAD + CELL_H + 18.0)
	position = Vector2(6.0, top + 6.0)
	heading.position = Vector2(12, 7)
	heading.size = Vector2(size.x - 70.0, 24)
	close.position = Vector2(size.x - 52.0, 5)
	close.size = Vector2(44, 30)
	var wide := (size.x - 16.0 - 3.0 * 5.0) / 4.0
	for i in IDS.size():
		cells[IDS[i]].position = Vector2(8.0 + i * (wide + 5.0), HEAD + 9.0)
		cells[IDS[i]].size = Vector2(wide, CELL_H)

## `hands` is how many people are on each resource, `free` how many have nothing to do.
func fill(hands: Dictionary, stock: Dictionary, free: int) -> void:
	heading.text = tr("Tap what you need more of") if free == 0 else tr("Tap what you need more of · %d free") % free
	for id: String in IDS:
		var cell: Cell = cells[id]
		var caption: String = GameText.name(id).to_upper()
		if cell.hands != int(hands[id]) or cell.caption != caption or cell.empty != (int(stock[id]) <= 0):
			cell.hands = int(hands[id])
			cell.caption = caption
			cell.empty = int(stock[id]) <= 0
			cell.queue_redraw()
		cell.tooltip_text = tr("%s: %d people on it") % [GameText.name(id), cell.hands]

## The one that just got somebody jumps.
func pop(id: String) -> void:
	var cell: Cell = cells[id]
	cell.pop = 1.0
	cell.queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	for cell: Cell in cells.values():
		if cell.pop > 0.0:
			cell.pop = maxf(0.0, cell.pop - delta * 4.0)
			cell.queue_redraw()
