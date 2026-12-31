extends Control
## Bronca en la Glorieta on screen: the lobby, the deck, the street, live rivals and replays.
## The same screen plays a match four ways: against the computer ("bot"), against a person
## ("live"), watching a friend ("watch") and watching a recording ("replay").

const Kit = preload("res://pocket/kit.gd")
const HowTo = preload("res://pocket/howto.gd")
const Tips = preload("res://pocket/tips.gd")
const SoundButton = preload("res://pocket/sound_button.gd")
const Neighbors = preload("res://neighbors.gd")
const Neighborhood = preload("res://pocket/neighborhood.gd")
const Tabla = preload("res://pocket/tabla.gd")
const Duel = preload("res://pocket/bronca/duel.gd")
const Field = preload("res://pocket/bronca/field.gd")
const Hand = preload("res://pocket/bronca/hand.gd")
const Net = preload("res://pocket/bronca/net.gd")
const MODE := "bronca"
## Each language has its own link, so the chat shows it in the language of whoever sends it.
const SITE := "https://battle-for-la-roma.pages.dev/%splay/pocket/?duelo="
const TICKS_PER_SECOND := 10.0
const CLIP := 250 # a shared clip opens on the last 25 seconds
const GRACE := 20.0

var hub: Control
var neighbors: Neighbors
var net: Net
var page: Control
var duel: Duel
var field: Field
var hand: Hand
var kind := "" # "", "bot", "live", "watch" or "replay"
var seat := 0
var level := 1
var names := ["", ""]
var ranked := false
var room_code := ""
var match_id := ""
var reported := false
var said_over := false
var safe := 0 # the last tick we may reach
var feed: Array = [] # plays waiting for their tick
var clock := 0.0
var countdown := 0.0
var speed := 1.0
var paused := false
var share_id := ""
var trophies := -1 # what the host says; -1 until it answers
var told := {}
var searching := ""
var search_left := 0.0
var search_label: Label
var search_sheet: Control
var lost_for := -1.0 # seconds since the line dropped mid-match
var redial := 0.0
var net_label: Label
var clock_label: Label
var score_label: Label
## Set by the hub when someone opens a shared link.
var wants_replay := ""

func _ready() -> void:
	neighbors = Neighbors.new()
	add_child(neighbors)
	net = Net.new()
	add_child(net)
	net.message.connect(_heard)
	net.dropped.connect(_dropped)
	show_lobby()
	if not wants_replay.is_empty():
		open_shared(wants_replay)
	elif not hub.profile.data.modes[MODE].seen_help:
		show_help()

# ---------------------------------------------------------------- what this device remembers

func memory() -> Dictionary:
	var value: Variant = hub.profile.data.extra.get("bronca")
	if not value is Dictionary:
		value = {}
	if not value.get("practice") is float and not value.get("practice") is int:
		value.practice = 0
	value.practice = maxi(0, int(value.practice))
	hub.profile.data.extra.bronca = value
	return value

func unlocked(id: String) -> bool:
	return Duel.card(id).kind == "event" or hub.depa.met(id)

func deck() -> Array:
	var saved: Variant = memory().get("deck")
	if Duel.deck_ok(saved) and saved.all(unlocked):
		return saved
	return Duel.content().starter.duplicate()

static func arena_for(count: int) -> Dictionary:
	var out: Dictionary = Duel.content().arenas[0]
	for place in Duel.content().arenas:
		if count >= int(place.trophies):
			out = place
	return out

static func random_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 2147483645) + 1

func _me() -> Dictionary:
	return {"install_id": hub.profile.data.install_id, "colonia": Neighborhood.colonia(hub), "deck": deck(),
		"rules": Duel.content().rules, "canon": Canon.data().canon_id, "t": "hello"}

func online() -> bool:
	return neighbors.available()

# ---------------------------------------------------------------- pages

func _page() -> VBoxContainer:
	for child in get_children():
		if child != neighbors and child != net:
			remove_child(child)
			child.queue_free()
	search_sheet = null
	var column := Kit.column(8)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 10
	column.offset_right = -10
	column.offset_top = 8
	column.offset_bottom = -10
	add_child(column)
	page = column
	return column

func _top(body: Control, title: String, back: Callable, help: bool = true) -> HBoxContainer:
	var top := Kit.row(8)
	var back_button := Kit.button("‹", "plain", 24)
	back_button.name = "Back"
	back_button.custom_minimum_size = Vector2(46, 46)
	back_button.pressed.connect(back)
	top.add_child(back_button)
	var label := Kit.label(title, 22, Kit.CREAM, true)
	label.name = "Title"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(label)
	top.add_child(SoundButton.new(hub))
	if help:
		var ask := Kit.button("?", "plain", 20)
		ask.name = "Help"
		ask.custom_minimum_size = Vector2(Kit.TAP, 46)
		ask.pressed.connect(show_help)
		top.add_child(ask)
	body.add_child(top)
	return top

