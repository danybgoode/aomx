extends Control

# Home: the street behind, the Metro line on the side and one sheet of paper per section.
# It only builds and places things. What each choice means stays in skirmish_main.gd.
const HudSkin = preload("res://ui/hud_skin.gd")
const TouchWords = preload("res://ui/touch_words.gd")
const Glass = preload("res://ui/glass.gd")
const HomeRail = preload("res://ui/home_rail.gd")
const TableScene = preload("res://ui/table_scene.gd")
const PictureChoice = preload("res://ui/picture_choice.gd")
const TablaPage = preload("res://ui/tabla_page.gd")
const Skirmish = preload("res://skirmish.gd")
const Canon = preload("res://canon.gd")
const TITLES := {"quick": "PICK YOUR FIGHT", "campaign": "FROM ROOFTOP ROOM TO ROOFTOP BAR", "multiplayer": "PLAY A FRIEND", "tabla": "THE FIGHT OF THE DAY", "help": "FOUR THINGS AND YOU KNOW IT"}
const CLUB_WORDS := {"regios": "Carry more", "poblanos": "Tougher walls", "oaxaquenos": "Gather faster", "veracruzanos": "Walk faster"}
const HomeSquare = preload("res://ui/home_square.gd")
const ACTS := [preload("res://assets/render/menu/act_1.png"), preload("res://assets/render/menu/act_2.png"), preload("res://assets/render/menu/act_3.png"), preload("res://assets/render/menu/act_4.png")]
const SALSAS := [preload("res://assets/render/menu/salsa_verde.png"), preload("res://assets/render/menu/salsa_roja.png"), preload("res://assets/render/menu/salsa_habanero.png")]
const BOARDS := {"la_roma": preload("res://assets/ui/board-la_roma.png"), "narvarte": preload("res://assets/ui/board-narvarte.png"),
	"copilco": preload("res://assets/ui/board-copilco.png"), "la_roma_medium": preload("res://assets/ui/board-la_roma_medium.png"),
	"la_roma_large": preload("res://assets/ui/board-la_roma_large.png"),
	"insurgentes": preload("res://assets/ui/board-insurgentes.png"), "estadio": preload("res://assets/ui/board-estadio.png"),
	"castillo": preload("res://assets/ui/board-castillo.png"), "xochimilco": preload("res://assets/ui/board-xochimilco.png")}

var background: TextureRect
var short := false  # a page with little on it leaves the square in view
var logo: TextureRect
var rail: Control
var panel: PanelContainer
var title: Label
var scroll: ScrollContainer
var column: VBoxContainer
var pair: GridContainer
var duo: GridContainer
var steps: GridContainer
var blocks: Dictionary = {}
var tabla: VBoxContainer
var club: Container
var club_rule: Label
var board: Container
var room_size: Container
var room_board: Container
var tables: Array[Container] = []
var table_words: Label
var table_scene: Control
var table_seats: Array = []
var table_code: Label
var table_copy: Button
var table_start: Button
var table_leave: Button
var at_table := false
var spice: Container
var acts: Container
var twist: Label
var act_words: Label
var teams: Container
var goal: Container
var rival: Container
var surprises: Container
var more: Button
var more_open := false
var resume: Button
var goal_words: Label
var length: Container
var status: Label
var start: Button
var code: LineEdit
var join: Button
var create: Button
var copy: Button
var replay: Button
var note: Label
var step_pictures: Array[TextureRect] = []
var friends: Array[TextureRect] = []
var section := "quick"

