extends Control

signal command(action: String)
signal dequeue(action: String)
signal subset_requested(id: int)
signal navigate(tile: Vector2i)
signal menu_requested
signal pause_requested
signal restart_requested
signal save_requested
signal resume_requested
signal export_save_requested
signal import_save_requested
signal ui_scale_changed(value: float)
signal reduced_motion_changed(value: bool)
signal art_style_changed(maqueta: bool)
signal vibration_changed(value: bool)
signal held_done
signal reduced_effects_changed(value: bool)
signal new_match_requested
signal next_act_requested
signal story_closed
signal language_changed(locale: String)
signal look_requested(tile: Vector2i)
signal idle_requested
signal hands_requested
signal crew_requested(which: String, held: bool)

const StoryPicture = preload("res://ui/story_picture.gd")
const WorkerCall = preload("res://ui/worker_call.gd")
const FirstMatch = preload("res://ui/first_match.gd")
const HudSkin = preload("res://ui/hud_skin.gd")
const Feel = preload("res://ui/feel.gd")
const EdgeArrow = preload("res://ui/edge_arrow.gd")
const Glass = preload("res://ui/glass.gd")
const Loupe = preload("res://ui/loupe.gd")
const PictureChoice = preload("res://ui/picture_choice.gd")
const SwitchButton = preload("res://ui/switch_button.gd")
const DeviceName = preload("res://ui/device_name.gd")
const CommandButton = preload("res://ui/command_button.gd")
const MinimapPanel = preload("res://ui/minimap_panel.gd")
const RESOURCE_TINTS := {"comida": Color("9bdc89"), "materiales": Color("d1d8e0"), "varos": Color("ffd06f"), "terrenos": Color("c8a4ee")}
const ACTIONS := {
	"group_select": {"name": "GROUP +", "description": "Tap more units to add or remove them, then finish the group."},
	"move": {"name": "MOVE", "description": "Choose clear ground for this unit."},
	"attack_move": {"name": "ADVANCE", "description": "Move and engage visible enemies in range."},
	"stop": {"name": "STOP", "description": "Cancel this unit's current order."},
	"hold": {"name": "HOLD", "description": "Stay here and attack enemies in range."},
	"gather": {"name": "GATHER", "description": "Choose a resource source for this worker."},
	"plant": {"name": "PLANT FIELD", "description": "Place a renewable food field for this worker."},
	"repair": {"name": "REPAIR", "description": "Choose a damaged building to fix it, or an unfinished one to help."},
	"attack": {"name": "ATTACK", "description": "Choose an enemy unit or building."},
	"steal": {"name": "STEAL", "description": "Choose an enemy worker. The Bicitaxista takes their cargo home and goes back for more."},
	"metro": {"name": "METRO", "description": "Walk to the nearest station and come out at the other one. Traffic can't slow you down there."},
	"research": {"name": "RESEARCH", "description": "Choose an available technology at the registry."},
	"advance": {"name": "AGE UP", "description": "Start the next age at the command post."},
	# Recruits and buildings take their name and plain rule from the canon (see set_action).
	"train_worker": {"name": "", "description": ""},
	"train_melee": {"name": "", "description": ""},
	"train_ranged": {"name": "", "description": ""},
	"train_bicitaxi": {"name": "", "description": ""},
	"train_support": {"name": "", "description": ""},
	"train_armored": {"name": "", "description": ""},
	"train_siege": {"name": "", "description": ""},
	"build_depot": {"name": "", "description": ""},
	"build_housing": {"name": "", "description": ""},
	"build_barracks": {"name": "", "description": ""},
	"build_registry": {"name": "", "description": ""},
	"build_talavera": {"name": "", "description": ""},
	"build_bocina": {"name": "", "description": ""},
	"build_wonder": {"name": "", "description": ""},
	"rally": {"name": "MEET AT", "description": "Choose where new people go. On a resource, new workers start gathering it."},
	"auto_renew": {"name": "REPLANT", "description": "When a field runs out, its worker pays 4 Materials and 2 Varos to plant it again."},
	# Club verbs and street tricks take their words from the canon too; see _command_state.
	"mole": {"name": "", "description": ""},
	"bank": {"name": "", "description": ""},
	"convert": {"name": "", "description": ""},
	"trick": {"name": "", "description": ""},
	"cancel": {"name": "CANCEL", "description": "Leave target mode or choose a paid order to cancel with its shown refund."}
}
# Every order has one place, whatever is selected: what you make on top, what you
# tell people to do below. The keys sit in the same shape on the keyboard.
const SLOTS := {
	"train_worker": 0, "advance": 1, "research": 0,
	"train_melee": 0, "train_ranged": 1, "train_support": 2, "train_bicitaxi": 3, "train_armored": 4, "train_siege": 5,
	"build_depot": 0, "build_housing": 1, "build_barracks": 2, "build_registry": 3, "plant": 4, "build_wonder": 5, "build_talavera": 5, "build_bocina": 5,
	"trick": 2, "mole": 2, "bank": 2, "convert": 3,
	"attack": 0, "attack_move": 1, "steal": 0,
	"move": 6, "rally": 6, "stop": 7, "auto_renew": 7, "hold": 8, "gather": 8, "metro": 9, "repair": 10, "cancel": 11}
const SLOT_COUNT := 12
# On a phone the same twelve places make three rows, with the walking orders by the thumb.
const PHONE_PLACES := [0, 1, 2, 3, 4, 5, 8, 9, 10, 11, 6, 7]
const SLOT_KEYS := ["Q", "W", "E", "R", "T", "Y", "A", "S", "D", "F", "G", "Esc"]
const HOLD_SECONDS := 0.55
# With fingers the street does these: touch where to go, what to gather, whom to fight, what to fix.
const TOUCHED := ["move", "attack", "steal", "gather", "repair", "metro", "group_select"]
const THUMB_ORDER := ["train_worker", "train_melee", "train_ranged", "train_support", "train_bicitaxi", "train_armored", "train_siege",
	"advance", "research", "build_depot", "build_housing", "build_barracks", "build_registry", "plant", "build_wonder", "build_talavera", "build_bocina",
	"trick", "mole", "bank", "convert", "attack_move", "hold", "stop", "rally", "auto_renew", "cancel"]
const LINE := 30.0
const NOTICE_WAIT := 6.0  # how long a message waits for a free spot
const CREW_H := 46.0
const MAP_SIDE := Vector2(92, 86)

var top: Panel
var bottom: Panel
var city_badge: BoxContainer
var choice_card_height := 212.0
var rent_label: Label
var payday_label: Label
var objective_panel: Panel
var objective_wonder := false
var objective_button: Button
var objective_body: VBoxContainer
var objective_title: Label
var objective_alternative: Label
var objective_progress: ProgressBar
var notification_panel: Panel
var notification_label: Label
var notification_age := 0.0
var event_log: Array[String] = []
var event_log_label: Label
var diagnostics: Panel
var diagnostics_label: Label
var sound_mute: Button
var sound_volume: HSlider
var invite_input: LineEdit
var invite_save: Button
var support_copy: Button
var save_button: Button
var resume_button: Button
var export_save_button: Button
var import_save_button: Button
var close_diagnostics: Button
var device_name: DeviceName
var menu_title: Label
var match_grid: GridContainer
var continue_button: Button
var leave_button: Button
var support_toggle: Button
var support_box: VBoxContainer
var match_only: Array[Control] = []
var home_rect := Rect2()
var glass := Vector2.ZERO
var at_home := false
var gold_label: Label
var resource_row: GridContainer
var resource_labels: Dictionary = {}
var age_label: Label
var population_label: Label
var faction_badge: Control
var faction_icon: TextureRect
var age_badge: HBoxContainer
var people_badge: HBoxContainer
var rent_badge: HBoxContainer
var payday_badge: HBoxContainer
var payday_icon: TextureRect
var top_low: HBoxContainer
var short_ids: Array = []
var short_age := 0.0
var age_icon: TextureRect
var timer_label: Label
var pause_button: Button
var restart_button: Button
var menu_button: Button
var restart_scrim: ColorRect
var restart_dialog: Panel
var restart_confirm: Button
var selection_panel: Panel
var selection_portrait: TextureRect
var group_grid: GridContainer
var selection_title: Label
var title_letters := 18
var title_fitted := ""
var selection_hp: ProgressBar
var selection_hp_label: Label
var selection_details: Label
var selection_stats: Label
var command_panel: Panel
var command_help: Label
var command_buttons: Dictionary = {}
var slot_wells: Array[Panel] = []
var held_action := ""
var held_for := 0.0
var hold_used := false
var need_panel: Panel
var worker_call: WorkerCall
var pointing_up := false  # a lesson is talking about the numbers on the top line
var lesson: FirstMatch
var need_column: VBoxContainer
var need_shape := ""
var need_bars: Dictionary = {}
var minimap: Control
var idle_button: Button
## Played with fingers: crew buttons, no keyboard letters.
var hands := false
var crew_row: HBoxContainer
var crew_buttons: Dictionary = {}
var crew_held := ""
var crew_held_for := 0.0
var crew_hold_used := false
var thumbs_dressed := false
var notice_waited := 0.0
var edge_arrow: EdgeArrow
var loupe: Loupe
var paused := false
var idle_count := 0
var last_notification := ""
var notification_tile := Vector2i(-1, -1)
var notification_look: Button
var objective_brief := ""
var choice_grid: GridContainer
var result_tip: Label
var choice_panel: Panel
var choice_title: Label
var choice_list: VBoxContainer
var choice_scroll: ScrollContainer
var ui_scale_choice: Container
var language_choice: Container
var reduced_motion_choice: Button
var art_style_choice: Button
## The player's club, so its own people keep their names on the buttons.
var club := ""
var reduced_effects_choice: Button
var vibration_choice: Button
var user_scale := 1.0
var result_panel: Panel
var result_over_street := false
var result_next: Button
var result_is_act := false
var story_panel: Panel
var story_scrim: ColorRect
var story_art: StoryPicture
var story_page: BoxContainer
var story_side: VBoxContainer
var story_words: VBoxContainer
var result_art: StoryPicture
var result_points: Label
var result_cause := ""
var result_row: BoxContainer
var result_again: Button
var result_share: Button
signal fight_again_requested()
signal share_requested()
var result_page: BoxContainer
var story_title: Label
var story_stamp: Label
var story_quote: Label
var story_who: Label
var story_body: Label
var story_twist: HBoxContainer
var story_icon: TextureRect
var story_headline: Label
var story_plain: Label
var story_button: Button
var result_title: Label
var result_reason: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_build()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_resize_for_viewport)
	_resize_for_viewport()

func _resize_for_viewport() -> void:
	var view := get_viewport().get_visible_rect().size
	# Lay out in physical pixels. Scaling the whole Control shrank the available
	# layout rectangle while enlarged labels continued to use fixed coordinates.
	scale = Vector2.ONE
	glass = view
	var inside := Glass.inside(view)
	position = inside.position
	size = inside.size
	_layout()
	queue_redraw()

## Behind the notch the top line goes on, so its numbers don't float over a strip of city.
func _draw() -> void:
	if position != Vector2.ZERO and top != null and top.is_visible_in_tree():
		draw_rect(Rect2(-position, Vector2(glass.x, position.y + top.size.y)), Color(HudSkin.INK, 0.94))

## Everything the glass shows, in this HUD's own places.
func whole_glass() -> Rect2:
	# Kept from the last resize: a HUD on its way out still lays itself out once.
	return Rect2(-position, glass)

func play_bottom_on_glass() -> float:
	return position.y + play_bottom()