func _scroll(body: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var list := Kit.column(10)
	scroll.add_child(list)
	return list

func show_lobby() -> void:
	kind = ""
	duel = null
	net.shut()
	searching = ""
	var body := _page()
	_top(body, "Bronca en la Glorieta", hub.show_home)
	var list := _scroll(body)
	list.add_child(_arena_card())
	var find := Kit.button("Find a rival", "go", 22)
	find.name = "FindRival"
	find.custom_minimum_size.y = 60
	find.disabled = not online()
	find.pressed.connect(func() -> void: search("ranked"))
	list.add_child(find)
	list.add_child(Kit.paragraph("Ranked. A real person, or a computer that says so if nobody shows up in 20 seconds." if online() else "Playing people needs a connection. The computer is always here.", 13, Kit.MUTED))
	var friend := Kit.button("Play or watch a friend", "plain", 17)
	friend.name = "Friend"
	friend.disabled = not online()
	friend.pressed.connect(show_friend)
	list.add_child(friend)
	list.add_child(Kit.label("Against the computer", 18, Kit.CREAM, true))
	var levels := Kit.row(8)
	for i in Duel.content().bots.size():
		var pick := Kit.button(Duel.content().bots[i].name, "gold" if i == int(memory().get("level", 0)) else "plain", 17)
		pick.name = "Bot_%d" % i
		pick.custom_minimum_size.y = 54
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void: play_bot(i))
		levels.add_child(pick)
	list.add_child(levels)
	var practice := int(memory().practice)
	list.add_child(Kit.paragraph(tr("Practice trophies: %d. They stay on this phone and don't mix with ranked.") % practice, 13, Kit.MUTED))
	list.add_child(Kit.label("Your deck", 18, Kit.CREAM, true))
	var faces := GridContainer.new()
	faces.columns = 8
	faces.add_theme_constant_override("h_separation", 4)
	faces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in deck():
		var face := Kit.framed_picture(hub.art.texture(Hand.portrait(id)), Vector2(0, 56), 8)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		faces.add_child(face)
	list.add_child(faces)
	var row := Kit.row(8)
	var build := Kit.button("Change deck", "plain", 16)
	build.name = "Deck"
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build.pressed.connect(show_deck)
	row.add_child(build)
	var replays := Kit.button("Replays", "plain", 16)
	replays.name = "Replays"
	replays.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replays.pressed.connect(show_replays)
	row.add_child(replays)
	list.add_child(row)
	var board := Kit.button("Leaderboard", "plain", 16)
	board.name = "Board"
	board.pressed.connect(func() -> void: Tabla.show(self, hub, MODE))
	list.add_child(board)
	if online() and hub.room_nudges:
		_ask_trophies()

## Where your trophies put you: Copilco, Narvarte, Condesa, Roma.
func _arena_card() -> Control:
	var count := maxi(0, trophies)
	var here := arena_for(count)
	var card := Kit.panel(Kit.PANEL, Kit.GOLD, 14, 12)
	card.name = "Arena"
	var text := Kit.column(3)
	card.add_child(text)
	var head := Kit.row(8)
	var name_label := Kit.label(here.name, 26, Kit.GOLD, true)
	name_label.name = "ArenaName"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	var cup := Kit.label(tr("%d trophies") % count if trophies >= 0 else "", 17, Kit.CREAM, true)
	cup.name = "Trophies"
	head.add_child(cup)
	text.add_child(head)
	text.add_child(Kit.paragraph(here.line, 14, Kit.MUTED))
	var next: Dictionary = {}
	for place in Duel.content().arenas:
		if int(place.trophies) > count:
			next = place
			break
	text.add_child(Kit.paragraph(tr("%s opens at %d trophies.") % [next.name, int(next.trophies)] if not next.is_empty() else tr("Top of the ladder. The neighborhood is watching."), 13, Kit.CREAM))
	return card

func _ask_trophies() -> void:
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/bronca", {"install_id": hub.profile.data.install_id})
	if not kind.is_empty() or not searching.is_empty() or answer.get("ok") != true:
		return
	var fresh := int(answer.get("trophies", 0))
	if answer.get("live") == true:
		search("resume")
		return
	if fresh != trophies:
		trophies = fresh
		var old: Node = find_child("Arena", true, false)
		if old != null:
			var at := old.get_index()
			var parent := old.get_parent()
			parent.remove_child(old)
			old.queue_free()
			var card := _arena_card()
			parent.add_child(card)
			parent.move_child(card, at)

# ---------------------------------------------------------------- the deck

