extends VBoxContainer
## The leaderboard's page in the home menu: today's fight, the boards, and your name.
## It only shows and asks; rts_tabla.gd talks to the host.

signal share_pressed()
signal board_picked(which: String)
const HudSkin = preload("res://ui/hud_skin.gd")
const PlayerName = preload("res://player_name.gd")
const PictureChoice = preload("res://ui/picture_choice.gd")

var tabla: Node
var which := "rts"
var dare: Label
var fight: HBoxContainer
var fight_words: Label
var share: Button
var share_note: Label
var today_words: Label
var today_rows: VBoxContainer
var picker: Container
var week_words: Label
var week_rows: VBoxContainer
var you: Label
var give: Button
var given: Label
var take: Button
var code: LineEdit
var take_note: Label
var sides: GridContainer
var tight := false:
	set(value):
		tight = value
		if sides != null:
			sides.columns = 1 if tight else 2

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	dare = _words(self, "", 18, HudSkin.PAPER_RED)
	fight = HBoxContainer.new()
	fight.alignment = BoxContainer.ALIGNMENT_CENTER
	fight.add_theme_constant_override("separation", 14)
	add_child(fight)
	fight_words = _words(self, "", 16)
	fight_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	share = _button(self, "Challenge a friend")
	HudSkin.set_kind(share, "chosen")
	share.pressed.connect(func() -> void: share_pressed.emit())
	share_note = _words(self, "", 15, HudSkin.PAPER_MUTED)
	sides = GridContainer.new()
	sides.columns = 2
	sides.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sides.add_theme_constant_override("h_separation", 24)
	sides.add_theme_constant_override("v_separation", 14)
	add_child(sides)
	var today := _side("Today's fight")
	today_words = _words(today, "", 15, HudSkin.PAPER_MUTED)
	today_rows = _rows(today)
	var week := _side("This week")
	picker = PictureChoice.new()
	picker.card_width = 90
	picker.picture_height = 0
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.add_item("This game", "")
	picker.add_item("All our games", "")
	picker.item_selected.connect(func(index: int) -> void:
		which = ["rts", "all"][index]
		board_picked.emit(which))
	week.add_child(picker)
	week_words = _words(week, "", 15, HudSkin.PAPER_MUTED)
	week_rows = _rows(week)
	_words(self, "Every match against the computer that you finish earns points. A win at Roja is worth about 200, and Habanero more. Your two best of each day count, and the week starts again on Monday.", 14, HudSkin.PAPER_MUTED)
	you = _words(self, "", 17)
	you.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	give = _button(self, "Use this name on another device")
	give.pressed.connect(_give)
	given = _words(self, "", 16)
	take = _button(self, "I have a code from my other device")
	take.pressed.connect(_take)
	code = LineEdit.new()
	code.custom_minimum_size.y = 48
	code.max_length = 9
	code.placeholder_text = "The 8 letters and numbers"
	HudSkin.field(code)
	code.text_submitted.connect(_take.unbind(1))
	add_child(code)
	code.hide()
	take_note = _words(self, "", 15, HudSkin.PAPER_RED)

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

func _side(heading: String) -> VBoxContainer:
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	sides.add_child(side)
	_words(side, heading, 18)
	return side

func _rows(parent: Node) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	parent.add_child(rows)
	return rows

func _crest(club: String) -> Control:
	var stand := VBoxContainer.new()
	var picture := TextureRect.new()
	picture.texture = HudSkin.CRESTS[club]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(96, 64)
	stand.add_child(picture)
	var name_ := Label.new()
	name_.text = GameText.source(club)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudSkin.label(name_, 16, HudSkin.PAPER_INK)
	stand.add_child(name_)
	return stand