func _desired_scale(view: Vector2) -> float:
	# Fit type to both viewport dimensions so short desktop windows retain the
	# commands and selection details at the player's 100% preference.
	if not _is_stacked(view):
		return user_scale * clampf(minf(view.x / 1440.0, view.y / 900.0), 1.0, 1.6)
	return user_scale * clampf(minf(view.x / 850.0, view.y / 700.0), 1.0, 1.55)

func _is_stacked(view: Vector2) -> bool:
	# Narrow and short windows keep the scrolling touch layout.
	# The text size has no say: bigger words must not hand a laptop the phone's bar.
	return view.x < 1200.0 or view.y < 700.0

func is_compact() -> bool:
	return _is_stacked(size)

func play_bottom() -> float:
	# Where the battlefield ends for camera framing. The bar floats and hides, so
	# this stays put when a selection opens or closes it.
	if thumbs():
		return size.y - CREW_H - 12.0 - (50.0 if size.x < size.y else 0.0)
	return size.y - _bar_height() - 8.0 - _crew_space()

func battlefield_share() -> float:
	# Part of the window that no match HUD panel covers.
	var covered := 0.0
	if thumbs():
		for control in touch_areas():
			if control != objective_panel or not top.get_rect().encloses(objective_panel.get_rect()):
				covered += control.size.x * control.size.y
		return 1.0 - covered / (size.x * size.y)
	for panel: Control in [top, bottom, objective_panel, minimap, crew_row]:
		if panel.is_visible_in_tree():
			covered += panel.size.x * panel.size.y
	return 1.0 - covered / (size.x * size.y)

func _font(label: Control, value: int) -> void:
	label.set_meta("base_font_size", value)
	label.add_theme_font_size_override("font_size", value)

func _refresh_text_scale() -> void:
	var boost := _desired_scale(get_viewport().get_visible_rect().size) / scale.x
	_apply_text_scale(self, boost)
	_apply_text_scale(top, _top_scale() / scale.x)
	objective_button.caption_scale = 0.8 if thumbs() else minf(boost, 1.4)
	objective_button.queue_redraw()
	_apply_text_scale(selection_panel, 0.78 if thumbs() else minf(boost, _selection_line(size.x < 620.0, boost)))
	title_letters = selection_title.get_theme_font_size("font_size")
	title_fitted = ""
	_fit_title()
	_fit_goal()
	_place_idle()

func _apply_text_scale(node: Node, boost: float) -> void:
	if node is Control:
		var control: Control = node
		if control.has_theme_font_size_override("font_size"):
			if not control.has_meta("base_font_size"):
				control.set_meta("base_font_size", control.get_theme_font_size("font_size"))
			control.add_theme_font_size_override("font_size", roundi(float(control.get_meta("base_font_size")) * boost))
	for child in node.get_children():
		_apply_text_scale(child, boost)

func set_ui_scale(value: float) -> void:
	user_scale = clampf(value, 1.0, 1.5)
	if ui_scale_choice != null:
		ui_scale_choice.select([1.0, 1.25, 1.5].find(user_scale))
	_resize_for_viewport()

func _panel(parent: Node, padding: int = 8, stronger: bool = false) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", HudSkin.panel(padding, stronger))
	parent.add_child(p)
	return p

func _label(parent: Node, value: String = "", size: int = 14, color: Color = HudSkin.TEXT) -> Label:
	var l := Label.new()
	l.text = value
	HudSkin.label(l, size, color)
	parent.add_child(l)
	return l

func _button(parent: Node, value: String) -> Button:
	var b := Button.new()
	b.text = value
	HudSkin.apply_button(b)
	parent.add_child(b)
	return b

func _picture(texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.texture = texture
	return icon

## A picture and its number. The words are in the tooltip, or one tap away on a phone.
func _chip(parent: Node, texture: Texture2D, font_size: int) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 4)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(chip)
	chip.add_child(_picture(texture))
	var number := _label(chip, "", font_size)
	number.add_theme_font_override("font", HudSkin.SIGN)
	number.mouse_filter = Control.MOUSE_FILTER_PASS
	_explains(chip)
	return chip

func _explains(control: Control) -> void:
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not control.tooltip_text.is_empty() and not (hands and control.get_parent() == resource_row):
			show_notice(tr(control.tooltip_text)))

func _icon_button(parent: Node, glyph: String, caption: String) -> Button:
	var b := CommandButton.new()
	b.glyph = glyph
	b.caption = caption
	b.custom_minimum_size = Vector2(68, 56)
	parent.add_child(b)
	return b

func set_play_state(is_paused: bool) -> void:
	(pause_button as CommandButton).glyph = "resume" if is_paused else "pause"

func set_menu_alert(alert: bool) -> void:
	(menu_button as CommandButton).glyph = "alert" if alert else "menu"

func set_objective_caption(wonder: bool) -> void:
	objective_wonder = wonder
	var words := objective_brief if not objective_brief.is_empty() else "WONDER" if wonder else "OBJECTIVES"
	if (objective_button as CommandButton).caption != words:
		(objective_button as CommandButton).caption = words
		_fit_goal()

func _build() -> void:
	top = _panel(self, 5, true)
	var top_row := HBoxContainer.new()
	top_row.name = "TopRow"
	top.add_child(top_row)
	top_low = HBoxContainer.new()
	top_low.add_theme_constant_override("separation", 10)
	top.add_child(top_low)
	faction_icon = _picture(HudSkin.CRESTS.regios)
	faction_badge = faction_icon
	faction_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_explains(faction_badge)
	top_row.add_child(faction_badge)
	resource_row = GridContainer.new()
	resource_row.columns = 4
	top_row.add_child(resource_row)
	for id: String in RESOURCE_TINTS:
		resource_labels[id] = _chip(resource_row, HudSkin.GOODS[id], 18).get_child(1)
		resource_labels[id].get_parent().gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				hands_requested.emit())
	gold_label = resource_labels["varos"]
	people_badge = _chip(top_row, HudSkin.ICONS.people, 18)
	population_label = people_badge.get_child(1)
	age_badge = _chip(top_row, null, 18)
	age_icon = age_badge.get_child(0)
	age_label = age_badge.get_child(1)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)
	# What the city is about to do sits beside the clock.
	city_badge = BoxContainer.new()
	city_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(city_badge)
	rent_badge = _chip(city_badge, HudSkin.ICONS.rent, 16)
	rent_label = rent_badge.get_child(1)
	payday_badge = _chip(city_badge, HudSkin.ICONS.payday, 16)
	payday_icon = payday_badge.get_child(0)
	payday_label = payday_badge.get_child(1)
	city_badge.hide()
	var clock := _chip(top_row, HudSkin.ICONS.time, 18)
	clock.tooltip_text = "Match time"
	timer_label = clock.get_child(1)
	timer_label.text = "00:00"
	pause_button = _icon_button(top_row, "pause", "")
	pause_button.tooltip_text = "Pause / resume • Space"
	pause_button.pressed.connect(func() -> void: pause_requested.emit())
	menu_button = _icon_button(top_row, "menu", "")
	menu_button.tooltip_text = "Settings, new match and main menu"
	menu_button.pressed.connect(func() -> void: menu_requested.emit())

	idle_button = _button(self, "")
	idle_button.tooltip_text = "Select the next idle worker • period key"
	idle_button.focus_mode = Control.FOCUS_NONE
	idle_button.pressed.connect(func() -> void: idle_requested.emit())
	idle_button.hide()

	crew_row = HBoxContainer.new()
	crew_row.add_theme_constant_override("separation", 4)
	crew_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crew_row.hide()
	add_child(crew_row)
	for entry in [["workers", "gather"], ["fighters", "attack"], ["all", "people"], ["one", "meet"], ["two", "meet"], ["clear", "cancel"]]:
		var b := CommandButton.new()
		b.glyph = entry[1]
		b.touch = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_down.connect(_crew_down.bind(entry[0]))
		b.button_up.connect(_crew_up)
		b.pressed.connect(func() -> void:
			if not crew_hold_used:
				crew_requested.emit(entry[0], false))
		crew_row.add_child(b)
		crew_buttons[entry[0]] = b

	edge_arrow = EdgeArrow.new()
	edge_arrow.pressed.connect(func() -> void: look_requested.emit(notification_tile))
	add_child(edge_arrow)

	worker_call = WorkerCall.new()
	add_child(worker_call)
	lesson = FirstMatch.new()
	add_child(lesson)
	choice_panel = _panel(self, 12, true)
	choice_panel.z_index = 25
	choice_title = _label(choice_panel, "CHOOSE", 17, HudSkin.GOLD)
	choice_scroll = ScrollContainer.new()
	choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	choice_panel.add_child(choice_scroll)
	var choice_column := VBoxContainer.new()
	choice_column.add_theme_constant_override("separation", 8)
	choice_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_scroll.add_child(choice_column)
	choice_grid = GridContainer.new()
	choice_grid.add_theme_constant_override("h_separation", 8)
	choice_grid.add_theme_constant_override("v_separation", 8)
	choice_column.add_child(choice_grid)
	choice_list = VBoxContainer.new()
	choice_list.add_theme_constant_override("separation", 6)
	choice_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_column.add_child(choice_list)
	choice_panel.hide()

	bottom = _panel(self, 7, true)
	selection_panel = _panel(bottom, 7)
	selection_portrait = TextureRect.new()
	selection_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selection_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	selection_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	selection_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_panel.add_child(selection_portrait)
	group_grid = GridContainer.new()
	group_grid.columns = 3
	group_grid.add_theme_constant_override("h_separation", 2)
	group_grid.add_theme_constant_override("v_separation", 2)
	selection_panel.add_child(group_grid)
	group_grid.hide()
	selection_title = _label(selection_panel, "NO SELECTION", 18, HudSkin.GOLD)
	selection_title.add_theme_font_override("font", HudSkin.SIGN)
	selection_hp = ProgressBar.new()
	selection_hp.show_percentage = false
	selection_hp.add_theme_stylebox_override("background", HudSkin.bar(HudSkin.INK))
	selection_hp.add_theme_stylebox_override("fill", HudSkin.bar(HudSkin.GREEN))
	selection_panel.add_child(selection_hp)
	selection_hp_label = _label(selection_panel, "", 16)
	selection_hp_label.add_theme_font_override("font", HudSkin.SIGN)
	selection_details = _label(selection_panel, "", 16, HudSkin.MUTED)
	selection_stats = _label(selection_panel, "", 16, HudSkin.TEXT)

	command_panel = _panel(bottom, 0)
	command_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	for index in SLOT_COUNT:
		var well := _panel(command_panel, 0)
		well.add_theme_stylebox_override("panel", HudSkin.bar(HudSkin.INK))
		well.modulate.a = 0.35
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_wells.append(well)
	for action: String in ACTIONS:
		var b := CommandButton.new()
		b.glyph = action
		b.caption = _canon_of(action).get("name", ACTIONS[action].name)
		b.slotted = SLOTS.has(action)
		b.key_hint = SLOT_KEYS[SLOTS[action]] if SLOTS.has(action) else ""
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_press.bind(action))
		b.gui_input.connect(_slot_input.bind(action))
		# Grouping is about who is selected, so it sits with the selection.
		(command_panel if SLOTS.has(action) else selection_panel).add_child(b)
		command_buttons[action] = b
	_build_needs()

	objective_panel = _panel(self, 6)
	var objectives := VBoxContainer.new()
	objectives.add_theme_constant_override("separation", 4)
	objective_panel.add_child(objectives)
	objective_button = _icon_button(objectives, "objective", "OBJECTIVES")
	objective_button.tooltip_text = "Show or hide match objectives"
	objective_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	objective_button.pressed.connect(func() -> void:
		objective_body.visible = not objective_body.visible
		_layout())
	objective_body = VBoxContainer.new()
	objective_body.add_theme_constant_override("separation", 3)
	objectives.add_child(objective_body)
	objective_title = _label(objective_body, "Capture La Roma", 16)
	objective_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_title.custom_minimum_size.y = 40
	objective_alternative = _label(objective_body, "or destroy enemy command post", 14, HudSkin.MUTED)
	objective_alternative.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_progress = ProgressBar.new()
	objective_progress.max_value = 600
	objective_progress.show_percentage = false
	objective_progress.custom_minimum_size.y = 10
	objective_progress.add_theme_stylebox_override("background", HudSkin.bar(HudSkin.INK))
	objective_progress.add_theme_stylebox_override("fill", HudSkin.bar(HudSkin.GOLD))
	objective_body.add_child(objective_progress)

	minimap = MinimapPanel.new()
	minimap.navigate.connect(func(tile: Vector2i) -> void: navigate.emit(tile))
	self.add_child(minimap)
	notification_panel = _panel(self, 7)
	notification_label = _label(notification_panel, "", 16, HudSkin.TEXT)
	notification_look = _button(notification_panel, "LOOK")
	notification_look.tooltip_text = "Move the camera there"
	notification_look.pressed.connect(func() -> void: look_requested.emit(notification_tile))
	notification_look.hide()
	# The one place for messages: news first, then what the game is waiting for you to click.
	command_help = _label(notification_panel, "", 16, HudSkin.GOLD)
	command_help.name = "Help"
	notification_panel.hide()

	_build_settings()
	diagnostics.hide()

	result_panel = _panel(self, 16, true)
	result_panel.z_index = 15
	var result_column := VBoxContainer.new()
	result_column.add_theme_constant_override("separation", 10)
	result_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_page = BoxContainer.new()
	result_page.vertical = true
	result_page.add_theme_constant_override("separation", 12)
	result_panel.add_child(result_page)
	result_page.minimum_size_changed.connect(func() -> void:
		if result_panel.visible and (result_points.visible or result_again.visible):
			_layout_dialogs.call_deferred())
	result_art = StoryPicture.new()
	result_page.add_child(result_art)
	result_page.add_child(result_column)
	result_title = _label(result_column, "VICTORY", 28, HudSkin.GOLD)
	result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_reason = _label(result_column, "", 18)
	result_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_tip = _label(result_column, "", 16, HudSkin.GOLD)
	result_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_next = _button(result_column, "NEXT ACT")
	HudSkin.set_kind(result_next, "go")
	result_next.custom_minimum_size.y = 44
	result_next.pressed.connect(func() -> void: next_act_requested.emit())
	result_next.hide()
	result_points = _label(result_column, "", 18, HudSkin.GOLD)
	result_points.name = "Points"
	result_points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_points.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	result_points.hide()
	result_row = BoxContainer.new()
	result_row.add_theme_constant_override("separation", 8)
	result_column.add_child(result_row)
	result_again = _button(result_row, "Try it again")
	result_again.pressed.connect(func() -> void: fight_again_requested.emit())
	result_share = _button(result_row, "Challenge a friend")
	HudSkin.set_kind(result_share, "go")
	result_share.pressed.connect(func() -> void: share_requested.emit())
	var new_match := _button(result_row, "Choose a new match")
	for button: Button in [result_again, result_share, new_match]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_again.hide()
	result_share.hide()
	new_match.pressed.connect(func() -> void: new_match_requested.emit())
	result_panel.hide()
	_build_story()

	restart_scrim = ColorRect.new()
	restart_scrim.color = Color(0, 0, 0, 0.65)
	restart_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	restart_scrim.z_index = 30
	add_child(restart_scrim)
	restart_dialog = _panel(restart_scrim, 12, true)
	_label(restart_dialog, "RESET MATCH?", 19, HudSkin.GOLD).position = Vector2(14, 10)
	var warning := _label(restart_dialog, "Start over with the same faction?\nCurrent match progress will be lost.", 14)
	warning.position = Vector2(14, 42)
	warning.size = Vector2(340, 50)
	var cancel_reset := _button(restart_dialog, "CANCEL")
	cancel_reset.position = Vector2(14, 99)
	cancel_reset.size = Vector2(120, 36)
	cancel_reset.pressed.connect(cancel_restart)
	restart_confirm = _button(restart_dialog, "RESET MATCH")
	HudSkin.set_kind(restart_confirm, "danger")
	restart_confirm.position = Vector2(142, 99)
	restart_confirm.size = Vector2(150, 36)
	restart_confirm.pressed.connect(func() -> void:
		restart_scrim.hide()
		restart_requested.emit())
	restart_scrim.hide()