func show_deck() -> void:
	var body := _page()
	_top(body, "Your deck", show_lobby)
	var mine: Array = deck().duplicate()
	var note := Kit.paragraph("", 14, Kit.CREAM)
	note.name = "DeckNote"
	body.add_child(note)
	var list := _scroll(body)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(grid)
	var paint := func() -> void:
		var cost := 0
		for id in mine:
			cost += int(Duel.card(id).cost)
		note.text = tr("%d of 8 cards · average cost %.1f") % [mine.size(), float(cost) / maxf(1.0, mine.size())]
		note.add_theme_color_override("font_color", Kit.GREEN if mine.size() == 8 else Kit.GOLD)
		for tile in grid.get_children():
			var id: String = tile.get_meta("card")
			for state in ["normal", "hover", "pressed", "disabled"]:
				tile.add_theme_stylebox_override(state, Kit.box(Kit.RAISED if id in mine else Kit.PANEL, Kit.GOLD if id in mine else Kit.LINE, 12, 3 if id in mine else 1, 0))
	for entry in Duel.content().cards:
		var id: String = entry.id
		var open := unlocked(id)
		var tile := Button.new()
		tile.name = "Card_" + id
		tile.set_meta("card", id)
		tile.custom_minimum_size = Vector2(0, 138)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.focus_mode = Control.FOCUS_NONE
		tile.disabled = not open
		var inner := Kit.column(2)
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		for side in ["left", "top", "right", "bottom"]:
			inner.set("offset_" + side, 6 if side in ["left", "top"] else -6)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(inner)
		var face := Kit.framed_picture(hub.art.texture(Hand.portrait(id)), Vector2(0, 88), 8)
		face.modulate = Color.WHITE if open else Color(0.25, 0.28, 0.35)
		inner.add_child(face)
		var caption := Kit.label("$%d %s" % [int(entry.cost), Hand.card_name(id)], 13, Kit.CREAM if open else Kit.MUTED)
		caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		caption.clip_text = true
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		inner.add_child(caption)
		var under := Kit.label("" if open else Canon.age(str(Canon.archetype(id).unlock_age)).name, 11, Kit.MUTED)
		under.clip_text = true
		under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		inner.add_child(under)
		tile.pressed.connect(func() -> void:
			if id in mine:
				mine.erase(id)
			elif mine.size() < 8:
				mine.append(id)
			else:
				note.text = tr("Take one out first.")
				return
			if mine.size() == 8:
				memory().deck = mine.duplicate()
				hub.profile.save()
			paint.call()
			_card_line(id))
		grid.add_child(tile)
	paint.call()
	var about := Kit.paragraph("Tap a card to put it in or take it out. A deck saves itself when it has 8.", 14, Kit.MUTED)
	about.name = "CardLine"
	about.custom_minimum_size.y = 58
	body.add_child(about)
	list.add_child(Kit.paragraph("New people come with your place, by playing any game. Every card is the same strength for everyone: nothing here levels up or is for sale.", 13, Kit.MUTED))

func _card_line(id: String) -> void:
	var line: Label = find_child("CardLine", true, false)
	if line == null:
		return
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.text = "%s: %s" % [Hand.card_name(id), tr(card_rule(id))]
	line.add_theme_color_override("font_color", Kit.CREAM)

## What a card does here, in one line.
static func card_rule(id: String) -> String:
	if Duel.card(id).kind == "event":
		return Duel.card(id).plain
	return {"bicitaxista": "Fast. Can start anywhere that isn't right next to a rival's building.",
		"contadora": "Attacks from a distance. Makes 1 Varo every 7 seconds while she's standing.",
		"ciclista": "Three quick, cheap cyclists at once.",
		"godin": "Two at once. They attack from a distance, so keep someone sturdy in front.",
		"broker": "Long range, hits a wide area and hurts buildings the most."}.get(id, Canon.archetype(id).plain)

# ---------------------------------------------------------------- finding people

func search(want: String, code: String = "") -> void:
	if Neighborhood.colonia(hub).is_empty():
		# First time playing people: which colonia are you from?
		Neighborhood.pick_colonia(self, hub, func() -> void: search(want, code))
		return
	searching = want
	search_left = GRACE
	var hello := _me()
	hello.want = want
	if not code.is_empty():
		hello.code = code
	if search_sheet != null and is_instance_valid(search_sheet):
		Kit.close_sheet(search_sheet)
	search_sheet = Kit.sheet(self, false, true)
	search_sheet.add_child(Kit.label("Back to your match" if want == "resume" else "Looking for a rival" if want == "ranked" else "Calling your friend", 25, Kit.GOLD, true))
	search_label = Kit.paragraph("Connecting…", 16, Kit.CREAM)
	search_label.name = "SearchLine"
	search_sheet.add_child(search_label)
	var stop := Kit.button("Cancel", "plain", 17)
	stop.name = "CancelSearch"
	stop.pressed.connect(cancel_search)
	search_sheet.add_child(stop)
	net.open(neighbors.endpoint, hello)

func cancel_search() -> void:
	searching = ""
	net.send({"t": "leave"})
	net.shut()
	Kit.close_sheet(search_sheet)

func _search_failed(reason: String) -> void:
	searching = ""
	net.shut()
	Kit.close_sheet(search_sheet)
	var lines := {"closed": "Live matches are closed right now. The computer is open.", "update": "There's a newer version. Reload the page to play people.",
		"busy": "The roundabout is full. Try again in a minute.", "code_unknown": "Nobody is waiting with that code.", "own_code": "That's your own code. Send it to a friend.",
		"nobody_came": "Nobody used the code. Make a new one when they're ready.", "no_match": "That match is over."}
	notice("No match this time", lines.get(reason, "Couldn't reach the neighborhood. Check your connection and try again."))

func notice(title: String, text: String) -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label(title, 24, Kit.CREAM, true))
	body.add_child(Kit.paragraph(text, 15, Kit.MUTED))
	var ok := Kit.button("OK", "go", 18)
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func show_friend() -> void:
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Play or watch a friend", 24, Kit.GOLD, true))
	body.add_child(Kit.paragraph("Make a code and send it. The first friend to use it plays you; anyone after that watches. These matches don't move trophies.", 15, Kit.MUTED))
	var make := Kit.button("Make a code", "go", 18)
	make.name = "MakeCode"
	make.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		search("friend"))
	body.add_child(make)
	var field_box := LineEdit.new()
	field_box.name = "FriendCode"
	field_box.placeholder_text = "Your friend's code"
	field_box.max_length = 6
	field_box.custom_minimum_size.y = 52
	field_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field_box.add_theme_font_size_override("font_size", 22)
	body.add_child(field_box)
	var use := Kit.button("Use the code", "plain", 17)
	use.name = "UseCode"
	use.pressed.connect(func() -> void:
		var code := field_box.text.strip_edges().to_upper()
		if code.length() != 6:
			field_box.grab_focus()
			return
		Kit.close_sheet(body)
		search("friend", code))
	body.add_child(use)