## Somebody at the table of four picks a chair.
signal chair_picked(side: int)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	background = HomeSquare.new()
	add_child(background)
	rail = HomeRail.new()
	background.add_child(rail)
	logo = _fill(HudSkin.LOGO)
	background.add_child(logo)
	panel = PanelContainer.new()
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", 24)
	panel.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	title = Label.new()
	HudSkin.title(title, 30, HudSkin.PAPER_INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(title)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	var gutter := MarginContainer.new()
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gutter.add_child(column)
	scroll.add_child(gutter)
	# The bar gets its own air, only while there is one.
	var bar := scroll.get_v_scroll_bar()
	bar.visibility_changed.connect(func() -> void: gutter.add_theme_constant_override("margin_right", 10 if bar.visible else 0))
	_build_match()
	_build_online()
	_build_help()
	tabla = TablaPage.new()
	column.add_child(tabla)
	note = _words(column, "These are fictional strategies, not descriptions of regional people.", 13, HudSkin.PAPER_MUTED)
	status = _words(root, "", 16, HudSkin.PAPER_RED)
	goal_words = _words(root, "", 16)
	start = _button(root, "")
	HudSkin.set_kind(start, "go")
	start.custom_minimum_size.y = 60
	start.add_theme_font_override("font", HudSkin.SIGN)
	start.add_theme_font_size_override("font_size", 22)

## Messages are set from many places; an empty one takes no room.
func _process(_delta: float) -> void:
	status.visible = not status.text.is_empty()

func _fill(texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture

func _words(parent: Node, value: String, size_: int = 15, color: Color = HudSkin.PAPER_INK) -> Label:
	var words := Label.new()
	words.text = value
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudSkin.label(words, size_, color)
	parent.add_child(words)
	return words

func _button(parent: Node, value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudSkin.apply_button(button, "card")
	button.custom_minimum_size.y = 48
	parent.add_child(button)
	return button

func _block(id: String, parent: Node, heading: String) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_theme_constant_override("separation", 5)
	parent.add_child(block)
	if not heading.is_empty():
		_words(block, heading, 17)
	blocks[id] = block
	return block

func _choice(parent: Node, card_width: float, picture_height: float) -> Container:
	var choice := PictureChoice.new()
	choice.card_width = card_width
	choice.picture_height = picture_height
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(choice)
	return choice

func _grid(parent: Node) -> GridContainer:
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	parent.add_child(grid)
	return grid

func _build_match() -> void:
	resume = _button(_block("resume", column, ""), "Resume saved match")
	HudSkin.set_icon(resume, "resume", 20)
	var act_block := _block("acts", column, "")
	acts = _choice(act_block, 150, 130)
	twist = _words(act_block, "", 16)
	act_words = _words(act_block, "", 15, HudSkin.PAPER_MUTED)
	length = _choice(_block("length", column, "How long have you got?"), 120, 48)
	length.add_item("Short", "About 5 minutes, your crew is ready")
	length.add_item("Long", "The whole war, up to 15 minutes")
	var club_block := _block("club", column, "Your club")
	club = _choice(club_block, 130, 78)
	for faction in Skirmish.FACTION_IDS:
		var rule: Dictionary = Canon.trait_of(faction).rts
		club.add_item(GameText.source(faction), CLUB_WORDS[faction], [HudSkin.CRESTS[faction]], rule.plain)
	club_rule = _words(club_block, "", 15, HudSkin.PAPER_MUTED)
	pair = _grid(column)
	var board_block := _block("board", pair, "Map")
	board_block.size_flags_stretch_ratio = 1.65
	board = _choice(board_block, 80, 52)
	for entry in [["La Roma", "Small"], ["Narvarte", "Small"], ["Copilco", "Small"], ["La Roma", "Medium"], ["La Roma", "Large"], ["Insurgentes", "Real streets"], ["The Stadium", "Real streets"], ["The Castle", "Real streets"], ["Xochimilco", "Canals"]]:
		board.add_item(entry[0], entry[1], [BOARDS[Skirmish.MAP_IDS[board.get_item_count()]]])
	var spice_block := _block("spice", pair, "How spicy?")
	spice = _choice(spice_block, 92, 52)
	for entry in [["Verde", "Slow rival"], ["Roja", "Fair fight"], ["Habanero", "“It isn't spicy”"]]:
		spice.add_item(entry[0], entry[1], [SALSAS[spice.get_item_count()]])
	more = _button(_block("more", column, ""), "")
	more.pressed.connect(func() -> void:
		more_open = not more_open
		refresh())
	var extra := _grid(column)
	duo = extra
	teams = _choice(_block("teams", extra, "Teams"), 120, 48)
	teams.add_item("1 v 1", "You and a rival")
	teams.add_item("Campaign", "")
	teams.add_item("2 v 2", "You and an AI friend")
	teams.cards[1].hide()
	goal = _choice(_block("goal", extra, "How you win"), 120, 48)
	goal.add_item("La Roma", "Take Cibeles or their Vecindad")
	goal.add_item("Conquest", "Only their Vecindad")
	goal.add_item("Wonder", "Build it, hold it 90 s")
	surprises = _choice(_block("surprises", column, "City surprises"), 120, 48)
	surprises.add_item("Yes", "Marches, rain and roadworks")
	surprises.add_item("No", "Just you and your rival")
	rival = _choice(_block("rival", column, "Your rival"), 120, 48)
	rival.add_item("Classic rival", "No club, no mercy")
	for faction in Skirmish.FACTION_IDS:
		rival.add_item(GameText.source(faction), CLUB_WORDS[faction], [HudSkin.CRESTS[faction]])

func _build_online() -> void:
	var block := _block("online", column, "")
	var friends_row := HBoxContainer.new()
	friends_row.alignment = BoxContainer.ALIGNMENT_CENTER
	friends_row.add_theme_constant_override("separation", 14)
	block.add_child(friends_row)
	for i in 3:
		if i == 1:
			var versus := Label.new()
			versus.text = "VS"
			versus.add_theme_font_override("font", HudSkin.SIGN)
			HudSkin.label(versus, 26, HudSkin.STATIONS.multiplayer)
			friends_row.add_child(versus)
			continue
		var friend := _fill(null)
		friend.custom_minimum_size = Vector2(96, 110)
		friend.flip_h = i == 2
		friends_row.add_child(friend)
		friends.append(friend)
	var sides := _grid(block)
	sides.name = "Sides"
	var host := _block("host", sides, "Start a room")
	_words(host, "Pick a map. You get a code: send it to the group chat and wait for someone to answer.", 15, HudSkin.PAPER_MUTED)
	room_size = _choice(host, 120, 40)
	room_size.add_item("1 v 1", "You and a friend")
	room_size.add_item("2 v 2", "Up to four friends")
	room_size.item_selected.connect(_size_room)
	room_board = _choice(host, 80, 52)
	for entry in [["La Roma", "Small", "la_roma"], ["Insurgentes", "Real streets", "insurgentes"], ["The Stadium", "Real streets", "estadio"], ["The Castle", "Real streets", "castillo"], ["Xochimilco", "Canals", "xochimilco"]]:
		room_board.add_item(entry[0], entry[1], [BOARDS[entry[2]]])
	create = _button(host, "Create private room")
	HudSkin.set_kind(create, "go")
	copy = _button(host, "Copy room code")
	var guest := _block("guest", sides, "Got a code?")
	_words(guest, "Paste it here. Same resources for everyone, so no excuses.", 15, HudSkin.PAPER_MUTED)
	code = LineEdit.new()
	code.custom_minimum_size.y = 48
	HudSkin.field(code)
	code.expand_to_text_length = false
	guest.add_child(code)
	join = _button(guest, "Join room")
	replay = _button(block, "")
	_build_table(block)

## La Roma has two homes; the maps of real streets have four.
func _size_room(size_index: int) -> void:
	room_board.cards[0].visible = size_index == 0
	if size_index == 1 and room_board.selected == 0:
		room_board.select(1)
	room_board.queue_sort()

## Where up to four friends sit down before a 2 v 2.
func _build_table(parent: Node) -> void:
	var table := _block("table", parent, "")
	table_scene = TableScene.new()
	table.add_child(table_scene)
	table_words = _words(table, "", 15, HudSkin.PAPER_MUTED)
	var sides := _grid(table)
	sides.name = "Teams"
	for team in 2:
		var chairs := _choice(_block(["friends", "rivals"][team], sides, ["Your team", "The other team"][team]), 120, 40)
		for chair in 2:
			chairs.add_item("Free seat", "Tap to sit here")
		chairs.item_selected.connect(func(chair: int) -> void:
			var side := int(chairs.get_meta("sides")[chair])
			# The yellow card stays where you are until the host says you moved.
			_mark_chairs()
			if not table_seats[side].taken:
				chair_picked.emit(side))
		tables.append(chairs)
	table_code = _words(table, "", 17)
	table_code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	table.add_child(row)
	table_start = _button(row, "Start the match")
	HudSkin.set_kind(table_start, "go")
	table_copy = _button(row, "Copy room code")
	table_leave = _button(row, "Leave the room")
	for button in [table_start, table_copy, table_leave]:
		button.custom_minimum_size.x = 150

func _mark_chairs() -> void:
	for chairs in tables:
		var sides: Array = chairs.get_meta("sides")
		chairs.select(0 if table_seats[sides[0]].you else 1 if table_seats[sides[1]].you else -1)

## `seats` comes from the host: {taken, you, host, computer, club} in the order of the sides. Empty puts the table away.
func set_table(seats: Array, room_code: String = "") -> void:
	at_table = seats.size() == 4
	table_seats = seats
	if at_table:
		var mine := 0
		for side in 4:
			if seats[side].you:
				mine = side
		var others := 0
		for team in 2:
			var here := [mine % 2, mine % 2 + 2] if team == 0 else [1 - mine % 2, 3 - mine % 2]
			tables[team].set_meta("sides", here)
			for chair in 2:
				var seat: Dictionary = seats[here[chair]]
				var club: String = seat.club
				table_scene.chairs[team * 2 + chair] = bool(seat.taken)
				if seat.taken and not seat.you:
					others += 1
				tables[team].set_item(chair, GameText.source(club), "You" if seat.you else "A friend" if seat.taken else "Tap to sit here")
				tables[team].set_pictures(chair, [HudSkin.CRESTS[club]])
		_mark_chairs()
		var hosting: bool = seats[mine].host
		table_start.visible = hosting
		table_start.disabled = others == 0
		table_words.text = "Wait for whoever opened the room to start the match." if not hosting else "Send the code to your friends. You can start when one of them is here." if others == 0 else "Start when you like. The computer plays the free seats."
		table_code.text = room_code
	refresh()

func _build_help() -> void:
	var block := _block("help", column, "")
	steps = _grid(block)
	for words in ["1. Click a person", "2. Right-click food", "3. Build a Cantina", "4. Take La Roma"]:
		var step := VBoxContainer.new()
		step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		steps.add_child(step)
		var picture := _fill(null)
		picture.custom_minimum_size = Vector2(60, 130)
		step.add_child(picture)
		step_pictures.append(picture)
		_words(step, TouchWords.say(words, TouchWords.on_phone()), 17).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words(block, TouchWords.say("On a phone, tap where it says click. To look around, drag the board, push the edge of the screen or click the little map.", TouchWords.on_phone()), 15, HudSkin.PAPER_MUTED)

## Pictures of people and buildings follow the art style in use.
func dress(art: RefCounted) -> void:
	var blue: Texture2D = art.texture("unit_worker_blue")
	var red: Texture2D = art.texture("unit_worker_red")
	var post: Texture2D = art.texture("building_command_post_blue")
	teams.set_pictures(0, [blue, red])
	teams.set_pictures(2, [blue, blue, red, red])
	length.set_pictures(0, [art.texture("unit_melee_blue"), art.texture("unit_ranged_blue")])
	length.set_pictures(1, [post])
	goal.set_pictures(0, [art.texture("mq_prop_cibeles")])
	goal.set_pictures(1, [post])
	goal.set_pictures(2, [art.texture("mq_landmark_roma")])
	rival.set_pictures(0, [red])
	table_scene.art = art
	table_scene.visible = art.style == "pixel"
	surprises.set_pictures(0, [art.texture("mq_prop_barricade")])
	surprises.set_pictures(1, [art.texture("mq_prop_jacaranda")])
	for i in 4:
		if i < acts.get_item_count():
			acts.set_pictures(i, [ACTS[i]])
	for i in 4:
		step_pictures[i].texture = [blue, art.texture("prop_cdmx_resource_comida"), art.texture("building_barracks_blue"), art.texture("mq_prop_cibeles")][i]
	friends[0].texture = art.texture("unit_melee_blue")
	friends[1].texture = art.texture("unit_melee_red")
	# Small pixels stay square when a card blows them up.
	var filter := CanvasItem.TEXTURE_FILTER_NEAREST if art.style == "pixel" else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for picker in [length, teams, goal, rival, surprises]:
		for card in picker.cards:
			card.texture_filter = filter
	for picture in step_pictures + friends:
		picture.texture_filter = filter

## Shows only what the open section uses.
func refresh(team_match: bool = teams.selected == 2) -> void:
	var fight := section in ["quick", "campaign"]
	var solo := section == "quick"
	var strip: Color = HudSkin.STATIONS[section]
	panel.add_theme_stylebox_override("panel", HudSkin.page(strip))
	title.text = TITLES[section]
	title.add_theme_color_override("font_color", strip)
	blocks.resume.visible = solo and not resume.disabled
	blocks.acts.visible = section == "campaign"
	blocks.club.visible = fight
	var brief: bool = solo and length.selected == 0
	blocks.length.visible = solo
	pair.visible = solo or (fight and more_open)
	blocks.board.visible = not brief
	blocks.more.visible = fight
	more.text = "THAT'S ENOUGH" if more_open else "WITH EVERYTHING? · Surprises and rival" if brief else "WITH EVERYTHING? · Teams, how you win and rival" if solo else "WITH EVERYTHING? · Map, spice and rival"
	duo.visible = solo and more_open and not brief
	blocks.teams.visible = solo
	blocks.goal.visible = solo and not team_match
	blocks.rival.visible = fight and more_open
	blocks.surprises.visible = solo and more_open
	blocks.online.visible = section == "multiplayer"
	blocks.table.visible = at_table
	blocks.host.get_parent().visible = not at_table
	friends[0].get_parent().visible = not at_table
	replay.visible = not at_table
	blocks.help.visible = section == "help"
	tabla.visible = section == "tabla"
	if tabla.visible:
		tabla.refresh()
	note.visible = fight
	twist.text = goal_words.text
	goal_words.visible = solo and size.y > 500.0
	# A short page sits in the middle of its sheet.
	column.alignment = BoxContainer.ALIGNMENT_BEGIN if fight or section == "tabla" else BoxContainer.ALIGNMENT_CENTER
	start.visible = section != "multiplayer"

## Three shapes: words beside the line, icons beside it on a low screen, icons on top on a phone.
func layout(whole: Vector2, ui_scale: float) -> void:
	var inside := Glass.inside(whole)
	var view := inside.size
	position = inside.position
	size = view
	background.position = -position
	background.size = whole
	var factor := clampf(view.x / 1280.0, 0.92, 1.2) * ui_scale
	var mode := "wide" if view.x >= 1000.0 and view.y >= 600.0 else "side" if view.x > view.y else "tall"
	var place := Rect2()
	match mode:
		"wide":
			var rail_width := view.x * (0.235 + (ui_scale - 1.0) * 0.1)
			var k := minf(factor, minf(rail_width / 262.0, view.y / 600.0))
			logo.position = Vector2(12, 12) * k
			logo.size = Vector2(rail_width - 24.0 * k, 124.0 * k)
			rail.layout(mode, Vector2(rail_width, view.y), 152.0 * k, k)
			place = Rect2(rail_width + 20.0, 20.0, minf(view.x - rail_width - 40.0, 1120.0 * factor), minf(view.y - 40.0, 860.0 * factor))
			if short:
				place.size.y = minf(place.size.y, 590.0 * factor)
			place.position.y = (view.y - place.size.y) * 0.5
		"side":
			logo.position = Vector2(4, 6)
			var rail_wide := 84.0 if rail.side_columns(view.y - 60.0) == 1 else 108.0
			logo.size = Vector2(rail_wide - 8.0, 46)
			rail.layout(mode, Vector2(rail_wide, view.y), 60.0, 1.0)
			place = Rect2(rail_wide + 10.0, 10, view.x - rail_wide - 20.0, view.y - 20.0)
		"tall":
			logo.position = Vector2(12, 8)
			logo.size = Vector2(view.x - 24.0, 86)
			rail.layout(mode, Vector2(view.x, 164), 102.0, 1.0)
			place = Rect2(10, 174, view.x - 20.0, view.y - 184.0)
	# The picture reaches the edge of the glass, and carries the rail and the name with it.
	rail.position = position
	logo.position += position
	panel.scale = Vector2.ONE * factor
	panel.position = place.position
	panel.size = place.size / factor
	set_meta("place", place)
	var inner := panel.size.x - 36.0
	pair.columns = 2 if inner > 720.0 else 1
	duo.columns = pair.columns
	tabla.tight = inner <= 560.0
	steps.columns = 4 if inner > 620.0 else 2
	for picture in step_pictures:
		picture.custom_minimum_size.y = 190.0 if panel.size.y > 560.0 and steps.columns == 4 else 120.0
	for friend in friends:
		friend.custom_minimum_size = Vector2(110, 110) if panel.size.y > 560.0 else Vector2(84 if inner > 300.0 else 56, 90)
	# A tall sheet has room for bigger pictures.
	var roomy := panel.size.y > 640.0 and pair.columns == 2
	for row in [[club, 100.0, 78.0], [board, 60.0, 52.0], [spice, 100.0, 52.0]]:
		row[0].set_picture_height(row[1] if roomy else row[2])
	# Two rows of maps you can tell apart, rather than one row of stamps.
	board.card_width = 120.0 if roomy else 80.0
	board.queue_sort()
	room_board.card_width = 120.0 if pair.columns == 2 else 80.0
	room_board.queue_sort()
	blocks.host.get_parent().columns = 2 if inner > 560.0 else 1
	table_scene.custom_minimum_size.y = 184.0 if panel.size.y > 440.0 else 92.0
	blocks.friends.get_parent().columns = blocks.host.get_parent().columns
	title.add_theme_font_size_override("font_size", 30 if inner > 480.0 else 24)
	start.custom_minimum_size.y = 60 if view.y > 500.0 else 48
	goal_words.add_theme_font_size_override("font_size", 16 if inner > 480.0 else 14)
