extends Control
## The truck and the tray. Drag a box from the tray into the truck (it floats a little
## above your thumb so you can see where it lands), or tap a box and then tap the truck.
## Drawn, not built from nodes, so it looks the same on every phone.

const Kit = preload("res://pocket/kit.gd")
const Puzzle = preload("res://pocket/mudanza/puzzle.gd")
const N := Puzzle.SIZE

signal drop(slot: int, x: int, y: int)
## A booster aimed at a cell: "box" or "hammer".
signal boost(kind: String, x: int, y: int)

const FLOOR := Color("273140")
const SEAM := Color("313d4f")
const CARDBOARD := Color("c99a63")
const CARDBOARD_DARK := Color("9c7246")
const TAPE := Color("e8d3a0")
const OLD_BOX := Color("7d6249")
const JUG := Color("7cc4ef")
const SPEAKER := Color("2c313b")
const POT := Color("c8673f")
const LEAF := Color("6fbf73")

var game: Puzzle
var calm := false
## A box picked up by a tap, waiting for a tap on the truck. -1 when none.
var selected := -1
## A booster waiting for a tap on the truck: "", "box" or "hammer".
var armed := ""
var dragging := -1
var drag_at := Vector2.ZERO
var pressed_at := Vector2.ZERO
var moved := false
var flash := 0.0
var flash_cells: Array = []
var blast_cells: Array = []
var popup := ""
var popup_at := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(300, 420)

func set_game(next_game: Puzzle) -> void:
	game = next_game
	selected = -1
	dragging = -1
	flash = 0.0
	queue_redraw()

func cell() -> float:
	return floorf(minf((size.x - 12.0) / N, (size.y - 14.0) / (N + 2.8)))

func origin() -> Vector2:
	return Vector2(floorf((size.x - cell() * N) * 0.5), 6.0)

func board_rect() -> Rect2:
	return Rect2(origin(), Vector2.ONE * cell() * N)

func slot_rect(slot: int) -> Rect2:
	var top := board_rect().end.y + 10.0
	var wide := size.x / Puzzle.TRAY
	return Rect2(Vector2(wide * slot, top), Vector2(wide, size.y - top))

func tray_cell(id: String) -> float:
	var ext := Puzzle.extent(id)
	var room := slot_rect(0).size
	return floorf(minf(cell() * 0.62, minf((room.x - 14.0) / maxi(ext.x, 1), (room.y - 10.0) / maxi(ext.y, 1))))

## Where a dragged box would land: its top-left cell under the floating ghost.
func ghost_anchor(slot: int, at: Vector2) -> Vector2i:
	var ext := Puzzle.extent(game.tray[slot])
	var top_left := at - Vector2(ext) * cell() * 0.5 - Vector2(0, lift())
	var spot := (top_left - origin()) / cell()
	return Vector2i(roundi(spot.x), roundi(spot.y))

## A tap on the truck centers the picked box on the tapped cell.
func tap_anchor(slot: int, at: Vector2) -> Vector2i:
	var ext := Puzzle.extent(game.tray[slot])
	var spot := ((at - origin()) / cell()).floor()
	return Vector2i(int(spot.x) - (ext.x - 1) / 2, int(spot.y) - (ext.y - 1) / 2)

func lift() -> float:
	return cell() * 1.6

func _slot_at(at: Vector2) -> int:
	for i in Puzzle.TRAY:
		if slot_rect(i).has_point(at) and i < game.tray.size() and not str(game.tray[i]).is_empty():
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if game == null or (game.phase != "play" and game.phase != "stuck"):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not armed.is_empty():
			if board_rect().has_point(event.position):
				var spot: Vector2 = ((event.position - origin()) / cell()).floor()
				boost.emit(armed, int(spot.x), int(spot.y))
			accept_event()
			return
		if event.pressed:
			var slot := _slot_at(event.position)
			if slot >= 0:
				dragging = slot
				drag_at = event.position
				pressed_at = event.position
				moved = false
			elif selected >= 0 and board_rect().grow(cell() * 0.5).has_point(event.position):
				var spot := tap_anchor(selected, event.position)
				var slot_was := selected
				selected = -1
				drop.emit(slot_was, spot.x, spot.y)
			accept_event()
		elif dragging >= 0:
			var slot := dragging
			dragging = -1
			if moved:
				var spot := ghost_anchor(slot, event.position)
				selected = -1
				if game.fits(game.tray[slot], spot.x, spot.y):
					drop.emit(slot, spot.x, spot.y)
			else:
				selected = -1 if selected == slot else slot
			queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion and dragging >= 0:
		drag_at = event.position
		moved = moved or drag_at.distance_to(pressed_at) > 10.0
		queue_redraw()
		accept_event()