func top_row_node() -> HBoxContainer:
	return top.get_node("TopRow")

func cancel_restart() -> void:
	restart_scrim.hide()

func _top_scale() -> float:
	if thumbs():
		return minf(0.78 * size.x / 390.0, 0.92) if size.x < 620.0 else 0.84
	# The top bar is one line (two on a phone): it grows until it fills the width.
	# Bigger text counts half here, because its numbers are large already.
	return minf(_desired_scale(size) * (1.0 + user_scale) * 0.5 / user_scale, size.x / (390.0 if size.x < 620.0 else 1000.0))

func _slot_height() -> float:
	# A normal window keeps almost four fifths of its height for the city. Bigger
	# text takes a little more, never a phone's share.
	var rows := 3.0 if size.x < 620.0 else 2.0
	var k := _desired_scale(size)
	if size.x < 620.0:
		return 52.0
	var room := size.y * 0.3 if is_compact() else size.y * (0.215 + 0.06 * (user_scale - 1.0)) - _top_row_height() - 6.0
	return clampf((room - 16.0) / rows, 44.0, 64.0 * k)

func _bar_height() -> float:
	if size.x < 620.0:
		return 3.0 * _slot_height() + 8.0 + 72.0 + 18.0
	return 2.0 * _slot_height() + 4.0 + 12.0

func _layout() -> void:
	if top == null:
		return
	_layout_top()
	_layout_field()
	_layout_bar()
	_layout_dialogs()
	_dress_thumbs(thumbs())
	_refresh_text_scale()
	_settle_top()
	_settle_top.call_deferred()

## A row never shrinks below its words, so it takes its size once they have theirs.
func _settle_top() -> void:
	if thumbs():
		_layout_thumbs()
		return
	top_row_node().size = Vector2(size.x - 16.0, _top_row_height() - 4.0)
	top_low.size = Vector2(size.x - 16.0, 30.0 * _top_scale())

func _top_row_height() -> float:
	return maxf(48.0 if is_compact() else 40.0, 40.0 * _top_scale())

func _layout_top() -> void:
	var w := size.x
	var k := _top_scale()
	var narrow := w < 620.0
	var row_h := _top_row_height()
	var row := top_row_node()
	top.position = Vector2.ZERO
	top.size = Vector2(w, row_h + (34.0 * k if narrow else 0.0))
	row.position = Vector2(8, 2)
	top_low.visible = narrow
	top_low.position = Vector2(8, row_h)
	var home: Node = top_low if narrow else row
	if resource_row.get_parent() != home:
		resource_row.reparent(home, false)
		people_badge.reparent(home, false)
		if not narrow:
			row.move_child(resource_row, 1)
			row.move_child(people_badge, 2)
	row.add_theme_constant_override("separation", roundi((8.0 if narrow else 16.0) * k))
	resource_row.add_theme_constant_override("h_separation", roundi((12.0 if narrow else 16.0) * k))
	resource_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	city_badge.vertical = narrow
	city_badge.add_theme_constant_override("separation", 0 if narrow else roundi(14.0 * k))
	faction_icon.custom_minimum_size = Vector2(32, 34) * k
	for id in resource_labels:
		_picture_size(resource_labels[id], 28.0 * k)
	_picture_size(population_label, 22.0 * k)
	_picture_size(age_label, 34.0 * k)
	_picture_size(timer_label, 20.0 * k)
	_picture_size(rent_label, (17.0 if narrow else 22.0) * k)
	_picture_size(payday_label, (17.0 if narrow else 22.0) * k)
	_font(rent_label, 14 if narrow else 16)
	_font(payday_label, 14 if narrow else 16)
	for button: Button in [pause_button, menu_button]:
		button.custom_minimum_size = Vector2(maxf(44.0, 44.0 * k), 40.0 if is_compact() else 34.0 * maxf(1.0, k))
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _picture_size(number: Label, side: float) -> void:
	(number.get_parent().get_child(0) as Control).custom_minimum_size = Vector2(side, side)

func _layout_field() -> void:
	# What floats over the city: goal on the left, map on the right, one message in the middle.
	var w := size.x
	var k := _desired_scale(size)
	var compact := is_compact()
	var narrow := w < 620.0
	var gap := 8.0
	var y := top.size.y + gap
	var map_size := Vector2(112, 105) * (1.0 if narrow else clampf(k / user_scale, 1.0, 1.4)) if compact else Vector2(184, 150) * k / user_scale
	minimap.position = Vector2(w - map_size.x - gap, y)
	minimap.size = map_size
	if not objective_panel.has_meta("initially_collapsed"):
		objective_body.hide()
		objective_panel.set_meta("initially_collapsed", true)
	var open := objective_body.visible
	# Closed, it is only a button: no empty board behind it.
	objective_panel.add_theme_stylebox_override("panel", HudSkin.panel(6) if open else StyleBoxEmpty.new())
	var button_h := maxf(44.0, 34.0 * k) if compact else 34.0 * k
	objective_button.custom_minimum_size = Vector2(0, button_h)
	objective_button.size_flags_horizontal = Control.SIZE_FILL
	var pad := 6.0 if open else 0.0
	objective_panel.position = Vector2(gap, y)
	var goal_w := minf(330.0 * k, w - map_size.x - 3.0 * gap)
	objective_panel.size = Vector2(goal_w, button_h + 2.0 * pad + (106.0 * k if open else 0.0))
	var objective_content: VBoxContainer = objective_panel.get_child(0)
	objective_content.position = Vector2(pad, pad)
	objective_content.size = objective_panel.size - Vector2(pad, pad) * 2.0
	set_objective_caption(objective_wonder)
	_font(idle_button, 14)
	if narrow:
		_place_notice(Vector2(gap, minimap.position.y + map_size.y + gap), Vector2(w - 2.0 * gap, 60.0 * minf(k, 1.3)))
	else:
		var notice_w := minf(560.0 * k, w - 2.0 * (maxf(goal_w, map_size.x) + 2.0 * gap))
		var notice_y := y
		if notice_w < 300.0 * k:
			# No room in the middle: under the goal instead.
			notice_w = w - map_size.x - 3.0 * gap
			notice_y = objective_panel.position.y + objective_panel.size.y + gap
			_place_notice(Vector2(gap, notice_y), Vector2(notice_w, 56.0 * k))
		else:
			_place_notice(Vector2((w - notice_w) * 0.5, notice_y), Vector2(notice_w, 56.0 * k))
	_font(notification_label, 14)
	_font(command_help, 14)
	_refresh_idle()