# ---------------------------------------------------------------- the host talks

func _heard(data: Dictionary) -> void:
	match data.get("t"):
		"queued":
			search_left = float(data.get("seconds", GRACE))
			trophies = int(data.get("trophies", trophies))
		"waiting":
			_show_code(str(data.get("code", "")))
		"bot":
			if searching == "ranked":
				searching = ""
				net.shut()
				Kit.close_sheet(search_sheet)
				play_bot(1, int(data.get("seed", 1)), true)
		"start":
			_live(data)
		"turn":
			for play in data.get("plays", []):
				feed.append(play)
			safe = maxi(safe, int(data.get("tick", 0)))
		"away":
			_line(tr("Your rival lost the connection. They have %d seconds.") % int(data.get("seconds", 20)))
		"back":
			_line("")
		"result":
			_result(data)
		"error":
			if not searching.is_empty():
				_search_failed(str(data.get("reason", "")))
			elif kind == "live" and data.get("reason") == "no_match":
				_missed_ending()

func _show_code(code: String) -> void:
	room_code = code
	if search_label == null or not is_instance_valid(search_label):
		return
	search_label.text = "Send this code. The match starts when they use it."
	var big := Kit.label(code, 44, Kit.CREAM, true)
	big.name = "Code"
	big.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	search_sheet.add_child(big)
	search_sheet.move_child(big, search_label.get_index() + 1)
	var copy := Kit.button("Copy the code", "gold", 17)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(code)
		copy.text = "Copied")
	search_sheet.add_child(copy)
	search_sheet.move_child(copy, big.get_index() + 1)

func _dropped() -> void:
	if not searching.is_empty():
		_search_failed("")
	elif kind == "live" and not reported and lost_for < 0.0:
		lost_for = 0.0
		redial = 0.0
		_line("Connection lost. Getting you back in…")
	elif kind == "watch" and not reported:
		_line("The broadcast ended.")

## A live match starts, or we come back to one: replay everything so far, then keep up.
func _live(data: Dictionary) -> void:
	var back := kind == "live" and duel != null and int(data.seed) == duel.seed
	var decks: Variant = data.get("decks")
	if not decks is Array or decks.size() != 2 or not Duel.deck_ok(decks[0]) or not Duel.deck_ok(decks[1]) or data.get("rules") != Duel.content().rules:
		_search_failed("update")
		return
	searching = ""
	lost_for = -1.0
	var watching := int(data.seat) < 0
	seat = 0 if watching else int(data.seat)
	ranked = data.get("ranked") == true
	room_code = str(data.get("code", ""))
	names = [_who(data.names[0], data.colonias[0]), _who(data.names[1], data.colonias[1])]
	duel = Duel.new(int(data.seed), decks)
	feed = data.get("actions", []).duplicate(true)
	safe = int(data.get("tick", 0))
	said_over = false
	countdown = float(data.get("starts_in", 0)) / 1000.0
	if not back:
		var cups: Array = data.get("trophies", [0, 0])
		_open_match("watch" if watching else "live", arena_for(int((float(cups[0]) + float(cups[1])) / 2.0)))
		if kind == "live":
			match_id = hub.report_start(MODE)
	else:
		field.begin(duel, seat, field.arena)
		hand.duel = duel
		_line("")

static func _who(alias: Variant, colonia: Variant) -> String:
	var place := Neighborhood.colonia_name(str(colonia)) if not str(colonia).is_empty() else ""
	return str(alias) + (" · " + place if not place.is_empty() else "")

# ---------------------------------------------------------------- the match

func play_bot(which: int, seed: int = 0, filled: bool = false) -> void:
	level = which
	if not filled:
		memory().level = which
		hub.profile.save()
	seat = 0
	ranked = false
	room_code = ""
	var picked := seed if seed > 0 else random_seed()
	var rivals: Array = Canon.data().rivals
	names = [tr("You"), tr("Computer") + " · " + tr(rivals[picked % rivals.size()].name)]
	duel = Duel.new(picked, [deck(), Duel.bot_deck(picked)], which)
	feed = []
	countdown = 0.0
	_open_match("bot", arena_for(int(memory().practice)))
	match_id = hub.report_start(MODE)
	if filled:
		field.shout(tr("Nobody around, so this one's a computer. It isn't ranked."), 4.0)
	else:
		field.shout(tr("Break their stands. Then Cibeles."), 2.5)
	Tips.once(self, hub, "bronca_drag", "Drag a card onto your half of the street. Varos come back on their own.", hand)