## The view calls this after a placement, to show what got loaded.
func placed() -> void:
	selected = -1
	flash_cells = game.last.get("cleared", [])
	blast_cells = []
	for at in game.last.get("blasts", []):
		blast_cells.append(at)
	flash = 0.0 if calm or flash_cells.is_empty() else 1.0
	var full: int = game.last.get("rows", []).size() + game.last.get("cols", []).size()
	popup = ""
	if full > 0 or int(game.last.get("plants", 0)) > 0:
		popup = "+%d" % int(game.last.get("points", 0))
		var cells: Array = game.last.get("cells", [])
		var c: Vector2i = cells[0] if not cells.is_empty() else Vector2i(N / 2, N / 2)
		popup_at = origin() + Vector2(c) * cell()
		flash = maxf(flash, 0.01 if calm else 1.0)
	queue_redraw()

func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 1.6)
		queue_redraw()

func _draw() -> void:
	if game == null:
		return
	var c := cell()
	var o := origin()
	var board := board_rect()
	# The truck: a metal box with a floor of planks.
	draw_style_box(Kit.box(Color("1a222e"), Kit.LINE, 10, 2, 0), board.grow(6))
	draw_rect(board, FLOOR)
	if not armed.is_empty():
		draw_style_box(Kit.box(Color.TRANSPARENT, Kit.GOLD, 10, 3, 0), board.grow(3))
	for i in range(1, N):
		draw_line(o + Vector2(0, i * c), o + Vector2(N * c, i * c), SEAM, 1.0)
		draw_line(o + Vector2(i * c, 0), o + Vector2(i * c, N * c), SEAM, 1.0)
	for y in N:
		for x in N:
			var kind := game.grid[y * N + x]
			var rect := Rect2(o + Vector2(x, y) * c, Vector2(c, c))
			if kind != Puzzle.EMPTY:
				draw_cell(self, rect, kind)
			elif y + 1 < N and game.grid[(y + 1) * N + x] == Puzzle.PLANTA:
				# Nothing goes on top of the plant: a dashed keep-clear mark.
				_dashed(rect.grow(-c * 0.14), Color(LEAF, 0.7))
	_draw_preview()
	if flash > 0.0:
		for at in flash_cells:
			var rect := Rect2(o + Vector2(at % N, at / N) * c, Vector2(c, c))
			draw_rect(rect.grow(-1), Color(Kit.GOLD, 0.75 * flash))
		for at in blast_cells:
			draw_circle(o + (Vector2(at % N, at / N) + Vector2(0.5, 0.5)) * c, c * (0.5 + 2.5 * (1.0 - flash)), Color(Kit.CHILI, 0.5 * flash), false, 3.0)
		if not popup.is_empty():
			var font := Kit.display()
			draw_string_outline(font, popup_at + Vector2(0, -12.0 * (1.0 - flash)), popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(Kit.NIGHT, flash))
			draw_string(font, popup_at + Vector2(0, -12.0 * (1.0 - flash)), popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(Kit.GOLD, flash))
	_draw_tray()

func _draw_preview() -> void:
	if dragging < 0 or not moved:
		return
	var id: String = game.tray[dragging]
	var c := cell()
	var spot := ghost_anchor(dragging, drag_at)
	var result := Puzzle.settle(game.grid, id, spot.x, spot.y)
	if not result.is_empty():
		for r in result.rows:
			draw_rect(Rect2(origin() + Vector2(0, r * c), Vector2(N * c, c)), Color(Kit.GOLD, 0.28))
		for col in result.cols:
			draw_rect(Rect2(origin() + Vector2(col * c, 0), Vector2(c, N * c)), Color(Kit.GOLD, 0.28))
		for cell_at in Puzzle.piece(id).cells:
			var rect := Rect2(origin() + Vector2(spot.x + int(cell_at[0]), spot.y + int(cell_at[1])) * c, Vector2(c, c))
			draw_rect(rect.grow(-2), Color(Kit.GREEN, 0.35))
			draw_rect(rect.grow(-2), Color(Kit.GREEN, 0.9), false, 2.0)
	# The box itself floats above the thumb.
	var ext := Puzzle.extent(id)
	var top_left := drag_at - Vector2(ext) * c * 0.5 - Vector2(0, lift())
	for cell_at in Puzzle.piece(id).cells:
		var rect := Rect2(top_left + Vector2(int(cell_at[0]), int(cell_at[1])) * c, Vector2(c, c))
		draw_cell(self, rect, Puzzle.cell_of(id), 0.85 if not result.is_empty() else 0.5)