## Closed, the goal is as wide as its words and no wider.
func _fit_goal() -> void:
	if thumbs():
		_place_goal()
		return
	if objective_body.visible:
		return
	var button: CommandButton = objective_button
	var limit := minf(330.0 * _desired_scale(size), size.x - minimap.size.x - 24.0)
	# Digits count as the widest one, so a countdown doesn't make it tremble.
	var words := ""
	for letter in tr(button.caption).to_upper():
		words += "0" if letter.is_valid_int() else letter
	var side := minf((objective_button.custom_minimum_size.y - HudSkin.LIP) * 0.62, 26.0)
	var wanted := side + 34.0 + HudSkin.SIGN.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(14.0 * button.caption_scale)).x
	# A one-line button has to stay a one-line shape.
	objective_panel.size.x = minf(limit, maxf(wanted, objective_button.custom_minimum_size.y * 3.6))
	objective_panel.get_child(0).size.x = objective_panel.size.x

func _place_idle() -> void:
	if thumbs():
		return
	# As wide as its words, and measured from the edge it must not cross.
	var height := maxf(34.0 * _desired_scale(size), 44.0) if is_compact() else 34.0 * _desired_scale(size)
	var wanted := idle_button.get_combined_minimum_size()
	if size.x < 620.0:
		idle_button.size = Vector2(wanted.x, 44.0)
		idle_button.position = objective_panel.position + Vector2(0, objective_panel.size.y + 8.0)
	else:
		idle_button.size = Vector2(maxf(minimap.size.x, wanted.x), height)
		idle_button.position = Vector2(size.x - 8.0 - idle_button.size.x, minimap.position.y + minimap.size.y + 8.0)

func _place_notice(at: Vector2, area: Vector2) -> void:
	if thumbs():
		return
	notification_panel.position = at
	notification_panel.size = area
	notification_look.visible = notification_age > 0.0 and notification_tile.x >= 0
	var look_w := 92.0 if notification_look.visible else 0.0
	notification_look.position = Vector2(area.x - look_w - 5.0, 5.0)
	notification_look.size = Vector2(look_w, area.y - 10.0)
	notification_label.position = Vector2(12, 5)
	notification_label.size = Vector2(area.x - look_w - 24.0, area.y - 10.0)
	notification_label.clip_text = true
	notification_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notification_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	command_help.position = Vector2(12, 5)
	command_help.size = Vector2(area.x - 24.0, area.y - 10.0)
	command_help.clip_text = true
	command_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	command_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Say what the game is waiting for, for as long as it waits.
func set_prompt(text: String) -> void:
	command_help.text = text
	_refresh_notice()

func _refresh_notice() -> void:
	var news := notification_age > 0.0
	notification_label.visible = news
	notification_look.visible = news and notification_tile.x >= 0 and not thumbs()
	command_help.visible = not news and not command_help.text.is_empty()
	notification_panel.visible = news or command_help.visible

## From the home screen the same settings open beside the navigation, without the match-only actions.
## The match HUD is hidden there, so the panel moves to `host` until the match starts.
func set_home(value: bool, host: Node) -> void:
	at_home = value
	var wanted: Node = host if value else self
	if diagnostics.get_parent() != wanted:
		diagnostics.reparent(wanted, false)
	for control in match_only:
		control.visible = not value
	device_name.visible = value and device_name.tabla != null
	if hands and is_inside_tree():
		_layout()
	_layout_dialogs()

func _layout_dialogs() -> void:
	var w := size.x
	var h := size.y
	var text_scale := _desired_scale(size)
	diagnostics.size = Vector2(minf(680.0 * maxf(1.0, text_scale), w - 24.0), minf(720.0 * maxf(1.0, text_scale), h - 24.0))
	diagnostics.position = (size - diagnostics.size) * 0.5
	if at_home and home_rect.has_area():
		diagnostics.size = home_rect.size
		diagnostics.position = home_rect.position
	_apply_text_scale(diagnostics, text_scale / scale.x)
	var diag_scroll: ScrollContainer = diagnostics.get_child(0)
	var diag_content: VBoxContainer = diag_scroll.get_child(0)
	# Width comes from the panel: measuring the scroll box would never let it shrink again.
	var inside := diagnostics.size.x - (54.0 if diag_scroll.get_v_scroll_bar().visible else 36.0)
	diag_content.custom_minimum_size.x = inside
	# The choices need the width their bigger letters ask for.
	var wider := minf(maxf(1.0, text_scale / scale.x), inside / 340.0)
	ui_scale_choice.custom_minimum_size.x = 168.0 * wider
	language_choice.custom_minimum_size.x = 212.0 * wider
	ui_scale_choice.card_width = 34.0
	language_choice.card_width = 60.0
	diag_content.position = Vector2.ZERO
	diag_content.size.x = inside
	diag_scroll.position = Vector2(18, 22)
	diag_scroll.size = diagnostics.size - Vector2(30, 34)
	match_grid.columns = 4 if diagnostics.size.x > 520.0 * maxf(1.0, text_scale) else 2
	restart_scrim.position = whole_glass().position
	restart_scrim.size = whole_glass().size
	restart_dialog.size = Vector2(minf(560.0, w - 24.0), 210.0 if text_scale > 1.3 else 148.0)
	restart_dialog.position = position + (size - restart_dialog.size) * 0.5
	var reset_title: Label = restart_dialog.get_child(0)
	var reset_warning: Label = restart_dialog.get_child(1)
	var reset_cancel: Button = restart_dialog.get_child(2)
	reset_title.position = Vector2(14, 10)
	reset_title.size = Vector2(restart_dialog.size.x - 28, 46 if text_scale > 1.3 else 28)
	reset_warning.position = Vector2(14, 56 if text_scale > 1.3 else 42)
	reset_warning.size = Vector2(restart_dialog.size.x - 28, 84 if text_scale > 1.3 else 50)
	reset_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_cancel.position = Vector2(14, restart_dialog.size.y - 58 if text_scale > 1.3 else 99)
	reset_cancel.size = Vector2(minf(190.0, (restart_dialog.size.x - 42.0) * 0.45), 48 if text_scale > 1.3 else 36)
	restart_confirm.position = Vector2(reset_cancel.position.x + reset_cancel.size.x + 8, reset_cancel.position.y)
	restart_confirm.size = Vector2(restart_dialog.size.x - restart_confirm.position.x - 14, reset_cancel.size.y)
	var cards := choice_grid.get_child_count()
	var card_w := 156.0 * text_scale
	choice_grid.columns = maxi(1, mini(cards, int((w - 60.0) / (card_w + 8.0))))
	choice_grid.visible = cards > 0
	var card_rows := ceili(float(cards) / float(choice_grid.columns))
	choice_panel.size = Vector2(minf(620.0, w - 24.0), minf(500.0, h - 90.0)) if cards == 0 else Vector2(
		minf(w - 24.0, maxf(360.0, float(choice_grid.columns) * (card_w + 8.0) + 34.0)), minf(h - 24.0, float(card_rows) * (choice_card_height * text_scale + 8.0) + 134.0))
	choice_panel.position = (size - choice_panel.size) * 0.5
	choice_title.position = Vector2(12, 8)
	choice_title.size = Vector2(choice_panel.size.x - 24, 46)
	choice_scroll.position = Vector2(12, 59)
	choice_scroll.size = Vector2(choice_panel.size.x - 24, choice_panel.size.y - 71)
	var short := h < 560.0
	# On a phone held sideways the picture goes beside the words; anywhere else, above them.
	var beside := short and w >= 700.0 and story_art.is_pixel()
	story_panel.size = Vector2(minf(840.0 if beside else 680.0, w - 24.0), minf(h - 24.0, (720.0 if story_art.is_pixel() else 620.0) * maxf(1.0, text_scale)))
	story_panel.position = (size - story_panel.size) * 0.5
	var story_scroll: ScrollContainer = story_panel.get_child(0)
	story_scroll.position = Vector2(16, 16)
	story_scroll.size = story_panel.size - Vector2(32, 88)
	story_page.vertical = not beside
	# The rule goes under the picture there, so it is read without scrolling.
	var rule_home := story_side if beside else story_words
	if story_twist.get_parent() != rule_home:
		story_twist.reparent(rule_home, false)
	story_side.visible = beside or not short
	story_icon.visible = not beside
	story_art.visible = not story_art.frames.is_empty() and (beside or not short)
	story_art.custom_minimum_size = story_art.fit(320.0 if beside else story_scroll.size.x, h * 0.36)
	story_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	story_scrim.position = whole_glass().position
	story_scrim.size = whole_glass().size
	story_button.position = Vector2(16, story_panel.size.y - 62)
	story_button.size = Vector2(story_panel.size.x - 32, 48)
	var act_height := 430.0 if w < 600.0 or text_scale > 1.3 else 310.0
	beside = short and w >= 700.0 and result_art.is_pixel()
	result_page.vertical = not beside
	result_panel.size.x = minf(820.0 if beside else 680.0 if result_art.is_pixel() else 650.0, w - 24.0)
	result_art.visible = result_is_act and result_art.is_pixel() and (beside or not short)
	result_art.custom_minimum_size = result_art.fit(320.0 if beside else result_panel.size.x - 30.0, h * 0.36)
	result_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if result_art.visible and not beside:
		act_height += result_art.custom_minimum_size.y - 50.0
	result_panel.size.y = minf(h - 24.0, act_height) if result_is_act else 340.0 if text_scale > 1.3 else 265.0
	result_panel.position = (size - result_panel.size) * 0.5
	if not result_is_act:
		# A phone held upright stacks its buttons; the points get their own line.
		result_row.vertical = w < 600.0 and result_again.visible
	if result_over_street:
		if short and w >= 700.0 and text_scale <= 1.3:
			result_panel.size.y = 222.0  # a phone on its side: leave room for the people
		result_panel.position.y = 12.0
	result_page.position = Vector2(15, 15)
	if not result_is_act and (result_points.visible or result_again.visible):
		# With its points the card is as tall as its words.
		result_page.size.x = result_panel.size.x - 30.0
		result_panel.size.y = minf(result_page.get_combined_minimum_size().y + 30.0, h - 24.0)
		if not result_over_street:
			result_panel.position.y = (h - result_panel.size.y) * 0.5
	result_page.size = result_panel.size - Vector2(30, 30)

func _layout_bar() -> void:
	var w := size.x
	var k := _desired_scale(size)
	var narrow := w < 620.0
	var pad := 6.0
	var gap := 4.0
	var columns := 4 if narrow else 6
	var item_h := _slot_height()
	var bar_h := _bar_height()
	var select := Vector2(w - 12.0 - pad * 2.0, 72.0)
	var item := Vector2((select.x - gap * 3.0) / 4.0, item_h)
	if not narrow:
		select = Vector2(minf(272.0 * k, w * 0.25), bar_h - pad * 2.0)
		item.x = minf(minf(108.0 * k, item_h * 1.85), (w - 12.0 - pad * 3.0 - select.x + gap) / 6.0 - gap)
	var grid := Vector2(float(columns) * (item.x + gap) - gap, bar_h - pad * 2.0)
	# The bar is the same size for everyone, so no order ever moves.
	bottom.size = Vector2(w - 12.0 if narrow else pad * 3.0 + select.x + grid.x, bar_h)
	# From the corner: what a selection doesn't use on the right stays city.
	bottom.position = Vector2(6.0, size.y - bar_h - 6.0 - _crew_space())
	selection_panel.position = Vector2(pad, pad)
	selection_panel.size = select
	command_panel.position = Vector2(pad, pad * 2.0 + select.y) if narrow else Vector2(pad * 2.0 + select.x, pad)
	command_panel.size = grid if not narrow else Vector2(select.x, 3.0 * item_h + 2.0 * gap)
	for index in SLOT_COUNT:
		var place: int = PHONE_PLACES[index] if narrow else index
		slot_wells[index].position = Vector2(float(place % columns) * (item.x + gap), float(place / columns) * (item_h + gap))
		slot_wells[index].size = item
	for action: String in SLOTS:
		var button: CommandButton = command_buttons[action]
		button.custom_minimum_size = Vector2.ZERO
		button.position = slot_wells[SLOTS[action]].position
		button.size = item
		button.caption_scale = clampf(minf(item.x / 100.0, item_h / 62.0) * (1.0 + (user_scale - 1.0) * 0.4), 0.85, 1.6)
		button.touch = narrow or hands
		button.queue_redraw()
	_font(selection_title, 18)
	_font(selection_hp_label, 13)
	_font(selection_details, 14)
	_font(selection_stats, 13)
	_refresh_wells()
	_layout_selection(narrow, k)