func _open_match(how: String, arena: Dictionary) -> void:
	kind = how
	reported = false
	paused = false
	speed = 1.0
	clock = 0.0
	share_id = ""
	told = {}
	said_over = false
	lost_for = -1.0
	var body := _page()
	body.add_theme_constant_override("separation", 6)
	var top := Kit.row(8)
	var leave := Kit.button("‹", "plain", 24)
	leave.name = "Leave"
	leave.custom_minimum_size = Vector2(46, 46)
	leave.pressed.connect(_leave)
	top.add_child(leave)
	var middle := Kit.column(-4)
	top.add_child(middle)
	var rival := Kit.label(names[1 - seat] if how in ["bot", "live"] else "%s — %s" % [names[0], names[1]], 14, Kit.CREAM)
	rival.name = "Rival"
	rival.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rival.clip_text = true
	rival.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	middle.add_child(rival)
	score_label = Kit.label("", 17, Kit.GOLD, true)
	score_label.name = "Score"
	score_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	middle.add_child(score_label)
	clock_label = Kit.label("", 25, Kit.CREAM, true)
	clock_label.name = "Clock"
	clock_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	clock_label.custom_minimum_size.x = 58
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(clock_label)
	top.add_child(SoundButton.new(hub))
	body.add_child(top)
	field = Field.new(hub)
	field.begin(duel, seat, arena)
	field.tapped.connect(_tap)
	body.add_child(field)
	net_label = Kit.label("", 14, Kit.NIGHT)
	net_label.name = "NetLine"
	net_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	net_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	net_label.add_theme_stylebox_override("normal", Kit.box(Kit.GOLD, Color.TRANSPARENT, 8, 0, 6))
	net_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	net_label.visible = false
	net_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(net_label)
	hand = Hand.new(hub)
	hand.duel = duel
	hand.seat = seat
	hand.visible = how in ["bot", "live"]
	hand.aimed.connect(_aim)
	hand.dropped.connect(_drop)
	body.add_child(hand)
	if how == "replay":
		body.add_child(_replay_bar())
	hub.play_music(MODE)
	_refresh()

func _line(text: String) -> void:
	if net_label != null and is_instance_valid(net_label):
		net_label.text = text
		net_label.visible = not text.is_empty()

func _refresh() -> void:
	var mine := duel.crowns(seat)
	var theirs := duel.crowns(1 - seat)
	score_label.text = tr("Buildings %d – %d") % [mine, theirs]
	var regular := int(Duel.content().regular_ticks)
	var left := (Duel.last_tick() if duel.overtime() else regular) - duel.tick
	var seconds := ceili(maxf(0.0, left) / TICKS_PER_SECOND)
	clock_label.text = "%d:%02d" % [seconds / 60, seconds % 60]
	clock_label.add_theme_color_override("font_color", Kit.CHILI if duel.overtime() else Kit.GOLD if duel.rushing() else Kit.CREAM)

func _process(delta: float) -> void:
	if not searching.is_empty() and search_label != null and is_instance_valid(search_label):
		if searching == "ranked" and net.greeted:
			search_left = maxf(0.0, search_left - delta)
			search_label.text = tr("A computer steps in after %d seconds.") % ceili(search_left)
	if lost_for >= 0.0:
		_reconnect(delta)
	if duel == null or kind.is_empty() or reported or paused:
		return
	if countdown > 0.0:
		countdown -= delta
		field.shout(str(ceili(maxf(0.01, countdown))), 0.3)
		return
	clock += delta * TICKS_PER_SECOND * speed
	var limit := safe
	if kind == "bot":
		limit = duel.tick + int(clock)
	else:
		# Behind the host (a slow phone, a background tab): hurry without skipping anything.
		var behind := safe - duel.tick
		if kind != "replay" and behind > 6:
			clock += delta * TICKS_PER_SECOND * minf(40.0, behind * 0.5)
	var steps := 0
	while clock >= 1.0 and duel.winner == -1 and duel.tick < limit and steps < 80:
		clock -= 1.0
		steps += 1
		_step(steps > 3)
	if duel.tick >= limit and kind != "bot":
		clock = minf(clock, 1.0)
	field.blend = clampf(clock, 0.0, 1.0)
	if steps > 0:
		_refresh()
		_moments()
	if duel.winner != -1:
		_ended()
	elif kind == "replay" and duel.tick >= safe:
		if int(replaying.get("forfeit", -1)) >= 0:
			duel.give_up(int(replaying.forfeit))
		_ended()

func _step(quiet: bool) -> void:
	field.remember()
	while not feed.is_empty() and int(feed[0][0]) <= duel.tick:
		var play: Array = feed.pop_front()
		duel.act(int(play[1]), str(play[2]), int(play[3]), int(play[4]))
	duel.step()
	var events := duel.take_events()
	if not quiet:
		field.show_events(events)

func _moments() -> void:
	if duel.rushing() and not told.has("rush"):
		told.rush = true
		field.shout(tr("Last minute: Varos come in twice as fast"), 2.6)
		hub.cue("wave")
	if duel.overtime() and not told.has("overtime"):
		told.overtime = true
		field.shout(tr("Overtime: the next building wins"), 2.6)
		hub.cue("boss")

func _aim(id: String, at: Vector2) -> void:
	field.aim = id
	var local := field.get_global_transform().affine_inverse() * at if at != Vector2.INF else Vector2.INF
	field.aim_at = local if at != Vector2.INF and Rect2(Vector2.ZERO, field.size).has_point(local) else Vector2.INF

func _drop(id: String, at: Vector2) -> void:
	var local := field.get_global_transform().affine_inverse() * at
	field.aim = ""
	field.aim_at = Vector2.INF
	if Rect2(Vector2.ZERO, field.size).has_point(local):
		play_card(id, field.street(local))

