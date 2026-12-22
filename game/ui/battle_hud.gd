extends Control

signal command(action: String)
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
signal reduced_effects_changed(value: bool)
signal new_match_requested
signal next_act_requested
signal story_closed
signal language_changed(locale: String)
signal look_requested(tile: Vector2i)
signal idle_requested

const HudSkin = preload("res://ui/hud_skin.gd")
const CommandButton = preload("res://ui/command_button.gd")
const MinimapPanel = preload("res://ui/minimap_panel.gd")
const RESOURCE_TINTS := {"comida": Color("9bdc89"), "materiales": Color("d1d8e0"), "varos": Color("ffd06f"), "terrenos": Color("c8a4ee")}
const ACTIONS := {
	"group_select": {"name": "GROUP +", "key": "", "description": "Tap more units to add or remove them, then finish the group."},
	"move": {"name": "MOVE", "key": "M", "description": "Choose clear ground for this unit."},
	"attack_move": {"name": "ADVANCE", "key": "", "description": "Move and engage visible enemies in range."},
	"stop": {"name": "STOP", "key": "", "description": "Cancel this unit's current order."},
	"hold": {"name": "HOLD", "key": "", "description": "Stay here and attack enemies in range."},
	"gather": {"name": "GATHER", "key": "H", "description": "Choose a resource source for this worker."},
	"plant": {"name": "PLANT FIELD", "key": "P", "description": "Place a renewable food field for this worker."},
	"build": {"name": "BUILD", "key": "B", "description": "Choose a building and place it on clear ground."},
	"repair": {"name": "REPAIR", "key": "", "description": "Choose a damaged friendly building."},
	"assist": {"name": "ASSIST", "key": "", "description": "Choose an unfinished friendly building."},
	"attack": {"name": "ATTACK", "key": "A", "description": "Choose an enemy unit or building."},
	"steal": {"name": "STEAL", "key": "", "description": "Choose an enemy worker. The Bicitaxista takes their cargo home and goes back for more."},
	"metro": {"name": "METRO", "key": "", "description": "Walk to the nearest station and come out at the other one. Traffic can't slow you down there."},
	"research": {"name": "RESEARCH", "key": "", "description": "Choose an available technology at the registry."},
	"advance": {"name": "AGE UP", "key": "", "description": "Start the next age at the command post."},
	# Recruits take their name and plain rule from the canon (see set_action).
	"train_worker": {"name": "", "key": "1", "description": ""},
	"train_melee": {"name": "", "key": "2", "description": ""},
	"train_ranged": {"name": "", "key": "3", "description": ""},
	"train_bicitaxi": {"name": "", "key": "", "description": ""},
	"train_support": {"name": "", "key": "", "description": ""},
	"train_armored": {"name": "", "key": "", "description": ""},
	"train_siege": {"name": "", "key": "", "description": ""},
	"rally": {"name": "MEET AT", "key": "", "description": "Choose where new people go. On a resource, new workers start gathering it."},
	"auto_renew": {"name": "REPLANT", "key": "", "description": "When a field runs out, its worker pays 4 Materials and 2 Varos to plant it again."},
	"cancel": {"name": "CANCEL", "key": "", "description": "Leave target mode or choose a paid order to cancel with its shown refund."}
}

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
var sound_mute: CheckButton
var sound_volume: HSlider
var invite_input: LineEdit
var invite_save: Button
var support_copy: Button
var save_button: Button
var resume_button: Button
var export_save_button: Button
var import_save_button: Button
var close_diagnostics: Button
var match_only: Array[Control] = []
var home_rect := Rect2()
var at_home := false
var cancel_slot: Panel
var gold_label: Label
var resource_row: GridContainer
var top_actions: HBoxContainer
var top_divider: VSeparator
var resource_labels: Dictionary = {}
var age_label: Label
var population_label: Label
var faction_label: Label
var faction_badge: VBoxContainer
var faction_icon: TextureRect
var age_badge: VBoxContainer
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
var selection_faction: Label
var selection_hp: ProgressBar
var selection_hp_label: Label
var selection_details: Label
var selection_stats: Label
var command_panel: Panel
var command_help: Label
var command_empty: Label
var command_buttons: Dictionary = {}
var command_scroll: ScrollContainer
var command_strip: Control
var secondary_panel: Panel
var secondary_title: Label
var secondary_status: Label
var secondary_reason: Label
var secondary_details: Label
var queue_title: Label
var queue_slots: Array[Panel] = []
var secondary_cards: HBoxContainer
var secondary_scroll: ScrollContainer
var minimap: Control
var idle_button: Button
var compact_details: Button
var secondary_toggle: Button
var mobile_secondary_open := false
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
var ui_scale_choice: OptionButton
var language_choice: OptionButton
var reduced_motion_choice: CheckButton
var art_style_choice: CheckButton
var reduced_effects_choice: CheckButton
var user_scale := 1.0
var result_panel: Panel
var result_next: Button
var result_is_act := false
var story_panel: Panel
var story_scrim: ColorRect
var story_art: TextureRect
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
	size = view
	_layout()

func _desired_scale(view: Vector2) -> float:
	# Fit type to both viewport dimensions so short desktop windows retain the
	# commands and selection details at the player's 100% preference.
	if not _is_stacked(view):
		return user_scale * clampf(minf(view.x / 1440.0, view.y / 900.0), 1.0, 1.6)
	return user_scale * clampf(minf(view.x / 850.0, view.y / 700.0), 1.0, 1.55)

func _is_stacked(view: Vector2) -> bool:
	# Narrow and short windows keep the scrolling touch layout.
	return view.x < 1200.0 * user_scale or view.y < 700.0

func is_compact() -> bool:
	return _is_stacked(size)

func play_bottom() -> float:
	# Where the battlefield ends for camera framing. The desktop action bar
	# floats, so this stays put when a selection opens or closes it.
	return bottom.position.y if is_compact() else size.y - 130.0 * _desired_scale(size)

func battlefield_share() -> float:
	# Part of the window that no match HUD panel covers.
	var covered := 0.0
	for panel: Control in [top, bottom, objective_panel, minimap]:
		if panel.is_visible_in_tree():
			covered += panel.size.x * panel.size.y
	return 1.0 - covered / (size.x * size.y)

func _font(label: Control, value: int) -> void:
	label.set_meta("base_font_size", value)
	label.add_theme_font_size_override("font_size", value)

func _refresh_text_scale() -> void:
	var boost := _desired_scale(get_viewport().get_visible_rect().size) / scale.x
	_apply_text_scale(self, boost)
	for button in command_buttons.values():
		button.caption_scale = minf(boost, 1.4)
		button.queue_redraw()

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

func _icon_button(parent: Node, glyph: String, caption: String) -> Button:
	var b := CommandButton.new()
	b.glyph = glyph
	b.caption = caption
	b.custom_minimum_size = Vector2(68, 56)
	parent.add_child(b)
	return b

func set_play_state(is_paused: bool) -> void:
	(pause_button as CommandButton).glyph = "play" if is_paused else "pause"
	(pause_button as CommandButton).caption = "PLAY" if is_paused else "PAUSE"