func _refresh_wells() -> void:
	for well in slot_wells:
		well.show()
	for action: String in SLOTS:
		if command_buttons[action].visible:
			slot_wells[SLOTS[action]].hide()
	_trim_bar()

## The bar ends at the last order in use. Orders keep their places.
func _trim_bar() -> void:
	var narrow := size.x < 620.0
	var used := 0.0
	for action: String in SLOTS:
		if command_buttons[action].visible:
			used = maxf(used, slot_wells[SLOTS[action]].position.x + slot_wells[SLOTS[action]].size.x)
	command_panel.visible = used > 0.0
	var height := _bar_height()
	if narrow:
		if used <= 0.0:
			height = selection_panel.size.y + 12.0
	else:
		# With no orders beside them, the words get more room.
		selection_panel.size.x = command_panel.position.x - 12.0 + (0.0 if used > 0.0 else minf(110.0 * _desired_scale(size), size.x * 0.12))
		bottom.size.x = selection_panel.size.x + 12.0 + (used + 6.0 if used > 0.0 else 0.0)
		for well in slot_wells:
			if well.position.x >= used:
				well.hide()
	bottom.size.y = height
	bottom.position.y = size.y - height - 6.0 - _crew_space()
	_place_crews()

func set_hands(value: bool) -> void:
	if hands == value:
		return
	hands = value
	_layout()

## Everybody one tap away. Counts say who is left; crews show once there is somebody to save.
func set_crews(counts: Dictionary, picked: int, something: bool) -> void:
	for which: String in crew_buttons:
		var b: CommandButton = crew_buttons[which]
		var many := int(counts.get(which, 0))
		match which:
			"workers": b.caption = "Workers"
			"fighters": b.caption = "Fighters"
			"all": b.caption = "All"
			"clear": b.caption = "Clear"
			"one": b.caption = "Crew 1" if many > 0 else "Save +"
			"two": b.caption = "Crew 2" if many > 0 else "Save +"
		b.tally = many
		b.visible = something if which == "clear" else many > 0 or picked > 1 if which in ["one", "two"] else true
		if which == "two" and int(counts.get("one", 0)) == 0:
			b.hide()
		b.disabled = which in ["workers", "fighters", "all"] and many == 0
		b.set("locked", b.disabled)
		b.queue_redraw()
	_place_crews()

func _place_crews() -> void:
	crew_row.visible = hands and not at_home
	if not crew_row.visible:
		return
	if thumbs():
		var wide := size.x > size.y
		var b_w := 54.0 if wide else floorf((size.x - 12.0 - 20.0) / 6.0)
		for b: Control in crew_row.get_children():
			b.custom_minimum_size = Vector2(b_w, CREW_H)
			b.caption_scale = 0.75
		crew_row.size = Vector2(b_w * 6.0 + 20.0, CREW_H)
		crew_row.position = Vector2(6.0, size.y - CREW_H - 4.0)
		return
	# Six places, always the same ones, on the bottom edge: a button never moves under a thumb.
	var side := floorf(minf(68.0, (size.x - 12.0 - 20.0) / 6.0))
	for b: Control in crew_row.get_children():
		b.custom_minimum_size = Vector2(side, 48)
		b.caption_scale = 0.8
	crew_row.size = Vector2(side * 6.0 + 20.0, 48)
	crew_row.position = Vector2(6.0, size.y - 52.0)

func _crew_down(which: String) -> void:
	crew_held = which
	crew_held_for = 0.0
	crew_hold_used = false

func _crew_up() -> void:
	crew_held = ""
	for b: CommandButton in crew_buttons.values():
		b.held = 0.0

## A phone in two hands: its own screen, so the computer's never moves.
func thumbs() -> bool:
	return hands and not at_home and is_compact()

## What stops a finger from reaching the street. The gaps between buttons are street.
func touch_areas() -> Array[Control]:
	var areas: Array[Control] = [top, objective_panel, minimap, idle_button, edge_arrow]
	if bottom.visible:
		areas.append(selection_panel)
		for b: Control in command_buttons.values():
			areas.append(b)
	for b: Control in crew_buttons.values():
		areas.append(b)
	areas.append_array([worker_call, lesson])
	return areas.filter(func(c: Control) -> bool: return c.is_visible_in_tree())

func _dress_thumbs(on: bool) -> void:
	if on:
		_layout_thumbs()
	if thumbs_dressed == on:
		return
	thumbs_dressed = on
	var row := top_row_node()
	var clock: Control = timer_label.get_parent()
	faction_icon.visible = not on
	age_badge.visible = true
	pause_button.visible = true
	if not on and city_badge.get_parent() != row:
		city_badge.reparent(row, false)
		row.move_child(city_badge, clock.get_index())
	var clear := StyleBoxEmpty.new()
	bottom.add_theme_stylebox_override("panel", clear if on else HudSkin.panel(7, true))
	for panel: Control in [bottom, notification_panel]:
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	command_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	idle_button.icon = null
	if on:
		HudSkin.set_icon(idle_button, "idle", 18)
	else:
		edge_arrow.hide()
	idle_count = -1 if idle_count == 0 else idle_count
	set_idle(maxi(idle_count, 0))
	if on:
		_layout_thumbs()

func _layout_thumbs() -> void:
	var narrow := size.x < size.y
	var row := top_row_node()
	var clock: Control = timer_label.get_parent()
	# One line: what you have, the goal, the clock, the menu. An upright phone pauses from the menu.
	if resource_row.get_parent() != row:
		resource_row.reparent(row, false)
		people_badge.reparent(row, false)
		row.move_child(resource_row, 1)
		row.move_child(people_badge, 2)
	var city_home: Node = top_low if narrow else row
	if city_badge.get_parent() != city_home:
		city_badge.reparent(city_home, false)
		if not narrow:
			row.move_child(city_badge, clock.get_index())
	city_badge.vertical = false
	city_badge.add_theme_constant_override("separation", 14)
	age_badge.visible = not narrow
	pause_button.visible = not narrow
	row.add_theme_constant_override("separation", 6 if narrow else 9)
	resource_row.add_theme_constant_override("h_separation", 7 if narrow else 10)
	var k := _top_scale()
	for id in resource_labels:
		_picture_size(resource_labels[id], 22.0 * k)
	for number: Label in [population_label, timer_label, rent_label, payday_label]:
		_picture_size(number, 20.0 * k)
	_picture_size(age_label, 28.0 * k)
	for b: Button in [pause_button, menu_button]:
		b.custom_minimum_size = Vector2(44, LINE - 2.0)
	top_low.visible = narrow and city_badge.visible
	top_low.position = Vector2(8, LINE - 2.0)
	top_low.size = Vector2(size.x - 16.0, 20)
	row.position = Vector2(6, 1)
	row.size = Vector2(size.x - 10.0, LINE - 2.0)
	top.position = Vector2.ZERO
	top.size = Vector2(size.x, LINE + (20.0 if top_low.visible else 0.0))
	minimap.size = MAP_SIDE
	minimap.position = Vector2(size.x - MAP_SIDE.x - 6.0, top.size.y + 6.0)
	idle_button.size = Vector2(60, 44)
	idle_button.position = Vector2(size.x - 66.0, minimap.position.y + MAP_SIDE.y + 6.0)
	_place_goal()
	_place_crews()
	_flow_orders()