func _tap(at: Vector2i) -> void:
	if hand.picked.is_empty() or not hand.visible:
		return
	var id := hand.picked
	if play_card(id, at):
		hand.picked = ""
		field.aim = ""

func play_card(id: String, at: Vector2i) -> bool:
	if duel == null or reported or countdown > 0.0 or kind not in ["bot", "live"]:
		return false
	at = at.clamp(Vector2i(300, 300), Vector2i(Duel.W - 300, Duel.H - 300))
	if field.sent.any(func(ghost: Dictionary) -> bool: return ghost.id == id):
		return false # already on its way
	var why := duel.refuse(seat, id, at.x, at.y)
	if not why.is_empty():
		hub.cue("order-reject")
		field.hint({"varos": tr("Not enough Varos yet"), "their_side": tr("Start on your half of the street"), "too_close": tr("Not right next to their building")}.get(why, ""))
		return false
	if kind == "bot":
		duel.act(seat, id, at.x, at.y)
	else:
		net.send({"t": "play", "card": id, "x": at.x, "y": at.y})
		field.sent.append({"id": id, "at": at, "left": 1.5})
	return true

# ---------------------------------------------------------------- losing the line

func _reconnect(delta: float) -> void:
	lost_for += delta
	redial -= delta
	if lost_for > GRACE + 4.0:
		lost_for = -1.0
		_missed_ending()
	elif redial <= 0.0 and net.socket == null:
		redial = 1.5
		var hello := _me()
		hello.want = "resume"
		net.open(neighbors.endpoint, hello)

## The match finished without us: ask how it went.
func _missed_ending() -> void:
	if reported:
		return
	reported = true
	lost_for = -1.0
	net.shut()
	_line("")
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/bronca", {"install_id": hub.profile.data.install_id})
	if not is_inside_tree():
		return
	var last: Dictionary = answer.duels[0] if answer.get("ok") == true and answer.get("duels") is Array and not answer.duels.is_empty() else {}
	trophies = int(answer.get("trophies", trophies))
	show_lobby()
	if last.is_empty():
		notice("The match ended without you", "We couldn't reach the neighborhood in time.")
	else:
		notice("The match ended without you", tr({"win": "You won it anyway.", "loss": "It counts as a loss.", "draw": "It ended in a draw."}[last.outcome]) + " " + tr("Trophies: %+d.") % int(last.change))

func _leave() -> void:
	if kind in ["watch", "replay"] or reported:
		show_lobby()
		return
	var body := Kit.sheet(self, true, true)
	body.add_child(Kit.label("Leave this match?", 25, Kit.CREAM, true))
	body.add_child(Kit.paragraph("Your rival wins if you leave." if kind == "live" else "The match ends here and won't count as finished.", 15, Kit.MUTED))
	if kind == "live" and not room_code.is_empty():
		body.add_child(Kit.paragraph(tr("A friend can watch with this code: %s") % room_code, 15, Kit.GOLD))
	var go := Kit.button("Leave", "go", 18)
	go.name = "ConfirmLeave"
	go.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		if kind == "live":
			# The host answers with the result, which closes the match like any other ending.
			net.send({"t": "leave"})
		else:
			show_lobby())
	body.add_child(go)
	var stay := Kit.button("Keep playing")
	stay.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(stay)

# ---------------------------------------------------------------- endings

func _ended() -> void:
	_refresh()
	match kind:
		"bot":
			reported = true
			var won := duel.winner == 0
			var change := 0
			var remembers := memory()
			if won:
				change = int(Duel.content().bots[level].trophies)
			elif duel.winner == 1:
				change = -mini(int(remembers.practice), 10)
			remembers.practice = int(remembers.practice) + change
			var record := _keep()
			var best: bool = hub.report_finish(MODE, match_id, won, duel.score(0), record)
			_show_end({"winner": duel.winner, "practice": change, "best": best})
		"live":
			if not said_over:
				said_over = true
				net.send({"t": "over", "tick": duel.tick, "hash": duel.state_hash()})
				field.shout(tr("Checking the result…"), 6.0)
		"watch":
			if not said_over:
				said_over = true
				field.shout(tr("%s wins") % names[duel.winner] if duel.winner < 2 else tr("A draw"), 5.0)
		"replay":
			reported = true
			field.shout(tr("%s wins") % names[duel.winner] if duel.winner < 2 and duel.winner >= 0 else tr("A draw"), 600.0)

## The recording as this phone keeps it: the match plus who played and which side was ours.
func _keep() -> Dictionary:
	var record := duel.recording()
	record.names = names.duplicate()
	record.seat = seat
	return record

func _result(data: Dictionary) -> void:
	if reported or duel == null:
		return
	if kind == "watch":
		reported = true
		_line("The broadcast ended.")
		return
	if kind != "live":
		return
	reported = true
	lost_for = -1.0
	net.shut()
	_line("")
	var winner := int(data.get("winner", -1))
	if winner < 0:
		show_lobby()
		notice("This one doesn't count", "The host couldn't check the match, so nobody won or lost trophies.")
		return
	trophies = int(data.get("trophies", trophies))
	if data.get("reason") == "left" and duel.winner == -1:
		duel.give_up(1 - winner)
	share_id = str(data.get("id", ""))
	var record := _keep()
	record.share = share_id
	var best: bool = hub.report_finish(MODE, match_id, winner == seat, duel.score(seat), record, false, "", false)
	# The host already scored it; there is nothing to send.
	hub.submit_answer = {"ok": true, "points": {"earned": int(data.points), "rank": null}} if data.get("points") != null else {}
	_show_end({"winner": winner, "change": int(data.get("change", 0)), "counts": data.get("counts") == true, "ranked": data.get("ranked") == true, "left": data.get("reason") == "left", "best": best})