func set_menu_alert(alert: bool) -> void:
	(menu_button as CommandButton).caption = "MENU !" if alert else "MENU"

func set_objective_caption(wonder: bool) -> void:
	objective_wonder = wonder
	(objective_button as CommandButton).caption = objective_brief if not is_compact() and not objective_brief.is_empty() else "WONDER" if wonder else "GOALS" if is_compact() else "OBJECTIVES"

func _build() -> void:
	top = _panel(self, 5, true)
	var top_row := HBoxContainer.new()
	top_row.name = "TopRow"
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)
	faction_badge = VBoxContainer.new()
	faction_badge.add_theme_constant_override("separation", 0)
	top_row.add_child(faction_badge)
	faction_icon = TextureRect.new()
	faction_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	faction_icon.custom_minimum_size = Vector2(50, 37)
	faction_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	faction_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	faction_badge.add_child(faction_icon)
	faction_label = _label(faction_badge, "YOU · LA ROMA", 13, HudSkin.GOLD)
	faction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resource_row = GridContainer.new()
	resource_row.columns = 4
	resource_row.add_theme_constant_override("h_separation", 10)
	resource_row.add_theme_constant_override("v_separation", 2)
	top_row.add_child(resource_row)
	top_actions = HBoxContainer.new()
	top_actions.add_theme_constant_override("separation", 6)
	top.add_child(top_actions)
	top_actions.hide()
	for id in ["comida", "materiales", "varos", "terrenos"]:
		var badge := HBoxContainer.new()
		badge.add_theme_constant_override("separation", 3)
		resource_row.add_child(badge)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = load("res://assets/ui/res-%s.webp" % id)
		icon.custom_minimum_size = Vector2(28, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		badge.add_child(icon)
		var label := _label(badge, tr("%s 0") % GameText.name(id), 16, RESOURCE_TINTS[id])
		label.tooltip_text = tr("%s in stockpile") % GameText.name(id)
		resource_labels[id] = label
	gold_label = resource_labels["varos"]
	age_badge = VBoxContainer.new()
	age_badge.add_theme_constant_override("separation", 0)
	top_row.add_child(age_badge)
	age_icon = TextureRect.new()
	age_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	age_icon.custom_minimum_size = Vector2(38, 32)
	age_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	age_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	age_badge.add_child(age_icon)
	age_label = _label(age_badge, "AGE · FORÁNEA", 13, HudSkin.GOLD)
	age_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	population_label = _label(top_row, "0/0", 18, HudSkin.TEXT)
	city_badge = BoxContainer.new()
	city_badge.vertical = true
	city_badge.add_theme_constant_override("separation", 0)
	city_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(city_badge)
	rent_label = _label(city_badge, "", 13, HudSkin.TEXT)
	payday_label = _label(city_badge, "", 13, HudSkin.GOLD)
	for city_label: Label in [rent_label, payday_label]:
		city_label.mouse_filter = Control.MOUSE_FILTER_PASS
	city_badge.hide()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	population_label.tooltip_text = "Population used / housing capacity"
	top_divider = VSeparator.new()
	top_row.add_child(top_divider)
	timer_label = _label(top_row, "00:00", 18)
	timer_label.custom_minimum_size.x = 58
	pause_button = _icon_button(top_row, "pause", "PAUSE")
	pause_button.tooltip_text = "Pause / resume • Space"
	pause_button.pressed.connect(func() -> void: pause_requested.emit())
	restart_button = _icon_button(top_row, "reset", "RESET")
	restart_button.tooltip_text = "Start a fresh match as the same faction • R opens faction choice"
	restart_button.pressed.connect(func() -> void: restart_scrim.show())
	menu_button = _icon_button(top_row, "menu", "MENU")
	menu_button.tooltip_text = "Settings and return to the main menu"
	menu_button.pressed.connect(func() -> void: menu_requested.emit())

	idle_button = _button(self, "")
	idle_button.tooltip_text = "Select the next idle worker • period key"
	idle_button.focus_mode = Control.FOCUS_NONE
	idle_button.pressed.connect(func() -> void: idle_requested.emit())
	idle_button.hide()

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
	selection_faction = _label(selection_panel, "", 16, HudSkin.MUTED)
	selection_hp = ProgressBar.new()
	selection_hp.show_percentage = false
	selection_hp.add_theme_stylebox_override("background", HudSkin.bar(HudSkin.INK))
	selection_hp.add_theme_stylebox_override("fill", HudSkin.bar(HudSkin.GREEN))
	selection_panel.add_child(selection_hp)
	selection_hp_label = _label(selection_panel, "", 16)
	selection_details = _label(selection_panel, "", 16, HudSkin.MUTED)
	selection_stats = _label(selection_panel, "", 16, HudSkin.TEXT)
	compact_details = _button(selection_panel, "^")
	compact_details.tooltip_text = "Expand selection details"
	compact_details.pressed.connect(func() -> void: selection_stats.visible = not selection_stats.visible)

	command_panel = _panel(bottom, 7)
	var command_heading := _label(command_panel, "COMMANDS", 16, HudSkin.GOLD)
	command_heading.name = "Heading"
	command_scroll = ScrollContainer.new()
	command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	command_panel.add_child(command_scroll)
	command_strip = Control.new()
	command_scroll.add_child(command_strip)
	for action in ACTIONS:
		var b := CommandButton.new()
		b.glyph = action
		b.caption = Canon.rts(action.trim_prefix("train_")).name if action.begins_with("train_") else ACTIONS[action].name
		b.pressed.connect(func() -> void: command.emit(action))
		command_strip.add_child(b)
		command_buttons[action] = b
	cancel_slot = _panel(command_strip, 3)
	cancel_slot.add_theme_stylebox_override("panel", HudSkin.bar(HudSkin.INK, 3))
	cancel_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cancel_slot.modulate.a = 0.35
	cancel_slot.hide()
	command_help = _label(command_panel, "", 16, HudSkin.GOLD)
	command_help.name = "Help"
	command_empty = _label(command_panel, "SELECT AN ACTOR", 18, HudSkin.MUTED)
	command_help.clip_text = true
	secondary_panel = _panel(bottom, 7)
	secondary_title = _label(secondary_panel, "CONTEXT", 16, HudSkin.GOLD)
	secondary_status = _label(secondary_panel, "", 14, HudSkin.TEXT)
	secondary_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	secondary_reason = _label(secondary_panel, "", 16, HudSkin.MUTED)
	secondary_details = _label(secondary_panel, "", 16, HudSkin.TEXT)
	secondary_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	queue_title = _label(secondary_panel, "QUEUE  0 / 3", 16, HudSkin.GOLD)
	for i in 3:
		var slot := _panel(secondary_panel, 3)
		slot.add_theme_stylebox_override("panel", HudSkin.bar(HudSkin.INK, 3))
		var slot_label := _label(slot, "—", 11, HudSkin.MUTED)
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		queue_slots.append(slot)
	secondary_scroll = ScrollContainer.new()
	secondary_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	secondary_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	secondary_panel.add_child(secondary_scroll)
	secondary_cards = HBoxContainer.new()
	secondary_cards.add_theme_constant_override("separation", 6)
	secondary_scroll.add_child(secondary_cards)
	secondary_toggle = _button(bottom, "OPTIONS ^")
	secondary_toggle.pressed.connect(func() -> void:
		mobile_secondary_open = not mobile_secondary_open
		_layout())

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
	notification_panel.hide()

	diagnostics = _panel(self, 14, true)
	diagnostics.z_index = 20
	var diag_scroll := ScrollContainer.new()
	diag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	diagnostics.add_child(diag_scroll)
	var diag_col := VBoxContainer.new()
	diag_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diag_col.add_theme_constant_override("separation", 8)
	diag_scroll.add_child(diag_col)
	var head := HBoxContainer.new()
	diag_col.add_child(head)
	_label(head, "SETTINGS / ALPHA SUPPORT", 19, HudSkin.GOLD)
	var grow := Control.new()
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(grow)
	close_diagnostics = _button(head, "Close")
	close_diagnostics.pressed.connect(func() -> void: diagnostics.hide())
	var scale_row := HBoxContainer.new()
	diag_col.add_child(scale_row)
	_label(scale_row, "Interface size", 16)
	ui_scale_choice = OptionButton.new()
	for label in ["100%", "125%", "150%"]:
		ui_scale_choice.add_item(label)
	ui_scale_choice.custom_minimum_size = Vector2(130, 44)
	HudSkin.apply_button(ui_scale_choice)
	ui_scale_choice.add_theme_font_size_override("font_size", 16)
	ui_scale_choice.item_selected.connect(func(index: int) -> void: ui_scale_changed.emit([1.0, 1.25, 1.5][index]))
	scale_row.add_child(ui_scale_choice)
	var language_row := HBoxContainer.new()
	diag_col.add_child(language_row)
	_label(language_row, "Language", 16)
	language_choice = OptionButton.new()
	for code in GameText.SUPPORTED:
		language_choice.add_item(GameText.LABELS[code])
	language_choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	language_choice.select(GameText.SUPPORTED.find(GameText.current()))
	language_choice.custom_minimum_size = Vector2(150, 44)
	HudSkin.apply_button(language_choice)
	language_choice.add_theme_font_size_override("font_size", 16)
	language_choice.item_selected.connect(func(index: int) -> void: language_changed.emit(GameText.SUPPORTED[index]))
	language_row.add_child(language_choice)
	art_style_choice = CheckButton.new()
	art_style_choice.text = "Maqueta art (new look)"
	art_style_choice.button_pressed = true
	art_style_choice.add_theme_font_size_override("font_size", 16)
	art_style_choice.custom_minimum_size.y = 44
	art_style_choice.toggled.connect(func(value: bool) -> void: art_style_changed.emit(value))
	diag_col.add_child(art_style_choice)
	reduced_motion_choice = CheckButton.new()
	reduced_motion_choice.text = "Reduce unit motion"
	reduced_motion_choice.add_theme_font_size_override("font_size", 16)
	reduced_motion_choice.custom_minimum_size.y = 44
	reduced_motion_choice.toggled.connect(func(value: bool) -> void: reduced_motion_changed.emit(value))
	diag_col.add_child(reduced_motion_choice)
	reduced_effects_choice = CheckButton.new()
	reduced_effects_choice.text = "Reduce effects"
	reduced_effects_choice.add_theme_font_size_override("font_size", 16)
	reduced_effects_choice.custom_minimum_size.y = 44
	reduced_effects_choice.toggled.connect(func(value: bool) -> void: reduced_effects_changed.emit(value))
	diag_col.add_child(reduced_effects_choice)
	_label(diag_col, "Gameplay cues also appear as text and shapes.", 16, HudSkin.MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sound_row := HBoxContainer.new()
	diag_col.add_child(sound_row)
	sound_mute = CheckButton.new()
	sound_mute.text = "Mute cues"
	sound_mute.add_theme_font_size_override("font_size", 16)
	sound_mute.custom_minimum_size.y = 44
	sound_row.add_child(sound_mute)
	sound_volume = HSlider.new()
	sound_volume.min_value = 0
	sound_volume.max_value = 100
	sound_volume.step = 5
	sound_volume.value = 55
	sound_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_volume.tooltip_text = "Gameplay cue volume"
	sound_row.add_child(sound_volume)
	diagnostics_label = _label(diag_col, "", 16)
	diagnostics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_button = _button(diag_col, "Save current match")
	save_button.pressed.connect(func() -> void: save_requested.emit())
	resume_button = _button(diag_col, "Resume saved match")
	var return_home := _button(diag_col, "End current match and return to main menu")
	return_home.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return_home.pressed.connect(func() -> void: new_match_requested.emit())
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	var transfer_row := HBoxContainer.new()
	diag_col.add_child(transfer_row)
	export_save_button = _button(transfer_row, "Export save")
	export_save_button.pressed.connect(func() -> void: export_save_requested.emit())
	import_save_button = _button(transfer_row, "Import save")
	import_save_button.pressed.connect(func() -> void: import_save_requested.emit())
	event_log_label = _label(diag_col, "EVENTS", 16, HudSkin.MUTED)
	event_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match_only = [save_button, resume_button, return_home, event_log_label]
	invite_input = LineEdit.new()
	invite_input.placeholder_text = "Private alpha invite code"
	invite_input.secret = true
	diag_col.add_child(invite_input)
	invite_save = _button(diag_col, "Save invite code")
	support_copy = _button(diag_col, "Copy support ID")
	diagnostics.hide()

	result_panel = _panel(self, 16, true)
	result_panel.z_index = 15
	var result_column := VBoxContainer.new()
	result_column.add_theme_constant_override("separation", 10)
	result_panel.add_child(result_column)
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
	var new_match := _button(result_column, "Choose a new match")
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

func _layout() -> void:
	if top == null:
		return
	var w := size.x
	var h := size.y
	var text_scale := _desired_scale(size)
	var stacked := _is_stacked(size)
	if not stacked:
		_layout_desktop()
		_layout_dialogs()
		_refresh_text_scale()
		return
	bottom.show()
	for label in resource_labels.values():
		_font(label, 16)
	_font(selection_title, 18)
	_font(selection_hp_label, 16)
	_font(selection_details, 16)
	_font(selection_stats, 16)
	_font(command_help, 16)
	_font(notification_label, 16)
	(top_row_node()).position = Vector2(10, 6)
	var narrow_top := w < 620
	var compact_top := w < 1750 or text_scale > 1.6
	var tight_landscape := w >= 620 and w < 1000 and h < 500
	var margin := 8.0 if stacked else 12.0
	var top_h := 232.0 if narrow_top else (maxf(100.0, 38.0 * text_scale + 24.0) if compact_top else 84.0)
	if tight_landscape:
		top_h = 82.0
	top.position = Vector2(margin, margin)
	top.size = Vector2(w - margin * 2.0, top_h)
	var top_row: HBoxContainer = top.get_node("TopRow")
	if compact_top and resource_row.get_parent() != top:
		resource_row.reparent(top)
	elif not compact_top and resource_row.get_parent() != top_row:
		resource_row.reparent(top_row)
		top_row.move_child(resource_row, 1)
	if narrow_top and timer_label.get_parent() != top_actions:
		for control in [timer_label, pause_button, restart_button, menu_button]:
			control.reparent(top_actions)
	elif not narrow_top and timer_label.get_parent() != top_row:
		for control in [timer_label, pause_button, restart_button, menu_button]:
			control.reparent(top_row)
	top_actions.visible = narrow_top
	# On a small screen the city clock sits under the resources or beside them.
	var loose_clock := w < 1000
	if loose_clock and city_badge.get_parent() != top:
		city_badge.reparent(top)
	elif not loose_clock and city_badge.get_parent() != top_row:
		city_badge.reparent(top_row)
		top_row.move_child(city_badge, population_label.get_index() + 1)
	city_badge.vertical = narrow_top or not loose_clock
	city_badge.add_theme_constant_override("separation", 0 if city_badge.vertical else 14)
	if loose_clock:
		city_badge.position = Vector2(14, 194) if narrow_top else Vector2(562, 61)
		city_badge.size = Vector2.ZERO
	top_divider.visible = not narrow_top
	top_actions.position = Vector2(6, 65 if narrow_top else 49)
	top_actions.size = Vector2(top.size.x - 12, 64 if narrow_top else 46)
	top_row.position = Vector2(10, 6)
	top_row.size = Vector2(top.size.x - 20, 50.0 if compact_top else 58.0)
	top_row.add_theme_constant_override("separation", 4 if narrow_top else (18 if compact_top else 9))
	resource_row.columns = 2 if narrow_top else 4
	resource_row.position = Vector2(10, 139 if narrow_top else 53) if compact_top else Vector2.ZERO
	resource_row.size = Vector2(top.size.x - 20, 86 if narrow_top else top_h - 58) if compact_top else Vector2.ZERO
	resource_row.add_theme_constant_override("h_separation", 3 if narrow_top else (12 if compact_top else 10))
	faction_badge.custom_minimum_size.x = 120 if narrow_top else (160 if compact_top else 130)
	faction_label.clip_text = true
	faction_label.add_theme_font_size_override("font_size", 13)
	for id in resource_labels:
		(resource_labels[id] as Label).add_theme_font_size_override("font_size", 16 if narrow_top else 18)
	age_label.add_theme_font_size_override("font_size", 13)
	age_badge.custom_minimum_size.x = 125 if narrow_top else (165 if compact_top else 130)
	population_label.add_theme_font_size_override("font_size", 18)
	timer_label.add_theme_font_size_override("font_size", 18)
	timer_label.custom_minimum_size.x = 58
	var selection_h := maxf(88.0, 53.0 * text_scale)
	var bottom_h := selection_h + 170.0 if stacked else clampf(maxf(275.0, h * 0.33), 235.0, minf(350.0, h * 0.42))
	if tight_landscape:
		selection_h = 48.0
		bottom_h = 150.0
	if narrow_top:
		bottom_h = maxf(220.0, selection_h + 132.0)
	var bottom_w := w - 2.0 * margin
	bottom.position = Vector2((w - bottom_w) * 0.5, h - bottom_h - margin)
	bottom.size = Vector2(bottom_w, bottom_h)
	var available := bottom.size.x - 16.0
	var content_h := bottom_h - 16.0
	var left_w := minf(maxf(460.0, 225.0 * text_scale), available * 0.38)
	var right_w := clampf(available * 0.25, 300.0, 450.0)
	var gap := 10.0
	var center_w := available - left_w - right_w - 2.0 * gap
	command_panel.show()
	command_panel.add_theme_stylebox_override("panel", HudSkin.panel(7))
	command_panel.get_node("Heading").show()
	if stacked:
		selection_panel.position = Vector2(8, 8)
		selection_panel.size = Vector2(available, selection_h)
		command_panel.position = Vector2(8, selection_h + 15.0)
		command_panel.size = Vector2(available, content_h - selection_h - 7.0)
		secondary_panel.position = Vector2(8, -190)
		secondary_panel.size = Vector2(available, 182)
		secondary_panel.visible = mobile_secondary_open
		var toggle_w := maxf(134.0, 90.0 * text_scale)
		secondary_toggle.position = Vector2(available - toggle_w - 8.0, 19)
		secondary_toggle.size = Vector2(toggle_w, maxf(50.0, 24.0 * text_scale))
		if tight_landscape:
			secondary_toggle.position.y = 4.0
			secondary_toggle.size.y = 40.0
		secondary_toggle.show()
	else:
		selection_panel.position = Vector2(8, 8)
		selection_panel.size = Vector2(left_w, content_h)
		command_panel.position = Vector2(8 + left_w + gap, 8)
		command_panel.size = Vector2(center_w, content_h)
		secondary_panel.position = Vector2(8 + left_w + gap + center_w + gap, 8)
		secondary_panel.size = Vector2(right_w, content_h)
		secondary_panel.show()
		secondary_toggle.hide()
	_layout_selection(stacked)
	_layout_commands(stacked)
	var secondary_heading_h := maxf(44.0, 22.0 * text_scale)
	var secondary_card_h := maxf(106.0, 55.0 * text_scale)
	secondary_title.position = Vector2(8, 5)
	secondary_title.size = Vector2(secondary_panel.size.x - 16, secondary_heading_h)
	secondary_scroll.position = Vector2(6, secondary_heading_h + 5.0)
	secondary_scroll.size = Vector2(secondary_panel.size.x - 12, secondary_card_h)
	secondary_status.position = Vector2(8, secondary_heading_h + 7.0)
	secondary_status.size = secondary_panel.size - Vector2(16, secondary_heading_h + 15.0)
	secondary_reason.position = Vector2(8, secondary_heading_h + secondary_card_h + 8.0)
	secondary_reason.size = Vector2(secondary_panel.size.x - 16, 32)
	var queue_visible := not stacked and queue_title.visible
	secondary_details.hide()
	secondary_reason.visible = secondary_reason.visible and not queue_visible
	var queue_y := secondary_heading_h + secondary_card_h + 14.0
	queue_title.position = Vector2(8, queue_y)
	queue_title.size = Vector2(secondary_panel.size.x - 16, maxf(34.0, 18.0 * text_scale))
	queue_title.visible = queue_visible
	for i in 3:
		var slot: Panel = queue_slots[i]
		slot.position = Vector2(8 + i * 86, queue_y + queue_title.size.y + 4.0)
		slot.size = Vector2(80, maxf(58.0, 27.0 * text_scale))
		slot.visible = queue_visible
		var slot_label: Label = slot.get_child(0)
		slot_label.position = Vector2(2, 5)
		slot_label.size = slot.size - Vector2(4, 10)
	var map_w := 210.0 if not stacked else 112.0
	var map_h := 175.0 if not stacked else 105.0
	minimap.position = Vector2(w - margin - map_w, top.position.y + top_h + 8)
	minimap.size = Vector2(map_w, map_h)
	objective_panel.position = Vector2(margin, top.position.y + top_h + 8)
	if not objective_panel.has_meta("initially_collapsed"):
		objective_body.hide()
		objective_panel.set_meta("initially_collapsed", true)
	objective_panel.size = Vector2(minf(560.0, w - map_w - 3.0 * margin - 12.0) if not stacked else minf(300.0, w - map_w - 3.0 * margin - 12.0),
		clampf(120.0 * text_scale + 20.0, 190.0, minf(365.0, h * 0.5)) if objective_body.visible else 74.0)
	objective_panel.clip_contents = false
	set_objective_caption(objective_wonder)
	var objective_content: VBoxContainer = objective_panel.get_child(0)
	objective_content.position = Vector2(6, 5)
	objective_content.size = objective_panel.size - Vector2(12, 10)
	objective_title.clip_text = false
	notification_label.position = Vector2(7, 5)
	var notice_y := minimap.position.y + minimap.size.y + 8.0
	_place_notice(Vector2(margin, notice_y), Vector2(w - 2.0 * margin, 60))
	idle_button.position = Vector2(margin, notice_y + 68.0)
	idle_button.size = Vector2(maxf(120.0, 84.0 * text_scale), 48.0)
	_font(idle_button, 14)
	_refresh_idle()
	_layout_dialogs()
	_refresh_text_scale()

func _place_notice(at: Vector2, area: Vector2) -> void:
	notification_panel.position = at
	notification_panel.size = area
	notification_look.visible = notification_tile.x >= 0
	var look_w := 92.0 if notification_look.visible else 0.0
	notification_look.position = Vector2(area.x - look_w - 5.0, 5.0)
	notification_look.size = Vector2(look_w, area.y - 10.0)
	notification_label.position = Vector2(12, 5)
	notification_label.size = Vector2(area.x - look_w - 24.0, area.y - 10.0)
	notification_label.clip_text = true
	notification_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notification_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## From the home screen the same settings open beside the navigation, without the match-only actions.
## The match HUD is hidden there, so the panel moves to `host` until the match starts.
func set_home(value: bool, host: Node) -> void:
	at_home = value
	var wanted: Node = host if value else self
	if diagnostics.get_parent() != wanted:
		diagnostics.reparent(wanted, false)
	for control in match_only:
		control.visible = not value
	_layout_dialogs()

func _layout_dialogs() -> void:
	var w := size.x
	var h := size.y
	var text_scale := _desired_scale(size)
	diagnostics.size = Vector2(minf(950.0, w - 24.0), minf(720.0, h - 24.0))
	diagnostics.position = (size - diagnostics.size) * 0.5
	if at_home and home_rect.has_area():
		diagnostics.size = Vector2(minf(950.0, home_rect.size.x), minf(720.0, home_rect.size.y))
		diagnostics.position = Vector2(home_rect.position.x, home_rect.get_center().y - diagnostics.size.y * 0.5)
	var diag_scroll: ScrollContainer = diagnostics.get_child(0)
	var diag_content: VBoxContainer = diag_scroll.get_child(0)
	# Width comes from the panel: measuring the scroll box would never let it shrink again.
	diag_content.custom_minimum_size.x = diagnostics.size.x - 44.0
	diag_content.position = Vector2.ZERO
	diag_content.size.x = diagnostics.size.x - 44.0
	diag_scroll.position = Vector2(12, 12)
	diag_scroll.size = diagnostics.size - Vector2(24, 24)
	restart_scrim.position = Vector2.ZERO
	restart_scrim.size = size
	restart_dialog.size = Vector2(minf(560.0, w - 24.0), 210.0 if text_scale > 1.3 else 148.0)
	restart_dialog.position = (size - restart_dialog.size) * 0.5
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
	story_panel.size = Vector2(minf(680.0, w - 24.0), minf(h - 24.0, 620.0 * maxf(1.0, text_scale)))
	story_panel.position = (size - story_panel.size) * 0.5
	var story_scroll: ScrollContainer = story_panel.get_child(0)
	story_scroll.position = Vector2(16, 16)
	story_scroll.size = story_panel.size - Vector2(32, 88)
	story_art.visible = not short
	story_art.custom_minimum_size.y = 90.0 if w < 600.0 else 150.0
	story_scrim.size = size
	story_button.position = Vector2(16, story_panel.size.y - 62)
	story_button.size = Vector2(story_panel.size.x - 32, 48)
	result_panel.size = Vector2(minf(650.0, w - 24.0), minf(h - 24.0, 430.0 if w < 600.0 or text_scale > 1.3 else 310.0) if result_is_act else 340.0 if text_scale > 1.3 else 265.0)
	result_panel.position = (size - result_panel.size) * 0.5
	var result_column: VBoxContainer = result_panel.get_child(0)
	result_column.position = Vector2(15, 15)
	result_column.size = result_panel.size - Vector2(30, 30)

func _layout_desktop() -> void:
	# A thin strip on top, a floating bar for the selection, and the city
	# everywhere else.
	var w := size.x
	var h := size.y
	var k := _desired_scale(size)
	var bar_h := 46.0 * k
	top.position = Vector2.ZERO
	top.size = Vector2(w, bar_h)
	var top_row := top_row_node()
	if resource_row.get_parent() != top_row:
		resource_row.reparent(top_row)
		top_row.move_child(resource_row, 1)
	for control in [timer_label, pause_button, restart_button, menu_button]:
		if control.get_parent() != top_row:
			control.reparent(top_row)
	city_badge.vertical = true
	city_badge.add_theme_constant_override("separation", 0)
	if city_badge.get_parent() != top_row:
		city_badge.reparent(top_row)
		top_row.move_child(city_badge, population_label.get_index() + 1)
	top_actions.hide()
	top_divider.hide()
	top_row.position = Vector2(8, 3)
	top_row.size = Vector2(w - 16.0, bar_h - 6.0)
	# Spanish words are longer: a normal window needs the tighter row to keep MENU on screen.
	var roomy := w / k >= 1400.0
	top_row.add_theme_constant_override("separation", 14 if roomy else 8)
	resource_row.columns = 4
	resource_row.add_theme_constant_override("h_separation", roundi((16.0 if roomy else 9.0) * k))
	resource_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	faction_badge.custom_minimum_size.x = 0
	age_badge.custom_minimum_size.x = 0
	for badge_label in [faction_label, age_label, rent_label, payday_label]:
		_font(badge_label, 12)
		badge_label.clip_text = false
	faction_icon.custom_minimum_size = Vector2(30, 22) * k
	age_icon.custom_minimum_size = Vector2(30, 22) * k
	for label in resource_labels.values():
		_font(label, 16)
	_font(population_label, 16)
	_font(timer_label, 16)
	for button: Button in [pause_button, restart_button, menu_button]:
		button.custom_minimum_size = Vector2(74, 36) * k
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := 8.0
	var map_size := Vector2(184, 150) * k
	minimap.position = Vector2(w - map_size.x - gap, bar_h + gap)
	minimap.size = map_size
	if not objective_panel.has_meta("initially_collapsed"):
		objective_body.hide()
		objective_panel.set_meta("initially_collapsed", true)
	objective_button.custom_minimum_size = Vector2(0, 34.0 * k)
	objective_button.size_flags_horizontal = Control.SIZE_FILL
	objective_panel.position = Vector2(gap, bar_h + gap)
	objective_panel.size = Vector2(330.0 * k, (150.0 if objective_body.visible else 44.0) * k)
	var objective_content: VBoxContainer = objective_panel.get_child(0)
	objective_content.position = Vector2(5, 5)
	objective_content.size = objective_panel.size - Vector2(10, 10)
	set_objective_caption(objective_wonder)
	idle_button.position = minimap.position + Vector2(0, map_size.y + gap)
	idle_button.size = Vector2(map_size.x, 34.0 * k)
	_font(idle_button, 14)
	_refresh_idle()
	var notice_w := minf(560.0 * k, w - 2.0 * (maxf(objective_panel.size.x, map_size.x) + 3.0 * gap))
	_place_notice(Vector2((w - notice_w) * 0.5, bar_h + gap), Vector2(notice_w, 50.0 * k))
	_font(notification_label, 14)
	secondary_toggle.hide()
	mobile_secondary_open = false
	_layout_action_bar()

func _visible_actions() -> Array[String]:
	var visible: Array[String] = []
	for action: String in ACTIONS:
		if command_buttons[action].visible:
			visible.append(action)
	return visible

func _layout_action_bar() -> void:
	var k := _desired_scale(size)
	var bar_h := 122.0 * k
	var pad := 6.0
	var inner := bar_h - pad * 2.0
	var actions := _visible_actions()
	# Cancel comes and goes with every order and queue: its place is always kept, so nothing slides.
	var slots := actions.size() + (1 if not actions.is_empty() and not command_buttons.cancel.visible else 0)
	var queue_w := 3.0 * 62.0 * k + 16.0 if queue_title.visible else 0.0
	# One row shows faces and prices, so keep it whenever the screen has room.
	var one_row := float(slots) * (92.0 * k + 4.0) + 292.0 * k + queue_w + pad * 4.0
	var rows := 1 if slots <= 6 or one_row <= size.x - 12.0 else 2
	var columns := ceili(float(slots) / float(rows))
	var item := Vector2(92.0 * k, inner) if rows == 1 else Vector2(88.0 * k, (inner - 4.0) * 0.5)
	for index in actions.size():
		var button: Button = command_buttons[actions[index]]
		button.custom_minimum_size = Vector2.ZERO
		button.position = Vector2(float(index % maxi(1, columns)) * (item.x + 4.0), float(index / maxi(1, columns)) * (item.y + 4.0))
		button.size = item
	cancel_slot.visible = slots > actions.size()
	cancel_slot.position = Vector2(float((slots - 1) % maxi(1, columns)) * (item.x + 4.0), float((slots - 1) / maxi(1, columns)) * (item.y + 4.0))
	cancel_slot.size = item
	var commands_w := maxf(0.0, float(columns) * (item.x + 4.0) - 4.0)
	command_strip.custom_minimum_size = Vector2(commands_w, inner)
	command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var select_w := 292.0 * k
	var total := pad * 2.0 + select_w + (commands_w + pad if commands_w > 0.0 else 0.0) + (queue_w + pad if queue_w > 0.0 else 0.0)
	bottom.size = Vector2(minf(total, size.x - 12.0), bar_h)
	bottom.position = Vector2((size.x - bottom.size.x) * 0.5, size.y - bar_h - 6.0)
	selection_panel.position = Vector2(pad, pad)
	selection_panel.size = Vector2(select_w, inner)
	command_panel.position = Vector2(pad * 2.0 + select_w, pad)
	command_panel.size = Vector2(commands_w, inner)
	command_panel.visible = commands_w > 0.0
	command_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	command_panel.get_node("Heading").hide()
	command_scroll.position = Vector2.ZERO
	command_scroll.size = command_panel.size
	command_empty.hide()
	_font(command_help, 15)
	command_help.position = Vector2(0, -34.0 * k)
	command_help.size = Vector2(maxf(commands_w, 420.0 * k), 26.0 * k)
	command_help.clip_text = false
	command_help.add_theme_constant_override("outline_size", 6)
	command_help.add_theme_color_override("font_outline_color", HudSkin.INK)
	command_help.visible = not command_help.text.is_empty()
	secondary_panel.position = Vector2(pad * 2.0 + select_w + (commands_w + pad if commands_w > 0.0 else 0.0), pad)
	secondary_panel.size = Vector2(queue_w, inner)
	secondary_panel.visible = queue_w > 0.0
	for hidden: Control in [secondary_title, secondary_status, secondary_reason, secondary_details, secondary_scroll]:
		hidden.hide()
	queue_title.position = Vector2(8, 4)
	queue_title.size = Vector2(queue_w - 16.0, 24.0 * k)
	for i in 3:
		queue_slots[i].position = Vector2(8.0 + float(i) * 62.0 * k, 34.0 * k)
		queue_slots[i].size = Vector2(58, 62) * k
		queue_slots[i].visible = queue_w > 0.0
		var slot_label: Label = queue_slots[i].get_child(0)
		slot_label.position = Vector2(2, 8)
		slot_label.size = queue_slots[i].size - Vector2(4, 12)
	# Selection card: portrait, name and health on one glance, details below.
	var portrait := 76.0 * k
	selection_portrait.position = Vector2(6, 6)
	selection_portrait.size = Vector2(portrait, inner - 12.0)
	group_grid.columns = 3
	group_grid.position = Vector2(5, 6)
	var x := (150.0 if group_grid.visible else portrait + 14.0)
	var text_w := select_w - x - 8.0
	_font(selection_title, 18)
	_font(selection_hp_label, 12)
	_font(selection_details, 13)
	_font(selection_stats, 12)
	selection_title.position = Vector2(x, 4)
	selection_title.size = Vector2(text_w, 24.0 * k)
	selection_title.clip_text = true
	selection_faction.hide()
	selection_hp.position = Vector2(x, 31.0 * k)
	selection_hp.size = Vector2(text_w - 58.0 * k, 9.0 * k)
	selection_hp_label.position = Vector2(x + text_w - 54.0 * k, 25.0 * k)
	selection_hp_label.size = Vector2(54.0 * k, 18.0 * k)
	selection_details.position = Vector2(x, 44.0 * k)
	selection_details.size = Vector2(text_w, 20.0 * k)
	selection_details.clip_text = true
	selection_details.show()
	selection_stats.position = Vector2(x, 64.0 * k)
	selection_stats.size = Vector2(text_w, inner - 68.0 * k)
	selection_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_stats.clip_text = true
	selection_stats.show()
	compact_details.hide()

func set_idle(count: int) -> void:
	if idle_count == count:
		return
	idle_count = count
	_refresh_idle()

func _refresh_idle() -> void:
	idle_button.text = tr("Idle workers: %d") % idle_count
	# On small screens the open goals list needs the same corner.
	idle_button.visible = idle_count > 0 and not (is_compact() and objective_body.visible)

func set_bar_visible(value: bool) -> void:
	if not is_compact():
		bottom.visible = value

func _layout_selection(stacked: bool) -> void:
	var s := selection_panel.size
	var text_scale := _desired_scale(size)
	var p := 64.0 if stacked else clampf(56.0 * text_scale, 112.0, 150.0)
	selection_portrait.position = Vector2(6, 7)
	selection_portrait.size = Vector2(p, minf(p, s.y - 14))
	group_grid.columns = 6 if stacked else 3
	group_grid.position = Vector2(5, 7)
	group_grid.size = Vector2(312 if stacked else p + 38.0, 64 if stacked else p)
	var x := (320.0 if group_grid.visible else p + 16.0) if stacked else (162.0 if group_grid.visible else p + 16.0)
	var title_h := maxf(42.0, 23.0 * text_scale)
	selection_title.position = Vector2(x, 5)
	selection_title.clip_text = true
	selection_title.size = Vector2(maxf(0, s.x - x - (148 if stacked else 8)), title_h)
	selection_faction.position = Vector2(x, title_h + 8.0)
	selection_faction.size = Vector2(maxf(0, s.x - x - 8), maxf(32.0, 20.0 * text_scale))
	selection_faction.visible = not stacked
	selection_hp.position = Vector2(x, selection_faction.position.y + selection_faction.size.y + 8.0)
	selection_hp.size = Vector2(s.x - x - 10, 15)
	selection_hp_label.position = Vector2(x, selection_hp.position.y + 20.0)
	selection_hp_label.size = Vector2(s.x - x - 10, maxf(34.0, 18.0 * text_scale))
	if stacked:
		selection_hp.position.y = s.y - 17.0
		selection_hp.size.x = minf(180, maxf(0, s.x - x - 170))
		var hp_offset := minf(250.0, maxf(140.0, s.x - x - 180.0))
		selection_hp_label.position = Vector2(x + hp_offset, title_h + 8.0)
		selection_hp_label.size = Vector2(180, maxf(30.0, 18.0 * text_scale))
		if s.x < 500.0:
			selection_hp_label.position.x = x + 68.0
			selection_hp_label.size.x = 74.0
	selection_details.position = Vector2(8, selection_hp_label.position.y + selection_hp_label.size.y + 6.0) if not stacked else Vector2(x, title_h + 8.0)
	selection_details.size = Vector2(s.x - 16, maxf(38.0, 19.0 * text_scale)) if not stacked else Vector2(maxf(0, selection_hp_label.position.x - x - 8.0), maxf(32.0, 19.0 * text_scale))
	selection_details.clip_text = stacked
	selection_details.visible = not (size.x >= 620 and size.x < 1000 and size.y < 500)
	selection_stats.position = Vector2(8, selection_details.position.y + selection_details.size.y + 6.0)
	selection_stats.size = Vector2(s.x - 16, maxf(0.0, s.y - selection_stats.position.y - 7.0))
	selection_stats.visible = not stacked
	selection_stats.clip_text = true
	compact_details.visible = false

func _layout_commands(stacked: bool) -> void:
	var s := command_panel.size
	var text_scale := _desired_scale(size)
	var heading_h := maxf(38.0, 20.0 * text_scale)
	if size.x >= 620 and size.x < 1000 and size.y < 500:
		heading_h = 28.0
	var heading: Label = command_panel.get_node("Heading")
	heading.position = Vector2(6, 4)
	heading.size = Vector2(s.x - 12, heading_h)
	heading.text = "COMMANDS  •  SCROLL FOR MORE →" if stacked else "COMMANDS"
	command_scroll.position = Vector2(5, heading_h + 5.0)
	command_scroll.size = Vector2(s.x - 10, s.y - command_scroll.position.y - (2.0 if stacked else 39.0))
	command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if stacked else ScrollContainer.SCROLL_MODE_DISABLED
	command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if stacked else ScrollContainer.SCROLL_MODE_AUTO
	command_help.position = Vector2(5, s.y - 37)
	command_help.size = Vector2(s.x - 10, 34)
	command_help.visible = not stacked
	command_empty.position = Vector2(8, heading_h + 8.0)
	command_empty.size = Vector2(s.x - 16, 40)
	reflow_commands()

func set_action(action: String, state: Dictionary, costs: Dictionary, missing: Array, active: bool, icon: Texture2D = null) -> void:
	var b: Button = command_buttons[action]
	b.visible = state.visible
	b.disabled = not state.enabled
	b.set("active", active)
	var meta: Dictionary = ACTIONS[action]
	var caption: String = state.get("caption", meta.name)
	var description: String = meta.description
	if action.begins_with("train_"):
		var recruit: Dictionary = Canon.rts(action.trim_prefix("train_"))
		caption = recruit.name
		description = recruit.plain
	b.set("caption", caption)
	var tip := "%s\n%s" % [tr(caption), tr(description)]
	b.set("costs", costs)
	b.set("missing", missing)
	b.set("art", icon)
	if not costs.is_empty():
		tip += tr("\nCost: %s") % cost_line(costs)
	if not state.reason.is_empty():
		tip += tr("\nUnavailable: %s") % tr(state.reason)
	else:
		if not meta.key.is_empty():
			tip += tr("\nShortcut: %s") % meta.key
	b.tooltip_text = tip

func cost_line(costs: Dictionary) -> String:
	var parts: Array[String] = []
	for id in RESOURCE_TINTS:
		if int(costs.get(id, 0)) > 0:
			parts.append("%s %d" % [GameText.name(id), int(costs[id])])
	return ", ".join(parts)

func set_economy(stockpiles: Dictionary, age_name: String, population: int, capacity: int, source_notes: Dictionary) -> void:
	for id in resource_labels:
		var label: Label = resource_labels[id]
		label.text = "%s %d" % [GameText.name(id), int(stockpiles.get(id, 0))]
		label.tooltip_text = tr("%s: %d in stockpile. %s") % [GameText.name(id), int(stockpiles.get(id, 0)), str(source_notes.get(id, ""))]
	age_label.text = tr("AGE · %s") % age_name.to_upper()
	age_label.tooltip_text = tr("Current age: %s") % age_name
	population_label.text = tr("Pop %d/%d") % [population, capacity]
	population_label.tooltip_text = tr("Population used / capacity: %d / %d") % [population, capacity]

## The city clock: what rent day takes, then the next payday or the rush hour left.
func set_city(rent: String, rent_alert: bool, next: String, next_alert: bool) -> void:
	city_badge.visible = not (rent + next).is_empty()
	rent_label.text = rent
	rent_label.visible = not rent.is_empty()
	payday_label.text = next
	payday_label.visible = not next.is_empty()
	rent_label.add_theme_color_override("font_color", HudSkin.RED if rent_alert else HudSkin.TEXT)
	payday_label.add_theme_color_override("font_color", HudSkin.RED if next_alert else HudSkin.GOLD)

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
	var stacked := is_compact()
	if not stacked:
		_layout_action_bar()
		return
	cancel_slot.hide()
	var item_w := 112.0 if stacked else minf(128.0, (command_scroll.size.x - 20.0) / 4.0)
	var item_h := (72.0 if size.x < 620 else (44.0 if size.x < 1000 and size.y < 500 else 82.0)) if stacked else 64.0
	var i := 0
	for action in ACTIONS:
		var b: Button = command_buttons[action]
		if not b.visible:
			continue
		b.custom_minimum_size.y = item_h
		b.position = Vector2(float(i if stacked else i % 4) * (item_w + 6), 0 if stacked else float(i / 4) * (item_h + 6))
		b.size = Vector2(item_w, item_h)
		i += 1
	command_strip.custom_minimum_size = Vector2(maxf(command_scroll.size.x, float(i) * (item_w + 6)) if stacked else command_scroll.size.x, item_h if stacked else maxf(item_h, float(ceili(float(i) / 4.0)) * (item_h + 6)))
	var heading: Label = command_panel.get_node("Heading")
	heading.text = "COMMANDS  •  SCROLL RIGHT" if stacked else "COMMANDS  •  SCROLL DOWN" if command_strip.custom_minimum_size.y > command_scroll.size.y else "COMMANDS"
	command_empty.visible = i == 0

func set_selection(portrait: Texture2D, title: String, faction: String, hp: int, max_hp: int, activity: String, stats: String) -> void:
	selection_portrait.texture = portrait
	selection_title.text = title
	selection_faction.text = faction
	selection_hp.max_value = max_hp
	selection_hp.value = hp
	selection_hp.visible = max_hp > 0
	selection_hp_label.text = (tr("%d / %d HP") if is_compact() else "%d/%d") % [hp, max_hp] if max_hp > 0 else ""
	selection_details.text = activity
	selection_details.tooltip_text = activity
	selection_stats.text = stats

func set_group(items: Array) -> void:
	selection_portrait.visible = items.is_empty()
	group_grid.visible = not items.is_empty()
	for child in group_grid.get_children():
		child.queue_free()
	for item in items.slice(0, 6):
		var b := Button.new()
		HudSkin.apply_button(b)
		b.custom_minimum_size = Vector2(44, 44)
		b.icon = item.texture
		b.expand_icon = true
		b.tooltip_text = tr("Select unit #%d") % item.id
		b.pressed.connect(func() -> void: subset_requested.emit(item.id))
		group_grid.add_child(b)

func set_secondary(title: String, cards: Array[Dictionary]) -> void:
	secondary_title.text = title
	for child in secondary_cards.get_children():
		child.queue_free()
	secondary_status.visible = cards.is_empty() and is_compact()
	secondary_reason.visible = not cards.is_empty() and is_compact()
	secondary_details.visible = not cards.is_empty() and size.x >= 950 and is_compact()
	secondary_title.visible = is_compact()
	secondary_scroll.visible = is_compact()
	secondary_reason.text = ""
	for card in cards:
		var b := Button.new()
		HudSkin.apply_button(b)
		var card_scale := _desired_scale(size)
		b.custom_minimum_size = Vector2(maxf(150.0, 65.0 * card_scale), maxf(104.0, 52.0 * card_scale))
		b.icon = card.get("texture")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = true
		b.text = tr(str(card.get("label", ""))).get_slice("\n", 0) if size.x < 1200 else card.get("label", "")
		b.add_theme_font_size_override("font_size", 12)
		b.disabled = not card.get("enabled", false)
		b.tooltip_text = card.get("tooltip", "")
		if card.has("action"):
			b.pressed.connect(func() -> void: command.emit(card.action))
		secondary_cards.add_child(b)
		if secondary_reason.text.is_empty():
			secondary_reason.text = tr(str(card.get("reason", ""))) if not card.get("enabled", true) else (tr("Cost %d gold") % int(card.get("cost", 0)) if card.get("cost", 0) > 0 else "")
	_refresh_text_scale()
	_layout()

func set_queue(entries: Array) -> void:
	var show_queue := not entries.is_empty() or secondary_title.text in ["PRODUCTION", "RESEARCH"]
	queue_title.visible = show_queue and size.x >= 950
	queue_title.text = tr("QUEUE  %d / 3") % entries.size()
	for i in 3:
		var slot: Panel = queue_slots[i]
		slot.visible = show_queue and size.x >= 950
		var label: Label = slot.get_child(0)
		if i < entries.size():
			label.text = "%s\n%ds" % [GameText.name(str(entries[i].role)).substr(0, 3).to_upper(), ceili(float(entries[i].remaining) / 10.0)]
		else:
			label.text = "—"
	if size.x < 950 and show_queue:
		secondary_reason.text = tr("Queue %d / 3") % entries.size()
	_layout()

func show_notice(message: String, important: bool = false, look_at: Vector2i = Vector2i(-1, -1)) -> void:
	if message.is_empty() or message == last_notification:
		return
	# An alert that offers a camera jump stays up; small talk never replaces it.
	if notification_tile.x >= 0 and notification_age > 0.0 and not important:
		return
	last_notification = message
	notification_tile = look_at
	_place_notice(notification_panel.position, notification_panel.size)
	# The mark in front hides plain text from auto-translate, so translate it here.
	notification_label.text = ("! " if important else "* ") + tr(message)
	notification_panel.show()
	log_event(tr(message))
	notification_age = 9.0 if look_at.x >= 0 else 5.0 if important else 3.0

func log_event(message: String) -> void:
	event_log.push_front(message)
	if event_log.size() > 8:
		event_log.pop_back()
	event_log_label.text = tr("EVENTS\n") + "\n".join(event_log)

## The end of a campaign act: its closing line, and the way on.
func show_act_result(title: String, story: String, next: String) -> void:
	result_is_act = true
	result_panel.show()
	result_title.text = title
	result_reason.text = story
	result_tip.hide()
	result_next.text = next
	result_next.visible = not next.is_empty()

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
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	story_art = TextureRect.new()
	story_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	story_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	story_art.clip_contents = true
	column.add_child(story_art)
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
	story_art.texture = card.art
	story_icon.texture = card.icon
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
		"time_limit": "The match reached its time limit."
	}.get(reason, reason.replace("_", " ").capitalize() + ".")
	result_reason.text = tr("%s Choose a new match when ready.") % tr(cause)
	result_tip.text = tr("Tip: %s") % tr(tip) if not tip.is_empty() else ""
	result_tip.visible = not tip.is_empty()

func _process(delta: float) -> void:
	if notification_age > 0:
		notification_age -= delta
		if notification_age <= 0:
			notification_panel.hide()
			notification_tile = Vector2i(-1, -1)
			last_notification = ""