func _fill(rows: VBoxContainer, board: Dictionary, value: String) -> void:
	for old in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	var top: Array = board.get("top", [])
	var around: Array = board.get("around", [])
	var shown := {}
	# The first three and whoever is next to you, or the first eight when you are among them.
	var list: Array = top.slice(0, 3 if not around.is_empty() and int(around[0].rank) > 6 else 8)
	for entry: Dictionary in list:
		shown[int(entry.rank)] = true
	list = list + around.filter(func(entry: Dictionary) -> bool: return not shown.has(int(entry.rank)))
	for entry: Dictionary in list:
		var me: bool = entry.get("me") == true or board.get("mine") is Dictionary and int(board.mine.rank) == int(entry.rank)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var ink := HudSkin.PAPER_RED if me else HudSkin.PAPER_INK
		var place := Label.new()
		place.text = str(int(entry.rank))
		place.custom_minimum_size.x = 26
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		HudSkin.label(place, 16, ink)
		row.add_child(place)
		var who := Label.new()
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		who.text = (tr("You") + " · " if me else "") + str(entry.alias)
		who.tooltip_text = PlayerName.colonia_name(str(entry.colonia))
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HudSkin.label(who, 16, ink)
		row.add_child(who)
		var made := Label.new()
		made.text = GameText.number(int(entry[value]))
		HudSkin.label(made, 16, ink)
		row.add_child(made)
		rows.add_child(row)

func refresh() -> void:
	if tabla == null:
		return
	var today: Dictionary = tabla.today
	var week: Dictionary = tabla.weeks.get(which, {})
	var known: bool = today.get("setup") is Dictionary
	dare.visible = not tabla.challenge.is_empty()
	if dare.visible:
		var friend: Dictionary = tabla.challenge
		dare.text = tr("%s made %s in today's fight. Your turn." if friend.today == true else "%s made %s, but that fight is over. Here is today's.") % [str(friend.alias), GameText.number(int(friend.score))]
	for old in fight.get_children():
		fight.remove_child(old)
		old.queue_free()
	fight.visible = known
	fight_words.visible = known
	if known:
		fight.add_child(_crest(str(today.setup.club)))
		var versus := Label.new()
		versus.text = "VS"
		versus.add_theme_font_override("font", HudSkin.SIGN)
		HudSkin.label(versus, 26, HudSkin.STATIONS.tabla)
		fight.add_child(versus)
		fight.add_child(_crest(str(today.setup.rival)))
		fight_words.text = tr("Today you play as %s. Everyone gets this same fight, about 5 minutes. Try as often as you like: your best one stays.") % tr(GameText.source(str(today.setup.club)))
	share.visible = tabla.can_share()
	share_note.visible = not share_note.text.is_empty()
	var asking: String = tr("Loading the leaderboard…") if tabla.looking else tr(tabla.problem)
	today_words.text = asking if today.is_empty() else tr("Nobody has played it yet. Go first.") if int(today.players) == 0 else tr("Players today: %d") % int(today.players)
	_fill(today_rows, today, "score")
	week_words.text = asking if week.is_empty() else tr("Nobody is on it yet. Finish a match to be first.") if int(week.players) == 0 else tr("Players this week: %d") % int(week.players)
	_fill(week_rows, week, "points")
	var alias := str(today.get("alias", week.get("alias", "")))
	you.visible = not alias.is_empty()
	you.text = tr("Your name: %s · %s") % [alias, PlayerName.colonia_name(str(tabla.player.get("colonia", "")))]
	given.visible = not given.text.is_empty()
	take_note.visible = not take_note.text.is_empty()

func say_shared(note: String) -> void:
	share_note.text = note
	share_note.visible = not note.is_empty()

func _give() -> void:
	give.disabled = true
	var answer: Dictionary = await tabla.give_name()
	give.disabled = false
	given.text = tr("On your other device open the leaderboard, choose «I have a code» and type %s. It works once, for 10 minutes.") % (str(answer.code).insert(4, " ")) if answer.get("ok") == true else tr("There is no connection right now. Try again in a moment.")
	given.show()

func _take() -> void:
	if not code.visible:
		code.show()
		take.text = "Use that name here"
		take_note.text = "This device's own points stay with its old name."
		take_note.show()
		code.grab_focus()
		return
	if code.text.strip_edges().is_empty():
		return
	take.disabled = true
	var answer: Dictionary = await tabla.take_name(code.text)
	take.disabled = false
	take_note.show()
	if answer.get("ok") == true:
		code.text = ""
		code.hide()
		take.text = "I have a code from my other device"
		take_note.text = tr("Done. Here you are %s too.") % str(answer.alias)
		board_picked.emit(which)
	else:
		take_note.text = "That code doesn't work. Ask for a new one on your other device." if answer.get("reason") == "code_unknown" else "There is no connection right now. Try again in a moment."