func _show_end(how: Dictionary) -> void:
	var won: bool = how.winner == seat
	var draw: bool = how.winner == 2
	hub.cue("result-win" if won else "result-loss")
	var body := Kit.sheet(self, false, true)
	body.name = "End"
	body.add_child(Kit.picture(hub.art.texture("prop_cdmx_cibeles" if won else "prop_gold_cart"), Vector2(0, 90)))
	body.add_child(Kit.label("A draw" if draw else "The roundabout is yours!" if won else "They took the roundabout", 28, Kit.GOLD if won else Kit.CREAM if draw else Kit.CHILI, true))
	body.add_child(Kit.paragraph("Your rival left." if how.get("left", false) and won else "Nobody moved. The traffic didn't either." if draw else "One of the two Cibeles is a copy. Today it's theirs." if won else "Yours was the copy. Madrid sends its regards.", 15, Kit.MUTED))
	body.add_child(Kit.label(tr("Buildings %d – %d · score %d") % [duel.crowns(seat), duel.crowns(1 - seat), duel.score(seat)], 16, Kit.CREAM))
	if how.has("practice"):
		body.add_child(Kit.label(tr("Practice trophies %+d · you have %d") % [int(how.practice), int(memory().practice)], 15, Kit.GOLD))
	elif how.get("counts", false):
		var cups := Kit.label(tr("Trophies %+d · you have %d · %s") % [int(how.change), trophies, tr(arena_for(trophies).name)], 16, Kit.GOLD)
		cups.name = "Cups"
		body.add_child(cups)
	else:
		body.add_child(Kit.paragraph("You two already played 3 ranked matches today, so this one was for fun." if how.get("ranked", false) and duel.tick >= 100 else "A friendly match. Trophies stay where they were.", 14, Kit.MUTED))
	if how.get("best", false):
		body.add_child(Kit.label("New best on this device", 15, Kit.GREEN))
	hub.reward_lines(body)
	if hub.submit_answer.is_empty() and not hub.submit_pending:
		var points: Node = body.find_child("Points", true, false)
		if points != null:
			points.queue_free()
	var again := Kit.button("Another one", "go", 20)
	again.name = "Again"
	var was := kind
	again.pressed.connect(func() -> void:
		Kit.close_sheet(body)
		if was == "bot":
			play_bot(level)
		else:
			var friendly: bool = not how.get("ranked", false)
			show_lobby()
			if friendly:
				show_friend()
			else:
				search("ranked"))
	body.add_child(again)
	var row := Kit.row(8)
	var watch := Kit.button("Watch it again", "plain", 15)
	watch.name = "WatchAgain"
	watch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	watch.pressed.connect(func() -> void: play_replay(hub.profile.data.runs[0].recording))
	row.add_child(watch)
	var share := Kit.button("Share the ending", "plain", 15)
	share.name = "Share"
	share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share.disabled = share_id.is_empty()
	share.pressed.connect(func() -> void: _share(share))
	row.add_child(share)
	body.add_child(row)
	var home := Kit.button("Back to the roundabout")
	home.name = "ToLobby"
	home.pressed.connect(show_lobby)
	body.add_child(home)
	if kind == "bot":
		_shareable(share)

## A match against the computer can be shared once the host has checked it.
func _shareable(share: Button) -> void:
	var answer: Dictionary = await hub.submission()
	if answer.get("run_id") is String:
		var runs: Array = hub.profile.data.runs
		if not runs.is_empty() and runs[0].mode == MODE:
			runs[0].recording.share = answer.run_id
			hub.profile.save()
		if is_instance_valid(share):
			share_id = answer.run_id
			share.disabled = false

func share_link() -> String:
	return SITE % ("" if TranslationServer.get_locale().begins_with("es") else "en/") + share_id

func _share(button: Button) -> void:
	var link := share_link()
	DisplayServer.clipboard_set(link)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("navigator.share && navigator.share({url: %s}).catch(function(){})" % JSON.stringify(link), true)
	button.text = "Link copied"

# ---------------------------------------------------------------- replays

var replaying: Dictionary = {}

func show_replays() -> void:
	var body := _page()
	_top(body, "Replays", show_lobby, false)
	var list := _scroll(body)
	list.name = "ReplayList"
	var mine: Array = hub.profile.data.runs.filter(func(run: Dictionary) -> bool: return run.mode == MODE and run.get("recording") is Dictionary and Duel.problem(run.recording).is_empty())
	if mine.is_empty():
		list.add_child(Kit.paragraph("Your last matches will be here.", 15, Kit.MUTED))
	for run in mine:
		var record: Dictionary = run.recording
		var side := 1 if int(record.get("seat", 0)) == 1 else 0
		var who: Variant = record.get("names")
		var row := Kit.row(8)
		var open := Kit.button("%s · %s" % [tr("Won") if run.won else tr("Lost") if int(record.get("result", {}).get("winner", 1)) != 2 else tr("Draw"), str(who[1 - side]) if who is Array and who.size() == 2 else ""], "plain", 15)
		open.name = "Replay"
		open.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		open.clip_text = true
		open.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open.pressed.connect(func() -> void: play_replay(record))
		row.add_child(open)
		if record.get("share") is String and not str(record.share).is_empty():
			var share := Kit.button("Share", "plain", 15)
			share.pressed.connect(func() -> void:
				share_id = record.share
				_share(share))
			row.add_child(share)
		list.add_child(row)
	list.add_child(Kit.paragraph("This phone keeps your last 12 matches across all games. Shared links work for 30 days.", 13, Kit.MUTED))