## On its side the goal lives in the top line. Upright, or without room, it hangs under it.
func _place_goal() -> void:
	var open := objective_body.visible
	var button: CommandButton = objective_button
	button.caption_scale = 0.8
	if open:
		objective_panel.position = Vector2(6.0, top.size.y + 6.0)
		objective_panel.size.x = minf(300.0, size.x - MAP_SIDE.x - 18.0)
		return
	var gap: Control = top_row_node().get_children().filter(func(c: Node) -> bool: return c.get_class() == "Control")[0]
	var room := gap.size.x - 8.0 if size.x > size.y else 0.0
	var words := HudSkin.SIGN.get_string_size(tr(button.caption).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 46.0
	var inside := room >= 150.0
	button.custom_minimum_size = Vector2(0, LINE - 4.0 if inside else 36.0)
	objective_panel.size = Vector2(minf(words, room if inside else size.x - MAP_SIDE.x - 18.0), button.custom_minimum_size.y)
	objective_panel.position = Vector2(top_row_node().position.x + gap.position.x + 4.0, 1.0) if inside else Vector2(6.0, top.size.y + 6.0)
	objective_panel.get_child(0).position = Vector2.ZERO
	objective_panel.get_child(0).size = objective_panel.size
	button.queue_redraw()

## Who is selected and only what they can do, packed over the crew buttons, or beside them on a wide phone.
func _flow_orders() -> void:
	var wide := size.x > size.y
	var left := 6.0 + 6.0 * 58.0 if wide else 6.0
	var room := size.x - 6.0 - left
	var chip := Vector2(minf(118.0, room - 3.0 * 60.0), CREW_H)
	for well in slot_wells:
		well.hide()
	var rows: Array = [[[selection_panel, chip]]]
	var used := chip.x
	for action: String in THUMB_ORDER:
		var b: CommandButton = command_buttons[action]
		if not b.visible:
			continue
		var width := 82.0 if not b.costs.is_empty() else 56.0
		if used + 4.0 + width > room:
			rows.append([])
			used = -4.0
		rows[-1].append([b, Vector2(width, CREW_H)])
		used += 4.0 + width
	var end := size.y - 4.0 if wide else size.y - CREW_H - 8.0
	bottom.size = Vector2(room, rows.size() * (CREW_H + 4.0) - 4.0)
	bottom.position = Vector2(left, end - bottom.size.y)
	command_panel.show()
	command_panel.position = Vector2.ZERO
	command_panel.size = bottom.size
	for line in rows.size():
		var total := -4.0
		for item: Array in rows[line]:
			total += item[1].x + 4.0
		var x := room - total if wide else 0.0
		for item: Array in rows[line]:
			var control: Control = item[0]
			control.custom_minimum_size = Vector2.ZERO
			control.position = Vector2(x, line * (CREW_H + 4.0))
			control.size = item[1]
			if control is CommandButton:
				control.caption_scale = 0.85
				control.touch = true
				control.queue_redraw()
			x += item[1].x + 4.0
	group_grid.hide()
	selection_portrait.show()
	selection_portrait.position = Vector2(4, 4)
	selection_portrait.size = Vector2(34, CREW_H - 8.0)
	for label: Control in [selection_hp_label, selection_details, selection_stats]:
		label.hide()
	selection_title.show()
	selection_title.position = Vector2(42, 3)
	selection_title.size = Vector2(chip.x - 47.0, 22)
	selection_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	selection_hp.position = Vector2(42, 29)
	selection_hp.size = Vector2(chip.x - 50.0, 8)

## Where the street ends right now, above the orders that are showing.
func street_bottom() -> float:
	return minf(play_bottom(), bottom.position.y) if bottom.visible else play_bottom()

## A message never sits on the people you are leading: it steps aside, and if there is nowhere to go it waits.
func dodge(people: Array[Rect2]) -> void:
	if not thumbs():
		return
	var news := notification_age > 0.0
	var label := notification_label if news else command_help
	if not news and command_help.text.is_empty():
		notification_panel.hide()
		return
	var under := top.size.y + 6.0
	if objective_panel.position.y > LINE - 2.0:
		under = objective_panel.position.y + objective_panel.size.y + 5.0
	if lesson.visible:
		under = lesson.position.y + lesson.size.y + 5.0
	if worker_call.visible:
		under = maxf(under, worker_call.position.y + worker_call.size.y + 5.0)
	var beside_map := size.x - MAP_SIDE.x - 18.0
	var low := (bottom.position.y if bottom.visible else size.y - CREW_H - 4.0) - 6.0
	var spots: Array[Rect2] = []
	for place: Array in [[under, beside_map], [minimap.position.y + MAP_SIDE.y + 6.0, size.x - 84.0], [-1.0, size.x - 12.0]]:
		var area := _message_size(label, minf(place[1], 420.0))
		var down: float = place[0] if place[0] >= 0.0 else low - area.y
		spots.append(Rect2(Vector2(6.0, down), area))
		spots.append(Rect2(Vector2(6.0 + place[1] - area.x, down), area))
	var here := notification_panel.get_rect()
	var clear := func(spot: Rect2) -> bool: return not people.any(func(who: Rect2) -> bool: return who.intersects(spot))
	var free := spots.filter(clear)
	notification_panel.visible = not free.is_empty()
	if free.is_empty():
		return
	if here not in free:
		here = free[0]
	notification_panel.position = here.position
	notification_panel.size = here.size
	label.position = Vector2(8, 3)
	label.size = here.size - Vector2(16, 6)

func _message_size(label: Label, widest: float) -> Vector2:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var font := label.get_theme_font("font")
	var letter := label.get_theme_font_size("font_size")
	var one := font.get_string_size(tr(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x + 24.0
	if one <= widest:
		return Vector2(ceilf(one), 30)
	# A label drops a whole line that doesn't fit, so count the space between them too.
	var line := font.get_height(letter)
	var lines := roundf(font.get_multiline_string_size(tr(label.text), HORIZONTAL_ALIGNMENT_LEFT, widest - 24.0, letter).y / line)
	return Vector2(widest, ceilf(lines * (line + float(label.get_theme_constant("line_spacing")) + 1.0)) + 10.0)

func _crew_space() -> float:
	return 52.0 if hands and not at_home else 0.0

func set_idle(count: int) -> void:
	if idle_count == count:
		return
	idle_count = count
	_refresh_idle()

func _refresh_idle() -> void:
	idle_button.text = str(idle_count) if thumbs() else tr("Idle workers: %d") % idle_count
	_place_idle()
	# On small screens the open goals list needs the same corner.
	idle_button.visible = idle_count > 0 and not (is_compact() and objective_body.visible)

func set_bar_visible(value: bool) -> void:
	bottom.visible = value
	_place_crews()

## How far the selection's words can grow before they run out of the panel.
func _selection_line(narrow: bool, k: float) -> float:
	return 1.0 if narrow else minf(k, (selection_panel.size.y - 12.0) / 92.0)

func _layout_selection(narrow: bool, k: float) -> void:
	# Portrait, name and health on one glance, details below.
	var s := selection_panel.size
	var inner := s.y - 12.0
	var line := _selection_line(narrow, k)
	var group: CommandButton = command_buttons.group_select
	group.custom_minimum_size = Vector2.ZERO
	group.size = Vector2(84, minf(56.0, inner) if narrow else clampf(s.y - 58.0, 44.0, 56.0))
	group.position = Vector2(s.x - 90.0, s.y - group.size.y - 6.0)
	var right := 96.0 if group.visible and narrow else 8.0
	var portrait := minf(76.0 * k, minf(inner, s.x * 0.3))
	selection_portrait.position = Vector2(6, 6)
	selection_portrait.size = Vector2(portrait, inner)
	# Six faces: two rows beside the text, or one row on a phone.
	group_grid.columns = 6 if narrow else 3
	group_grid.position = Vector2(5, 6)
	var face := minf(44.0, (s.x - right - 20.0) / 6.0) if narrow else minf(44.0, (inner - 2.0) * 0.5)
	for child: Control in group_grid.get_children():
		child.custom_minimum_size = Vector2(face, 44.0 if narrow else face)
	var x := face * 3.0 + 16.0 if group_grid.visible else portrait + 14.0
	var text_w := maxf(0.0, s.x - x - right)
	var words := not (narrow and group_grid.visible)
	for label: Control in [selection_title, selection_details]:
		label.visible = words
	selection_title.position = Vector2(x, 2)
	selection_title.size = Vector2(text_w, 25.0 * line)
	selection_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var hp_w := minf(62.0 * k, text_w * 0.42)
	selection_hp.position = Vector2(x, 32.0 * line)
	selection_hp.size = Vector2(maxf(0.0, text_w - hp_w - 4.0), 9.0 * line)
	selection_hp_label.position = Vector2(x + text_w - hp_w, 26.0 * line)
	selection_hp_label.size = Vector2(hp_w, 19.0 * line)
	selection_hp_label.clip_text = true
	selection_details.position = Vector2(x, 45.0 * line)
	selection_details.size = Vector2(text_w, 21.0 * line)
	selection_details.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var stats_y := 66.0 * line
	selection_stats.position = Vector2(x, stats_y)
	selection_stats.size = Vector2(maxf(0.0, text_w - (90.0 if group.visible and not narrow else 0.0)), maxf(0.0, s.y - stats_y - 4.0))
	selection_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_stats.clip_text = true
	selection_hp_label.show()
	selection_stats.visible = not narrow and selection_stats.size.y >= 17.0 * line

func _canon_of(action: String) -> Dictionary:
	if action == "build_wonder":
		return {"name": GameText.name("wonder"), "plain": ""}
	return Canon.rts(action.get_slice("_", 1), club) if action.begins_with("train_") or action.begins_with("build_") else {}

func _press(action: String) -> void:
	# A long press already took one person out of the line.
	if hold_used:
		hold_used = false
		return
	command.emit(action)

func _slot_input(event: InputEvent, action: String) -> void:
	if not event is InputEventMouseButton:
		return
	var button: CommandButton = command_buttons[action]
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and button.count > 0:
		dequeue.emit(action)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			hold_used = false
			held_for = 0.0
			held_action = action if event.device == InputEvent.DEVICE_ID_EMULATION and button.count > 0 else ""
		else:
			held_action = ""
			# A flat button still says why it is flat.
			if button.disabled and not hold_used and Rect2(Vector2.ZERO, button.size).has_point(event.position):
				command.emit(action)

## Which order a key means right now, or "" when its place is empty.
func action_for_key(keycode: Key) -> String:
	var index := SLOT_KEYS.find(OS.get_keycode_string(keycode))
	for action: String in SLOTS:
		if SLOTS[action] == index and action != "cancel" and bottom.visible and command_buttons[action].visible:
			return action
	return ""

func set_action(action: String, state: Dictionary, costs: Dictionary, missing: Array, active: bool, icon: Texture2D = null) -> void:
	var b: Button = command_buttons[action]
	b.visible = state.visible and not (thumbs() and action in TOUCHED)
	# Moving up is always worth a press: what is missing opens instead.
	b.disabled = not state.enabled and not state.get("explains", false)
	b.set("locked", not state.enabled)
	b.set("active", active)
	var meta: Dictionary = ACTIONS[action]
	var caption: String = state.get("caption", meta.name)
	var description: String = state.get("about", meta.description)
	if state.has("glyph"):
		b.set("glyph", state.glyph)
	var canon := _canon_of(action)
	if not canon.is_empty():
		caption = canon.name
		description = canon.plain if not canon.plain.is_empty() else str(state.get("plain", ""))
	b.set("caption", caption)
	var tip := "%s\n%s" % [tr(caption), tr(description)]
	# The age-up panel lists its prices in full.
	b.set("costs", costs if action != "advance" else {})
	b.set("missing", missing)
	b.set("art", icon)
	if not costs.is_empty():
		tip += tr("\nCost: %s") % cost_line(costs)
	if not state.reason.is_empty():
		tip += tr("\nUnavailable: %s") % tr(state.reason)
	else:
		if SLOTS.has(action):
			tip += tr("\nShortcut: %s") % SLOT_KEYS[SLOTS[action]]
		if b.count > 0:
			tip += "\n" + tr("Right-click takes the last one out of the line.")
	b.tooltip_text = tip

func cost_line(costs: Dictionary) -> String:
	var parts: Array[String] = []
	for id in RESOURCE_TINTS:
		if int(costs.get(id, 0)) > 0:
			parts.append("%s %d" % [GameText.name(id), int(costs[id])])
	return ", ".join(parts)

func set_economy(stockpiles: Dictionary, age_name: String, age_step: String, population: int, capacity: int, source_notes: Dictionary) -> void:
	for id in resource_labels:
		var label: Label = resource_labels[id]
		label.text = str(int(stockpiles.get(id, 0)))
		label.get_parent().tooltip_text = tr("%s: %d in stockpile. %s") % [GameText.name(id), int(stockpiles.get(id, 0)), str(source_notes.get(id, ""))]
	age_label.text = age_step
	age_badge.tooltip_text = tr("Current age: %s") % age_name
	population_label.text = "%d/%d" % [population, capacity]
	population_label.add_theme_color_override("font_color", HudSkin.RED if population >= capacity else HudSkin.TEXT)
	people_badge.tooltip_text = tr("Population used / capacity: %d / %d") % [population, capacity]

## The city clock: what rent day takes, then the next payday or the rush hour left.
func set_city(rent: String, rent_alert: bool, next: String, next_alert: bool, next_icon: String = "payday") -> void:
	var shown := city_badge.visible
	city_badge.visible = not (rent + next).is_empty()
	if thumbs() and shown != city_badge.visible:
		_layout_thumbs()
	rent_label.text = rent
	rent_badge.visible = not rent.is_empty()
	payday_label.text = next
	payday_badge.visible = not next.is_empty()
	payday_icon.texture = HudSkin.ICONS[next_icon]
	for look: Array in [[rent_badge, rent_alert, HudSkin.TEXT], [payday_badge, next_alert, HudSkin.GOLD]]:
		var tint: Color = HudSkin.RED if look[1] else look[2]
		look[0].get_child(0).modulate = tint
		look[0].get_child(1).add_theme_color_override("font_color", tint)
	if next_icon == "axolotl":
		payday_icon.modulate = Color.WHITE  # In alarm red its gills look like horns.

## Blink the counters an order just came up short on.
func flash_short(ids: Array) -> void:
	short_ids = ids.duplicate()
	short_age = 0.9
	_tint_resources()

func _tint_resources() -> void:
	for id in resource_labels:
		var short: bool = short_age > 0.0 and id in short_ids
		resource_labels[id].add_theme_color_override("font_color", HudSkin.RED if short else RESOURCE_TINTS[id])
		resource_labels[id].get_parent().modulate = Color(1.35, 1.1, 1.1) if short and fmod(short_age, 0.3) > 0.15 else Color.WHITE

func _build_needs() -> void:
	need_panel = _panel(self, 12, true)
	need_panel.z_index = 24
	need_column = VBoxContainer.new()
	need_column.add_theme_constant_override("separation", 8)
	need_panel.add_child(need_column)
	need_panel.hide()

## What the next age asks for: a bar per resource, a picture per building or study,
## and a button for whatever is left to do.
func show_needs(needs: Dictionary) -> void:
	var shape := str([needs.title, needs.note, needs.ready, needs.things, GameText.current(), size])
	if shape != need_shape or not need_panel.visible:
		need_shape = shape
		_fill_needs(needs)
	for id in needs.costs:
		var have := int(needs.have[id])
		var want := int(needs.costs[id])
		var enough := have >= want
		var row: Dictionary = need_bars[id]
		row.bar.value = mini(have, want)
		row.bar.add_theme_stylebox_override("fill", HudSkin.bar(HudSkin.GREEN if enough else HudSkin.RED, 0, 5))
		row.number.text = "%d / %d" % [have, want]
		row.number.add_theme_color_override("font_color", HudSkin.TEXT if enough else HudSkin.RED)
	need_panel.show()

func hide_needs() -> void:
	need_panel.hide()
	worker_call.hide()

## Under the goal, or under the panel it is talking about.
func _place_lesson() -> void:
	var down := top.size.y + 6.0
	if worker_call.visible:
		var after := worker_call.position.x + worker_call.size.x + 6.0
		if thumbs() and size.x - MAP_SIDE.x - 12.0 - after >= 220.0:
			lesson.place(Vector2(after, worker_call.position.y), minf(size.x - MAP_SIDE.x - 12.0 - after, 360.0))
			return
		down = worker_call.position.y + worker_call.size.y + 6.0
	elif objective_panel.visible and objective_panel.position.y > 20.0:
		down = objective_panel.position.y + objective_panel.size.y + 6.0
	var beside := size.x - MAP_SIDE.x - 18.0 if thumbs() else 360.0
	lesson.place(Vector2(6.0, down), clampf(beside, 220.0, 360.0))

func _fill_needs(needs: Dictionary) -> void:
	for child in need_column.get_children():
		need_column.remove_child(child)
		child.queue_free()
	need_bars.clear()
	var k := minf(_desired_scale(size), 1.5)
	var panel_w := minf(440.0 * k, size.x - 24.0)
	var head := HBoxContainer.new()
	need_column.add_child(head)
	var title := _label(head, needs.title, 18, HudSkin.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close := _button(head, "Close")
	close.pressed.connect(hide_needs)
	for id: String in needs.costs:
		var row := _need_row(HudSkin.GOODS[id], 30.0 * k)
		row.tooltip_text = GameText.name(id)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = int(needs.costs[id])
		bar.custom_minimum_size.y = 14.0 * k
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", HudSkin.bar(HudSkin.INK, 0, 5))
		row.add_child(bar)
		var number := _label(row, "", 16)
		number.custom_minimum_size.x = 84.0 * k
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		need_bars[id] = {"bar": bar, "number": number}
	for thing: Dictionary in needs.things:
		var row := _need_row(thing.texture, 48.0 * k)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(words)
		_label(words, thing.name, 16)
		var status := _label(words, thing.status, 14, HudSkin.GREEN if thing.ok else HudSkin.RED)
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not str(thing.action).is_empty():
			var go := _button(row, thing.label)
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go.pressed.connect(func() -> void: command.emit(thing.action))
	if not str(needs.note).is_empty():
		_label(need_column, needs.note, 15, HudSkin.TEXT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if needs.ready:
		var up := _button(need_column, "AGE UP")
		HudSkin.set_kind(up, "go")
		up.pressed.connect(func() -> void: command.emit("advance"))
	_apply_text_scale(need_panel, k)
	need_column.position = Vector2(14, 12)
	need_column.custom_minimum_size.x = panel_w - 28.0
	need_column.size = Vector2(panel_w - 28.0, 0)
	need_panel.size.x = panel_w
	_place_needs()

func _place_needs() -> void:
	# Wrapped lines settle a frame after they are filled, so this follows along.
	var panel_w := need_panel.size.x
	need_column.size = Vector2(panel_w - 28.0, need_column.get_combined_minimum_size().y)
	need_panel.size = Vector2(panel_w, need_column.size.y + 26.0)
	need_panel.position = Vector2((size.x - panel_w) * 0.5, maxf(8.0, minf((size.y - need_panel.size.y) * 0.5, size.y - _bar_height() - 14.0 - _crew_space() - need_panel.size.y)))

func _need_row(texture: Texture2D, side: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	need_column.add_child(row)
	var icon := _picture(texture)
	icon.custom_minimum_size = Vector2(side, side)
	row.add_child(icon)
	return row

func show_choices(title: String, entries: Array[Dictionary]) -> void:
	choice_title.text = title
	# Age cards leave room for the joke under the rule.
	choice_card_height = 268.0 if entries.any(func(entry: Dictionary) -> bool: return entry.has("joke")) else 212.0
	for child in choice_grid.get_children():
		choice_grid.remove_child(child)
		child.queue_free()
	for child in choice_list.get_children():
		child.queue_free()
	for entry in entries:
		var id := str(entry.get("id", ""))
		if entry.has("texture"):
			_choice_card(id, entry)
			continue
		var b := _button(choice_list, str(entry.get("label", id)))
		b.custom_minimum_size.y = 48
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = not bool(entry.get("enabled", false))
		b.tooltip_text = str(entry.get("reason", ""))
		b.pressed.connect(_choose_entry.bind(id))
	var cancel := _button(choice_list, "CANCEL")
	cancel.custom_minimum_size.y = 44
	cancel.pressed.connect(func() -> void: choice_panel.hide())
	choice_panel.show()
	_layout_dialogs()
	_refresh_text_scale()

func _choice_card(id: String, entry: Dictionary) -> void:
	var k := _desired_scale(size)
	var card := CommandButton.new()
	card.custom_minimum_size = Vector2(156, choice_card_height) * k
	card.card_text = str(entry.get("text", ""))
	card.card_reason = str(entry.get("reason", ""))
	card.card_joke = str(entry.get("joke", ""))
	card.art = entry.texture
	card.costs = entry.get("costs", {})
	card.missing = entry.get("missing", [])
	card.caption = str(entry.get("name", id))
	card.caption_scale = k
	card.disabled = not bool(entry.get("enabled", false))
	card.tooltip_text = card.card_reason
	card.pressed.connect(_choose_entry.bind(id))
	choice_grid.add_child(card)
	card.custom_minimum_size = Vector2(156, choice_card_height) * k

func _choose_entry(id: String) -> void:
	choice_panel.hide()
	command.emit(id)

func reflow_commands() -> void:
	if thumbs():
		_flow_orders()
		return
	_refresh_wells()
	_layout_selection(size.x < 620.0, _desired_scale(size))

func set_selection(portrait: Texture2D, title: String, hp: int, max_hp: int, activity: String, stats: String) -> void:
	selection_portrait.texture = portrait
	selection_title.text = title
	_fit_title()
	selection_hp.max_value = max_hp
	selection_hp.value = hp
	selection_hp.visible = max_hp > 0
	selection_hp_label.text = "%d/%d" % [hp, max_hp] if max_hp > 0 else ""
	selection_details.text = activity
	selection_details.tooltip_text = activity
	selection_stats.text = stats

## A long name gets smaller letters before it gets cut: "Catapulta de Alebrije" is most of the joke.
func _fit_title() -> void:
	var words := tr(selection_title.text)
	var key := "%s|%d|%d" % [words, roundi(selection_title.size.x), title_letters]
	if key == title_fitted or selection_title.size.x < 1.0:
		return
	title_fitted = key
	var letters := title_letters
	while letters > roundi(title_letters * 0.6) and HudSkin.SIGN.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > selection_title.size.x:
		letters -= 1
	selection_title.add_theme_font_size_override("font_size", letters)

func set_group(items: Array) -> void:
	selection_portrait.visible = items.is_empty()
	group_grid.visible = not items.is_empty()
	for child in group_grid.get_children():
		child.queue_free()
	for item in items.slice(0, 6):
		var b := Button.new()
		HudSkin.apply_button(b)
		# A portrait keeps its own colors; only icons take the button's ink.
		for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(state, Color.WHITE)
		b.add_theme_constant_override("h_separation", 0)
		b.icon = item.texture
		b.expand_icon = true
		b.tooltip_text = tr("Select unit #%d") % item.id
		b.pressed.connect(func() -> void: subset_requested.emit(item.id))
		group_grid.add_child(b)

## How many of each order wait in line, and how far along the first one is.
func set_queued(waiting: Dictionary) -> void:
	for action: String in SLOTS:
		var entry: Dictionary = waiting.get(action, {})
		command_buttons[action].count = int(entry.get("count", 0))
		command_buttons[action].progress = float(entry.get("progress", 0.0))

func show_notice(message: String, important: bool = false, look_at: Vector2i = Vector2i(-1, -1)) -> void:
	if message.is_empty() or message == last_notification:
		return
	# An alert that offers a camera jump stays up; small talk never replaces it.
	if notification_tile.x >= 0 and notification_age > 0.0 and not important:
		return
	last_notification = message
	notice_waited = 0.0
	notification_tile = look_at
	notification_age = 9.0 if look_at.x >= 0 else 5.0 if important else 3.0
	_place_notice(notification_panel.position, notification_panel.size)
	# The mark in front hides plain text from auto-translate, so translate it here.
	notification_label.text = ("! " if important else "* ") + tr(message)
	_refresh_notice()
	log_event(tr(message))

func log_event(message: String) -> void:
	event_log.push_front(message)
	if event_log.size() > 8:
		event_log.pop_back()
	event_log_label.text = tr("EVENTS\n") + "\n".join(event_log)

## The end of a campaign act: its closing line, and the way on.
func show_act_result(title: String, story: String, next: String, picture: Array = [], still: bool = false) -> void:
	result_is_act = true
	if result_art.frames != picture:
		result_art.show_frames(picture, still)
	result_panel.show()
	result_title.text = title
	result_reason.text = story
	result_tip.hide()
	result_next.text = next
	result_next.visible = not next.is_empty()

## One sheet for settings: from home and, with the match buttons on top, from a match.
func _build_settings() -> void:
	diagnostics = Panel.new()
	diagnostics.add_theme_stylebox_override("panel", HudSkin.page(HudSkin.STATIONS.settings))
	diagnostics.z_index = 20
	add_child(diagnostics)
	var sheet := ScrollContainer.new()
	sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	diagnostics.add_child(sheet)
	var bar := sheet.get_v_scroll_bar()
	bar.visibility_changed.connect(_layout_dialogs.call_deferred)
	var column := VBoxContainer.new()
	# Its width is set by hand, so the scroll bar never touches the switches.
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_theme_constant_override("separation", 8)
	sheet.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	menu_title = HudSkin.title(_label(head, "SETTINGS"), 30, HudSkin.STATIONS.settings)
	menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_diagnostics = _paper_button(head, "")
	close_diagnostics.tooltip_text = "Close"
	close_diagnostics.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudSkin.set_icon(close_diagnostics, "cancel", 20)
	close_diagnostics.pressed.connect(func() -> void: diagnostics.hide())

	match_grid = GridContainer.new()
	match_grid.add_theme_constant_override("h_separation", 8)
	match_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(match_grid)
	continue_button = _paper_button(column, "Continue", "resume", "go")
	column.move_child(continue_button, 1)
	continue_button.pressed.connect(func() -> void: diagnostics.hide())
	save_button = _paper_button(match_grid, "Save")
	save_button.tooltip_text = "Save current match"
	save_button.pressed.connect(func() -> void: save_requested.emit())
	resume_button = _paper_button(match_grid, "Load")
	resume_button.tooltip_text = "Resume saved match"
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	leave_button = _paper_button(match_grid, "Main menu")
	leave_button.tooltip_text = "End current match and return to main menu"
	leave_button.pressed.connect(func() -> void: new_match_requested.emit())
	restart_button = _paper_button(match_grid, "Reset match", "", "danger")
	restart_button.pressed.connect(func() -> void:
		diagnostics.hide()
		restart_scrim.show())
	for button in match_grid.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	art_style_choice = _switch(column, "Pixel art")
	art_style_choice.toggled.connect(func(value: bool) -> void: art_style_changed.emit(not value))
	sound_mute = _switch(column, "Sound", true)
	sound_volume = HSlider.new()
	sound_volume.min_value = 0
	sound_volume.max_value = 100
	sound_volume.step = 5
	sound_volume.value = 55
	sound_volume.custom_minimum_size = Vector2(180, 44)
	sound_volume.tooltip_text = "Gameplay cue volume"
	for part in [["slider", HudSkin.STATIONS.settings.lightened(0.6)], ["grabber_area", HudSkin.STATIONS.settings], ["grabber_area_highlight", HudSkin.STATIONS.settings]]:
		sound_volume.add_theme_stylebox_override(part[0], HudSkin.bar(part[1], 5, 5))
	_setting(column, "Volume", sound_volume)
	vibration_choice = _switch(column, "Vibration")
	vibration_choice.toggled.connect(func(value: bool) -> void: vibration_changed.emit(value))
	# An iPhone's browser cannot vibrate, and a switch that does nothing is worse than none.
	vibration_choice.get_parent().visible = Feel.can_vibrate()
	reduced_motion_choice = _switch(column, "Less movement")
	reduced_motion_choice.toggled.connect(func(value: bool) -> void: reduced_motion_changed.emit(value))
	reduced_effects_choice = _switch(column, "Fewer effects")
	reduced_effects_choice.toggled.connect(func(value: bool) -> void: reduced_effects_changed.emit(value))
	ui_scale_choice = PictureChoice.new()
	ui_scale_choice.card_width = 44
	ui_scale_choice.custom_minimum_size.x = 168
	for entry in [["100%", 14.0], ["125%", 19.0], ["150%", 25.0]]:
		ui_scale_choice.add_item("A", "", [], entry[0])
		ui_scale_choice.cards.back().title_size = entry[1]
	ui_scale_choice.item_selected.connect(func(index: int) -> void: ui_scale_changed.emit([1.0, 1.25, 1.5][index]))
	_setting(column, "Text size", ui_scale_choice)
	language_choice = PictureChoice.new()
	# Each language name stays in its own language, whatever the current locale.
	language_choice.translated = false
	language_choice.card_width = 90
	language_choice.custom_minimum_size.x = 212
	for code in GameText.SUPPORTED:
		language_choice.add_item(GameText.LABELS[code])
		language_choice.cards.back().auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	language_choice.select(GameText.SUPPORTED.find(GameText.current()))
	language_choice.item_selected.connect(func(index: int) -> void: language_changed.emit(GameText.SUPPORTED[index]))
	_setting(column, "Language", language_choice)

	device_name = DeviceName.new()
	column.add_child(device_name)
	device_name.hide()

	support_toggle = _paper_button(column, "Boring technical stuff")
	support_toggle.pressed.connect(func() -> void: support_box.visible = not support_box.visible)
	support_box = VBoxContainer.new()
	support_box.add_theme_constant_override("separation", 8)
	column.add_child(support_box)
	var transfer_row := HBoxContainer.new()
	support_box.add_child(transfer_row)
	export_save_button = _paper_button(transfer_row, "Export save")
	export_save_button.pressed.connect(func() -> void: export_save_requested.emit())
	import_save_button = _paper_button(transfer_row, "Import save")
	import_save_button.pressed.connect(func() -> void: import_save_requested.emit())
	support_copy = _paper_button(support_box, "Copy support ID")
	invite_input = LineEdit.new()
	invite_input.placeholder_text = "Private alpha invite code"
	invite_input.secret = true
	HudSkin.field(invite_input)
	support_box.add_child(invite_input)
	invite_save = _paper_button(support_box, "Save invite code")
	diagnostics_label = _label(support_box, "", 14, HudSkin.PAPER_MUTED)
	diagnostics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var streets := _label(support_box, "Maps marked “Real streets” were drawn from: © OpenStreetMap contributors, openstreetmap.org/copyright", 14, HudSkin.PAPER_MUTED)
	streets.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_log_label = _label(support_box, "EVENTS", 14, HudSkin.PAPER_MUTED)
	event_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	support_box.hide()
	match_only = [match_grid, continue_button, save_button, resume_button, restart_button, leave_button, event_log_label]

func set_menu_title(value: String) -> void:
	menu_title.text = value

func _paper_button(parent: Node, value: String, icon: String = "", kind: String = "card") -> Button:
	var button := _button(parent, value)
	HudSkin.set_kind(button, kind)
	if not icon.is_empty():
		HudSkin.set_icon(button, icon, 18)
	return button

## A setting is its name on the left and its control on the right.
func _setting(parent: Node, value: String, control: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var words := _label(row, value, 17, HudSkin.PAPER_INK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(control)

func _switch(parent: Node, value: String, inverted: bool = false) -> Button:
	var control := SwitchButton.new(inverted)
	_setting(parent, value, control)
	return control

## A story card: art, a quote, what happens, and the rule that changes. The match waits behind it.
func _build_story() -> void:
	story_scrim = ColorRect.new()
	story_scrim.color = Color(0.03, 0.04, 0.05, 0.82)
	story_scrim.z_index = 25
	add_child(story_scrim)
	story_scrim.hide()
	story_panel = _panel(self, 16, true)
	story_panel.z_index = 26
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	story_panel.add_child(scroll)
	story_page = BoxContainer.new()
	story_page.vertical = true
	story_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_page.add_theme_constant_override("separation", 14)
	scroll.add_child(story_page)
	story_art = StoryPicture.new()
	story_side = VBoxContainer.new()
	story_side.add_theme_constant_override("separation", 12)
	story_page.add_child(story_side)
	story_side.add_child(story_art)
	var column := VBoxContainer.new()
	story_words = column
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	story_page.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	story_title = _label(heading, "", 24, HudSkin.GOLD)
	story_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_stamp = _label(heading, "", 14, HudSkin.RED)
	story_quote = _label(column, "", 20)
	story_who = _label(column, "", 14, HudSkin.MUTED)
	story_body = _label(column, "", 16)
	story_twist = HBoxContainer.new()
	story_twist.add_theme_constant_override("separation", 12)
	column.add_child(story_twist)
	story_icon = TextureRect.new()
	story_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	story_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	story_icon.custom_minimum_size = Vector2(64, 64)
	story_twist.add_child(story_icon)
	var rule := VBoxContainer.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_twist.add_child(rule)
	story_headline = _label(rule, "", 17, HudSkin.GOLD)
	story_plain = _label(rule, "", 15)
	for label: Label in [story_quote, story_who, story_body, story_headline, story_plain]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_button = _button(story_panel, "START THE ACT")
	story_button.pressed.connect(close_story)
	story_panel.hide()

func show_story(card: Dictionary) -> void:
	for entry in [[story_title, "title"], [story_stamp, "stamp"], [story_quote, "quote"], [story_who, "who"], [story_body, "body"], [story_headline, "headline"], [story_plain, "plain"]]:
		entry[0].text = str(card.get(entry[1], ""))
		entry[0].visible = not entry[0].text.is_empty()
	story_art.show_frames(card.art, card.get("still", false))
	story_icon.texture = card.icon
	story_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if story_art.is_pixel() else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	notification_panel.hide()
	notification_age = 0.0
	last_notification = ""
	story_scrim.show()
	story_panel.show()
	_layout_dialogs()
	_refresh_text_scale()
	(story_panel.get_child(0) as ScrollContainer).scroll_vertical = 0
	story_button.grab_focus()

func close_story() -> void:
	if story_panel.visible:
		story_panel.hide()
		story_scrim.hide()
		story_closed.emit()

## With the street of the ending on screen, the card hangs from the sky instead of covering the people.
func set_result_over_street(over: bool) -> void:
	if result_over_street != over:
		result_over_street = over
		_layout_dialogs()

func show_result(outcome: String, reason: String, tip: String = "") -> void:
	result_next.hide()
	result_is_act = false
	result_panel.visible = not outcome.is_empty()
	if outcome.is_empty():
		return
	result_title.text = {"win": "VICTORY", "loss": "DEFEAT", "draw": "DRAW"}.get(outcome, outcome.to_upper())
	var cause: String = {
		"command_post": "The enemy command post was destroyed." if outcome == "win" else "Your command post was destroyed.",
		"simultaneous_posts": "Both command posts were destroyed.",
		"district": "Your side held the center long enough." if outcome == "win" else "The enemy held the center long enough.",
		"last_call_center": "Time is up: the center was yours." if outcome == "win" else "Time is up: the rival had the center.",
		"last_call_people": "Time is up: you had more people standing." if outcome == "win" else "Time is up: the rival had more people standing.",
		"time_limit": "The match reached its time limit."
	}.get(reason, reason.replace("_", " ").capitalize() + ".")
	result_cause = tr(cause)
	result_reason.text = tr("%s Choose a new match when ready.") % result_cause
	result_tip.text = tr("Tip: %s") % tr(tip) if not tip.is_empty() else ""
	result_tip.visible = not tip.is_empty()

## What La Tabla says about the match under the result. A low screen shows it in place of the tip.
func show_points(words: String, daily: bool, shareable: bool, mission: bool = false) -> void:
	var before := [result_points.text, result_points.visible, result_again.visible, result_share.visible]
	result_points.text = words
	result_points.visible = not words.is_empty() and not result_is_act
	result_again.visible = daily and not result_is_act
	result_share.visible = shareable and not result_is_act
	result_share.text = "Share this mission" if mission else "Challenge a friend"
	if result_points.visible and size.y < 560.0:
		result_tip.hide()
	if result_again.visible:
		result_reason.text = result_cause
	if before != [result_points.text, result_points.visible, result_again.visible, result_share.visible]:
		_layout_dialogs()

func _process(delta: float) -> void:
	if crew_held in ["one", "two"]:
		crew_held_for += delta
		var b: CommandButton = crew_buttons[crew_held]
		b.held = clampf(crew_held_for / HOLD_SECONDS, 0.0, 1.0)
		if crew_held_for >= HOLD_SECONDS:
			# It happens under the finger, not when it leaves.
			var which := crew_held
			crew_held = ""
			crew_hold_used = true
			held_done.emit()
			crew_requested.emit(which, true)
	if need_panel.visible:
		_place_needs()
	if worker_call.visible:
		worker_call.place(size, top.size.y)
	if lesson.visible:
		_place_lesson()
	resource_row.modulate = Color(1, 1, 1).lerp(Color(1.7, 1.5, 0.7), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)) if pointing_up and lesson.visible else Color.WHITE
	if short_age > 0.0:
		short_age -= delta
		_tint_resources()
	if not held_action.is_empty():
		held_for += delta
		if held_for >= HOLD_SECONDS:
			var action := held_action
			held_action = ""
			hold_used = true
			dequeue.emit(action)
	if thumbs() and notification_age > 0 and not notification_panel.visible and notice_waited < NOTICE_WAIT:
		notice_waited += delta
	elif notification_age > 0:
		notification_age -= delta
		if notification_age <= 0:
			notification_tile = Vector2i(-1, -1)
			_refresh_notice()
			last_notification = ""
