extends Container

# A row of picture cards where exactly one is chosen. It answers to the same calls as a dropdown,
# so the code that reads and sets the choice doesn't care that nothing drops down anymore.
signal item_selected(index: int)
const PictureCard = preload("res://ui/picture_card.gd")
const GAP := 8.0

var cards: Array[Button] = []
var selected := -1
var card_width := 100.0
var picture_height := 64.0
var translated := true
var disabled := false:
	set(value):
		disabled = value
		_refresh()
var item_disabled: Array[bool] = []
var tall := 44.0

func add_item(title: String, caption: String = "", pictures: Array = [], tip: String = "") -> void:
	var card := PictureCard.new()
	card.title = title
	card.caption = caption
	card.pictures = pictures
	card.picture_height = picture_height
	card.translated = translated
	card.tooltip_text = tip
	card.pressed.connect(_press.bind(cards.size()))
	cards.append(card)
	item_disabled.append(false)
	add_child(card)
	if selected < 0:
		selected = 0
	_refresh()

func _press(index: int) -> void:
	select(index)
	item_selected.emit(index)

func select(index: int) -> void:
	selected = index
	_refresh()

func _refresh() -> void:
	for i in cards.size():
		cards[i].disabled = disabled or item_disabled[i]
		cards[i].set_chosen(i == selected)

func get_item_count() -> int:
	return cards.size()

func get_item_text(index: int) -> String:
	return "%s · %s" % [cards[index].words(cards[index].title), cards[index].words(cards[index].caption)]

func set_item(index: int, title: String, caption: String) -> void:
	cards[index].title = title
	cards[index].caption = caption
	cards[index].queue_redraw()
	queue_sort()

func set_pictures(index: int, pictures: Array) -> void:
	cards[index].pictures = pictures
	cards[index].queue_redraw()

func set_picture_height(value: float) -> void:
	if picture_height == value:
		return
	picture_height = value
	for card in cards:
		card.picture_height = value
	queue_sort()

func set_item_disabled(index: int, value: bool) -> void:
	item_disabled[index] = value
	_refresh()

func is_item_disabled(index: int) -> bool:
	return item_disabled[index]

func set_item_tooltip(index: int, tip: String) -> void:
	cards[index].tooltip_text = tip

func _shown() -> Array:
	return cards.filter(func(card: Button) -> bool: return card.visible)

func _columns(count: int) -> int:
	var k: float = cards[0].factor() if not cards.is_empty() else 1.0
	var fit := clampi(floori((size.x + GAP) / (card_width * k + GAP)), 1, count)
	# One card alone on the last row looks like a mistake.
	return fit - 1 if fit > 2 and count % fit == 1 else fit

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		queue_sort()
	if what != NOTIFICATION_SORT_CHILDREN or cards.is_empty():
		return
	var shown := _shown()
	if shown.is_empty():
		return
	var columns := _columns(shown.size())
	var wide := (size.x - GAP * (columns - 1)) / columns
	var high := 44.0
	for card in shown:
		high = maxf(high, card.wanted_height(wide))
	for i in shown.size():
		fit_child_in_rect(shown[i], Rect2(Vector2((wide + GAP) * (i % columns), (high + GAP) * (i / columns)), Vector2(wide, high)))
		shown[i].queue_redraw()
	var rows := ceili(float(shown.size()) / columns)
	var wanted := rows * high + (rows - 1) * GAP
	if not is_equal_approx(wanted, tall):
		tall = wanted
		update_minimum_size.call_deferred()

func _get_minimum_size() -> Vector2:
	return Vector2(44, tall)