## Plays a recording from `from` ticks in.
func play_replay(record: Dictionary, from: int = 0) -> void:
	if not Duel.problem(record).is_empty():
		notice("Can't play this one", "It was recorded with other rules.")
		return
	replaying = record
	duel = Duel.new(int(record.seed), record.decks, int(record.bot))
	seat = 1 if int(record.get("seat", 0)) == 1 else 0
	var who: Variant = record.get("names")
	names = [str(who[0]), str(who[1])] if who is Array and who.size() == 2 else ["", ""]
	feed = record.actions.duplicate(true)
	safe = int(record.ticks)
	countdown = 0.0
	_open_match("replay", arena_for(0))
	while duel.tick < from and duel.winner == -1:
		_step(true)
	field.remember()
	if from >= int(Duel.content().rush_ticks):
		told.rush = true
	if from >= int(Duel.content().regular_ticks):
		told.overtime = true
	_refresh()

func _replay_bar() -> Control:
	var bar := Kit.row(6)
	bar.name = "ReplayBar"
	var hold := Kit.button("Pause", "plain", 15)
	hold.name = "Pause"
	hold.pressed.connect(func() -> void:
		paused = not paused
		hold.text = "Play" if paused else "Pause")
	var fast := Kit.button("×2", "plain", 15)
	fast.name = "Fast"
	fast.pressed.connect(func() -> void:
		speed = 1.0 if speed > 1.0 else 2.0
		fast.text = "×1" if speed > 1.0 else "×2")
	var start := Kit.button("From the start", "plain", 15)
	start.name = "FromStart"
	start.pressed.connect(func() -> void: play_replay(replaying))
	var finish := Kit.button("The ending", "plain", 15)
	finish.name = "Ending"
	finish.pressed.connect(func() -> void: play_replay(replaying, maxi(0, int(replaying.ticks) - CLIP)))
	for button in [hold, fast, start, finish]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(button)
	return bar

## Someone sent you a link: fetch the match and show how it ended.
func open_shared(id: String) -> void:
	wants_replay = ""
	var wait := Kit.sheet(self, false, true)
	wait.add_child(Kit.label("Opening the match…", 22, Kit.CREAM, true))
	var answer: Dictionary = await neighbors.post("/v1/match/pocket/bronca/replay", {"id": id, "install_id": hub.profile.data.install_id})
	if not is_inside_tree():
		return
	Kit.close_sheet(wait)
	var record: Variant = answer.get("recording")
	if answer.get("ok") != true or not record is Dictionary or not Duel.problem(record).is_empty():
		notice("That match isn't here", "Shared matches last 30 days, and only while the rules stay the same.")
		return
	var who: Array = answer.get("names", ["", ""])
	var from: Array = answer.get("colonias", ["", ""])
	record.names = [_who(who[0], from[0]), _who(who[1], from[1]) if not str(who[1]).is_empty() else tr("Computer")]
	record.seat = maxi(0, int(answer.get("me", 0)))
	play_replay(record, maxi(0, int(record.ticks) - CLIP))

# ---------------------------------------------------------------- help

func show_help() -> void:
	var body := Kit.help_sheet(self, "How the roundabout works", _help_seen)
	var art: RefCounted = hub.art
	body.add_child(HowTo.strip([
		{"pics": [art.texture("card_foraneo"), "→", art.frame("unit_canon_foraneo_blue", "idle")], "title": "Drag a card", "line": "Put people on your half of the street. They walk and fight on their own."},
		{"pics": ["$", "$$", "$$$"], "title": "Varos come back", "line": "Every card costs Varos. They fill up on their own, twice as fast in the last minute."},
		{"pics": [art.texture("prop_gold_cart"), "→", art.texture("prop_cdmx_cibeles")], "title": "Break their buildings", "line": "Two stands and a Cibeles each. Take their Cibeles and you win on the spot."},
		{"pics": [art.frame("unit_canon_mirrey_blue", "idle"), "↑", art.frame("unit_canon_godin_blue", "idle")], "title": "Sturdy in front", "line": "Send someone tough first and people who attack from a distance behind."}]))
	HowTo.more(body, ["A match lasts 3 minutes. Whoever took more buildings wins.",
		"Tied? One more minute, and the next building wins. Still tied, the most damaged building loses.",
		"Take a stand and you can start people from further up that side.",
		"Cibeles only fights back once a stand falls or someone touches her.",
		"Every card is the same strength for everyone."])
	var ok := Kit.button("To the roundabout", "go", 20)
	ok.name = "HelpDone"
	ok.pressed.connect(func() -> void: Kit.close_sheet(body))
	body.add_child(ok)

func _help_seen() -> void:
	hub.profile.data.modes[MODE].seen_help = true
	hub.profile.save()