func _draw_tray() -> void:
	for i in Puzzle.TRAY:
		var area := slot_rect(i)
		var pad := Rect2(area.position + Vector2(4, 0), Vector2(area.size.x - 8, minf(area.size.y - 4, cell() * 2.5)))
		area = pad
		if selected == i:
			draw_style_box(Kit.box(Color(Kit.GOLD, 0.12), Kit.GOLD, 12, 2, 0), pad)
		elif i < game.tray.size() and not str(game.tray[i]).is_empty():
			draw_style_box(Kit.box(Color(Kit.PANEL, 0.7), Color(Kit.LINE, 0.5), 12, 1, 0), pad)
		if i >= game.tray.size() or str(game.tray[i]).is_empty() or dragging == i and moved:
			continue
		var id: String = game.tray[i]
		var tc := tray_cell(id)
		var ext := Puzzle.extent(id)
		var top_left := area.get_center() - Vector2(ext) * tc * 0.5
		var usable := game.can_place(id)
		for cell_at in Puzzle.piece(id).cells:
			var rect := Rect2(top_left + Vector2(int(cell_at[0]), int(cell_at[1])) * tc, Vector2(tc, tc))
			draw_cell(self, rect, Puzzle.cell_of(id), 1.0 if usable else 0.35)

static func draw_cell(canvas: CanvasItem, rect: Rect2, kind: int, alpha: float = 1.0) -> void:
	var r := rect.grow(-1.0)
	var s := r.size.x
	match kind:
		Puzzle.BOX:
			canvas.draw_rect(r, Color(CARDBOARD, alpha))
			canvas.draw_rect(Rect2(r.position + Vector2(s * 0.42, 0), Vector2(s * 0.16, s)), Color(TAPE, alpha))
			canvas.draw_rect(r, Color(CARDBOARD_DARK, alpha), false, maxf(1.0, s * 0.06))
		Puzzle.CLUTTER:
			canvas.draw_rect(r, Color(OLD_BOX, alpha))
			canvas.draw_line(r.position, r.end, Color(CARDBOARD_DARK, alpha), maxf(1.0, s * 0.05))
			canvas.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color(CARDBOARD_DARK, alpha), maxf(1.0, s * 0.05))
			canvas.draw_rect(r, Color(Color("5b4634"), alpha), false, maxf(1.0, s * 0.06))
		Puzzle.GARRAFON:
			canvas.draw_rect(r, Color(Color("3a5468"), alpha))
			var body := Rect2(r.position + Vector2(s * 0.2, s * 0.3), Vector2(s * 0.6, s * 0.62))
			canvas.draw_rect(body, Color(JUG, alpha))
			canvas.draw_rect(Rect2(r.position + Vector2(s * 0.36, s * 0.1), Vector2(s * 0.28, s * 0.22)), Color(JUG.darkened(0.2), alpha))
			canvas.draw_rect(Rect2(body.position + Vector2(0, s * 0.22), Vector2(body.size.x, s * 0.12)), Color(Color.WHITE, 0.55 * alpha))
		Puzzle.BOCINA:
			canvas.draw_rect(r, Color(SPEAKER, alpha))
			canvas.draw_circle(r.get_center(), s * 0.32, Color(Color("59606e"), alpha))
			canvas.draw_circle(r.get_center(), s * 0.14, Color(Kit.GOLD, alpha))
			canvas.draw_rect(r, Color(Kit.GOLD, 0.6 * alpha), false, maxf(1.0, s * 0.05))
		Puzzle.PLANTA:
			var pot := PackedVector2Array([r.position + Vector2(s * 0.2, s * 0.55), r.position + Vector2(s * 0.8, s * 0.55), r.position + Vector2(s * 0.7, s * 0.98), r.position + Vector2(s * 0.3, s * 0.98)])
			canvas.draw_colored_polygon(pot, Color(POT, alpha))
			for leaf in [Vector2(0.5, 0.3), Vector2(0.3, 0.42), Vector2(0.7, 0.42), Vector2(0.5, 0.12)]:
				canvas.draw_circle(r.position + leaf * s, s * 0.17, Color(LEAF, alpha))

func _dashed(rect: Rect2, color: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 1.5, 4.0)
