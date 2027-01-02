extends Node2D

const Skirmish = preload("res://skirmish.gd")
const FunnelOutbox = preload("res://funnel_outbox.gd")
const PageCount = preload("res://page_count.gd")
const AlphaConfig = preload("res://alpha_config.gd")
const ArtCatalog = preload("res://art_catalog.gd")
const PixelActor = preload("res://pixel_actor.gd")
const RulesContent = preload("res://rules_content.gd")
const BuildingLife = preload("res://ui/building_life.gd")
const Rain = preload("res://ui/rain.gd")
const CrispPixelShader = preload("res://ui/crisp_pixel.gdshader")
const BattleHud = preload("res://ui/battle_hud.gd")
const HomeScreen = preload("res://ui/home_screen.gd")
const MatchSave = preload("res://skirmish_persistence.gd")
const MultiplayerClient = preload("res://multiplayer_client.gd")
const MultiplayerState = preload("res://multiplayer_state.gd")
const ParticipantReplay = preload("res://participant_replay.gd")
const MapGeography = preload("res://map_geography.gd")
const CampaignMissions = preload("res://campaign_missions.gd")
const CampaignProgress = preload("res://campaign_progress.gd")
const CampaignFlagCache = preload("res://campaign_flag_cache.gd")
const WonderFlagCache = preload("res://wonder_flag_cache.gd")
const PresentationCues = preload("res://presentation_cues.gd")
const HudSkin = preload("res://ui/hud_skin.gd")
const TILE_W := 48.0
const TILE_H := 24.0
const ORIGIN := Vector2(640, 65)
const BOARD_CENTER := Vector2(640, 305)
const TICK_SECONDS := 0.1
const ZOOM_MIN := 0.7
const ZOOM_MAX := 2.1
const ZOOM_STEP := 0.1
const EDGE_PAN_MARGIN := 28.0
const EDGE_PAN_SPEED := 480.0
const UNIT_ART_SCALE := 0.75
const BOSS_ART_SCALE := 1.35
const PICK_RADIUS := 22.0
const HOLD_TO_AIM := 0.18
const PHONE_ZOOM := 1.35
const UPRIGHT_ZOOM := 1.2  # the first bricks still fit beside the Vecindad
const HOLD_TO_DRAW := 0.25  # seconds a finger rests before it draws a circle
const TAP_SLOP := 12.0
const DOUBLE_TAP_MSEC := 350
const GLIDE_MAX := 2200.0  # pixels a second
const AUTOSAVE_PATH := "user://solo-autosave.v1.json"
const AUTOSAVE_SECONDS := 10.0
const MAX_CATCH_UP := 3.0  # steps of the match in one frame
const EDGE_TILES := 16
const CITY_BLOCKS := ["centro", "condesa", "coyoacan", "delvalle", "offices", "polanco", "romanorte", "santafe", "tepito"]
const FOG_UNSEEN := Color(0.07, 0.06, 0.16, 0.9)
const FOG_EXPLORED := Color(0.10, 0.10, 0.24, 0.24)
const CAR_COLORS := [Color("e2557f"), Color("f2efe8"), Color("4c86c6"), Color("d9b03c")]
const GROUND_ORDERS := ["move", "attack_move", "gather", "plant", "build", "attack", "repair", "assist", "steal", "rally", "metro", "trick"]
const MARK_BLUE := Color("a7dbf2")
const MARKER_SECONDS := 1.0
const HIDDEN_SHARE := 0.4
const HiddenUnitShader = preload("res://ui/hidden_unit.gdshader")
const FogShader = preload("res://ui/fog.gdshader")
const Daylight = preload("res://ui/daylight.gd")
const Intro = preload("res://ui/intro.gd")
const Ending = preload("res://ui/ending.gd")
const TouchWords = preload("res://ui/touch_words.gd")
const Loupe = preload("res://ui/loupe.gd")
const Glass = preload("res://ui/glass.gd")
const Feel = preload("res://ui/feel.gd")
const StreetLife = preload("res://ui/street_life.gd")
const MapEvents = preload("res://ui/map_events.gd")
const MissionLinks = preload("res://mission_links.gd")
const TERRAIN_MARGIN := 7
const WONDER_LINE := "Defend it for 90 seconds to win."
const BARK_SECONDS := 2.4
const RESULT_TIPS := {
	"district_loss": "Only fighters hold the center. One fighter of yours inside resets their count.",
	"district_win": "You can also win by destroying the rival post.",
	"command_post_loss": "Keep two fighters near your post. Idle fighters defend what they can see.",
	"command_post_win": "Siege units finish a post much faster.",
	"time_limit": "Move up an age and attack before minute 10.",
	"last_call_moment": "When time runs out, the center decides. Have fighters there before that.",
	"last_call": "At 7 minutes the plaza decides. Have fighters there before the last call.",
	"simultaneous_posts": "Leave a fighter at home when you attack.",
	"wonder_loss": "Scout for the rival project and attack it while it counts down.",
	"wonder_win": "Keep fighters next to the project while it counts."}
const RESOURCE_IDS := ["comida", "materiales", "varos", "terrenos"]
const BUILD_CHOICES := ["depot", "housing", "registry", "barracks"]
const LOT_ART := "mq_prop_lot"
const FOOT := Vector2(48, 26)
const UNIT_SHADOW := [Vector2(-9, 0), Vector2(-6, -3), Vector2(0, -4), Vector2(8, -3), Vector2(12, 0), Vector2(8, 3), Vector2(0, 4), Vector2(-6, 3)]
const RESOURCE_COLORS := {"comida": Color("93d38b"), "materiales": Color("c4c8d2"), "varos": Color("f3c666"), "terrenos": Color("b9a4e8")}
const AGE_NAMES := {"foranea": "Foránea", "universitaria": "Universitaria", "godin": "Godín", "gentrificacion": "Gentrificación"}
const FACTION_NAMES := {"regios": "Regios", "poblanos": "Poblanos", "oaxaquenos": "Oaxaqueños", "veracruzanos": "Veracruzanos"}
# In Conquest nobody holds anything, so these two say what is left.
const CONQUEST_WORDS := {"match_day": "Nobody gets in or out. Alone on the pitch: 1 Varo every 2 seconds.",
	"emos_punks": "Everyone is watching the roundabout. Alone there, you sell them water: 1 Varo every 2 seconds."}
const MAP_NAMES := {"la_roma": "La Roma Small", "narvarte": "Narvarte Small", "copilco": "Copilco Small", "la_roma_medium": "La Roma Medium", "la_roma_large": "La Roma Large", "insurgentes": "Insurgentes", "estadio": "University Stadium", "castillo": "Chapultepec Castle", "xochimilco": "Xochimilco", "romita": "La Romita"}
# The maps a private room can be played on, in the order of the pictures. The host has the same list.
const ROOM_MAPS := ["la_roma", "insurgentes", "estadio", "castillo", "xochimilco"]
const CENTER_NAMES := {"insurgentes": "Insurgentes", "estadio": "the stadium", "castillo": "the monument", "xochimilco": "the dock", "romita": "the plaza"}
# Paint on the ground that is bigger than a tile: [drawing, its first tile, its size in tiles].
const GROUND_PAINT := {"estadio": ["px_terrain_pitch", Vector2i(28, 7), Vector2i(8, 6)]}
# These stand on two by two tiles, their front corner on the ground.
const HOUSES := ["house", "brujas", "biblioteca", "rectoria", "facultad", "patria", "museo", "torre"]

var sim: Skirmish = Skirmish.new()
var art = ArtCatalog.new()
var outbox = FunnelOutbox.new()
var funnel_sync: Node
var tabla: Tabla
var tabla_path := "user://tabla.v1.json"
var player_name_path := "user://player.v1.json"
var dared := false
var mission_link := ""  # MissionLinks: the next match is this mission
var daily_fight := {}  # {club, rival, level, seed, day}: the next match is this fight of the day
const Tabla = preload("res://rts_tabla.gd")
const FunnelSync = preload("res://funnel_sync.gd")
var choosing_faction := true
var home: Control
# Shortcuts into the home screen, where the pictures live.
var setup_background: TextureRect
var setup_logo: TextureRect
var setup_navigation: Control
var setup_nav_buttons: Dictionary = {}
var home_section := "quick"
var setup_start: Button
var selected_faction := Skirmish.REGIOS
var setup_panel: PanelContainer
var setup_goal: Label
var setup_difficulty: Container
var selected_difficulty := "standard"
var quick_match := false  # the short match; a phone opens with it
var learned := false      # finished or skipped the first match's lessons
var one_minute_said := false
var lesson_called := false
var lesson_fighters := 0  # how many there were when the lessons began
var selected_map := "la_roma"
var next_map_seed := 1
var selected_objective := "la_roma"
var city_events := true
var setup_objective: Container
var campaign_mode := false
var team_mode := false
var selected_mission := "act_foranea"
var selected_source_tile := Vector2i(-1, -1)
var campaign_progress_path := CampaignProgress.PATH
var campaign_flag_path := CampaignFlagCache.PATH
var campaign_flag: Dictionary = {"enabled": false, "served": false}
var campaign_flag_request: HTTPRequest
var campaign_check_pending := false
var campaign_check_after_open := false
var campaign_online_blocked := false
var wonder_flag_path := WonderFlagCache.PATH
var wonder_flag: Dictionary = {"enabled": false, "served": false}
var wonder_flag_request: HTTPRequest
var wonder_check_pending := false
var setup_mode: Container
var setup_mission: Container
var setup_campaign_note: Label
var selected_opponent := ""
var setup_factions: Dictionary = {}
# What someone on the board is saying: {id, tile, text, seconds}. One voice at a time.
var bark: Dictionary = {}
var bark_ready_msec := 0
var setup_map: Container
var setup_opponent: Container
var setup_resume: Button
var setup_save_error: Label
var setup_online_code: LineEdit
var setup_online_button: Button
var setup_online_create: Button
var setup_online_copy: Button
var setup_replay_button: Button
var replay_file_dialog: FileDialog
var save_import_dialog: FileDialog
var save_export_dialog: FileDialog
var web_import_input
var web_import_reader
var web_import_change_callback
var web_import_load_callback
var online_client: Node
var online := false
var online_side := -1
var online_seats: Array = []  # a room for four: who sits where, as the host last said
var offline_replay := false
var replay_recording: Dictionary = {}
var replay_active := false
var replay_frame_index := -1
var replay_frame_count := 0
var replay_button: Button
var match_id := ""
var completion_queued := false
var selected_id := -1
var selected_ids: Array[int] = []
var drag_start := Vector2.ZERO
var drag_current := Vector2.ZERO
var drag_active := false
var hovered_entity_id := -1
var hovered_source_id := ""
var placing := false
var build_kind := "barracks"
var target_mode := ""
var marker := Vector2i(-1, -1)
var marker_seconds := 0.0
var hidden_layer: Node2D
var hidden_units: Array[Dictionary] = []
var board_zoom := 1.1
var zoom_adjustment := 0.0
var board_pan := Vector2.ZERO
var touch_points: Dictionary = {}
var touch_start := Vector2.ZERO
var touch_moved := false
var touch_multifinger := false
var touch_pinch_distance := 0.0
var touch_group_mode := false
var touch_held := 0.0
var touch_circle := PackedVector2Array()
var touch_aim := Vector2.INF
var looks: Dictionary = {}  # club -> kind -> (team, tier) -> picture
var looks_of := ""
var light_now: Dictionary = {}
var life_seen: Array = []
var pixel_life_count := -1
var shot_looks: Dictionary = {}
var cast_of: Dictionary = {}  # picture -> [who, color]
var hud_due := false
var last_looked: Array = []  # the step of the match and the selection the last frame saw
var last_pointed: Array = []
var hover_fights := false
var covered_now: Dictionary = {}  # id -> whether a building hides them, for this step of the match
var covered_at: Array = []
var feel: Feel
var order_sound := "order-confirm"
var order_dust: Array[Dictionary] = []
var loupe: Loupe
var touch_moved_msec := 0
var glide := Vector2.ZERO
var last_tap_id := -1
var last_tap_msec := 0
var crews: Array = [[], []]
var autosave_path := AUTOSAVE_PATH
var autosave_on := DisplayServer.get_name() != "headless"
var autosave_age := 0.0
var autosaved_id := ""
var minute_marked := 0
var hud_ui: Control
var paused := false
# The menu stopped the match, so closing it starts it again.
var menu_paused := false
var last_group_signature := ""
var last_event_entities: Dictionary = {}
var last_district_state := "neutral"
var last_attack_notice_tick := -1000
var last_selected_hp := -1
var last_alert_state := ""
var order_flash_tile := Vector2i(-1, -1)
var order_flash_text := ""
var order_flash_seconds := 0.0
var order_flash_ok := true
var order_flash_pending := false
var accumulator := 0.0
var online_ahead := 0.0  # seconds since the host last wrote, so the street keeps walking between two messages
var syncing := false
var syncing_event: Dictionary = {}
var sync_note := ""
var hud: Label
var selection_title: Label
var selection_details: Label
var selection_portrait: TextureRect
var command_help: Label
var command_buttons: Dictionary = {}
var command_panel: Panel
var instructions: Label
var hover_hint: Label
var request: HTTPRequest
var invite_code := ""
var save_path := MatchSave.SAVE_PATH
var invite_input: LineEdit
var prior_unit_positions: Dictionary = {}
var unit_facing: Dictionary = {}
var unit_heading: Dictionary = {}
var order_audio: AudioStreamPlayer
var cue_policy = PresentationCues.new()
var cue_streams: Dictionary = {}
var cue_voices: Array[AudioStreamPlayer] = []
var cue_voice_priority: Array[int] = []
var cue_effects: Array[Dictionary] = []
var terrain_layer: Node2D
var terrain_region := Rect2i()
var terrain_sim := 0
var fog_layer: Node2D
var traffic_layer: Node2D
var last_meeting_notice_tick := -1000
var last_district_side := -1
var last_district_progress := 0
var last_city_event := ""
var last_claims: Array = []
var traffic_key := ""
var last_marching := false
var last_rent_rate := 0
var last_boss: Dictionary = {}
var boss_pulse := 0.0
var boss_name_at := Vector2.INF
var fog_image: Image
var fog_texture: ImageTexture
var fog_key := ""
var fog_sim := 0
var intro_seen := false
## Club, map and difficulty of the last quick match, ready for the next one.
var last_fight := {}
var remember_fight := DisplayServer.get_name() != "headless"
var ending: Ending
var ending_board := 0  # the match somebody is watching live: only that one gets an ending
var fog_band := 0
var fog_tick := 0
var income_floats: Array[Dictionary] = []
var cue_serial := 0
var pending_online_cues: Array[Dictionary] = []
var last_presentation_result := ""
var last_presented_tick := 0
var last_rent_due := 0
var last_payday_due := 0
var last_riders: Array[int] = []
# Who was selected on the way into the Metro, to select them again on the way out.
var riding_selection: Array[int] = []
var last_group_out: Array[int] = []
var audio_settings_path := "user://audio-settings.v1.json"
var ui_settings_path := "user://ui-settings.v2.json"
var legacy_ui_settings_path := "user://ui-settings.v1.json"
var ui_scale := 1.0
## The language the player picked; empty means follow the device or browser language.
var chosen_locale := ""
var reduced_motion := false
## Pixel art is the default (owner call 2026-12-28): everything a match draws has a px_ twin.
## The Maqueta art (2026-12-09) stays one switch away.
var art_style := "pixel"
# Pixel life (view-only, like Maqueta's): what each pixel character is doing, and the ones that just fell.
var pixel_actor := PixelActor.new()
var pointer_is_touch := false
var pixel_clock := 0.0
var pixel_sim := 0
var pixel_life: Dictionary = {}
var pixel_glide: Dictionary = {}
var pixel_fallen: Array[Dictionary] = []
var crisp_pixel: ShaderMaterial
var street_lamps: Array[Vector2i] = []
var lamps_sim := 0
var lamps_key := ""
var street_life: StreetLife
var street_sim := 0
var street_second := 0.0
var street_voice: AudioStreamPlayer
var unit_voice: AudioStreamPlayer
var rain := Rain.new()
var rain_ground: Array = []
var rain_board := -1
var rain_voice: AudioStreamPlayer
var street_passing: Array[Dictionary] = []
var street_spots: Dictionary = {}
var street_search := -1
var street_rush := false
var visit: Dictionary = {}  # the school's way in and out, worked out once a match
var lamps_turn := ""
var lamps_texture: ImageTexture
# Maqueta life (view-only, never in the simulation or its hash): hit flashes, debris, rubble and critters.
const STREET_GREEN := {
	"la_roma": {"prop_owned_flowers": [Vector2i(2, 14), Vector2i(17, 6), Vector2i(21, 11), Vector2i(28, 5), Vector2i(34, 11), Vector2i(17, 26)],
		"prop_jacaranda": [Vector2i(2, 13), Vector2i(17, 5), Vector2i(20, 10), Vector2i(27, 4), Vector2i(33, 10), Vector2i(16, 25)]},
	"narvarte": {"prop_owned_flowers": [Vector2i(14, 4), Vector2i(22, 5), Vector2i(23, 12), Vector2i(6, 13), Vector2i(14, 18)],
		"prop_jacaranda": [Vector2i(8, 3), Vector2i(21, 4), Vector2i(28, 3), Vector2i(14, 10), Vector2i(29, 10), Vector2i(6, 20), Vector2i(34, 6)]},
	"copilco": {"prop_owned_flowers": [Vector2i(21, 9), Vector2i(5, 25), Vector2i(29, 7), Vector2i(10, 20)],
		"prop_jacaranda": [Vector2i(19, 9), Vector2i(23, 9), Vector2i(3, 25), Vector2i(7, 25), Vector2i(29, 4), Vector2i(14, 22)]},
	"romita": {"prop_owned_flowers": [Vector2i(10, 9), Vector2i(17, 5), Vector2i(3, 12)],
		"prop_jacaranda": [Vector2i(12, 2), Vector2i(18, 7), Vector2i(4, 16)]},
}
const CRITTER_MAPS := ["romita", "la_roma", "la_roma_medium", "la_roma_large", "insurgentes", "estadio", "castillo", "xochimilco"]
const DEBRIS_COLORS := {"command_post": ["ec9a8a", "e9dcc8", "fbf6ee"], "barracks": ["ece6da", "ff3fd0", "9aa3b5"], "depot": ["f0b44c", "9aa3b5", "a8743f"],
	"housing": ["f0b44c", "b5523b", "ff4fa3"], "registry": ["e3d7c2", "fbf6ee", "5fa38a"],
	"talavera": ["f4f1e8", "1f56c8", "f2b632"], "bocina": ["3a3444", "ff3fd0", "8d879c"]}
var scenery_sim := 0
var scenery: Array[Dictionary] = []
var halves: Dictionary = {}
var fx_sim := 0
var fx_hp: Dictionary = {}
var fx_hit: Dictionary = {}
var fx_known: Dictionary = {}
var fx_debris: Array = []
var fx_rubble: Array = []
var building_life := BuildingLife.new()
var critters: Array = []
var fx_rng := RandomNumberGenerator.new()
var reduced_effects := false

func _exit_tree() -> void:
	for voice in cue_voices:
		voice.stop()
		voice.stream = null
	cue_streams.clear()

func _ready() -> void:
	_apply_saved_locale()
	_apply_display_scale(true)
	art.load_manifest()
	art.pack(["px_terrain_", "px_prop_block_", "px_prop_barricade"])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	outbox.game_version = Skirmish.GAME_VERSION
	outbox.content_version = Skirmish.CONTENT_VERSION
	outbox.queue_open_for_launch()
	# Public builds send saved play on their own, with no invite (track-launch-play-funnel).
	if AlphaConfig.CHANNEL == "public":
		funnel_sync = FunnelSync.new()
		funnel_sync.name = "FunnelSync"
		funnel_sync.outbox = outbox
		add_child(funnel_sync)
	request = HTTPRequest.new()
	request.timeout = 3.0
	add_child(request)
	request.request_completed.connect(_on_request_completed)
	campaign_flag_request = HTTPRequest.new()
	campaign_flag_request.timeout = 3.0
	add_child(campaign_flag_request)
	campaign_flag_request.request_completed.connect(_on_campaign_flag_completed)
	wonder_flag_request = HTTPRequest.new()
	wonder_flag_request.timeout = 3.0
	add_child(wonder_flag_request)
	wonder_flag_request.request_completed.connect(_on_wonder_flag_completed)
	online_client = MultiplayerClient.new()
	add_child(online_client)
	online_client.joined.connect(_on_online_joined)
	online_client.room_created.connect(_on_online_room_created)
	online_client.state_received.connect(_on_online_state)
	online_client.seats_changed.connect(_on_online_seats)
	online_client.order_ack.connect(_on_online_order_ack)
	online_client.replay_received.connect(_on_online_replay)
	online_client.replay_frame_received.connect(_on_online_replay_frame)
	online_client.problem.connect(_on_online_problem)
	var retry_timer := Timer.new()
	retry_timer.wait_time = 5.0
	retry_timer.autostart = true
	retry_timer.timeout.connect(_send_next)
	add_child(retry_timer)
	RenderingServer.set_default_clear_color(Color("17212a"))
	terrain_layer = Node2D.new()
	terrain_layer.show_behind_parent = true
	terrain_layer.draw.connect(_draw_terrain)
	add_child(terrain_layer)
	fog_layer = Node2D.new()
	fog_layer.show_behind_parent = true
	fog_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var fog_material := ShaderMaterial.new()
	fog_material.shader = FogShader
	fog_layer.material = fog_material
	fog_layer.draw.connect(_draw_fog)
	add_child(fog_layer)
	traffic_layer = Node2D.new()
	traffic_layer.show_behind_parent = true
	traffic_layer.draw.connect(_draw_traffic)
	add_child(traffic_layer)
	hidden_layer = Node2D.new()
	var hidden_material := ShaderMaterial.new()
	hidden_material.shader = HiddenUnitShader
	hidden_layer.material = hidden_material
	hidden_layer.draw.connect(_draw_hidden_units)
	add_child(hidden_layer)
	var layer := CanvasLayer.new()
	add_child(layer)
	_build_match_hud(layer)
	feel = Feel.new()
	add_child(feel)
	hud_ui.vibration_changed.connect(_set_vibration)
	hud_ui.held_done.connect(func() -> void: feel.buzz(25))
	_load_ui_settings()
	for kind in PresentationCues.RULES.keys():
		cue_streams[kind] = load("res://assets/audio/%s.wav" % kind)
	for i in range(3):
		var voice := AudioStreamPlayer.new()
		voice.stream = cue_streams["order-confirm"]
		add_child(voice)
		cue_voices.append(voice)
		cue_voice_priority.append(-1)
	order_audio = cue_voices[0]
	street_voice = AudioStreamPlayer.new()
	add_child(street_voice)
	unit_voice = AudioStreamPlayer.new()
	add_child(unit_voice)
	rain_voice = AudioStreamPlayer.new()
	rain_voice.stream = load("res://assets/audio/street/lluvia.ogg")
	(rain_voice.stream as AudioStreamOggVorbis).loop = true
	add_child(rain_voice)
	_load_audio_settings()
	instructions = Label.new()
	instructions.visible = false
	layer.add_child(instructions)
	hover_hint = Label.new()
	hover_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_hint.add_theme_font_size_override("font_size", 14)
	hover_hint.add_theme_color_override("font_color", Color("ffe391"))
	layer.add_child(hover_hint)
	_build_home(layer)
	_open_tabla()
	_refresh_setup_tips()
	if outbox.state.has("player_id"):
		campaign_flag = CampaignFlagCache.read(str(outbox.state.player_id), AlphaConfig.CHANNEL, campaign_flag_path)
		wonder_flag = WonderFlagCache.read(str(outbox.state.player_id), AlphaConfig.CHANNEL, wonder_flag_path)
	replay_file_dialog = FileDialog.new()
	replay_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	replay_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	replay_file_dialog.add_filter("*.json", "Battle for La Roma replay")
	replay_file_dialog.file_selected.connect(_open_replay_file)
	add_child(replay_file_dialog)
	save_import_dialog = FileDialog.new()
	save_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	save_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	save_import_dialog.add_filter("*.json", "Battle for La Roma save")
	save_import_dialog.file_selected.connect(_import_save_file)
	add_child(save_import_dialog)
	save_export_dialog = FileDialog.new()
	save_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	save_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	save_export_dialog.add_filter("*.json", "Battle for La Roma save")
	save_export_dialog.file_selected.connect(_export_save_file)
	# A phone's files are only reached through the phone's own window.
	for dialog: FileDialog in [replay_file_dialog, save_import_dialog, save_export_dialog]:
		dialog.use_native_dialog = OS.has_feature("mobile")
	add_child(save_export_dialog)
	replay_button = Button.new()
	replay_button.text = "Watch replay"
	replay_button.visible = false
	replay_button.position = Vector2(254, 72)
	replay_button.pressed.connect(_replay_action)
	HudSkin.apply_button(replay_button)
	layer.add_child(replay_button)
	get_viewport().size_changed.connect(_layout_setup)
	_layout_setup()
	_show_setup()
	_update_hud()
	call_deferred("_layout_setup")
	_open_mission_link()
	_lift_the_curtain()

var last_back := -1
var edges_known := Vector4.ZERO
var edges_checked := 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_DPI_CHANGE and is_node_ready():
		_apply_display_scale(false)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready():
		# A call, another app, a closed tab: the match waits where it was.
		_autosave()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		# Android says it twice for one press.
		if last_back == Engine.get_process_frames():
			return
		last_back = Engine.get_process_frames()
		if not go_back():
			get_tree().quit()

## Android's Back closes the last thing that opened. In a match it ends at the menu, never outside the game;
## at home it goes to the first section, and only from there out. False when there is nothing left to close.
func go_back() -> bool:
	if hud_ui.restart_scrim.visible:
		hud_ui.cancel_restart()
	elif hud_ui.diagnostics.visible:
		_toggle_diagnostics()
	elif choosing_faction:
		if home.at_table:
			_leave_table()
		elif home_section == "quick":
			return false
		_setup_navigation_action("quick")
	elif hud_ui.story_panel.visible:
		hud_ui.close_story()
	elif hud_ui.result_panel.visible:
		_show_setup()
	elif hud_ui.choice_panel.visible or hud_ui.need_panel.visible or hud_ui.worker_call.visible or placing or target_mode != "":
		placing = false
		target_mode = ""
		hud_ui.choice_panel.hide()
		hud_ui.hide_needs()
		_update_hud()
	else:
		_toggle_diagnostics()
	return true

## Web, macOS and phones report window pixels, so a Retina screen needs its scale or everything draws at half size.
func _apply_display_scale(opening: bool) -> void:
	if DisplayServer.get_name() == "headless" or not (OS.has_feature("web") or OS.has_feature("macos") or OS.has_feature("mobile")):
		return
	var window := get_tree().root
	# Android counts 160 dots to the inch as one, and only says the dots.
	var dots := DisplayServer.screen_get_dpi(window.current_screen) / 160.0 if OS.has_feature("android") else DisplayServer.screen_get_scale(window.current_screen)
	var factor := clampf(dots, 1.0, 4.0)
	window.content_scale_factor = factor
	# The project's window size is in points: give it the same room on a Retina screen.
	if opening and factor > 1.0 and OS.has_feature("macos") and window.mode == Window.MODE_WINDOWED:
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = Vector2i(Vector2(window.size) * factor).min(usable.size)
		window.position = usable.position + (usable.size - window.size) / 2

func _build_match_hud(layer: CanvasLayer) -> void:
	hud_ui = BattleHud.new()
	layer.add_child(hud_ui)
	hud_ui.command.connect(_activate_command)
	hud_ui.dequeue.connect(_take_from_queue)
	hud_ui.subset_requested.connect(_select_subset)
	hud_ui.navigate.connect(_navigate_minimap)
	hud_ui.look_requested.connect(_navigate_minimap)
	hud_ui.idle_requested.connect(_select_next_idle)
	hud_ui.crew_requested.connect(_pick_crew)
	hud_ui.hands_requested.connect(_open_worker_call)
	hud_ui.worker_call.called.connect(_call_worker)
	hud_ui.lesson.looked.connect(_navigate_minimap)
	hud_ui.lesson.skipped.connect(_end_lessons.bind(true))
	_set_hands(TouchWords.on_phone())
	loupe = Loupe.new()
	hud_ui.add_child(loupe)
	hud_ui.minimap.terrain_classifier = Callable(self, "_terrain_id")
	hud_ui.menu_requested.connect(_toggle_diagnostics)
	hud_ui.pause_requested.connect(_toggle_pause)
	hud_ui.restart_requested.connect(_restart_match)
	hud_ui.save_requested.connect(_save_match)
	hud_ui.resume_requested.connect(_resume_match)
	hud_ui.export_save_requested.connect(_export_save)
	hud_ui.import_save_requested.connect(_choose_save_import)
	hud_ui.ui_scale_changed.connect(_set_ui_scale)
	hud_ui.language_changed.connect(_set_locale)
	hud_ui.reduced_motion_changed.connect(_set_reduced_motion)
	hud_ui.art_style_changed.connect(_set_art_style)
	hud_ui.reduced_effects_changed.connect(_set_reduced_effects)
	hud_ui.new_match_requested.connect(_show_setup)
	hud_ui.next_act_requested.connect(_next_act)
	hud_ui.story_closed.connect(func() -> void: accumulator = 0.0)
	hud = hud_ui.diagnostics_label
	selection_title = hud_ui.selection_title
	selection_details = hud_ui.selection_details
	selection_portrait = hud_ui.selection_portrait
	command_help = hud_ui.command_help
	command_buttons = hud_ui.command_buttons
	command_panel = hud_ui.command_panel
	invite_input = hud_ui.invite_input
	hud_ui.invite_save.pressed.connect(_save_invite_code)
	hud_ui.support_copy.pressed.connect(_copy_support_id)
	hud_ui.sound_mute.toggled.connect(_audio_changed.unbind(1))
	hud_ui.sound_volume.value_changed.connect(_audio_changed.unbind(1))
	if AlphaConfig.CHANNEL not in ["development", "public"]:
		var invite_path := "user://alpha-invite-code.txt"
		if FileAccess.file_exists(invite_path):
			invite_code = FileAccess.get_file_as_string(invite_path).strip_edges()
	hud_ui.invite_input.visible = AlphaConfig.CHANNEL not in ["development", "public"]
	hud_ui.invite_save.visible = AlphaConfig.CHANNEL not in ["development", "public"]

func _toggle_diagnostics() -> void:
	hud_ui.diagnostics.visible = not hud_ui.diagnostics.visible
	_update_hud()

func _set_last_fight() -> void:
	home.length.select(0 if quick_match else 1)
	if last_fight.is_empty() and not learned and quick_match:
		# Nobody's first rival should be the fair one.
		_choose_difficulty(0)
	if not remember_fight or last_fight.is_empty():
		return
	if last_fight.get("club") in Skirmish.FACTION_IDS:
		_select_faction(last_fight.club)
	_choose_map(Skirmish.MAP_IDS.find(str(last_fight.get("map", ""))))
	_choose_difficulty(Skirmish.AI_LEVELS.find(str(last_fight.get("spice", ""))))

func _load_ui_settings() -> void:
	quick_match = TouchWords.on_phone()
	var legacy := not FileAccess.file_exists(ui_settings_path) and FileAccess.file_exists(legacy_ui_settings_path)
	var path := legacy_ui_settings_path if legacy else ui_settings_path
	if FileAccess.file_exists(path):
		var settings = JSON.parse_string(FileAccess.get_file_as_string(path))
		if settings is Dictionary and settings.get("scale") is float:
			# The old 200% is the new readable 100% baseline.
			ui_scale = clampf(float(settings.scale) / 2.0, 1.0, 1.5) if legacy else float(settings.scale)
		if settings is Dictionary and settings.get("reduced_motion") is bool:
			reduced_motion = bool(settings.reduced_motion)
		if settings is Dictionary and settings.get("city_events") is bool:
			city_events = settings.city_events
		# Older files saved "art_style" with every other setting, chosen or not, so only a
		# choice made since pixel art became the default counts.
		if settings is Dictionary and settings.get("look") in ["maqueta", "pixel"]:
			art_style = settings.look
		if settings is Dictionary and settings.get("intro_seen") is bool:
			intro_seen = settings.intro_seen
		if settings is Dictionary and settings.get("last_fight") is Dictionary:
			last_fight = settings.last_fight
		learned = bool(settings.learned) if settings is Dictionary and settings.get("learned") is bool else not last_fight.is_empty()
		quick_match = settings.length == "quick" if settings is Dictionary and settings.get("length") is String else TouchWords.on_phone()
		if settings is Dictionary and settings.get("reduced_effects") is bool:
			reduced_effects = bool(settings.reduced_effects)
		else:
			reduced_effects = reduced_motion
		if settings is Dictionary and settings.get("vibration") is bool:
			feel.vibration = settings.vibration
	_set_ui_scale(ui_scale, false)
	if home != null:
		home.surprises.select(0 if city_events else 1)
	hud_ui.reduced_motion_choice.set_quietly(reduced_motion)
	hud_ui.reduced_effects_choice.set_quietly(reduced_effects)
	hud_ui.vibration_choice.set_quietly(feel.vibration)
	hud_ui.art_style_choice.set_quietly(art_style == "pixel")
	_apply_art_style()
	if legacy:
		_save_ui_settings()

func _set_ui_scale(value: float, persist: bool = true) -> void:
	var allowed := [1.0, 1.25, 1.5]
	var index := allowed.find(value)
	ui_scale = allowed[index] if index >= 0 else 1.0
	hud_ui.set_ui_scale(ui_scale)
	_layout_setup()
	if persist:
		_save_ui_settings()

func _set_art_style(maqueta: bool) -> void:
	art_style = "maqueta" if maqueta else "pixel"
	_apply_art_style()
	_save_ui_settings()

func _apply_art_style() -> void:
	art.style = art_style
	art.aliases.clear()
	# Maqueta sprites are 2x with mipmaps: filter them smoothly. Pixel art keeps even pixels at any zoom.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if art_style == "maqueta" else CanvasItem.TEXTURE_FILTER_LINEAR
	if crisp_pixel == null:
		crisp_pixel = ShaderMaterial.new()
		crisp_pixel.shader = CrispPixelShader
	for layer in [self, terrain_layer, traffic_layer]:
		if layer != null:
			layer.material = crisp_pixel if art_style == "pixel" else null
	pixel_sim = 0
	terrain_sim = 0
	fx_sim = 0
	critters.clear()
	if terrain_layer != null:
		terrain_layer.queue_redraw()
	if home != null:
		home.dress(art)
	queue_redraw()

func _set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	_save_ui_settings()
	queue_redraw()

func _set_vibration(value: bool) -> void:
	feel.vibration = value
	feel.buzz(25)  # so that switching it on is felt
	_save_ui_settings()

func _set_reduced_effects(value: bool) -> void:
	reduced_effects = value
	if value:
		cue_effects.clear()
	income_floats.clear()
	_save_ui_settings()
	queue_redraw()

func _save_ui_settings() -> void:
	var file := FileAccess.open(ui_settings_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": 2, "scale": ui_scale, "reduced_motion": reduced_motion, "reduced_effects": reduced_effects, "look": art_style, "city_events": city_events, "locale": chosen_locale, "intro_seen": intro_seen, "vibration": feel.vibration, "last_fight": last_fight, "learned": learned, "length": "quick" if quick_match else "long"}))

func _apply_saved_locale() -> void:
	if FileAccess.file_exists(ui_settings_path):
		var settings = JSON.parse_string(FileAccess.get_file_as_string(ui_settings_path))
		if settings is Dictionary and settings.get("locale") is String:
			chosen_locale = settings.locale if settings.locale in GameText.SUPPORTED else ""
	GameText.apply(GameText.initial_locale(chosen_locale))

func _set_locale(locale: String) -> void:
	if locale not in GameText.SUPPORTED:
		return
	chosen_locale = locale
	GameText.apply(locale)
	_save_ui_settings()
	_refresh_language()

## Plain Control text re-translates by itself; text composed at runtime is rebuilt here.
func _refresh_language() -> void:
	if hud_ui != null:
		hud_ui.language_choice.select(GameText.SUPPORTED.find(GameText.current()))
	if home != null:
		_refresh_setup_tips()
		_choose_map(Skirmish.MAP_IDS.find(selected_map))
		_refresh_campaign_setup()
		_layout_setup()
	if sim != null:
		_update_hud()
	queue_redraw()

## The long explanations wait behind the pictures.
func _refresh_setup_tips() -> void:
	setup_map.set_item_tooltip(0, str(MapGeography.map_copy("la_roma", GameText.current()).get("description", "")))
	for i in [1, 2]:
		setup_map.set_item_tooltip(i, "An authored CDMX-inspired skirmish. Any faction can play here.")
	for entry in [[3, 56], [4, 96]]:
		setup_map.set_item_tooltip(entry[0], tr("A %d×%d La Roma battlefield with a bicitaxi scout, distant expansions and discoverable resource sites. Site locations vary each new match.") % [entry[1], entry[1]])
	var levels := ["Builds at a measured pace so you can practice counters.", "Scouts and changes plans when you show a threat.", "Reacts sooner and presses an advantage."]
	for i in levels.size():
		setup_difficulty.set_item_tooltip(i, tr(levels[i]) + tr(" Same rules and sight."))

func _load_audio_settings() -> void:
	if FileAccess.file_exists(audio_settings_path):
		var settings = JSON.parse_string(FileAccess.get_file_as_string(audio_settings_path))
		if settings is Dictionary and settings.get("muted") is bool and settings.get("volume") is float:
			hud_ui.sound_mute.button_pressed = settings.muted
			hud_ui.sound_volume.value = clampf(settings.volume, 0.0, 100.0)
	_audio_changed(false)

func _audio_changed(persist: bool = true) -> void:
	for voice in cue_voices:
		voice.volume_db = linear_to_db(maxf(0.001, float(hud_ui.sound_volume.value) / 100.0))
		if hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0:
			voice.stop()
	feel.muted = hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0
	feel.loudness = linear_to_db(maxf(0.001, float(hud_ui.sound_volume.value) / 100.0))
	if feel.muted:
		street_voice.stop()
	if not persist:
		return
	var file := FileAccess.open(audio_settings_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"muted": hud_ui.sound_mute.button_pressed, "volume": hud_ui.sound_volume.value}))

## The Web page keeps its own picture up until ours is really on the screen.
func _lift_the_curtain() -> void:
	if OS.has_feature("web"):
		for frame in 3:
			await get_tree().process_frame
		JavaScriptBridge.eval("window.laRomaReady && window.laRomaReady()", true)

## Whoever comes from a mission's link lands in it: no opening, no menu. A match they left halfway is not thrown away for it.
func _open_mission_link() -> void:
	var key := MissionLinks.asked() if get_tree().current_scene == self else ""
	if key.is_empty():
		_play_intro()
		return
	PageCount.mission("open", key)
	mission_link = key
	if setup_resume.disabled:
		_start_mission_link()
	else:
		setup_save_error.text = tr("The match you left is still here. The big button starts this one: %s.") % tr(Canon.city(MissionLinks.ALL[key].event).name)

func _start_mission_link() -> void:
	_choose_mode(0)
	_start_match(selected_faction, selected_difficulty if learned else "learner")
	# Their people are already picked, and the camera sits between them and the show: one tap sends them.
	var crew := _crew("fighters")
	var middle := Vector2i.ZERO
	for id in crew:
		middle += sim.entities[id].pos
	if not crew.is_empty():
		selected_ids = crew
		selected_id = crew[0]
		# On a phone the message covers the top of the street, so the show sits lower.
		_navigate_minimap((middle / crew.size() + _center_tile() * 2) / 3 - (Vector2i(3, 3) if hud_ui.is_compact() else Vector2i.ZERO))
	_update_hud()
	hud_ui.show_notice(tr("Send your fighters to %s. Alone there for %d seconds, you win.") % [tr(CENTER_NAMES[sim.map_id]), int(sim.content.objectives.district_hold_ticks / 10)], true, _center_tile())

## Only for a person opening the game: a client built inside a test, a replay or another scene goes straight to work.
func _play_intro() -> void:
	if get_tree().current_scene != self or DisplayServer.get_name() == "headless" or art_style != "pixel" or reduced_motion or invite_code != "" or intro_seen and TouchWords.on_phone():
		return
	var above := CanvasLayer.new()
	above.layer = 60
	add_child(above)
	var intro := Intro.new()
	above.add_child(intro)
	intro.begin(art, intro_seen, cue_voices[0].volume_db, hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0)
	intro.tree_exited.connect(above.queue_free)
	if not intro_seen:
		intro_seen = true
		_save_ui_settings()

## The street after the match. A replay, a save already over and the campaign, which has its own pictures, go straight to the card.
func _step_ending() -> void:
	if choosing_faction or campaign_mode or offline_replay or replay_active or art_style != "pixel":
		ending_board = 0
		_close_ending()
		return
	if sim.result == "":
		ending_board = _board_id()
		_close_ending()
	elif ending_board == _board_id():
		ending_board = 0
		if get_tree().current_scene == self and DisplayServer.get_name() != "headless":
			_play_ending()

func _play_ending() -> void:
	ending = Ending.new()
	ending.z_index = hud_ui.result_panel.z_index - 1
	hud_ui.add_child(ending)
	hud_ui.set_result_over_street(true)
	ending.settled.connect(_update_hud, CONNECT_DEFERRED)
	ending.finished.connect(_close_ending)
	var mine: Array = _ending_cast(Skirmish.HUMAN)
	var theirs: Array = _ending_cast(Skirmish.COMPUTER)
	if sim.team_mode:
		# Two clubs a side: the ones who fight, and the one who carried the boxes.
		mine = _mixed(mine, _ending_cast(Skirmish.ALLY))
		theirs = _mixed(theirs, _ending_cast(Skirmish.SECOND_OPPONENT))
	ending.show_ending(art, sim.result, mine, theirs, cue_voices[0].volume_db, hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0, reduced_motion)

## One from each club in turn, and nobody twice.
static func _mixed(one: Array, other: Array) -> Array:
	var crowd: Array = []
	for i in maxi(one.size(), other.size()):
		for club: Array in [one, other]:
			if i < club.size() and club[i] not in crowd:
				crowd.append(club[i])
	return crowd

## A club's people by their pixel names, the fighters first.
func _ending_cast(side: int) -> Array:
	var cast: Array = []
	for kind in ["melee", "worker", "ranged", "support", "armored", "siege"]:
		var id := _club_unit_art(kind, "blue", _club(side), 1)
		if id == "":
			id = art.resolve(_canon_art_id(kind, "blue"))
		var who := id.trim_prefix("px_unit_").trim_suffix("_blue")
		if who not in cast:
			cast.append(who)
	return cast

func _close_ending() -> void:
	if ending == null:
		return
	var over := ending
	ending = null
	hud_ui.set_result_over_street(false)
	if not over.done:
		over.finish()

func _baseline_presentation() -> void:
	cue_policy.reset()
	cue_effects.clear()
	pending_online_cues.clear()
	for voice in cue_voices:
		voice.stop()
	last_event_entities.clear()
	for id in sim.entities:
		last_event_entities[id] = sim.entities[id].duplicate(true)
	last_district_state = sim.district_state
	last_presentation_result = sim.result
	last_presented_tick = sim.tick_number
	last_rent_due = sim.rent_due(Skirmish.HUMAN)
	last_payday_due = sim.payday_due(Skirmish.HUMAN)
	last_district_side = sim.district_side
	last_district_progress = sim.district_progress
	last_claims = sim.lots.map(func(lot: Dictionary) -> int: return lot.claim)
	last_city_event = ""
	last_marching = sim.march_ticks_left() > 0
	last_rent_rate = sim.rent_rate(Skirmish.HUMAN)
	last_boss = sim.entities[sim.mission_boss].duplicate(true) if sim.entities.has(sim.mission_boss) else {}
	boss_pulse = 0.0
	riding_selection.clear()
	last_group_out.clear()
	last_riders.assign(sim.metro_riders.filter(func(rider: Dictionary) -> bool: return rider.entity.side == Skirmish.HUMAN).map(func(rider: Dictionary) -> int: return int(rider.entity.id)))

func _emit_cue(kind: String, key: String, tile: Vector2i = Vector2i(-1, -1)) -> bool:
	if tile.x >= 0 and kind not in ["order-confirm", "order-reject"] and not sim.is_visible(Skirmish.HUMAN, tile):
		return false
	if not cue_policy.claim(kind, key, sim.tick_number):
		return false
	# Only trouble gets a ring on the board. Finished work already shows as a
	# notice, a new unit or an income number.
	if not reduced_effects and tile.x >= 0 and kind in ["threat", "destruction", "objective"]:
		cue_effects.append({"tile": tile, "kind": kind, "seconds": 0.55})
		if cue_effects.size() > 5:
			cue_effects.pop_front()
		queue_redraw()
	if hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0 or not cue_streams.has(kind):
		return true
	var chosen := -1
	for i in range(cue_voices.size()):
		if not cue_voices[i].playing:
			chosen = i
			break
	if chosen == -1:
		var lowest := cue_policy.priority(kind)
		for i in range(cue_voices.size()):
			if cue_voice_priority[i] < lowest:
				lowest = cue_voice_priority[i]
				chosen = i
	if chosen >= 0:
		cue_voices[chosen].stop()
		cue_voices[chosen].stream = feel.streams["order-attack"] if kind == "order-confirm" and order_sound == "order-attack" else cue_streams[kind]
		order_sound = "order-confirm"
		cue_voice_priority[chosen] = cue_policy.priority(kind)
		cue_voices[chosen].play()
	return true

func _toggle_pause() -> void:
	if menu_paused:
		# The pause button under an open menu means "go on".
		hud_ui.diagnostics.hide()
		return
	if online or offline_replay:
		if replay_active:
			paused = not paused
			replay_button.text = "Play replay" if paused else "Pause replay"
		else:
			hud_ui.show_notice("A shared match keeps running for both players.")
		return
	paused = not paused
	hud_ui.set_play_state(paused)
	hud_ui.show_notice("Paused" if paused else "Resumed")

func _restart_match() -> void:
	if choosing_faction:
		return
	if online or offline_replay:
		_show_setup()
		return
	_count_left_match()
	quick_match = sim.is_quick() if sim.mission_id.is_empty() else quick_match
	if not sim.is_quick():
		selected_map = sim.map_id
	selected_opponent = sim.factions[Skirmish.COMPUTER]
	team_mode = sim.team_mode
	if tabla != null and tabla.dailies.has(match_id):
		daily_fight = {"club": sim.factions[Skirmish.HUMAN], "rival": sim.factions[Skirmish.COMPUTER], "level": sim.ai_difficulty, "seed": sim.initial_seed, "day": tabla.dailies[match_id]}
	mission_link = MissionLinks.of(sim)
	_start_match(sim.factions[Skirmish.HUMAN], sim.ai_difficulty)
	hud_ui.show_notice("New match started")

func _navigate_minimap(tile: Vector2i) -> void:
	var view_center := _playfield_screen_rect().get_center()
	board_pan = (view_center - BOARD_CENTER - _board_view_offset()) - (_tile_to_screen(tile) - BOARD_CENTER) * board_zoom
	hud_ui.minimap.camera_tile = tile
	hud_ui.minimap.queue_redraw()
	queue_redraw()

## A finger leaves the pointer wherever it last tapped. Only a real mouse can rest at the edge of the screen.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		pointer_is_touch = true
		if hud_ui != null:
			_set_hands(true)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer_is_touch = false
		if hud_ui != null:
			_set_hands(TouchWords.on_phone())

func _set_hands(value: bool) -> void:
	if hud_ui.hands == value:
		return
	hud_ui.set_hands(value)
	# People are bigger under a finger.
	_apply_resize_zoom(get_viewport().get_visible_rect().size)
	if not choosing_faction:
		_navigate_minimap(hud_ui.minimap.camera_tile)
		_update_hud()

func _pan_at_screen_edge(delta: float) -> void:
	if pointer_is_touch or not touch_points.is_empty() or drag_active or hud_ui.diagnostics.visible or hud_ui.choice_panel.visible or hud_ui.result_panel.visible or hud_ui.story_panel.visible:
		return
	if not get_window().has_focus() or Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
		return
	var view := get_viewport().get_visible_rect().size
	var mouse := get_viewport().get_mouse_position()
	if mouse.x < 0.0 or mouse.y < 0.0 or mouse.x >= view.x or mouse.y >= view.y or _touch_hits_ui(mouse):
		return
	var play_top: float = hud_ui.top.get_global_rect().end.y
	var play_bottom: float = hud_ui.play_bottom_on_glass() if hud_ui.is_compact() else view.y
	var direction := _edge_pan_direction(mouse, view, play_top, play_bottom)
	if direction == Vector2.ZERO:
		return
	var old_pan := board_pan
	board_pan += direction * EDGE_PAN_SPEED * delta
	var center := _screen_to_tile(Vector2(view.x * 0.5, (play_top + play_bottom) * 0.5))
	if center.x < 0 or center.y < 0 or center.x >= int(sim.content.map.width) or center.y >= int(sim.content.map.height):
		board_pan = old_pan
		return
	hud_ui.minimap.camera_tile = center
	hud_ui.minimap.queue_redraw()
	queue_redraw()

## A finger can't leave the city: the middle of the view stays on the map, and the little map follows.
func _keep_in_city() -> void:
	var middle := _playfield_screen_rect().get_center()
	var at := (_screen_to_board(middle) - ORIGIN) / Vector2(TILE_W, TILE_H) * 2.0
	var tile := Vector2(at.x + at.y, at.y - at.x) * 0.5
	var kept := tile.clamp(Vector2.ZERO, Vector2(sim.map_width - 1, sim.map_height - 1))
	if not kept.is_equal_approx(tile):
		var board := ORIGIN + Vector2((kept.x - kept.y) * TILE_W, (kept.x + kept.y) * TILE_H) * 0.5
		board_pan += middle - _board_to_screen(board)
	hud_ui.minimap.camera_tile = Vector2i(kept.round())
	hud_ui.minimap.queue_redraw()
	queue_redraw()

func _edge_pan_direction(mouse: Vector2, view: Vector2, play_top: float, play_bottom: float) -> Vector2:
	var direction := Vector2.ZERO
	if mouse.x < EDGE_PAN_MARGIN:
		direction.x = 1.0
	elif mouse.x >= view.x - EDGE_PAN_MARGIN:
		direction.x = -1.0
	if mouse.y < play_top + EDGE_PAN_MARGIN:
		direction.y = 1.0
	elif mouse.y >= play_bottom - EDGE_PAN_MARGIN:
		direction.y = -1.0
	return direction.normalized()

## Which match the pictures belong to. Online, every message from the host builds the match again, but it is still the same one.
func _board_id() -> int:
	# Until the first message the board behind the menu is still the menu's own.
	if (online or offline_replay) and not choosing_faction:
		return hash([match_id, sim.map_id, replay_active or offline_replay])
	return sim.get_instance_id()

func _center_tile() -> Vector2i:
	return Vector2i((int(sim.content.map.district_min[0]) + int(sim.content.map.district_max[0])) / 2,
		(int(sim.content.map.district_min[1]) + int(sim.content.map.district_max[1])) / 2)

func _center_name() -> String:
	return "Cibeles" if sim.map_id.begins_with("la_roma") else tr(CENTER_NAMES.get(sim.map_id, "the center"))

func _starting_camera_tile() -> Vector2i:
	if sim.map_id in RulesContent.EXPANSION_MAP_IDS:
		return sim._team_start_point("workers", Skirmish.HUMAN)
	var home_post: int = sim._find(Skirmish.HUMAN, "command_post")
	if home_post != -1 and hud_ui.is_compact():
		return sim.entities[home_post].pos
	if home_post != -1:
		# Open on the whole base, looking down the way to the center.
		var home: Vector2i = sim.entities[home_post].pos
		return home + (_center_tile() - home) * 3 / 10
	return Vector2i(7, 7)

func _build_home(layer: CanvasLayer) -> void:
	home = HomeScreen.new()
	layer.add_child(home)
	setup_background = home.background
	setup_logo = home.logo
	setup_navigation = home.rail
	setup_nav_buttons = home.rail.stations
	setup_panel = home.panel
	setup_goal = home.goal_words
	setup_difficulty = home.spice
	setup_objective = home.goal
	setup_mode = home.teams
	setup_mission = home.acts
	setup_campaign_note = home.act_words
	setup_map = home.board
	setup_opponent = home.rival
	setup_resume = home.resume
	setup_save_error = home.status
	setup_online_code = home.code
	setup_online_button = home.join
	setup_online_create = home.create
	setup_online_copy = home.copy
	setup_replay_button = home.replay
	setup_start = home.start
	for i in Skirmish.FACTION_IDS.size():
		setup_factions[Skirmish.FACTION_IDS[i]] = home.club.cards[i]
	for entry in [["quick", "PARTIDA RÁPIDA", "play"], ["campaign", "CAMPAÑA", "campaign"], ["multiplayer", "MULTIJUGADOR", "online"],
		["tabla", "LA TABLA", "tabla"], ["help", "CÓMO JUGAR", "howto"], ["settings", "AJUSTES", "settings"], ["full", "PANTALLA COMPLETA", "full"], ["exit", "SALIR", "exit"]]:
		if entry[0] == "exit" and (OS.has_feature("web") or OS.has_feature("mobile")):
			continue
		if entry[0] == "full" and full_screen_way() == "":
			continue
		if entry[0] == "tabla" and not Tabla.available():
			continue
		home.rail.add_station(entry[0], entry[1], entry[2])
	home.rail.go.connect(_setup_navigation_action)
	var chapter := CampaignMissions.load_manifest()
	if chapter.ok:
		for mission in chapter.data.missions:
			setup_mission.add_item(str(mission.title))
	setup_difficulty.select(1)
	home.club.item_selected.connect(func(index: int) -> void: _select_faction(Skirmish.FACTION_IDS[index]))
	setup_difficulty.item_selected.connect(_choose_difficulty)
	home.length.item_selected.connect(_choose_length)
	setup_map.item_selected.connect(_choose_map)
	setup_mode.item_selected.connect(_choose_mode)
	setup_objective.item_selected.connect(_choose_objective)
	setup_mission.item_selected.connect(_choose_mission)
	setup_opponent.item_selected.connect(_choose_opponent)
	home.surprises.select(0 if city_events else 1)
	home.surprises.item_selected.connect(func(index: int) -> void:
		city_events = index == 0
		home.surprises.select(index)
		_save_ui_settings())
	setup_resume.pressed.connect(_resume_match)
	setup_start.pressed.connect(_press_start)
	setup_replay_button.pressed.connect(_choose_replay_file)
	setup_online_create.pressed.connect(_create_online_room)
	setup_online_copy.pressed.connect(func() -> void: DisplayServer.clipboard_set(setup_online_code.text.strip_edges()))
	setup_online_button.pressed.connect(_join_online_match)
	home.chair_picked.connect(func(side: int) -> void: online_client.sit(side))
	home.table_start.pressed.connect(func() -> void: online_client.begin())
	home.table_copy.pressed.connect(func() -> void: DisplayServer.clipboard_set(invite_code))
	home.table_leave.pressed.connect(_leave_table)
	setup_online_code.text_submitted.connect(_join_online_match.unbind(1))
	var public := AlphaConfig.CHANNEL == "public"
	setup_online_code.placeholder_text = "Room code from a friend" if public else "Private match invite code"
	setup_online_code.secret = not public
	setup_online_code.text = invite_code
	setup_online_create.visible = public
	home.room_size.visible = public
	setup_online_copy.visible = public
	setup_online_copy.disabled = true
	setup_online_button.text = "Join room" if public else "Join private match · invite and host required"
	setup_replay_button.text = "Open saved replay" if public else "Open saved private replay"
	setup_panel.visibility_changed.connect(_refresh_home)
	hud_ui.diagnostics.visibility_changed.connect(_menu_changed)
	home.dress(art)
	_select_faction(selected_faction)
	_choose_map(0)
	_set_last_fight()
	_refresh_campaign_setup()

func _setup_navigation_action(action: String) -> void:
	match action:
		"quick", "campaign", "multiplayer", "tabla", "help":
			mission_link = ""
			hud_ui.diagnostics.hide()
			home_section = action
			home.more_open = false
			setup_save_error.text = ""
			if action != "help":
				_choose_mode(1 if action == "campaign" else 0)
			home.scroll.scroll_vertical = 0
			_refresh_home()
			if action == "tabla":
				tabla.look(home.tabla.which)
			if action == "multiplayer" and not DisplayServer.is_touchscreen_available():
				setup_online_code.grab_focus()
		"settings":
			_update_hud()
			hud_ui.diagnostics.show()
		"full":
			if full_screen_way() == "keep":
				JavaScriptBridge.eval("window.laRomaKeep(%s)" % JSON.stringify(GameText.current()), true)
			else:
				get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"exit":
			get_tree().quit()

## How this browser gives a game the whole screen: "can", "keep" (from its home screen) or "" when the
## game already has it, or it is a computer, or the page around it doesn't allow it.
static func full_screen_way() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("""(function () {
		if (!navigator.maxTouchPoints || !matchMedia('(pointer: coarse)').matches || navigator.standalone === true || !document.fullscreenElement && matchMedia('(display-mode: fullscreen), (display-mode: standalone)').matches) return '';
		if (window.laRomaKeepWay && window.laRomaKeepWay()) return 'keep';
		return document.fullscreenEnabled ? 'can' : '';
	})()""", true))

## La Tabla: every solo match you finish counts, and one fight a day is the same for everybody.
func _open_tabla() -> void:
	if not Tabla.available():
		return
	tabla = Tabla.new()
	tabla.path = tabla_path
	tabla.name_path = player_name_path
	home.tabla.tabla = tabla
	home.tabla.board_picked.connect(tabla.look)
	hud_ui.device_name.tabla = tabla
	hud_ui.device_name.visible = hud_ui.at_home
	hud_ui.device_name.taken.connect(func() -> void: tabla.look(home.tabla.which))
	home.tabla.share_pressed.connect(func() -> void: home.tabla.say_shared(tabla.share()))
	hud_ui.share_requested.connect(func() -> void:
		var key := MissionLinks.of(sim)
		var said: String = tabla.share() if key.is_empty() else tabla.hand_over(tr(str(MissionLinks.ALL[key].share)), MissionLinks.address(key), "Link copied. Paste it in the group chat.")
		if not said.is_empty():
			hud_ui.result_points.text = tr(said))
	hud_ui.fight_again_requested.connect(_restart_match)
	tabla.changed.connect(_tabla_changed)
	tabla.counted.connect(func() -> void:
		if choosing_faction and home_section == "tabla":
			tabla.look(home.tabla.which))
	add_child(tabla)
	_count_closed_match.call_deferred()

## Leaving for the menu or for another match: what was played counts a little.
func _count_left_match() -> void:
	if tabla != null and not choosing_faction and not online and not offline_replay and not match_id.is_empty():
		tabla.left(sim, match_id)

## Whoever closed the tab in the middle of a match gets it counted the next time they come.
func _count_closed_match() -> void:
	if not choosing_faction or not FileAccess.file_exists(autosave_path):
		return
	var kept: Dictionary = MatchSave.read(autosave_path)
	if kept.ok:
		tabla.left(kept.game, kept.match_id)

func _tabla_changed() -> void:
	# An answer can come while the game is opening or closing.
	if not is_node_ready() or not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(sim):
		return
	if choosing_faction:
		# Whoever comes from a friend's link lands on the fight.
		if not tabla.challenge.is_empty() and not dared:
			dared = true
			_setup_navigation_action("tabla")
		_refresh_home()
	else:
		_update_hud()

func _start_daily() -> void:
	if not tabla.today.get("setup") is Dictionary:
		return
	var setup: Dictionary = tabla.today.setup
	daily_fight = {"club": str(setup.club), "rival": str(setup.rival), "level": str(setup.level), "seed": int(tabla.today.seed), "day": str(tabla.today.day)}
	_start_match(daily_fight.club)

func _press_start() -> void:
	if not mission_link.is_empty():
		_start_mission_link()
		return
	if home_section == "tabla":
		_start_daily()
		return
	if home_section == "help":
		_practice()
	else:
		_choose_faction(selected_faction)

## Practice is the short match with its lessons, from the first one.
func _practice() -> void:
	_choose_mode(0)
	_choose_length(0)
	learned = false
	_start_match(selected_faction, "learner")

func _choose_length(index: int) -> void:
	quick_match = index == 0
	home.length.select(index)
	if quick_match and team_mode:
		_choose_mode(0)
	if remember_fight:
		_save_ui_settings()
	_layout_setup()

func _playing_quick() -> bool:
	return quick_match and not campaign_mode and not team_mode

## Which home section is open: its station is lit and only its choices show.
func _refresh_home() -> void:
	if home == null:
		return
	var at_home := setup_panel.visible
	var settings: bool = at_home and hud_ui.diagnostics.visible
	setup_background.visible = at_home
	# Settings takes this sheet's place; the sheet must also stop catching clicks.
	setup_panel.modulate.a = 0.0 if settings else 1.0
	setup_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if settings else Control.MOUSE_FILTER_STOP
	setup_panel.get_child(0).visible = not settings
	home.section = home_section
	home.short = settings or home_section in ["help", "multiplayer"]
	home.layout(get_viewport().get_visible_rect().size, ui_scale)
	hud_ui.home_rect = home.get_meta("place")
	hud_ui.set_home(at_home, home)
	home.refresh(team_mode)
	setup_start.disabled = home_section == "tabla" and (tabla == null or not tabla.today.get("setup") is Dictionary)
	setup_start.text = "PLAY TODAY'S FIGHT" if home_section == "tabla" else "PRACTICE NOW" if home_section == "help" else tr("PLAY ACT %s") % ["I", "II", "III", "IV"][maxi(0, CampaignMissions.MISSION_IDS.find(selected_mission))] if campaign_mode else "¡INICIAR BATALLA!"
	home.rail.light("settings" if settings else home_section)

## Opening the menu stops a solo match; closing it goes on. A shared match can't wait.
func _menu_changed() -> void:
	var open: bool = hud_ui.diagnostics.visible
	if open:
		# Over a lesson or a panel that opened before.
		hud_ui.diagnostics.move_to_front()
	if open and not choosing_faction and not online and not offline_replay and not paused:
		menu_paused = true
		paused = true
		hud_ui.set_play_state(true)
	elif not open and menu_paused:
		menu_paused = false
		paused = false
		accumulator = 0.0
		hud_ui.set_play_state(false)
	hud_ui.set_menu_title("SETTINGS" if choosing_faction else "MENU" if online or offline_replay else "PAUSE")
	_refresh_home()

func _select_faction(faction: String) -> void:
	selected_faction = faction
	home.club.select(Skirmish.FACTION_IDS.find(faction))
	home.club_rule.text = Canon.trait_of(faction).rts.plain

func _layout_setup() -> void:
	if home == null or get_viewport() == null:
		return
	var view := get_viewport().get_visible_rect().size
	setup_goal.text = _goal_text()
	_refresh_home()
	if replay_button != null:
		var objectives: Panel = hud_ui.objective_panel
		var replay_x := objectives.position.x + objectives.size.x + 10.0
		var replay_y := objectives.position.y
		if replay_x + replay_button.get_combined_minimum_size().x > hud_ui.minimap.position.x - 8.0:
			replay_x = objectives.position.x
			replay_y = objectives.position.y + 112.0
		replay_button.position = hud_ui.position + Vector2(replay_x, replay_y)
	_apply_resize_zoom(view)
	queue_redraw()

## One sentence: how this match is won, or what this act changes.
func _goal_text() -> String:
	if campaign_mode:
		var selected := CampaignMissions.find_mission(selected_mission)
		return _campaign_description(selected.data) if selected.ok else ""
	if _playing_quick():
		return tr("Hold the plaza for %d seconds or destroy their Vecindad. At 7 minutes, whoever has the plaza wins.") % 75
	if team_mode:
		return "2 v 2 Conquest: destroy both opposing command posts. Your AI ally has its own economy."
	if selected_objective == "conquest":
		return "Conquest: destroy the opposing command post. Holding the center does not win."
	if selected_objective == "wonder":
		return "Wonder: build at Godín, defend for 90 seconds, or destroy the enemy post."
	if selected_map == "la_roma":
		return str(MapGeography.map_copy("la_roma", GameText.current()).get("wins", "Destroy the opposing command post or hold Cibeles for 120 seconds."))
	var hold_seconds := int(sim.content.objectives.district_hold_ticks / 10)
	if selected_map == "insurgentes":
		return tr("Destroy the enemy Vecindad or hold the Insurgentes roundabout for %d seconds.") % hold_seconds
	if selected_map == "castillo":
		return tr("Destroy the enemy Vecindad or hold the six columns below the Castle for %d seconds.") % hold_seconds
	if selected_map == "xochimilco":
		return tr("Destroy the enemy Vecindad or hold the dock for %d seconds. Cross by the bridges.") % hold_seconds
	if selected_map == "estadio":
		return tr("Destroy the enemy Vecindad or hold the stadium for %d seconds.") % hold_seconds
	if selected_map in RulesContent.EXPANSION_MAP_IDS:
		return tr("Explore the larger district; destroy the opposing post or hold the center for %d seconds.") % hold_seconds
	return tr("Win by destroying the opposing command post or holding the center for %d seconds.") % hold_seconds

func _show_setup() -> void:
	_autosave()
	_count_left_match()
	if OS.has_feature("web") and not choosing_faction and sim.result != "":
		# Whoever finished a match may want it at hand. It asks once in a browser's life.
		JavaScriptBridge.eval("window.laRomaKeepOnce && window.laRomaKeepOnce(%s)" % JSON.stringify(GameText.current()), true)
	choosing_faction = true
	touch_circle.clear()
	glide = Vector2.ZERO
	ending_board = 0
	_close_ending()
	next_map_seed = randi_range(1, 2147483647)
	touch_points.clear()
	touch_multifinger = false
	touch_group_mode = false
	sim = Skirmish.new()
	outbox.faction = "neutral"
	match_id = ""
	accumulator = 0.0
	selected_id = -1
	selected_ids.clear()
	last_group_signature = ""
	bark = {}
	hovered_entity_id = -1
	hovered_source_id = ""
	placing = false
	target_mode = ""
	prior_unit_positions.clear()
	unit_facing.clear()
	unit_heading.clear()
	board_pan = Vector2.ZERO
	_reset_zoom()
	paused = false
	last_event_entities.clear()
	last_district_state = "neutral"
	_baseline_presentation()
	setup_panel.show()
	hud_ui.diagnostics.hide()
	hud_ui.show_result("", "")
	if online_client != null:
		online_client.leave()
	online = false
	online_side = -1
	online_seats = []
	home.set_table([])
	offline_replay = false
	replay_recording = {}
	replay_active = false
	replay_frame_index = -1
	replay_frame_count = 0
	if replay_button != null:
		replay_button.hide()
	setup_resume.disabled = _resume_paths().is_empty()
	setup_save_error.text = ""
	_refresh_campaign_setup()
	_check_campaign_flag()
	_check_wonder_flag()
	_refresh_wonder_setup()
	hover_hint.text = ""
	instructions.text = "Choose a faction and battle settings, then start · Press 1–4 to choose a faction"
	_update_hud()
	queue_redraw()

func _choose_faction(faction: String) -> void:
	if not choosing_faction or faction not in Skirmish.FACTION_IDS:
		return
	if campaign_mode:
		var progress := CampaignProgress.read(campaign_progress_path)
		if not progress.ok or not CampaignProgress.available(selected_mission, progress.completed):
			setup_save_error.text = "Mission is locked or chapter progress could not be read. Your saved match is unchanged."
			return
	_start_match(faction)

func _choose_mode(index: int) -> void:
	var entering_campaign := index == 1 and not campaign_mode
	campaign_mode = index == 1 and _campaign_allowed()
	team_mode = index == 2
	if home_section not in ["multiplayer", "tabla"] or index != 0:
		home_section = "campaign" if campaign_mode else "quick"
	setup_mode.select(1 if campaign_mode else 2 if team_mode else 0)
	if entering_campaign and campaign_mode:
		var chapter := CampaignMissions.find_mission(selected_mission)
		if chapter.ok:
			selected_map = chapter.data.map_id
			setup_map.select(Skirmish.MAP_IDS.find(selected_map))
	if team_mode:
		if selected_map not in RulesContent.TEAM_MAP_IDS:
			selected_map = "la_roma_large"
		setup_map.select(Skirmish.MAP_IDS.find(selected_map))
		selected_objective = "conquest"
		setup_objective.select(Skirmish.OBJECTIVE_IDS.find(selected_objective))
		_choose_map(Skirmish.MAP_IDS.find(selected_map))
	_refresh_campaign_setup()
	_layout_setup()

func _choose_objective(index: int) -> void:
	if team_mode:
		return
	_refresh_wonder_setup()
	if index < 0 or index >= Skirmish.OBJECTIVE_IDS.size() or setup_objective.is_item_disabled(index):
		return
	selected_objective = Skirmish.OBJECTIVE_IDS[index]
	setup_objective.select(index)
	_layout_setup()

func _choose_mission(index: int) -> void:
	if index < 0 or index >= CampaignMissions.MISSION_IDS.size():
		return
	selected_mission = CampaignMissions.MISSION_IDS[index]
	var chapter := CampaignMissions.find_mission(selected_mission)
	if chapter.ok:
		selected_map = chapter.data.map_id
		setup_map.select(Skirmish.MAP_IDS.find(selected_map))
	_refresh_campaign_setup()

func _refresh_campaign_setup() -> void:
	if setup_mission == null or setup_campaign_note == null:
		return
	setup_mode.set_item_disabled(1, not _campaign_allowed())
	setup_nav_buttons.campaign.disabled = not _campaign_allowed()
	setup_nav_buttons.campaign.tooltip_text = "CAMPAÑA" if _campaign_allowed() else "Campaign opens when its private alpha flag is enabled."
	if campaign_mode and not _campaign_allowed():
		campaign_mode = false
		setup_mode.select(0)
	for i in Skirmish.MAP_IDS.size():
		setup_map.set_item_disabled(i, team_mode and Skirmish.MAP_IDS[i] not in RulesContent.TEAM_MAP_IDS)
	if not campaign_mode:
		return
	var progress := CampaignProgress.read(campaign_progress_path)
	if not progress.ok:
		setup_campaign_note.text = tr("Chapter progress could not be read: %s. The file and saved match are kept; contact alpha support for recovery.") % str(progress.reason).replace("_", " ")
		return
	var chapter := CampaignMissions.load_manifest()
	if not chapter.ok:
		setup_campaign_note.text = "Campaign content could not be read."
		return
	for i in chapter.data.missions.size():
		var mission: Dictionary = chapter.data.missions[i]
		var available: bool = CampaignProgress.available(mission.id, progress.completed)
		setup_mission.set_item(i, str(mission.title), str(mission.twist.headline) if available else tr("Finish act %s first") % ["", "I", "II", "III"][i])
		setup_mission.set_item_disabled(i, not available)
	setup_mission.select(CampaignMissions.MISSION_IDS.find(selected_mission))
	var selected := CampaignMissions.find_mission(selected_mission)
	if not selected.ok:
		setup_campaign_note.text = "Mission content unavailable."
		return
	if selected_map not in Skirmish.MAP_IDS:
		selected_map = selected.data.map_id
	setup_map.select(Skirmish.MAP_IDS.find(selected_map))
	_choose_map(Skirmish.MAP_IDS.find(selected_map))
	setup_campaign_note.text = "%s\n%s" % [tr(selected.data.story.quote), tr(selected.data.story.who)] if CampaignProgress.available(selected_mission, progress.completed) else tr("Locked: finish %s first.") % tr(_mission_title(selected.data.prerequisite))

func _campaign_description(mission: Dictionary) -> String:
	return "%s: %s" % [tr(str(mission.twist.headline)), tr(str(mission.twist.plain))]

func _act_name(mission: Dictionary) -> String:
	return "%s · %s" % [tr(str(mission.title)), tr(str(Canon.age(str(mission.age)).name))]

func _story_texture(id: String) -> Texture2D:
	return art.texture(id)

## An act's picture as it opens, or as it ends: a short loop in pixel art. The other look has one
## still picture per act and none for the ending.
func _story_frames(act: int, ending: bool = false) -> Array:
	var id := "stage_%d%s" % [act, "_end" if ending else ""]
	if art.style != "pixel":
		return [] if ending else [art.texture(id)]
	return art.records["px_" + id].frames.map(func(pose: String) -> Texture2D: return art.frame("px_" + id, pose))

func _show_act_story() -> void:
	var mission: Dictionary = sim.mission_definition
	hud_ui.show_story({"title": _act_name(mission), "stamp": tr(mission.story.stamp), "quote": tr(mission.story.quote), "who": tr(mission.story.who),
		"body": tr(mission.story.body), "headline": tr(mission.twist.headline), "plain": tr(mission.twist.plain),
		"art": _story_frames(int(mission.act)), "still": reduced_motion, "icon": _story_texture(str(mission.twist.icon))})

func _next_act() -> void:
	# The next act after a win, the same one after a loss.
	var faction: String = sim.factions[Skirmish.HUMAN]
	if sim.mission_result == "win":
		selected_mission = CampaignMissions.MISSION_IDS[mini(int(sim.mission_definition.act), CampaignMissions.MISSION_IDS.size() - 1)]
		selected_map = CampaignMissions.find_mission(selected_mission).data.map_id
		setup_map.select(Skirmish.MAP_IDS.find(selected_map))
	campaign_mode = true
	_start_match(faction)

func _mission_title(id: String) -> String:
	var found := CampaignMissions.find_mission(id)
	return str(found.data.title) if found.ok else id.replace("_", " ").capitalize()

func _choose_map(index: int) -> void:
	if index >= 0 and index < Skirmish.MAP_IDS.size() and (not team_mode or Skirmish.MAP_IDS[index] in RulesContent.TEAM_MAP_IDS):
		selected_map = Skirmish.MAP_IDS[index]
		setup_map.select(index)
		_refresh_wonder_setup()
		_layout_setup()

func _wonder_allowed() -> bool:
	return AlphaConfig.CHANNEL == "public" or (bool(wonder_flag.get("served", false)) and bool(wonder_flag.get("enabled", false)))

func _refresh_wonder_setup() -> void:
	if setup_objective == null:
		return
	setup_objective.set_item_disabled(2, not _wonder_allowed())
	setup_objective.set_item_tooltip(2, "Wonder requires access enabled for this build." if not _wonder_allowed() else "Build and defend a Wonder for 90 seconds.")
	if selected_objective == "wonder" and not _wonder_allowed():
		selected_objective = "la_roma"
		setup_objective.select(0)

func _choose_opponent(index: int) -> void:
	selected_opponent = "" if index == 0 else Skirmish.FACTION_IDS[index - 1]

func _choose_difficulty(index: int) -> void:
	if index < 0 or index >= Skirmish.AI_LEVELS.size():
		return
	selected_difficulty = Skirmish.AI_LEVELS[index]
	setup_difficulty.select(index)

func _save_match() -> void:
	if offline_replay:
		hud_ui.show_notice("A replay is read-only.")
		return
	if online:
		hud_ui.show_notice("Private matches save on the host. Open the replay after the result.")
		return
	if choosing_faction or sim.result != "" or sim.mission_result != "":
		hud_ui.show_notice("Start an active match before saving", true)
		return
	var saved: Dictionary = MatchSave.write(sim, match_id, completion_queued, save_path)
	if saved.ok:
		hud_ui.show_notice("Match saved. Resume it from the faction screen or menu.")
	else:
		hud_ui.show_notice(tr("Save failed: %s. Current match is still playable.") % saved.reason.replace("_", " "), true)

## Solo matches keep themselves: every few seconds, and when the game goes to the background.
func _autosave() -> void:
	autosave_age = 0.0
	if not autosave_on or choosing_faction or online or offline_replay or replay_active or sim.result != "" or sim.mission_result != "" or sim.tick_number == 0:
		return
	if MatchSave.write(sim, match_id, completion_queued, autosave_path).ok:
		autosaved_id = match_id

## Says how far a solo match got while it is being played: whoever closes the tab can't tell us later.
func _mark_minute() -> void:
	var minute := int(sim.tick_number * TICK_SECONDS / 60.0)
	if minute <= minute_marked:
		return
	minute_marked = minute
	if minute in FunnelOutbox.MINUTES and not campaign_mode and sim.objective_id != "wonder" and sim.result == "":
		outbox.queue("match_minute_%d" % minute, match_id, "", false, "solo", "", sim.objective_id)
		if funnel_sync != null:
			funnel_sync.kick()

func _step_autosave(delta: float) -> void:
	if (sim.result != "" or sim.mission_result != "") and autosaved_id == match_id and not match_id.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(autosave_path))
		autosaved_id = ""
	autosave_age += delta
	if autosave_age >= AUTOSAVE_SECONDS and touch_points.is_empty():
		_autosave()

## Whichever match was left last: the one that kept itself, or the one saved by hand.
func _resume_paths() -> Array[String]:
	var found: Array[String] = []
	for path: String in [save_path, autosave_path]:
		if FileAccess.file_exists(path) and path not in found:
			found.append(path)
	if found.size() == 2 and FileAccess.get_modified_time(found[1]) >= FileAccess.get_modified_time(found[0]):
		found.reverse()
	return found

func _export_save() -> void:
	if online or offline_replay:
		hud_ui.show_notice("Only solo matches can be exported.", true)
		return
	if not choosing_faction:
		var saved: Dictionary = MatchSave.write(sim, match_id, completion_queued, save_path)
		if not saved.ok:
			hud_ui.show_notice(tr("Export failed: %s.") % saved.reason.replace("_", " "), true)
			return
	var exported: Dictionary = MatchSave.export_bytes(save_path)
	if not exported.ok:
		hud_ui.show_notice(tr("No compatible solo save to export: %s.") % exported.reason.replace("_", " "), true)
		return
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(exported.bytes, exported.name, "application/json")
		hud_ui.show_notice("Save download started. Keep the file for later import.")
	else:
		save_export_dialog.current_file = exported.name
		save_export_dialog.popup_centered_ratio(0.7)

func _export_save_file(path: String) -> void:
	var result: Dictionary = MatchSave.export_file(path, save_path)
	hud_ui.show_notice("Save exported." if result.ok else tr("Export failed: %s.") % result.reason.replace("_", " "), not result.ok)

func _choose_save_import() -> void:
	if not choosing_faction:
		hud_ui.show_notice("Return to the faction screen before importing a save.", true)
		return
	if not OS.has_feature("web"):
		save_import_dialog.popup_centered_ratio(0.7)
		return
	if web_import_input == null:
		var document = JavaScriptBridge.get_interface("document")
		web_import_input = document.createElement("input")
		web_import_input.type = "file"
		web_import_input.accept = ".json,application/json"
		web_import_input.style.display = "none"
		web_import_change_callback = JavaScriptBridge.create_callback(_on_web_import_change)
		web_import_load_callback = JavaScriptBridge.create_callback(_on_web_import_load)
		web_import_input.onchange = web_import_change_callback
		document.body.appendChild(web_import_input)
	web_import_input.value = ""
	web_import_input.click()

func _on_web_import_change(_args: Array) -> void:
	if web_import_input.files.length < 1:
		return
	var source = web_import_input.files[0]
	if int(source.size) > MatchSave.MAX_SAVE_BYTES:
		_report_import_error("save_too_large")
		return
	web_import_reader = JavaScriptBridge.create_object("FileReader")
	web_import_reader.onload = web_import_load_callback
	web_import_reader.readAsArrayBuffer(source)

func _on_web_import_load(_args: Array) -> void:
	if web_import_reader == null or not JavaScriptBridge.is_js_buffer(web_import_reader.result):
		_report_import_error("save_corrupt")
		return
	var bytes: PackedByteArray = JavaScriptBridge.js_buffer_to_packed_byte_array(web_import_reader.result)
	_handle_import_result(MatchSave.import_bytes(bytes, save_path))

func _import_save_file(path: String) -> void:
	_handle_import_result(MatchSave.import_file(path, save_path))

func _handle_import_result(result: Dictionary) -> void:
	if not result.ok:
		_report_import_error(str(result.reason))
		return
	setup_save_error.text = ""
	_resume_match()

func _report_import_error(reason: String) -> void:
	var message := tr("Save could not import: %s. Existing save kept.") % reason.replace("_", " ")
	if choosing_faction:
		hud_ui.diagnostics.hide()
		setup_save_error.text = message
	else:
		hud_ui.show_notice(message, true)

func _resume_match() -> void:
	var restored: Dictionary = {}
	# In a match, "Load" is the one saved by hand. From the menu, the last one left.
	var paths: Array[String] = _resume_paths() if choosing_faction else []
	if paths.is_empty():
		paths.append(save_path)
	for path in paths:
		restored = MatchSave.read(path)
		if restored.ok:
			autosaved_id = str(restored.match_id) if path == autosave_path else autosaved_id
			break
	if not restored.ok:
		var message := tr("Saved match could not load: %s. File kept.") % restored.reason.replace("_", " ")
		if choosing_faction:
			setup_save_error.text = message
		else:
			hud_ui.show_notice(message, true)
		return
	if not restored.game.mission_id.is_empty() and not _campaign_allowed():
		setup_save_error.text = "Campaign is currently unavailable. The saved mission is kept."
		return
	if _outbox_has_terminal(restored.match_id) and restored.game.result == "" and restored.game.mission_result == "":
		var completed_note := "That saved match already finished. Start a new match; the save file is kept."
		if choosing_faction:
			setup_save_error.text = completed_note
		else:
			hud_ui.show_notice(completed_note, true)
		return
	sim = restored.game as Skirmish
	campaign_mode = not sim.mission_id.is_empty()
	selected_objective = sim.objective_id
	setup_objective.select(Skirmish.OBJECTIVE_IDS.find(selected_objective))
	selected_mission = sim.mission_id if campaign_mode else "act_foranea"
	if sim.is_quick() or not campaign_mode:
		quick_match = sim.is_quick()
		home.length.select(0 if quick_match else 1)
	if not sim.is_quick():
		selected_map = sim.map_id
	selected_opponent = sim.factions[Skirmish.COMPUTER]
	team_mode = sim.team_mode
	setup_mode.select(2 if team_mode else 1 if campaign_mode else 0)
	setup_map.select(Skirmish.MAP_IDS.find(selected_map))
	_choose_map(Skirmish.MAP_IDS.find(selected_map))
	# A running saved match keeps its pinned objective even if a newer served flag is off.
	selected_objective = sim.objective_id
	setup_opponent.select(Skirmish.FACTION_IDS.find(selected_opponent) + 1)
	selected_difficulty = sim.ai_difficulty
	setup_difficulty.select(Skirmish.AI_LEVELS.find(selected_difficulty))
	_choose_difficulty(Skirmish.AI_LEVELS.find(selected_difficulty))
	crews = [[], []]
	match_id = restored.match_id
	minute_marked = int(sim.tick_number * TICK_SECONDS / 60.0)
	completion_queued = restored.completion_queued or (sim.result != "" and not campaign_mode)
	outbox.faction = sim.factions[Skirmish.HUMAN]
	outbox.content_version = sim.content.content_id
	choosing_faction = false
	setup_panel.hide()
	if campaign_mode or sim.objective_id == "wonder":
		hud_ui.objective_body.show()
		hud_ui._layout()
	instructions.text = "Click to select · Right-click to order · B choose building · HQ age up · Registry research · 1/2/3 recruit · Esc cancel · +/- zoom · G fullscreen · R factions · F sync"
	paused = false
	hud_ui.set_play_state(false)
	hud_ui.diagnostics.hide()
	accumulator = 0.0
	selected_id = -1
	selected_ids.clear()
	last_group_signature = ""
	bark = {}
	hovered_entity_id = -1
	hovered_source_id = ""
	placing = false
	target_mode = ""
	prior_unit_positions.clear()
	unit_facing.clear()
	unit_heading.clear()
	last_event_entities.clear()
	for id in sim.entities:
		last_event_entities[id] = sim.entities[id].duplicate(true)
	last_district_state = sim.district_state
	_baseline_presentation()
	marker = Vector2i(-1, -1)
	_reset_zoom()
	_navigate_minimap(_starting_camera_tile())
	order_flash_seconds = 0.0
	hud_ui.show_notice("Saved match resumed")
	_update_hud()
	queue_redraw()

func _outbox_has_terminal(id: String) -> bool:
	if not outbox.state.has("events"):
		return false
	for item in outbox.state.events:
		if item.has("event") and item.event.get("type") == "match_completed" and item.event.get("match_id") == id:
			return true
	return false

func _join_online_match() -> void:
	if not choosing_faction or outbox.state.is_empty():
		setup_save_error.text = "Local player ID is unavailable. Check device storage."
		return
	var code := setup_online_code.text.strip_edges()
	if code.is_empty():
		setup_save_error.text = "Enter the room code your friend shared." if AlphaConfig.CHANNEL == "public" else "Enter your private invite code. Each player needs their own code."
		return
	setup_save_error.text = "Joining room…" if AlphaConfig.CHANNEL == "public" else "Connecting to the private host…"
	invite_code = code
	if AlphaConfig.CHANNEL != "public":
		invite_input.text = code
	if AlphaConfig.CHANNEL not in ["development", "public"]:
		var invite_file := FileAccess.open("user://alpha-invite-code.txt", FileAccess.WRITE)
		if invite_file != null:
			invite_file.store_string(code)
			invite_file.close()
	setup_online_button.disabled = true
	online_client.connect_match(code, str(outbox.state.player_id))

func _create_online_room() -> void:
	if not choosing_faction or outbox.state.is_empty():
		setup_save_error.text = "Local player ID is unavailable. Check device storage."
		return
	setup_online_create.disabled = true
	setup_save_error.text = "Creating room…"
	online_client.create_room(str(outbox.state.player_id), ROOM_MAPS[home.room_board.selected], home.room_size.selected == 1)

func _on_online_room_created(code: String) -> void:
	invite_code = code
	setup_online_code.text = code
	setup_online_copy.disabled = false
	setup_online_create.disabled = false

func _on_online_joined(info: Dictionary) -> void:
	setup_online_button.disabled = false
	setup_online_create.disabled = false
	online = true
	online_side = int(info.side)
	match_id = str(info.match_id)
	if info.get("team", false):
		invite_code = online_client.invite_code
		outbox.faction = str(info.seats[online_side].club)
		setup_save_error.text = "" if info.status == "waiting" else "Loading match…"
		_on_online_seats(info.seats)
		return
	if info.status == "waiting":
		setup_save_error.text = tr("Share this room code with one friend: ") + invite_code if AlphaConfig.CHANNEL == "public" else "Waiting for the second invited player. Both players need separate codes."
	elif info.status == "playing":
		setup_save_error.text = "Both players joined. Loading match…"
	if online_side == 0:
		outbox.faction = Skirmish.REGIOS
	else:
		outbox.faction = Skirmish.POBLANOS

## Before the match this is the table. During it, somebody's connection comes and goes.
func _on_online_seats(seats: Array) -> void:
	if seats.size() != 4:
		return
	var before := online_seats
	online_seats = seats
	online_side = online_client.side
	outbox.faction = str(seats[online_side].club)
	if choosing_faction:
		if before != seats:
			home.table_scene.still = reduced_motion
			home.set_table(seats if online_client.status == "waiting" else [], invite_code)
		return
	if before.size() != 4:
		return
	for side in 4:
		if side == online_side or bool(before[side].computer) == bool(seats[side].computer):
			continue
		var friend := side % 2 == online_side % 2
		if seats[side].computer:
			hud_ui.show_notice("Your friend lost the connection. The computer plays for them until they return." if friend else "A rival lost the connection. The computer plays for them until they return.", true)
		else:
			hud_ui.show_notice("Your friend is here. The computer gave back the seat." if friend else "A rival is here. The computer gave back the seat.", true)

func _leave_table() -> void:
	online_client.leave()
	online = false
	online_side = -1
	online_seats = []
	setup_save_error.text = ""
	setup_online_copy.disabled = true
	setup_online_code.text = ""
	home.set_table([])

func _on_online_state(response: Dictionary) -> void:
	if not online or response.get("match_id") != match_id:
		return
	if response.has("seats"):
		_on_online_seats(response.seats)
	if response.status == "no_result":
		var terminal: Dictionary = response.get("terminal", {})
		var reason := str(terminal.get("reason", "host_unavailable"))
		var message := "The 60-second reconnect window expired. No result was recorded." if reason == "reconnect_expired" else tr("The match host ended this match (%s). No result was recorded.") % reason.replace("_", " ")
		setup_save_error.text = message
		hud_ui.show_notice(message, true)
		return
	if response.get("state") is Dictionary:
		var loaded: Dictionary = MultiplayerState.restore_for_side(response.state, match_id, online_side)
		if not loaded.ok:
			_on_online_problem(tr("Match state failed validation: ") + str(loaded.reason))
			return
		if (loaded.game as Skirmish).tick_number != sim.tick_number:
			online_ahead = 0.0
		sim = loaded.game as Skirmish
		if choosing_faction:
			choosing_faction = false
			setup_panel.hide()
			instructions.text = "Online match · host runs the game · right-click to order · R returns to setup"
			completion_queued = false
			selected_id = -1
			selected_ids.clear()
			_reset_zoom()
			_navigate_minimap(_starting_camera_tile())
			var started: Dictionary = outbox.queue("match_started", match_id, "", false, "multiplayer")
			PageCount.match_started("rts", "multiplayer")
			if not started.ok:
				sync_note = "Match start could not be saved locally."
			_baseline_presentation()
		elif sim.tick_number <= last_presented_tick or sim.tick_number - last_presented_tick > 50:
			_baseline_presentation()
		for id in selected_ids.duplicate():
			if not sim.entities.has(id):
				selected_ids.erase(id)
				if sim.metro_riders.any(func(rider: Dictionary) -> bool: return int(rider.entity.id) == id):
					riding_selection.append(id)
		if selected_id != -1 and not sim.entities.has(selected_id):
			selected_id = selected_ids[0] if not selected_ids.is_empty() else -1
		_observe_events()
		_update_unit_facing()
		_update_hud()
		queue_redraw()
	if response.status == "complete" and not completion_queued:
		var terminal: Dictionary = response.get("terminal", {})
		var results: Array = terminal.get("results", [])
		if results.size() > online_side and results[online_side] in ["win", "loss", "draw"]:
			var saved: Dictionary = outbox.queue("match_completed", match_id, str(results[online_side]), false, "multiplayer")
			completion_queued = saved.ok
			if not saved.ok:
				sync_note = "Result could not be saved locally."
		replay_button.show()
		replay_button.text = "Watch replay"

func _on_online_order_ack(response: Dictionary) -> void:
	if not online:
		return
	var pending: Dictionary = pending_online_cues.pop_front() if not pending_online_cues.is_empty() else {}
	var at: Vector2i = pending.get("tile", Vector2i(-1, -1))
	var accepted: bool = bool(response.get("ok", false))
	_flash_order(at, "Order accepted by host." if accepted else tr("Order rejected: ") + str(response.get("reason", "unknown")).replace("_", " "), accepted)
	if accepted:
		order_flash_seconds = 0.0
		cue_serial += 1
		_emit_cue("order-confirm", "%s:ack:%d" % [match_id, cue_serial], at)

func _on_online_problem(message: String) -> void:
	if choosing_faction:
		setup_online_button.disabled = false
		setup_online_create.disabled = false
		setup_save_error.text = message
	else:
		hud_ui.show_notice(message, true)

func _on_online_replay(response: Dictionary) -> void:
	replay_active = true
	replay_frame_index = -1
	replay_frame_count = int(response.frame_count)
	replay_recording = {"format": ParticipantReplay.FORMAT,
		"replay_schema_version": ParticipantReplay.VERSION, "match_id": match_id,
		"side": online_side, "game_version": Skirmish.GAME_VERSION,
		"content_version": Skirmish.CONTENT_VERSION, "content_hash": sim.content_hash,
		"map_id": sim.map_id, "end_tick": int(response.end_tick),
		"terminal": response.terminal, "frames": []}
	paused = false
	accumulator = 0.0
	replay_button.text = "Pause replay"
	online_client.request_replay_frame(0)

func _replay_action() -> void:
	if replay_active:
		paused = not paused
		replay_button.text = "Play replay" if paused else "Pause replay"
	elif online:
		online_client.request_replay()

func _on_online_replay_frame(response: Dictionary) -> void:
	if not replay_active or response.get("match_id") != match_id or int(response.get("side", -1)) != online_side:
		return
	var loaded: Dictionary = MultiplayerState.restore_for_side(response.state, match_id, online_side)
	if not loaded.ok:
		paused = true
		_on_online_problem(tr("Replay state failed validation: ") + str(loaded.reason))
		return
	replay_frame_index = int(response.frame_index)
	if replay_recording.has("frames"):
		replay_recording.frames.append(response.duplicate(true))
	sim = loaded.game as Skirmish
	_update_hud()
	queue_redraw()
	if replay_frame_index + 1 >= replay_frame_count:
		paused = true
		replay_button.text = "Replay finished"
		var path := "user://replays/%s-side%d.json" % [match_id, online_side]
		var saved := ParticipantReplay.write(replay_recording, path)
		if saved.ok:
			hud_ui.show_notice("Private replay saved. Open it from the faction screen.")
		else:
			hud_ui.show_notice(tr("Replay could not be saved: %s.") % str(saved.reason).replace("_", " "), true)

func _choose_replay_file() -> void:
	var directory := ProjectSettings.globalize_path("user://replays")
	if DirAccess.dir_exists_absolute(directory):
		replay_file_dialog.current_dir = directory
	replay_file_dialog.popup_centered_ratio(0.8)

func _open_replay_file(path: String) -> void:
	var opened := ParticipantReplay.read(path)
	if not opened.ok:
		setup_save_error.text = tr("Replay could not load: %s. File kept.") % str(opened.reason).replace("_", " ")
		return
	if online_client != null:
		online_client.leave()
	replay_recording = opened.recording
	match_id = str(replay_recording.match_id)
	online_side = int(replay_recording.side)
	online = false
	offline_replay = true
	replay_active = true
	replay_frame_index = -1
	replay_frame_count = replay_recording.frames.size()
	choosing_faction = false
	setup_panel.hide()
	paused = false
	accumulator = 0.0
	selected_id = -1
	selected_ids.clear()
	hud_ui.diagnostics.hide()
	replay_button.show()
	replay_button.text = "Pause replay"
	_show_replay_file_frame(0)
	_baseline_presentation()

func _show_replay_file_frame(index: int) -> void:
	var frame: Dictionary = replay_recording.frames[index]
	var restored := MultiplayerState.restore_for_side(frame.state, match_id, online_side)
	if not restored.ok:
		paused = true
		hud_ui.show_notice("Replay frame failed validation. File kept.", true)
		return
	replay_frame_index = index
	sim = restored.game as Skirmish
	_update_hud()
	queue_redraw()
	if index + 1 >= replay_frame_count:
		paused = true
		replay_button.text = "Replay finished"

func _send_game_order(kind: String, actor_id: int, target: Variant) -> Dictionary:
	if replay_active or offline_replay:
		return {"ok": false, "reason": "replay_read_only"}
	if not online:
		return sim.issue(Skirmish.HUMAN, kind, actor_id, target)
	var wire_target: Variant = target
	if target is Vector2i:
		wire_target = [target.x, target.y]
	elif target is Dictionary and target.get("pos") is Vector2i:
		wire_target = {"kind": target.kind, "pos": [target.pos.x, target.pos.y]}
	var queued: Dictionary = online_client.queue_order(kind, actor_id, wire_target)
	if queued.ok:
		var at: Vector2i = sim.entities[actor_id].pos if sim.entities.has(actor_id) else Vector2i(-1, -1)
		if target is Vector2i:
			at = target
		elif target is Dictionary and target.get("pos") is Vector2i:
			at = target.pos
		elif target is int and sim.entities.has(target):
			at = sim.entities[target].pos
		pending_online_cues.append({"kind": kind, "tile": at})
	return queued

func _start_match(faction: String, difficulty: String = "") -> void:
	var daily := daily_fight
	daily_fight = {}
	var link := mission_link
	mission_link = ""
	var quick := link.is_empty() and (_playing_quick() or not daily.is_empty())
	if link.is_empty() and not campaign_mode and not quick and selected_objective == "wonder" and not _wonder_allowed():
		setup_save_error.text = "Wonder is currently unavailable. Choose La Roma or Conquest."
		return
	if online_client != null:
		online_client.leave()
	online = false
	offline_replay = false
	replay_recording = {}
	replay_active = false
	replay_frame_index = -1
	replay_frame_count = 0
	replay_button.hide()
	var level: String = daily.level if not daily.is_empty() else selected_difficulty if difficulty.is_empty() else difficulty
	if daily.is_empty() and link.is_empty() and remember_fight and not campaign_mode and not team_mode:
		var fight := {"club": faction, "map": selected_map, "spice": level}
		if fight != last_fight:
			last_fight = fight
			_save_ui_settings()
	# The city leaves a first match alone: a march or a downpour is one lesson too many, and could lose it.
	var first := quick and not learned and daily.is_empty()
	var map_seed: int = daily.seed if not daily.is_empty() else next_map_seed if (quick or not link.is_empty() or selected_map in RulesContent.EXPANSION_MAP_IDS) and not campaign_mode else 1
	sim = Skirmish.new(faction, {}, map_seed, level, RulesContent.QUICK_MAP if quick else MissionLinks.ALL[link].map if not link.is_empty() else selected_map, daily.get("rival", selected_opponent), selected_mission if campaign_mode else "", "la_roma" if campaign_mode or quick or not link.is_empty() else selected_objective, team_mode, not daily.is_empty() or not link.is_empty() or city_events and not campaign_mode and not first, 0, not link.is_empty())
	one_minute_said = false
	hud_ui.hide_needs()
	if first:
		lesson_called = false
		lesson_fighters = _crew("fighters").size()
		hud_ui.lesson.begin(hud_ui.hands, int(sim.content.objectives.district_hold_ticks / 10))
	else:
		hud_ui.lesson.finish()
	outbox.content_version = sim.content.content_id
	paused = false
	hud_ui.set_play_state(false)
	hud_ui.diagnostics.hide()
	outbox.faction = faction
	choosing_faction = false
	setup_panel.hide()
	if campaign_mode or sim.objective_id == "wonder":
		hud_ui.objective_body.show()
		hud_ui._layout()
	instructions.text = "Click to select · Right-click to order · B choose building · HQ age up · Registry research · 1/2/3 recruit · Esc cancel · +/- zoom · G fullscreen · R factions · F sync"
	crews = [[], []]
	autosave_age = 0.0
	minute_marked = 0
	match_id = "solo_" + Crypto.new().generate_random_bytes(16).hex_encode()
	completion_queued = false
	if not daily.is_empty():
		tabla.started_daily(match_id, daily.day)
	selected_id = -1
	selected_ids.clear()
	selected_source_tile = Vector2i(-1, -1)
	last_group_signature = ""
	bark = {}
	hovered_entity_id = -1
	hovered_source_id = ""
	placing = false
	target_mode = ""
	prior_unit_positions.clear()
	unit_facing.clear()
	unit_heading.clear()
	last_event_entities.clear()
	for id in sim.entities:
		last_event_entities[id] = sim.entities[id].duplicate(true)
	last_district_state = sim.district_state
	_baseline_presentation()
	marker = Vector2i(-1, -1)
	_reset_zoom()
	_navigate_minimap(_starting_camera_tile())
	order_flash_seconds = 0.0
	PageCount.match_started("rts", "campaign" if campaign_mode else "solo" if link.is_empty() else "mission_" + link)
	if campaign_mode:
		if selected_mission == CampaignMissions.FINALE:
			var started := outbox.queue("match_started", match_id, "", false, "campaign", selected_mission)
			sync_note = "Final battle start saved." if started.ok else "Battle start could not be saved; check device storage."
		else:
			sync_note = "Chapter mission started. Progress saves after a verified win."
		_show_act_story()
	else:
		var saved: Dictionary = outbox.queue("match_started", match_id, "", false, "solo", "", sim.objective_id,
			int(wonder_flag.get("flag_version", -1)), str(wonder_flag.get("exposure_proof", "")))
		sync_note = "Match start saved." if saved.ok else "Match start could not be saved; check device storage."
	if OS.is_debug_build():
		match OS.get_environment("SKIRMISH_SMOKE_SCENARIO"):
			"win":
				sim.entities[sim._find(Skirmish.COMPUTER, "command_post")].hp = 0
			"loss":
				sim.entities[sim._find(Skirmish.HUMAN, "command_post")].hp = 0
			"draw":
				sim.tick_number = Skirmish.DRAW_TICK - 1
			"district_hold":
				sim.ai_enabled = false
				sim._add_entity(Skirmish.HUMAN, "melee", Vector2i(9, 10))
			"district_contest":
				sim.ai_enabled = false
				sim._add_entity(Skirmish.HUMAN, "ranged", Vector2i(9, 10))
				var defender: int = sim._add_entity(Skirmish.COMPUTER, "melee", Vector2i(11, 10))
				sim.entities[defender].hp = 2
	_update_hud()
	queue_redraw()

func _process(delta: float) -> void:
	# The match moves ten times a second and the screen up to sixty: in between, nobody has to be looked at again.
	var now := [_board_id(), sim.tick_number, sim.entities.size(), selected_id, selected_ids.size()] if sim != null else []
	var settled: bool = now == last_looked
	last_looked = now
	_step_maqueta_life(delta, settled)
	_step_pixel_life(delta, settled)
	_step_feel()
	_step_rain(delta)
	_step_street_life()
	for i in range(cue_effects.size() - 1, -1, -1):
		cue_effects[i].seconds = float(cue_effects[i].seconds) - delta
		if cue_effects[i].seconds <= 0.0:
			cue_effects.remove_at(i)
		queue_redraw()
	if not bark.is_empty():
		bark.seconds = float(bark.seconds) - delta
		if bark.seconds <= 0.0:
			bark = {}
		queue_redraw()
	if boss_pulse > 0.0:
		boss_pulse = maxf(0.0, boss_pulse - delta * 1.4)
		queue_redraw()
	for i in range(income_floats.size() - 1, -1, -1):
		income_floats[i].seconds = float(income_floats[i].seconds) - delta
		if income_floats[i].seconds <= 0.0:
			income_floats.remove_at(i)
		queue_redraw()
	_step_touch(delta)
	_watch_edges(delta)
	_step_screen()
	_step_lessons(delta)
	if choosing_faction or paused or hud_ui.restart_scrim.visible or hud_ui.story_panel.visible:
		return
	_pan_at_screen_edge(delta)
	_step_autosave(delta)
	var pointing := [get_viewport().get_mouse_position(), board_pan, board_zoom]
	if not settled or pointing != last_pointed:
		last_pointed = pointing
		_refresh_hover(settled)
	if order_flash_seconds > 0.0:
		order_flash_seconds = maxf(0.0, order_flash_seconds - delta)
		queue_redraw()
	if marker_seconds > 0.0:
		marker_seconds = maxf(0.0, marker_seconds - delta)
		if marker_seconds == 0.0:
			marker = Vector2i(-1, -1)
		queue_redraw()
	if offline_replay:
		accumulator += delta
		if accumulator >= 1.0 and replay_frame_index + 1 < replay_frame_count:
			accumulator = 0.0
			_show_replay_file_frame(replay_frame_index + 1)
		return
	if online:
		online_ahead = 0.0 if replay_active or sim.result != "" else minf(online_ahead + delta, 0.5)
		if replay_active:
			accumulator += delta
			if accumulator >= 1.0 and replay_frame_index + 1 < replay_frame_count and not online_client.replay_frame_loading:
				accumulator = 0.0
				online_client.request_replay_frame(replay_frame_index + 1)
		return
	if hud_ui.choice_panel.visible and sim.entities.has(selected_id) and sim.entities[selected_id].hp > 0:
		# Solo play waits while a menu of cards is open.
		return
	# A computer that falls behind plays a little slower. Making up all the lost time at once only leaves it further behind.
	accumulator = minf(accumulator + delta, TICK_SECONDS * MAX_CATCH_UP)
	var advanced := false
	while accumulator >= TICK_SECONDS:
		sim.tick()
		accumulator -= TICK_SECONDS
		advanced = true
	if advanced:
		_mark_minute()
	if campaign_mode and sim.mission_result != "" and not completion_queued:
		var terminal_saved := true
		if sim.mission_id == CampaignMissions.FINALE:
			terminal_saved = outbox.queue("match_completed", match_id, sim.mission_result, false, "campaign", sim.mission_id).ok
		if sim.mission_result == "win":
			var progress := CampaignProgress.record_verified(sim, campaign_progress_path)
			var adoption_saved := false
			if progress.ok:
				adoption_saved = outbox.queue("campaign_mission_completed", match_id, "win", false, "campaign", sim.mission_id).ok
			completion_queued = terminal_saved and progress.ok and adoption_saved
			sync_note = "Mission complete. Next mission unlocked." if completion_queued else "Mission completion could not be saved; check device storage."
		else:
			completion_queued = terminal_saved
			sync_note = "Mission ended. You can retry from the chapter menu." if completion_queued else "Battle result could not be saved; check device storage."
	if not campaign_mode and sim.result != "" and not completion_queued:
		if tabla != null:
			tabla.finished(sim, match_id)
		var saved: Dictionary = outbox.queue("match_completed", match_id, sim.result, false, "solo", "", sim.objective_id)
		if sim.moment:
			PageCount.mission("end", MissionLinks.of(sim))
		if funnel_sync != null:
			funnel_sync.kick()
		completion_queued = saved.ok
		if saved.ok and sim.objective_id == "wonder":
			completion_queued = outbox.queue("wonder_match_completed", match_id, sim.result, false, "solo", "", "wonder").ok
		if not saved.ok:
			sync_note = "Result could not be saved; check device storage."
	if advanced:
		for id in selected_ids.duplicate():
			if not sim.entities.has(id):
				selected_ids.erase(id)
				if sim.metro_riders.any(func(rider: Dictionary) -> bool: return int(rider.entity.id) == id):
					riding_selection.append(id)
		if selected_id != -1 and not sim.entities.has(selected_id):
			selected_id = selected_ids[0] if not selected_ids.is_empty() else -1
			target_mode = ""
			placing = false
			hud_ui.choice_panel.hide()
		_observe_events()
		_update_unit_facing()
		if selected_id != -1 and not hud_due and sim.result == "" and sim.mission_result == "":
			# The match step and the panels take turns, so neither makes a frame late.
			# If every frame brings a step, the panels wait for one frame and no more. The end of a match never waits.
			hud_due = true
		else:
			_update_hud()
		queue_redraw()
	elif hud_due:
		_update_hud()

func _is_empty_field(tile: Vector2i) -> bool:
	var field: Dictionary = sim._field_at(Skirmish.HUMAN, tile)
	return not field.is_empty() and int(field.amount) <= 0

func _robbed(before: Dictionary, victim: Dictionary) -> bool:
	# Cargo that left without reaching a drop-off, with a loaded rival cart next to it.
	for id in sim.entities:
		var rider: Dictionary = sim.entities[id]
		if rider.kind == Skirmish.RAIDER_KIND and rider.carry > 0 and sim._is_enemy(victim.side, rider.side) and sim._distance(rider.pos, before.pos) <= 2 and (not last_event_entities.has(id) or int(last_event_entities[id].carry) == 0):
			return true
	return false

func _say_healer(patient: Vector2i) -> void:
	for id in sim.entities:
		var healer: Dictionary = sim.entities[id]
		if healer.side == Skirmish.HUMAN and healer.kind == Skirmish.SUPPORT_KIND and sim._distance(healer.pos, patient) <= int(sim.content.units[healer.kind].range) and healer.cooldown >= int(sim.content.units[healer.kind].cooldown_ticks) - 1:
			_say(id, "ability")
			return

func _say(id: int, moment: String, speaker: Dictionary = {}) -> void:
	# Text barks from the canon. A click always gets an answer; what happens on its own waits its turn.
	var who: Dictionary = speaker if not speaker.is_empty() else sim.entities.get(id, {})
	if who.is_empty() or replay_active or offline_replay:
		return
	var words: Dictionary = Canon.rts(str(who.kind), _club(who.side))
	var archetype := str(words.get("archetype", ""))
	var now := Time.get_ticks_msec()
	if archetype.is_empty() or moment in ["ability", "defeat"] and now < bark_ready_msec:
		return
	bark = {"id": id if moment != "defeat" else -1, "tile": who.pos, "text": Canon.fresh(words if words.has("barks") else Canon.archetype(archetype), moment), "seconds": BARK_SECONDS}
	bark_ready_msec = now + (6000 if moment in ["ability", "defeat"] else 2500)
	_speak(str(bark.text))
	queue_redraw()

static func voice_path(line: String) -> String:
	return "res://assets/audio/voice/%s.mp3" % ("es|" + line).sha1_text().left(12)

## Says a line out loud when it was recorded. Spanish only: in English the bubble does the talking.
func _speak(line: String) -> void:
	unit_voice.stop()
	if not TranslationServer.get_locale().begins_with("es") or hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0 or not ResourceLoader.exists(voice_path(line)):
		return
	unit_voice.stream = load(voice_path(line))
	unit_voice.volume_db = linear_to_db(float(hud_ui.sound_volume.value) / 100.0) - 3.0
	unit_voice.play()

## A building that changed hands: one line for whoever lost it, one for whoever got it.
func _observe_new_owner(building: Dictionary, before: Dictionary) -> void:
	if building.side == Skirmish.HUMAN:
		hud_ui.show_notice(tr({Skirmish.OAXAQUENOS: "The mural is finished: their %s is yours now.", Skirmish.VERACRUZANOS: "Nobody wants to go home: their %s is yours now."}.get(_club(building.side), "Mixed use approved: their %s is yours now.")) % GameText.name(str(building.kind)), false, building.pos)
		return
	if before.side != Skirmish.HUMAN:
		return
	selected_ids.erase(building.id)
	if selected_id == building.id:
		selected_id = selected_ids[0] if not selected_ids.is_empty() else -1
		target_mode = ""
		placing = false
	hud_ui.show_notice(tr({Skirmish.OAXAQUENOS: "The Oaxaqueños painted your %s. It's theirs now.", Skirmish.VERACRUZANOS: "The Veracruzanos threw a party in your %s. It's theirs now."}.get(_club(building.side), "A Broker rezoned your %s. It's theirs now.")) % GameText.name(str(building.kind)), true, building.pos)
	hud_ui.minimap.ping(building.pos)

func _observe_events() -> void:
	var was_riding := last_riders.duplicate()
	_observe_city()
	_observe_twist()
	_observe_metro()
	for id in sim.entities:
		var entity: Dictionary = sim.entities[id]
		if last_event_entities.has(id) and last_event_entities[id].side != entity.side:
			_observe_new_owner(entity, last_event_entities[id])
		if entity.side != Skirmish.HUMAN:
			continue
		if last_event_entities.has(id) and entity.stun > Skirmish.STUN_REST_TICKS and last_event_entities[id].stun <= Skirmish.STUN_REST_TICKS and sim.tick_number - last_meeting_notice_tick > 30:
			hud_ui.show_notice("They called your people into a meeting. 3 seconds.", true, entity.pos)
			last_meeting_notice_tick = sim.tick_number
		if not last_event_entities.has(id):
			if entity.kind == "housing" and entity.complete and not sim.lot_at(entity.pos).is_empty():
				var slot: int = sim.lots.find(sim.lot_at(entity.pos))
				var gentrified: bool = slot < last_claims.size() and int(last_claims[slot]) >= int(sim.content.city.value_ticks) - 20
				hud_ui.show_notice("The block is yours, and so is its building. Room for 4 more." if gentrified else "Card approved: the building is yours. Room for 4 more.", true, entity.pos)
			if entity.kind in sim.content.units and id not in was_riding:
				hud_ui.show_notice(tr("%s ready") % GameText.name(str(entity.kind), _club(entity.side)))
				_emit_cue("construction", "%s:ready:%d" % [match_id, id], entity.pos)
		elif not last_event_entities[id].complete and entity.complete:
			hud_ui.show_notice(tr("%s complete") % GameText.name(str(entity.kind)))
			_emit_cue("construction", "%s:complete:%d" % [match_id, id], entity.pos)
		else:
			var before: Dictionary = last_event_entities[id]
			if entity.kind in ["worker", Skirmish.RAIDER_KIND]:
				if before.job in ["gather", "deliver"] and entity.job == "idle" and _is_empty_field(entity.order_pos):
					hud_ui.show_notice("A field ran out. Send a worker to it to plant again.", true, entity.order_pos)
				if int(before.carry) == 0 and int(entity.carry) > 0:
					_emit_cue("economy", "%s:gather:%d:%d" % [match_id, id, sim.tick_number], entity.pos)
					if entity.kind == Skirmish.RAIDER_KIND:
						hud_ui.log_event(tr("Your Bicitaxista took %d %s.") % [int(entity.carry), GameText.name(str(entity.carry_resource))])
						_say(id, "ability")
				elif int(before.carry) > int(entity.carry) and _robbed(before, entity):
					hud_ui.show_notice("An enemy Bicitaxista is stealing from your workers", true, entity.pos)
					hud_ui.minimap.ping(entity.pos)
				elif int(before.carry) > 0 and int(entity.carry) == 0:
					if _emit_cue("economy", "%s:deliver:%d:%d" % [match_id, id, sim.tick_number], entity.pos):
						# Income floats over the drop-off; the banner stays free for alerts.
						hud_ui.log_event(tr("%s delivered") % GameText.name(str(before.carry_resource)))
					income_floats.append({"tile": entity.pos, "text": "+%d" % int(before.carry), "color": RESOURCE_COLORS.get(str(before.carry_resource), Color.WHITE), "seconds": 1.1})
			if entity.hp > before.hp and entity.kind in sim.content.units:
				income_floats.append({"tile": entity.pos, "text": "+%d" % (int(entity.hp) - int(before.hp)), "color": Color("67d69a"), "seconds": 1.1})
				_say_healer(entity.pos)
			if entity.hp < before.hp:
				_emit_cue("threat", "%s:hit:%d:%d" % [match_id, id, sim.tick_number], entity.pos)
				if sim.tick_number - last_attack_notice_tick > 50:
					hud_ui.show_notice("Your people are under attack", true, entity.pos)
					hud_ui.minimap.ping(entity.pos)
					last_attack_notice_tick = sim.tick_number
	for id in last_event_entities:
		if sim.entities.has(id) or id in last_riders:
			continue
		var previous: Dictionary = last_event_entities[id]
		if previous.side == Skirmish.HUMAN and previous.kind in sim.content.units:
			hud_ui.show_notice(tr("Lost: %s") % GameText.name(str(previous.kind), _club(previous.side)), true, previous.pos)
			_say(id, "defeat", previous)
			var visible_tile: Vector2i = previous.pos if sim.is_visible(Skirmish.HUMAN, previous.pos) else Vector2i(-1, -1)
			_emit_cue("destruction", "%s:lost:%d" % [match_id, id], visible_tile)
	_observe_city_event()
	if sim.district_state != last_district_state:
		var hold_seconds := ceili(float(int(sim.content.objectives.district_hold_ticks) - sim.district_progress) / 10.0)
		if sim.district_state == "human_hold":
			hud_ui.show_notice(tr("You hold %s. Keep a fighter there for %d seconds to win.") % [_center_name(), hold_seconds], true, _center_tile())
			hud_ui.minimap.ping(_center_tile())
		elif sim.district_state == "computer_hold":
			hud_ui.show_notice(tr("The enemy is holding %s! Send a fighter within %d seconds or you lose.") % [_center_name(), hold_seconds], true, _center_tile())
			hud_ui.minimap.ping(_center_tile(), 12.0)
		elif sim.district_state == "contested":
			hud_ui.show_notice(tr("Fight at %s. The clock stops until one side is left.") % _center_name(), true, _center_tile())
			hud_ui.minimap.ping(_center_tile())
		elif last_district_state == "locked" and sim.district_state != "terminal":
			hud_ui.show_notice(tr("%s is open. A fighter inside for %d seconds wins the match.") % [_center_name(), hold_seconds], true, _center_tile())
			hud_ui.minimap.ping(_center_tile())
		if sim.district_state in ["human_hold", "computer_hold", "contested"]:
			_emit_cue("objective", "%s:objective:%s:%d" % [match_id, sim.district_state, sim.tick_number],
				_center_tile() if sim.is_visible(Skirmish.HUMAN, _center_tile()) else Vector2i(-1, -1))
	var goals: Dictionary = sim.content.objectives
	var steps := [["district_vision_ticks", "From Cibeles you can see who is coming.", "The enemy can see everything around Cibeles."],
		["district_varos_ticks", "Cibeles pays: 1 Varo every 2 seconds while you hold it.", "Cibeles is paying the enemy. Send fighters."]]
	if sim.map_id == "insurgentes":
		steps = [["district_vision_ticks", "From the roundabout you can see who is coming.", "The enemy can see everything around the roundabout."],
			["district_varos_ticks", "The roundabout pays: 1 Varo every 2 seconds while you hold it.", "The roundabout is paying the enemy. Send fighters."]]
	elif sim.map_id == "castillo":
		steps = [["district_vision_ticks", "A cadet waves from the Castle: from up there you can see who is coming.", "The enemy has a friend at the Castle and can see everything around the six columns."],
			["district_varos_ticks", "The six columns pay: 1 Varo every 2 seconds while you hold them.", "The six columns are paying the enemy. Send fighters."]]
	elif sim.map_id == "xochimilco":
		steps = [["district_vision_ticks", "The boatmen tell you everything: from the dock you can see who is coming.", "The boatmen are talking to the enemy. They can see everything around the dock."],
			["district_varos_ticks", "The dock pays: 1 Varo every 2 seconds while you hold it.", "The dock is paying the enemy. Send fighters."]]
	elif sim.map_id == "estadio":
		steps = [["district_vision_ticks", "From the top row you can see who is coming.", "The enemy is in the top row and can see everything around the stadium."],
			["district_varos_ticks", "The stadium pays: 1 Varo every 2 seconds while you hold it.", "The stadium is paying the enemy. Send fighters."]]
	for step: Array in steps:
		if sim.district_side != -1 and sim.district_side == last_district_side and last_district_progress < int(goals[step[0]]) and sim.district_progress >= int(goals[step[0]]):
			hud_ui.show_notice(step[1 if sim.district_side == Skirmish.HUMAN else 2], true, _center_tile())
	last_claims = sim.lots.map(func(lot: Dictionary) -> int: return lot.claim)
	last_district_side = sim.district_side
	last_district_progress = sim.district_progress
	last_district_state = sim.district_state
	if sim.result != "" and last_presentation_result == "" and not replay_active and not offline_replay:
		_emit_cue("result-" + sim.result, "%s:result" % match_id)
	last_presentation_result = sim.result
	last_presented_tick = sim.tick_number
	last_event_entities.clear()
	for id in sim.entities:
		last_event_entities[id] = sim.entities[id].duplicate(true)

func _unhandled_input(event: InputEvent) -> void:
	if hud_ui != null and hud_ui.restart_scrim.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			hud_ui.cancel_restart()
		return
	if hud_ui != null and hud_ui.story_panel.visible and not choosing_faction:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			hud_ui.close_story()
		return
	if hud_ui != null and hud_ui.diagnostics.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_TAB]:
		_toggle_diagnostics()
		return
	if menu_paused:
		return
	if paused:
		if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
			_toggle_pause()
		elif event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
			_toggle_diagnostics()
		return
	if choosing_faction:
		if event is InputEventKey and event.pressed and not event.echo and setup_start.is_visible_in_tree():
			if event.keycode == KEY_1:
				_select_faction(Skirmish.REGIOS)
			elif event.keycode == KEY_2:
				_select_faction(Skirmish.POBLANOS)
			elif event.keycode == KEY_3:
				_select_faction(Skirmish.OAXAQUENOS)
			elif event.keycode == KEY_4:
				_select_faction(Skirmish.VERACRUZANOS)
			elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_press_start()
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_handle_board_touch(event)
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		# The letters work the command bar, by place. A letter with an empty place keeps its older use.
		var order: String = hud_ui.action_for_key(event.keycode)
		if not order.is_empty() and not event.is_command_or_control_pressed():
			_activate_command(order)
			return
		match event.keycode:
			KEY_B:
				_activate_command("build")
			KEY_G:
				get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_R:
				if sim.result != "":
					_show_setup()
			KEY_F:
				_send_next()
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				_change_zoom(ZOOM_STEP)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_change_zoom(-ZOOM_STEP)
			KEY_0:
				_reset_zoom()
				sim.feedback = "Board zoom fit to window."
			KEY_PERIOD:
				_select_next_idle()
			KEY_SPACE:
				_toggle_pause()
			KEY_ESCAPE:
				if target_mode.is_empty() and not touch_group_mode and not hud_ui.choice_panel.visible and not hud_ui.need_panel.visible and _command_state("cancel").enabled:
					_activate_command("cancel")
					return
				placing = false
				target_mode = ""
				touch_group_mode = false
				hud_ui.choice_panel.hide()
				hud_ui.hide_needs()
				sim.feedback = "Order canceled."
				_update_hud()
			KEY_TAB:
				_toggle_diagnostics()
	elif event is InputEventMouseMotion and drag_active:
		drag_current = event.position
		queue_redraw()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if drag_active and drag_start.distance_to(event.position) > 12:
			_select_drag(Rect2(drag_start, event.position - drag_start).abs(), event.shift_pressed)
		drag_active = false
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_change_zoom(ZOOM_STEP)
			_update_hud()
			queue_redraw()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_change_zoom(-ZOOM_STEP)
			_update_hud()
			queue_redraw()
			return
		var tile := _screen_to_tile(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			drag_active = target_mode.is_empty()
			drag_start = event.position
			drag_current = event.position
			if target_mode != "" and selected_id != -1:
				_complete_target_order(event.position, tile)
			else:
				var clicked_source := _source_site_at(event.position, tile)
				var id: int = _pick_visual_entity(event.position, Skirmish.HUMAN)
				if id == -1:
					id = sim.entity_at(tile)
				if id != -1 and sim.entities[id].side == Skirmish.HUMAN:
					if event.double_click and sim.entities[id].kind in sim.content.units:
						selected_ids = _same_kind_on_screen(id)
					elif event.shift_pressed:
						if id in selected_ids:
							selected_ids.erase(id)
						else:
							selected_ids.append(id)
					else:
						selected_ids = [id]
				elif not event.shift_pressed:
					selected_ids.clear()
				selected_id = selected_ids[0] if not selected_ids.is_empty() else -1
				selected_source_tile = clicked_source.source.pos if selected_id == -1 and not clicked_source.is_empty() else _station_at(event.position, tile) if selected_id == -1 else Vector2i(-1, -1)
				if selected_id == -1 and selected_source_tile.x < 0:
					selected_source_tile = _lot_at(event.position, tile).get("pos", Vector2i(-1, -1))
				target_mode = ""
				placing = false
				if selected_id != -1:
					_say(id if id in selected_ids else selected_id, "select")
				if selected_id == -1:
					sim.feedback = "Select your unit or building."
		elif event.button_index == MOUSE_BUTTON_RIGHT and selected_id != -1 and sim.entities.has(selected_id):
			_context_order(event.position, tile)
	_update_hud()
	_refresh_hover()
	queue_redraw()

## The useful order for whatever is under the pointer: a right click, or a tap with somebody selected.
func _context_order(screen: Vector2, tile: Vector2i) -> void:
	var selected: Dictionary = sim.entities[selected_id]
	var target_id: int = _pick_visual_entity(screen, -1)
	if target_id == -1:
		target_id = sim.entity_at(tile)
	var source_site := _source_site_at(screen, tile)
	var station := _station_at(screen, tile) if target_id == -1 else Skirmish.NO_TILE
	var lot := _lot_at(screen, tile) if target_id == -1 else {}
	if not lot.is_empty() and _command_state("trick").enabled and selected.kind == "armored":
		_issue_trick(lot.pos)
	elif station != Skirmish.NO_TILE and selected.kind in sim.content.units:
		_issue_order("metro", station, station)
	elif _command_state("gather").visible and not source_site.is_empty():
		_issue_source_order(source_site)
	elif selected.kind in sim.content.buildings and _command_state("rally").visible and not source_site.is_empty():
		_issue_order("rally", source_site.source.pos, source_site.source.pos)
	elif selected.kind == "worker" and target_id != -1 and sim.entities[target_id].side == Skirmish.HUMAN and sim.entities[target_id].kind in sim.content.buildings:
		_issue_order("assist" if not sim.entities[target_id].complete else "repair", target_id, sim.entities[target_id].pos)
	elif selected.kind in sim.content.buildings and _command_state("rally").visible:
		_issue_order("rally", tile, tile)
	elif _command_state("steal").visible and target_id != -1 and sim.entities[target_id].kind == "worker" and sim._is_enemy(Skirmish.HUMAN, sim.entities[target_id].side) and sim.is_entity_visible(Skirmish.HUMAN, sim.entities[target_id]):
		_issue_order("steal", target_id, sim.entities[target_id].pos)
	elif _command_state("attack").visible and target_id != -1 and sim._is_enemy(Skirmish.HUMAN, sim.entities[target_id].side) and sim.is_entity_visible(Skirmish.HUMAN, sim.entities[target_id]):
		_issue_order("attack", target_id, sim.entities[target_id].pos)
	elif _command_state("move").visible:
		_issue_order("move", tile, tile)
	else:
		_flash_order(selected.pos, "Select a unit to give an order.", false)
	target_mode = ""
	placing = false

func _handle_board_touch(event: InputEvent) -> void:
	# GUI controls consume their own touches. Only unhandled battlefield touches arrive here.
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			glide = Vector2.ZERO
			if _touch_hits_ui(touch.position):
				return
			touch_points[touch.index] = touch.position
			if touch_points.size() == 1:
				touch_start = touch.position
				touch_moved = false
				touch_multifinger = false
				touch_held = 0.0
			elif touch_points.size() == 2:
				touch_multifinger = true
				touch_circle.clear()
				touch_aim = Vector2.INF
				touch_pinch_distance = _touch_distance()
			return
		if not touch_points.has(touch.index):
			return
		var alone := touch_points.size() == 1 and not touch_multifinger and not touch.canceled
		var aimed := touch_aim
		touch_aim = Vector2.INF
		touch_points.erase(touch.index)
		if aimed != Vector2.INF:
			if alone and not _touch_hits_ui(touch.position):
				_click_board(touch.position)
		elif alone and touch_circle.size() > 2:
			_select_circle(touch_circle)
		elif alone and not touch_moved and touch_start.distance_to(touch.position) < TAP_SLOP:
			_tap_board(touch.position)
		elif not alone or Time.get_ticks_msec() - touch_moved_msec > 80:
			glide = Vector2.ZERO
		touch_circle.clear()
		if touch_points.is_empty():
			touch_multifinger = false
		queue_redraw()
		return
	var drag: InputEventScreenDrag = event
	if not touch_points.has(drag.index):
		return
	var previous: Vector2 = touch_points[drag.index]
	if touch_points.size() == 1:
		touch_points[drag.index] = drag.position
		if touch_aim != Vector2.INF:
			touch_aim = drag.position
			queue_redraw()
			return
		if not touch_circle.is_empty():
			touch_circle.append(drag.position)
			queue_redraw()
			return
		if touch_start.distance_to(drag.position) >= TAP_SLOP:
			touch_moved = true
		if touch_moved:
			board_pan += drag.position - previous
			var now := Time.get_ticks_msec()
			var speed := (drag.position - previous) * 1000.0 / clampf(now - touch_moved_msec, 8.0, 100.0)
			glide = (glide.lerp(speed, 0.5) if now - touch_moved_msec < 100 else speed).limit_length(GLIDE_MAX)
			touch_moved_msec = now
			_keep_in_city()
	elif touch_points.size() == 2:
		# The street under the fingers stays under the fingers.
		touch_multifinger = true
		var held := _screen_to_board(_touch_middle())
		touch_points[drag.index] = drag.position
		var distance := _touch_distance()
		if touch_pinch_distance > 1.0:
			board_zoom = clampf(board_zoom * distance / touch_pinch_distance, ZOOM_MIN, ZOOM_MAX)
			zoom_adjustment = board_zoom - _default_board_zoom(get_viewport().get_visible_rect().size)
		touch_pinch_distance = distance
		board_pan += _touch_middle() - _board_to_screen(held)
		_keep_in_city()

func _touch_middle() -> Vector2:
	var points := touch_points.values()
	return ((points[0] as Vector2) + (points[1] as Vector2)) * 0.5

## What a finger does with time: rest and it draws, let go in a hurry and the street keeps sliding.
func _step_touch(delta: float) -> void:
	if choosing_faction or paused or menu_paused or hud_ui.restart_scrim.visible or hud_ui.story_panel.visible:
		# The board hears nothing while it waits, not even a finger going up.
		touch_points.clear()
		touch_circle.clear()
		touch_aim = Vector2.INF
		glide = Vector2.ZERO
		return
	if touch_points.size() == 1 and not touch_moved and not touch_multifinger and touch_aim == Vector2.INF and (target_mode != "" or placing):
		# Something needs an exact place: rest, look through the glass, let go.
		touch_held += delta
		if touch_held >= HOLD_TO_AIM:
			touch_aim = touch_start
			queue_redraw()
	if touch_points.size() == 1 and not touch_moved and not touch_multifinger and touch_circle.is_empty() and target_mode.is_empty() and not placing:
		touch_held += delta
		if touch_held >= HOLD_TO_DRAW:
			touch_circle.append(touch_start)
			feel.buzz(15)
			queue_redraw()
	if touch_points.is_empty() and glide.length() > 12.0 and not reduced_motion:
		board_pan += glide * delta
		glide *= pow(0.02, delta)
		_keep_in_city()

## A phone says late, or changes its mind about, what its notch and bar cover: an iPhone only a moment after opening.
func _watch_edges(delta: float) -> void:
	edges_checked += delta
	if edges_checked < 0.4:
		return
	edges_checked = 0.0
	var now := Glass.edges(get_viewport().get_visible_rect().size)
	if not now.is_equal_approx(edges_known):
		edges_known = now
		hud_ui._resize_for_viewport()
		_layout_setup()

## The phone's screen follows the street: messages step off your people, an arrow points at trouble, the glass follows the finger.
func _step_screen() -> void:
	if not hud_ui.thumbs() or choosing_faction:
		loupe.hide()
		return
	if touch_aim != Vector2.INF:
		loupe.look_at_finger(touch_aim, get_viewport().get_visible_rect().size, hud_ui.position)
	else:
		loupe.hide()
	hud_ui.dodge(_selected_rects())
	if hud_ui.notification_age > 0.0 and hud_ui.notification_tile.x >= 0:
		var busy: Array[Rect2] = [hud_ui.minimap.get_rect(), hud_ui.idle_button.get_rect(), hud_ui.objective_panel.get_rect()]
		var street := _playfield_screen_rect()
		street.position.y -= hud_ui.position.y
		street.size = Vector2(hud_ui.size.x, hud_ui.street_bottom() - street.position.y)
		hud_ui.edge_arrow.point_to(_board_to_screen(_tile_to_screen(hud_ui.notification_tile)) - hud_ui.position, street, busy)
	else:
		hud_ui.edge_arrow.hide()

func _selected_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for id in _selected_people():
		var feet := _board_to_screen(_actor_ground(sim.entities[id])) - hud_ui.position
		rects.append(Rect2(feet - Vector2(13, 38) * board_zoom, Vector2(26, 44) * board_zoom))
	return rects

func _click_board(screen: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = screen
	click.shift_pressed = touch_group_mode
	click.pressed = true
	_unhandled_input(click)
	click.pressed = false
	_unhandled_input(click)

func _crew_health() -> Array[int]:
	var sums: Array[int] = [0, 0]
	for id in _selected_people():
		sums[0] += int(sim.entities[id].hp)
		sums[1] += int(sim.max_health(sim.entities[id]))
	return sums

func _selected_people() -> Array[int]:
	var people: Array[int] = []
	for id in selected_ids:
		if sim.entities.has(id) and sim.entities[id].kind in sim.content.units:
			people.append(id)
	return people

func _set_selection(ids: Array[int]) -> void:
	selected_ids = ids
	selected_id = ids[0] if not ids.is_empty() else -1
	selected_source_tile = Vector2i(-1, -1)
	target_mode = ""
	placing = false
	if selected_id != -1:
		_say(selected_id, "select")

## One finger does what two mouse buttons do. Your own people get selected; anything else is an order for them.
func _tap_board(screen: Vector2) -> void:
	if target_mode != "" or placing or touch_group_mode or replay_active or offline_replay or sim.result != "":
		_click_board(screen)
		return
	var tile := _screen_to_tile(screen)
	var own := _pick_visual_entity(screen, Skirmish.HUMAN)
	var foe := _pick_visual_entity(screen, -1)
	var people := _selected_people()
	if hud_ui.lesson.now() == "gather":
		# The lesson is about the food: neither who stands in front nor who was picked gets in the way.
		var asked := _source_site_at(screen, tile)
		if not asked.is_empty():
			own = -1
			foe = -1
			if _some_of(people, true).is_empty():
				people = []
	if own != -1 and foe != -1:
		# In a crowd, the closest one. With nobody selected a rival is no use.
		var at := _screen_to_board(screen) + Vector2(0, 16)
		var mine_closer := at.distance_to(_actor_ground(sim.entities[own])) <= at.distance_to(_actor_ground(sim.entities[foe]))
		if people.is_empty() or mine_closer:
			foe = -1
		else:
			own = -1
	if own != -1 and foe == -1 and not people.is_empty() and sim.entities[own].kind in sim.content.units:
		# People crowd around what they gather: the closest thing to the finger wins.
		var busy := _source_site_at(screen, tile)
		if not busy.is_empty():
			var spot := _screen_to_board(screen)
			if spot.distance_to(_tile_to_screen(busy.source.pos) + Vector2(0, -14)) < spot.distance_to(_actor_ground(sim.entities[own]) + Vector2(0, -16)):
				own = -1
	if own != -1:
		var actor: Dictionary = sim.entities[own]
		if actor.kind in sim.content.units:
			var twice := own == last_tap_id and Time.get_ticks_msec() - last_tap_msec < DOUBLE_TAP_MSEC
			last_tap_id = own
			last_tap_msec = Time.get_ticks_msec()
			var picked: Array[int] = [own]
			_set_selection(_same_kind_on_screen(own) if twice else picked)
		elif _some_of(people, true).size() > 0 and (not actor.complete or actor.hp < sim.max_health(actor)):
			_order_some(_some_of(people, true), screen, tile)
		else:
			_click_board(screen)
			return
	elif foe != -1 and not people.is_empty():
		var fighters := _some_of(people, false)
		_order_some(fighters if not fighters.is_empty() else people, screen, tile)
	else:
		var site := _source_site_at(screen, tile)
		if not people.is_empty():
			if tile.x < 0 or tile.y < 0 or tile.x >= sim.map_width or tile.y >= sim.map_height:
				return
			var workers := _some_of(people, true)
			_order_some(workers if not site.is_empty() and not workers.is_empty() else people, screen, tile)
		elif not site.is_empty() and _selected_kind() in sim.content.buildings and _command_state("rally").visible:
			_context_order(screen, tile)
		else:
			var free := _closest_idle(site.source.pos) if not site.is_empty() and int(site.source.get("amount", 0)) > 0 else -1
			if free == -1:
				_click_board(screen)
				return
			# Nobody selected: whoever is free and closest goes.
			var picked: Array[int] = [free]
			_set_selection(picked)
			_context_order(screen, tile)
	_update_hud()
	_refresh_hover()
	queue_redraw()

func _some_of(people: Array[int], workers: bool) -> Array[int]:
	return people.filter(func(id: int) -> bool: return (sim.entities[id].kind == "worker") == workers)

func _order_some(ids: Array[int], screen: Vector2, tile: Vector2i) -> void:
	var everyone := selected_ids.duplicate()
	selected_ids = ids.duplicate()
	selected_id = ids[0]
	_context_order(screen, tile)
	selected_ids = everyone

func _closest_idle(tile: Vector2i) -> int:
	var best := -1
	for id in _idle_workers():
		if best == -1 or sim._distance(sim.entities[id].pos, tile) < sim._distance(sim.entities[best].pos, tile):
			best = id
	return best

func _select_circle(circle: PackedVector2Array) -> void:
	var inside: Array[int] = []
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.side == Skirmish.HUMAN and e.hp > 0 and e.kind in sim.content.units and Geometry2D.is_point_in_polygon(_board_to_screen(_actor_ground(e) + Vector2(0, -12)), circle):
			inside.append(id)
	# A circle around a fight means the fighters.
	var fighters := _some_of(inside, false)
	if not fighters.is_empty():
		inside = fighters
	if inside.is_empty():
		return
	_set_selection(inside)
	_update_hud()

## Who answers each crew button. Saved crews forget whoever is gone.
func _crew(which: String) -> Array[int]:
	var ids: Array[int] = []
	if which in ["one", "two"]:
		for id in crews[0 if which == "one" else 1]:
			if sim.entities.has(id) and sim.entities[id].side == Skirmish.HUMAN:
				ids.append(id)
		return ids
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.side != Skirmish.HUMAN or e.hp <= 0 or e.kind not in sim.content.units:
			continue
		if which == "all" or (e.kind == "worker") == (which == "workers"):
			ids.append(id)
	ids.sort()
	return ids

func _pick_crew(which: String, held: bool = false) -> void:
	if which == "clear":
		touch_group_mode = false
		hud_ui.choice_panel.hide()
		hud_ui.hide_needs()
		var nobody: Array[int] = []
		_set_selection(nobody)
	else:
		var ids := _crew(which)
		var people := _selected_people()
		if which in ["one", "two"] and (ids.is_empty() or held):
			var number := 1 if which == "one" else 2
			var same := people.size() == ids.size() and people.all(func(id: int) -> bool: return id in ids)
			if people.is_empty() or same:
				if not ids.is_empty():
					hud_ui.show_notice(tr("To change crew %d: select the people you want, then hold this button.") % number, true)
				return
			crews[number - 1] = people
			hud_ui.show_notice((tr("Crew %d is now these %d people.") if held else tr("Crew %d saved: %d people. To change it, select others and hold its button.")) % [number, people.size()], true)
		elif ids.is_empty():
			return
		else:
			var now := people.duplicate()
			now.sort()
			ids.sort()
			if now == ids:
				# Already selected: take me to them.
				_navigate_minimap(sim.entities[ids[0]].pos)
			_set_selection(ids)
	_update_hud()
	queue_redraw()

func _refresh_crews() -> void:
	var counts := {}
	for which in ["workers", "fighters", "all", "one", "two"]:
		counts[which] = _crew(which).size()
	hud_ui.set_crews(counts, _selected_people().size(), selected_id != -1 or selected_source_tile.x >= 0 or target_mode != "")

func _touch_distance() -> float:
	var points := touch_points.values()
	return (points[0] as Vector2).distance_to(points[1] as Vector2)

func _touch_hits_ui(point: Vector2) -> bool:
	if hud_ui == null:
		return false
	if hud_ui.thumbs():
		for control: Control in hud_ui.touch_areas():
			if control.get_global_rect().has_point(point):
				return true
	for control: Control in [hud_ui.diagnostics, hud_ui.choice_panel, hud_ui.need_panel, hud_ui.result_panel, hud_ui.story_panel, hud_ui.restart_scrim] if hud_ui.thumbs() else [hud_ui.top, hud_ui.bottom, hud_ui.objective_panel,
		hud_ui.minimap, hud_ui.idle_button, hud_ui.crew_row, hud_ui.diagnostics, hud_ui.choice_panel, hud_ui.need_panel, hud_ui.notification_panel,
		hud_ui.result_panel, hud_ui.story_panel, hud_ui.restart_scrim]:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return true
	return false

func _select_drag(rect: Rect2, additive: bool) -> void:
	var ids: Array[int] = []
	if additive:
		ids.assign(selected_ids)
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.side != Skirmish.HUMAN or e.kind not in sim.content.units:
			continue
		var screen := _board_to_screen(_actor_ground(e))
		if rect.has_point(screen) and id not in ids:
			ids.append(id)
	selected_ids = ids
	selected_source_tile = Vector2i(-1, -1)
	selected_id = selected_ids[0] if not selected_ids.is_empty() else -1
	target_mode = ""
	placing = false
	if selected_id != -1:
		_say(selected_id, "select")
	_update_hud()

func _same_kind_on_screen(id: int) -> Array[int]:
	var same: Array[int] = [id]
	var view := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for other in sim.entities:
		var e: Dictionary = sim.entities[other]
		if other == id or e.side != Skirmish.HUMAN or e.hp <= 0 or e.kind != sim.entities[id].kind:
			continue
		if view.has_point(_board_to_screen(_actor_ground(e))):
			same.append(other)
	return same

func _board_to_screen(point: Vector2) -> Vector2:
	return BOARD_CENTER + (point - BOARD_CENTER) * board_zoom + board_pan + _board_view_offset()

func _select_subset(id: int) -> void:
	if id not in selected_ids:
		return
	selected_ids = [id]
	selected_id = id
	_update_hud()
	queue_redraw()

func _train(role: String) -> void:
	if selected_id == -1 or not sim.entities.has(selected_id):
		sim.feedback = "Select a production building."
		return
	_issue_order("train", role, sim.entities[selected_id].pos)

func _issue_order(kind: String, target: Variant, tile: Vector2i) -> Dictionary:
	var move_order := kind in ["move", "attack_move"] and target is Vector2i
	var group_move := move_order and selected_ids.size() > 1
	var assigned: Dictionary = {}
	var first_target: Variant = _group_move_target(selected_id, target, assigned) if move_order else target
	var result: Dictionary = _send_crew_order(kind, selected_id, first_target, assigned)
	var accepted := 1 if result.ok else 0
	if group_move and result.ok:
		assigned[first_target] = true
	if kind in ["move", "gather", "attack", "attack_move", "stop", "hold", "steal", "metro"] and selected_ids.size() > 1:
		for id in selected_ids:
			if id == selected_id or not sim.entities.has(id):
				continue
			var next_target: Variant = _group_move_target(id, target, assigned) if group_move else target
			var next: Dictionary = _send_crew_order(kind, id, next_target, assigned)
			if next.ok:
				accepted += 1
				if group_move:
					assigned[next_target] = true
		if accepted > 0:
			result = {"ok": true, "reason": "group_order"}
	if kind == "build" and result.ok and not online:
		# The rest of the selected crew joins the same site.
		var site_id: int = sim.entities[selected_id].target_id
		for id in selected_ids:
			if id != selected_id and sim.entities.has(id) and _send_game_order("assist", id, site_id).ok:
				accepted += 1
	elif kind in ["assist", "repair"] and result.ok:
		for id in selected_ids:
			if id != selected_id and sim.entities.has(id) and _send_game_order(kind, id, target).ok:
				accepted += 1
	var group_message := tr("%d workers assigned to %s.") % [accepted, GameText.name(sim._resource_at(Skirmish.HUMAN, target))] if kind == "gather" and target is Vector2i else tr("%d units ordered.") % accepted
	var message := "Order sent; awaiting host." if online and result.ok else group_message if selected_ids.size() > 1 and accepted > 0 else _order_message(kind, target, result)
	_flash_order(tile, message, result.ok, online and result.ok)
	if result.ok and kind in GROUND_ORDERS:
		marker = tile
		marker_seconds = MARKER_SECONDS
		# The blue marker is the confirmation; no banner repeats it.
		order_flash_seconds = 0.0
		if sim.entities.has(selected_id) and kind != "rally":
			_say(selected_id, "order")
	if result.ok:
		if hud_ui.hands:
			feel.buzz(12 if kind in ["attack", "attack_move", "steal"] else 8)
		if not reduced_effects and not reduced_motion and kind in GROUND_ORDERS:
			# They push off from where they stand: the answer is also under their feet.
			for id in _selected_people().slice(0, 12):
				order_dust.append({"at": _actor_ground(sim.entities[id]), "start": pixel_clock})
	if result.ok and not online:
		order_sound = "order-attack" if kind in ["attack", "attack_move", "steal"] else "order-confirm"
		cue_serial += 1
		_emit_cue("order-confirm", "%s:order:%d" % [match_id, cue_serial], tile)
	return result

func _send_crew_order(kind: String, id: int, target: Variant, assigned: Dictionary) -> Dictionary:
	# One order for a mixed crew: whoever can't fight does the closest useful thing.
	var role: String = sim.entities[id].kind if sim.entities.has(id) else ""
	if kind == "attack" and role in [Skirmish.SUPPORT_KIND, Skirmish.RAIDER_KIND] and target is int and sim.entities.has(target):
		if role == Skirmish.RAIDER_KIND and sim.entities[target].kind == "worker":
			return _send_game_order("steal", id, target)
		if role == Skirmish.RAIDER_KIND:
			return {"ok": false, "reason": "combat_unit_and_target_required"}
		var near := _group_move_target(id, sim.entities[target].pos, assigned)
		assigned[near] = true
		return _send_game_order("attack_move", id, near)
	if kind == "attack_move" and role == Skirmish.RAIDER_KIND:
		return _send_game_order("move", id, target)
	return _send_game_order(kind, id, target)

func _issue_source_order(site: Dictionary) -> Dictionary:
	# An empty field is renewed, not harvested: the same click does the useful thing.
	var at: Vector2i = site.source.pos
	return _issue_order("plant" if site.get("field", false) and int(site.source.amount) <= 0 else "gather", at, at)

func _idle_workers() -> Array[int]:
	var idle: Array[int] = []
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.side == Skirmish.HUMAN and e.kind == "worker" and e.hp > 0 and e.job == "idle":
			idle.append(id)
	idle.sort()
	return idle

## How many people are on each resource, going, gathering or bringing it home.
func _hands_on() -> Dictionary:
	var hands := {"comida": 0, "materiales": 0, "varos": 0, "terrenos": 0}
	for id in _crew("workers"):
		var e: Dictionary = sim.entities[id]
		if e.job in ["gather", "deliver"] and hands.has(e.source_resource):
			hands[e.source_resource] += 1
	return hands

func _open_worker_call() -> void:
	if replay_active or offline_replay or sim.result != "":
		return
	hud_ui.worker_call.visible = not hud_ui.worker_call.visible
	hud_ui.worker_call.place(hud_ui.size, hud_ui.top.size.y)
	# Over the little map for taps too, not only to the eye.
	hud_ui.worker_call.move_to_front()
	_refresh_worker_call()

func _refresh_worker_call() -> void:
	if not hud_ui.worker_call.visible:
		return
	if sim.result != "" or replay_active or offline_replay:
		hud_ui.worker_call.hide()
		return
	var left := {}
	for id in RESOURCE_IDS:
		left[id] = 0 if _closest_source(id, sim.entities[_crew("workers")[0]].pos if not _crew("workers").is_empty() else Vector2i.ZERO) == Skirmish.NO_TILE else 1
	hud_ui.worker_call.fill(_hands_on(), left, _idle_workers().size())

## The closest place that still has some of it.
func _closest_source(resource: String, from: Vector2i) -> Vector2i:
	var best := Skirmish.NO_TILE
	for site in _source_sites(Skirmish.HUMAN):
		if site.id == resource and not site.source.is_empty() and int(site.source.get("amount", 0)) > 0 and _knows_source(site.source.pos):
			if best == Skirmish.NO_TILE or sim._distance(site.source.pos, from) < sim._distance(best, from):
				best = site.source.pos
	return best

## One more person for a resource: somebody with nothing to do, or else somebody from where there are most.
## Whoever is building or fixing something is left alone, and the selection stays as it was.
func _call_worker(resource: String) -> void:
	if paused:
		hud_ui.show_notice("Resume to issue orders")
		return
	var hands := _hands_on()
	var name := GameText.name(resource)
	var sources := {}
	var best := -1
	var best_score := -1000000
	for id in _crew("workers"):
		var e: Dictionary = sim.entities[id]
		var idle: bool = e.job == "idle"
		if not idle and not (e.job in ["gather", "deliver"] and e.source_resource != resource):
			continue
		var at := _closest_source(resource, e.pos)
		if at == Skirmish.NO_TILE:
			hud_ui.show_notice(tr("There is no %s left for now. It comes back in a while.") % name, true)
			return
		var score: int = (100000 if idle else 1000 * int(hands[e.source_resource]) - (500 if e.carry > 0 else 0)) - sim._distance(e.pos, at)
		if score > best_score:
			best = id
			best_score = score
			sources[id] = at
	if best == -1:
		hud_ui.show_notice("Nobody is free: they are all on it or building. Recruit another worker in your Vecindad.", true)
		return
	var result := _send_game_order("gather", best, sources[best])
	if not result.ok:
		_flash_order(sim.entities[best].pos, _order_message("gather", sources[best], result), false)
		return
	lesson_called = true
	hud_ui.worker_call.pop(resource)
	hud_ui.show_notice(tr("One more on %s. That makes %d.") % [name, int(hands[resource]) + 1], true)
	marker = sources[best]
	marker_seconds = MARKER_SECONDS
	if hud_ui.hands:
		feel.buzz(8)
	_say(best, "order")
	_update_hud()
	queue_redraw()

func _end_lessons(skipped: bool = false) -> void:
	hud_ui.lesson.finish()
	learned = true
	_save_ui_settings()
	if skipped:
		hud_ui.show_notice("No more lessons. They are always in HOW TO PLAY.", true)

func _step_lessons(delta: float) -> void:
	var lesson = hud_ui.lesson
	if not lesson.teaching():
		return
	if choosing_faction or online or offline_replay or not sim.is_quick():
		lesson.finish()
		return
	if sim.result != "":
		_end_lessons()
		return
	var done := false
	var spot := Skirmish.NO_TILE
	match lesson.now():
		"pick":
			done = not _some_of(_selected_people(), true).is_empty()
			var idle := _idle_workers()
			if not idle.is_empty():
				spot = sim.entities[idle[0]].pos
		"gather":
			done = _hands_on().values().any(func(n: int) -> bool: return n > 0)
			spot = _closest_source("comida", _starting_camera_tile())
		"call":
			done = lesson_called
		"recruit":
			var bar: int = sim._find(Skirmish.HUMAN, "barracks")
			done = bar == -1 or not sim.entities[bar].queue.is_empty() or _crew("fighters").size() > lesson_fighters
			if bar != -1:
				spot = sim.entities[bar].pos
		"march":
			spot = _center_tile()
			done = _crew("fighters").any(func(id: int) -> bool: return sim._distance(sim.entities[id].order_pos, _center_tile()) <= 4 or sim._in_district(sim.entities[id].pos))
		"more":
			var cantina: int = sim._find(Skirmish.HUMAN, "barracks")
			done = cantina == -1 or sim.district_side == Skirmish.HUMAN or _crew("fighters").size() >= lesson_fighters + 4
			if cantina != -1:
				spot = sim.entities[cantina].pos
		"hold":
			spot = _center_tile()
	if lesson.advance(done, delta) and hud_ui.hands:
		feel.buzz(15)
	lesson.spot = spot
	hud_ui.pointing_up = lesson.now() == "call" and not hud_ui.worker_call.visible
	queue_redraw()

func _select_next_idle() -> void:
	var idle := _idle_workers()
	if idle.is_empty():
		return
	var next: int = idle[0]
	for id in idle:
		if id > selected_id:
			next = id
			break
	selected_ids = [next]
	selected_id = next
	selected_source_tile = Vector2i(-1, -1)
	target_mode = ""
	placing = false
	_navigate_minimap(sim.entities[next].pos)
	_update_hud()

func _group_move_target(actor_id: int, requested: Vector2i, assigned: Dictionary) -> Vector2i:
	if not sim.entities.has(actor_id):
		return requested
	if requested.x < 0 or requested.y < 0 or requested.x >= sim.map_width or requested.y >= sim.map_height:
		return requested
	var actor: Dictionary = sim.entities[actor_id]
	for radius in range(0, maxi(5, selected_ids.size()) + 1):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if absi(dx) + absi(dy) != radius:
					continue
				var candidate := requested + Vector2i(dx, dy)
				if assigned.has(candidate) or not sim.can_stand(actor, candidate):
					continue
				if sim.is_explored(Skirmish.HUMAN, requested) and not sim.is_explored(Skirmish.HUMAN, candidate):
					continue
				if candidate == actor.pos and candidate != requested:
					continue
				var occupant: int = sim._unit_at(candidate)
				if occupant != -1 and occupant != actor_id:
					continue
				if candidate != actor.pos and sim._route_to(actor.pos, candidate).is_empty():
					continue
				return candidate
	return requested

func _order_message(kind: String, target: Variant, result: Dictionary) -> String:
	if result.ok:
		match kind:
			"move": return "Moving here."
			"gather":
				var resource_id := sim._resource_at(Skirmish.HUMAN, target) if target is Vector2i else ""
				return (tr("Delivering cargo, then gathering %s.") if str(result.get("reason")) == "delivering_then_gathering" else tr("Gathering %s.")) % GameText.name(resource_id)
			"plant": return "Planting a food field."
			"build": return tr("Building %s.") % GameText.name(str(target.kind)).to_lower()
			"repair": return "Repairing building."
			"assist": return "Assisting construction."
			"research": return tr("Research started: %s.") % GameText.name(str(target))
			"advance": return tr("Advancing to %s: %s.") % [_age_display(sim.card_age(str(target))), GameText.name(str(target))]
			"metro": return "Taking the Metro."
			"train": return tr("%s queued.") % GameText.name(str(target), _club(Skirmish.HUMAN))
			"cancel": return "Paid order canceled; refund returned."
			"attack": return "Attacking target."
			"steal": return "Going after their cargo."
			"rally": return "New people will meet here." if str(result.get("reason")) != "rally_cleared" else "New people will wait by the door."
			"auto_renew": return "Fields will be planted again when they run out." if str(target) == "on" else "Fields will stay empty when they run out."
			"attack_move": return "Advancing and engaging visible enemies."
			"stop": return "Order stopped."
			"hold": return "Holding this position."
			"mole": return "Mole on the stove. Give it a minute."
			"exchange": return tr("Dollars bought at %d.") % sim.dollar_rate() if str(target) == "bank" else tr("Dollars sold at %d.") % sim.dollar_rate()
			"trick": return Canon.trick(str(result.reason), _club(Skirmish.HUMAN)).name if Canon.has("tricks", str(result.reason)) else "On it."
	match str(result.get("reason", "invalid_order")):
		"tunnels_packed": return "The tunnels are packed until the final whistle."
		"metro_closed": return "The Metro opens with your Godín age."
		"avenue_required": return "Pick a free spot on an avenue, outside the center."
		"neutral_building_required": return "Pick an empty building with its banner up."
		"valet_taken": return "Somebody is parked on that valet spot."
		"enemy_building_required": return "Pick a finished enemy building. Not their Vecindad."
		"target_not_visible": return "Get someone to see it first."
		"blocked_worker_route": return "That would close the only way through."
		"metro_unreachable": return "No route to this Metro station."
		"raider_and_worker_required": return "Only workers carry something to steal."
		"insufficient_stockpile": return "Missing required resources; inspect the cost."
		"blocked_footprint": return "This 2x2 site is blocked."
		"field_site_unavailable": return "Choose clear ground outside the center."
		"field_already_active": return "This field is still growing or has food."
		"field_unreachable": return "The worker cannot reach this field."
		"resource_not_discovered": return "Explore this resource site before gathering."
		"resource_depleted": return "This resource site is depleted. Check its refresh status."
		"dropoff_unreachable": return "No reachable drop-off for current cargo."
		"blocked_or_invalid_tile": return "Cannot move onto this tile."
		"unreachable_tile", "building_unreachable", "target_unreachable", "resource_unreachable": return "No route to target."
		"building_incomplete": return "Wait for construction to finish."
		"queue_full": return "Production queue is full."
		"match_finished": return "Match finished. Start a new one from the menu."
		"match_not_playing": return "Getting you back in. Give that order again in a moment." if online_client != null and online_client.status in ["reconnecting", "joining"] else "This online match is over. Go back to the menu to start another."
	return str(result.get("reason", "Order failed.")).replace("_", " ").capitalize() + "."

func _flash_order(tile: Vector2i, message: String, ok: bool, pending: bool = false) -> void:
	order_flash_tile = tile
	order_flash_text = message
	order_flash_ok = ok
	order_flash_pending = pending
	order_flash_seconds = 1.6
	sim.feedback = message
	if not ok and not pending:
		if hud_ui.hands:
			feel.buzz(35)
		cue_serial += 1
		_emit_cue("order-reject", "%s:rejected:%d" % [match_id, cue_serial], tile)

func _change_zoom(delta: float) -> void:
	board_zoom = clampf(snappedf(board_zoom + delta, 0.05), ZOOM_MIN, ZOOM_MAX)
	zoom_adjustment = board_zoom - _default_board_zoom(get_viewport().get_visible_rect().size)
	sim.feedback = tr("Board zoom: %d%%. Resize window or press 0 to fit.") % roundi(board_zoom * 100.0)

func _default_board_zoom(view: Vector2) -> float:
	# Keep the touch board legible; its minimap handles navigation in narrow layouts.
	if view.x < 620.0 or view.y < 560.0:
		return 1.1 if hud_ui == null or not hud_ui.hands else PHONE_ZOOM if view.x > view.y else UPRIGHT_ZOOM
	return clampf(1.25 * minf(view.x / 1280.0, view.y / 800.0), 1.0, 1.9)

func _apply_resize_zoom(view: Vector2) -> void:
	board_zoom = clampf(_default_board_zoom(view) + zoom_adjustment, ZOOM_MIN, ZOOM_MAX)

func _reset_zoom() -> void:
	zoom_adjustment = 0.0
	_apply_resize_zoom(get_viewport().get_visible_rect().size)

func _selected_kind() -> String:
	if not sim.entities.has(selected_id):
		return ""
	if selected_ids.size() > 1:
		var first: String = sim.entities[selected_id].kind
		for id in selected_ids:
			if not sim.entities.has(id) or sim.entities[id].kind != first:
				return "mixed"
	return sim.entities[selected_id].kind

func _cost_text(costs: Dictionary) -> String:
	var parts: Array[String] = []
	for id in RESOURCE_IDS:
		if int(costs.get(id, 0)) > 0:
			parts.append("%s %d" % [GameText.name(id).substr(0, 1).to_upper(), int(costs[id])])
	return ", ".join(parts) if not parts.is_empty() else tr("free")

func _missing_costs(costs: Dictionary) -> String:
	var missing: Array[String] = []
	for id in RESOURCE_IDS:
		var need := int(costs.get(id, 0)) - sim.balance(Skirmish.HUMAN, id)
		if need > 0:
			missing.append("%s %d" % [GameText.name(id), need])
	return tr("Need ") + ", ".join(missing) if not missing.is_empty() else ""

func _short_of(costs: Dictionary) -> Array:
	return RESOURCE_IDS.filter(func(id: String) -> bool: return sim.balance(Skirmish.HUMAN, id) < int(costs.get(id, 0)))

func _card_art(kind: String) -> Texture2D:
	var own := _club_unit_art(kind, "blue", _club(Skirmish.HUMAN), 1)
	if own != "":
		return art.texture(own)
	for id in ["px_building_wonder" if kind == "wonder" and art_style == "pixel" else "", "building_cdmx_" + kind, "mq_building_" + kind, "mq_unit_%s_blue_t1" % kind if art.style == "maqueta" else "", _canon_art_id(kind, "blue")]:
		if art.records.has(id):
			return art.texture(id)
	return art.texture("building_cdmx_registry")

## The club a side plays for, so its own people get their name, look and words.
func _club(side: int) -> String:
	return str(sim.factions[side]) if sim != null and side >= 0 and side < sim.factions.size() else ""

## A club's own version of a building, or "" where it has none: the classic rival and the menus keep the usual ones.
func _club_building_art(name: String, side: int) -> String:
	if art_style != "pixel" or _club(side) == "":
		return ""
	var tail := name.right(3) if name.ends_with("_d1") or name.ends_with("_d2") else ""
	var id := "px_building_%s_%s%s" % [name.trim_suffix(tail), _club(side), tail]
	return id if art.ensure(id) else ""

## The sprite of a club's own person in this role, or "" when it fields the usual one.
func _club_unit_art(kind: String, color: String, club: String, tier: int) -> String:
	if not Canon.CLUB_UNITS.get(club, {}).has(kind):
		return ""
	var who := str(Canon.rts(kind, club).archetype)
	var tail := "" if tier < 2 else "_t%d" % tier
	for id in ["px_unit_%s_%s" % [who, color] if art_style == "pixel" else "mq_unit_canon_%s_%s%s" % [who, color, tail], "unit_canon_%s_%s" % [who, color]]:
		if art.textures.has(id):
			return id
	return ""

func _canon_art_id(kind: String, color: String) -> String:
	if art_style == "pixel":
		return "px_unit_%s_%s" % [Canon.rts(kind).get("archetype", ""), color]
	return "unit_canon_%s_%s" % [Canon.rts(kind).get("archetype", ""), color]

func _action_costs(action: String) -> Dictionary:
	if action.begins_with("train_") or action.begins_with("build_"):
		var made := action.get_slice("_", 1)
		return sim._costs(Skirmish.HUMAN, made) if made in sim.content.units or made in sim.content.buildings else {}
	if action == "plant":
		return Skirmish.FIELD_COST
	if action == "advance" and not _next_age_id().is_empty():
		return sim.content.ages.transitions[_next_age_id()].costs
	if action == "mole":
		return sim.content.verbs.mole.costs
	if action == "bank":
		return {"varos": sim.dollar_rate() * int(sim.content.verbs.dollars.lot)}
	if action == "trick" and sim.content.tricks.has(_selected_kind()):
		return {"varos": int(sim.content.tricks[_selected_kind()].varos)}
	return {}

func _age_id() -> String:
	return str(sim.content.ages.order[int(sim.age_index[Skirmish.HUMAN])])

func _age_display(id: String) -> String:
	return GameText.name(id)

func _next_age_id() -> String:
	var index := int(sim.age_index[Skirmish.HUMAN]) + 1
	return str(sim.content.ages.order[index]) if index < sim.content.ages.order.size() else ""

func _age_gate(id: String) -> String:
	var data: Dictionary = sim.content.buildings[id] if id in sim.content.buildings else sim.content.units[id]
	var age := str(data.get("min_age", "foranea"))
	return tr("Requires %s age") % _age_display(age) if sim.content.ages.order.find(age) > int(sim.age_index[Skirmish.HUMAN]) else ""

## The four buildings everyone has, your club's own, and the Wonder where it counts.
func _build_choices() -> Array:
	return BUILD_CHOICES + ([_club_building()] if not _club_building().is_empty() else []) + (["wonder"] if sim.objective_id == "wonder" else [])

func _club_building() -> String:
	for id in sim.content.buildings:
		if sim.content.buildings[id].get("requires_faction", "") == sim.factions[Skirmish.HUMAN]:
			return id
	return ""

func _building_reason(id: String) -> String:
	if id == "wonder" and sim._find(Skirmish.HUMAN, "wonder") != -1:
		return "One active Wonder per side"
	var reason := _age_gate(id)
	var limit := int(sim.content.buildings[id].get("limit", 0))
	if limit > 0 and sim._count_kind(Skirmish.HUMAN, id) >= limit:
		return tr("You already have %d") % limit
	if reason.is_empty():
		reason = _missing_costs(sim._costs(Skirmish.HUMAN, id))
	return reason

func _research_reason(id: String) -> String:
	var tech: Dictionary = sim.content.techs[id]
	if tech.get("requires_faction", "") not in ["", sim.factions[Skirmish.HUMAN]]:
		return tr("Available to %s only") % GameText.name(str(tech.requires_faction))
	if id in sim.researched[Skirmish.HUMAN]:
		return "Already researched"
	if sim._queued(Skirmish.HUMAN, "tech", id):
		return "Already in queue"
	if sim.entities[selected_id].queue.size() >= 3:
		return "Queue full"
	if sim.content.ages.order.find(str(tech.age)) > int(sim.age_index[Skirmish.HUMAN]):
		return tr("Requires %s age") % _age_display(str(tech.age))
	for prerequisite in tech.get("requires_techs", []):
		if prerequisite not in sim.researched[Skirmish.HUMAN]:
			return tr("Requires %s") % GameText.name(str(prerequisite))
	return _missing_costs(sim.tech_costs(Skirmish.HUMAN, id))

func _advance_reason(id: String) -> String:
	if id.is_empty():
		return "Final age reached"
	var transition: Dictionary = sim.content.ages.transitions[id]
	if sim._queued(Skirmish.HUMAN, "age", id):
		return "Already in queue"
	if sim.entities[selected_id].queue.size() >= 3:
		return "Queue full"
	for building in transition.get("requires_buildings", []):
		var building_id: int = sim._find(Skirmish.HUMAN, str(building))
		if building_id == -1 or not sim.entities[building_id].complete:
			return tr("Requires a completed %s") % GameText.name(str(building)).to_lower()
	for tech in transition.get("requires_techs", []):
		if tech not in sim.researched[Skirmish.HUMAN]:
			return tr("Requires %s") % GameText.name(str(tech))
	return _missing_costs(transition.costs)

func _command_state(action: String) -> Dictionary:
	var kind := _selected_kind()
	var roles: Array[String] = []
	for id in selected_ids:
		if sim.entities.has(id):
			roles.append(sim.entities[id].kind)
	if roles.is_empty() and not kind.is_empty():
		roles.append(kind)
	var mobile_group := not roles.is_empty() and roles.all(func(role_name: String) -> bool: return role_name in sim.content.units)
	# Baristas and Bicitaxistas ride along with fighters; a crew needs one to attack.
	var crew := not roles.is_empty() and roles.all(func(role_name: String) -> bool: return role_name in Skirmish.COMBAT_KINDS + [Skirmish.SUPPORT_KIND, Skirmish.RAIDER_KIND])
	var fighter_group := crew and roles.any(func(role_name: String) -> bool: return role_name in Skirmish.COMBAT_KINDS)
	var raider_group := not roles.is_empty() and roles.all(func(role_name: String) -> bool: return role_name == Skirmish.RAIDER_KIND)
	var caption := ""
	var worker_group := not roles.is_empty() and roles.all(func(role_name: String) -> bool: return role_name == "worker")
	var role := action.trim_prefix("train_")
	var visible := false
	var words: Dictionary = {}
	var glyph := ""
	var label := action.replace("_", " ").capitalize()
	var reason := ""
	match action:
		"group_select":
			visible = mobile_group and (hud_ui.is_compact() and not hud_ui.hands or touch_group_mode)
			label = "Finish group" if touch_group_mode else "Add to group"
		"move", "stop": visible = mobile_group
		"hold": visible = mobile_group and not worker_group
		"attack_move": visible = fighter_group or kind == Skirmish.SUPPORT_KIND
		"gather":
			visible = worker_group
			if visible and _source_sites(Skirmish.HUMAN).all(func(site: Dictionary) -> bool: return int(site.source.get("amount", 0)) <= 0 and not site.get("field", false)):
				reason = "Sources depleted; wait for renewal"
		"plant":
			visible = kind == "worker" and selected_ids.size() == 1
			label = tr("Plant food field · %s") % _cost_text(Skirmish.FIELD_COST)
			if visible:
				reason = _missing_costs(Skirmish.FIELD_COST)
		"build":
			visible = worker_group
			label = "Choose building"
		"build_depot", "build_housing", "build_barracks", "build_registry", "build_wonder", "build_talavera", "build_bocina":
			var building := action.trim_prefix("build_")
			visible = worker_group and building in _build_choices()
			if sim.objective_id == "wonder" and not _club_building().is_empty() and building in ["wonder", _club_building()]:
				# They share a place on the bar: first the project, then whatever protects it.
				visible = visible and (building == "wonder") == (sim._find(Skirmish.HUMAN, "wonder") == -1)
			if visible:
				reason = _building_reason(building)
		"repair":
			visible = worker_group
			label = "Choose friendly building"
		"attack": visible = fighter_group
		"steal": visible = raider_group
		"metro": visible = mobile_group and sim._metro_open(Skirmish.HUMAN)
		"trick":
			visible = sim.content.tricks.has(kind)
			if visible:
				var rule: Dictionary = sim.content.tricks[kind]
				words = Canon.trick(rule.id, _club(Skirmish.HUMAN))
				glyph = rule.id
				reason = _trick_reason(kind)
		"mole":
			visible = kind == "command_post" and selected_ids.size() <= 1 and sim.factions[Skirmish.HUMAN] == Skirmish.POBLANOS
			words = Canon.verb("mole")
			if visible and sim.mole_lit[Skirmish.HUMAN] > 0:
				var cooking: int = sim.mole_cooking_left(Skirmish.HUMAN)
				caption = tr("COOKING %s" if cooking > 0 else "SERVED %s") % _countdown(cooking if cooking > 0 else sim.mole_buff_left(Skirmish.HUMAN))
				reason = "One pot at a time"
			elif visible:
				reason = _verb_age_gate()
				if reason.is_empty():
					reason = _missing_costs(sim.content.verbs.mole.costs)
		"bank", "convert":
			visible = kind == "command_post" and selected_ids.size() <= 1 and sim.factions[Skirmish.HUMAN] == Skirmish.REGIOS
			words = Canon.verb("exchange")
			var held: int = sim.dollars[Skirmish.HUMAN]
			var lot := int(sim.content.verbs.dollars.lot)
			caption = tr("BUY %d USD") % lot if action == "bank" else tr("SELL %d USD") % held if held > 0 else tr("SELL USD")
			if visible:
				reason = _verb_age_gate()
				if reason.is_empty() and action == "bank":
					reason = tr("You can hold %d dollars") % int(sim.content.verbs.dollars.max) if held + lot > int(sim.content.verbs.dollars.max) else _missing_costs(_action_costs("bank"))
				elif reason.is_empty() and held == 0:
					reason = "No dollars yet"
		"rally":
			visible = kind in ["command_post", "barracks"] and selected_ids.size() <= 1
			label = "Choose where new people meet"
		"auto_renew":
			visible = kind == "command_post" and selected_ids.size() <= 1
			caption = "REPLANT: YES" if sim.field_renewal[Skirmish.HUMAN] else "REPLANT: NO"
		"research":
			visible = kind == "registry" and selected_ids.size() <= 1
			label = "Choose technology"
			if visible and not sim.entities[selected_id].complete:
				reason = "Construction in progress"
		"advance":
			visible = kind == "command_post" and selected_ids.size() <= 1
			label = tr("Advance to %s") % _age_display(_next_age_id()) if not _next_age_id().is_empty() else "Final age"
			if visible:
				reason = _advance_reason(_next_age_id())
		"train_worker", "train_melee", "train_ranged", "train_armored", "train_siege", "train_bicitaxi", "train_support":
			visible = kind in ["command_post", "barracks"] and role in sim.content.buildings[kind].trains
			label = tr("Recruit %s · %s") % [GameText.name(role, _club(Skirmish.HUMAN)), _cost_text(sim._costs(Skirmish.HUMAN, role))]
			if visible and not sim.entities[selected_id].complete:
				reason = "Construction in progress"
			elif visible and sim.entities[selected_id].queue.size() >= 3:
				reason = "Queue full"
			elif visible:
				reason = _age_gate(role)
				if reason.is_empty() and sim._population_used(Skirmish.HUMAN) >= sim._population_cap(Skirmish.HUMAN):
					reason = "Population cap; build housing"
				if reason.is_empty():
					reason = _missing_costs(sim._costs(Skirmish.HUMAN, role))
		"cancel":
			var construction_id := _cancelable_construction_id()
			visible = target_mode != "" or touch_group_mode or construction_id != -1 or (kind in ["command_post", "barracks", "registry"] and sim.entities.has(selected_id) and not sim.entities[selected_id].queue.is_empty())
			label = "Leave target mode" if target_mode != "" or touch_group_mode else "Cancel paid order"
			if target_mode == "" and construction_id != -1 and _cancel_worker_id() == -1:
				reason = "A worker is needed to cancel construction"
	if visible and sim.result != "" and (action != "cancel" or target_mode == ""):
		reason = "Match finished"
	var state := {"visible": visible, "enabled": visible and reason.is_empty(), "reason": reason, "label": label}
	if not words.is_empty():
		state["caption"] = words.name
		state["about"] = words.plain
	if action in ["bank", "convert"] and visible:
		state["about"] = tr(words.plain) + "\n" + tr("Now 1 dollar = %d Varos. Next price, %d, in %s.") % [sim.dollar_rate(), sim.dollar_rate(1), _countdown(sim.ticks_to_next_rate())]
	if not glyph.is_empty():
		state["glyph"] = glyph
	if not caption.is_empty():
		state["caption"] = caption
	if action == "advance" and visible and sim.result == "":
		state["explains"] = true
	if action == "build_wonder":
		state["plain"] = WONDER_LINE
	return state

func _verb_age_gate() -> String:
	var age := str(sim.content.verbs.age)
	return tr("Requires %s age") % _age_display(age) if not sim._age_allows(Skirmish.HUMAN, age) else ""

## Why the selected people can't do their trick right now; empty when at least one can.
func _trick_reason(kind: String) -> String:
	var rule: Dictionary = sim.content.tricks[kind]
	if not sim._age_allows(Skirmish.HUMAN, rule.min_age):
		return tr("Requires %s age") % _age_display(str(rule.min_age))
	var soonest := 99999
	for id in selected_ids if not selected_ids.is_empty() else [selected_id]:
		if sim.entities.has(id):
			soonest = mini(soonest, int(sim.entities[id].trick_wait))
	if soonest > 0:
		return tr("Ready again in %s") % _countdown(soonest)
	return _missing_costs(_action_costs("trick"))

## One person does the trick: the closest of the selected ones who is ready.
func _issue_trick(tile: Vector2i) -> Dictionary:
	var doer := -1
	for id in selected_ids if not selected_ids.is_empty() else [selected_id]:
		if sim.entities.has(id) and int(sim.entities[id].trick_wait) == 0 and sim.entities[id].job != "trick" and (doer == -1 or sim._distance(sim.entities[id].pos, tile) < sim._distance(sim.entities[doer].pos, tile)):
			doer = id
	if doer == -1:
		_flash_order(tile, _trick_reason(_selected_kind()), false)
		return {"ok": false, "reason": "trick_resting"}
	var result := _send_game_order("trick", doer, tile)
	_flash_order(tile, "Order sent; awaiting host." if online and result.ok else _order_message("trick", tile, result), result.ok, online and result.ok)
	if result.ok:
		marker = tile
		marker_seconds = MARKER_SECONDS
		order_flash_seconds = 0.0
		_say(doer, "ability")
	return result

func _activate_command(action: String) -> void:
	if paused:
		hud_ui.show_notice("Resume to issue orders")
		return
	if action == "group_select":
		if _command_state(action).visible:
			touch_group_mode = not touch_group_mode
			target_mode = ""
			sim.feedback = "Tap units to add or remove; tap Finish group when done." if touch_group_mode else "Group ready for a command."
			_update_hud()
		return
	if action != "cancel":
		touch_group_mode = false
	if action.begins_with("need_"):
		_go_get(action.trim_prefix("need_"))
		return
	if action.begins_with("build_"):
		build_kind = action.trim_prefix("build_")
		if sim.result != "" or _selected_kind() != "worker" or build_kind not in _build_choices():
			_flash_order(Vector2i(-1, -1), "Select a living worker to build.", false)
			return
		var build_reason := _building_reason(build_kind)
		if not build_reason.is_empty():
			hud_ui.flash_short(_short_of(sim._costs(Skirmish.HUMAN, build_kind)))
			_flash_order(sim.entities[selected_id].pos, build_reason, false)
			return
		target_mode = "build"
		placing = true
		sim.feedback = TouchWords.say(_target_prompt(), hud_ui.hands)
		_update_hud()
		return
	if action.begins_with("research_"):
		var tech_id := action.trim_prefix("research_")
		if sim.result != "" or _selected_kind() != "registry" or selected_ids.size() != 1 or not sim.entities[selected_id].complete or tech_id not in sim.content.techs:
			_flash_order(Vector2i(-1, -1), "Select a completed registry to research.", false)
			return
		var research_reason := _research_reason(tech_id)
		if not research_reason.is_empty():
			_flash_order(sim.entities[selected_id].pos, research_reason, false)
			return
		_issue_order("research", tech_id, sim.entities[selected_id].pos)
		_update_hud()
		return
	if action.begins_with("age_"):
		var card_id := action.trim_prefix("age_")
		var age_reason := _advance_reason(_next_age_id()) if sim.entities.has(selected_id) and _selected_kind() == "command_post" else "Select an actor for that order."
		if sim.result != "" or not age_reason.is_empty():
			_flash_order(sim.entities[selected_id].pos if sim.entities.has(selected_id) else Vector2i(-1, -1), age_reason, false)
			return
		_issue_order("advance", card_id, sim.entities[selected_id].pos)
		_update_hud()
		return
	if action.begins_with("cancel_queue_"):
		var queue_index := int(action.trim_prefix("cancel_queue_"))
		if sim.entities.has(selected_id):
			_issue_order("cancel", queue_index, sim.entities[selected_id].pos)
		_update_hud()
		return
	if action.begins_with("cancel_build_"):
		var building_id := int(action.trim_prefix("cancel_build_"))
		var worker_id := _cancel_worker_id()
		if worker_id != -1 and sim.entities.has(building_id):
			var at: Vector2i = sim.entities[building_id].pos
			var response: Dictionary = _send_game_order("cancel", worker_id, building_id)
			var cancel_message := "Order sent; awaiting host." if online and response.ok else _order_message("cancel", building_id, response)
			_flash_order(at, cancel_message, response.ok, online and response.ok)
			if response.ok and not online:
				cue_serial += 1
				_emit_cue("order-confirm", "%s:order:%d" % [match_id, cue_serial], at)
		_update_hud()
		return
	if action == "cancel":
		if target_mode != "" or touch_group_mode:
			target_mode = ""
			touch_group_mode = false
			placing = false
			hud_ui.choice_panel.hide()
			hud_ui.hide_needs()
			sim.feedback = "Order canceled."
		else:
			_show_cancel_choices()
	else:
		var state := _command_state(action)
		hud_ui.hide_needs()
		if action == "advance" and state.get("explains", false) and not state.enabled:
			hud_ui.show_needs(_age_needs())
		elif not state.enabled:
			hud_ui.flash_short(_short_of(_action_costs(action)))
			var message: String = state.reason if not state.reason.is_empty() else "Select an actor for that order."
			_flash_order(sim.entities[selected_id].pos if sim.entities.has(selected_id) else Vector2i(-1, -1), message, false)
		elif action.begins_with("train_"):
			_train(action.trim_prefix("train_"))
		elif action == "build":
			var choices: Array[Dictionary] = []
			for id in _build_choices():
				var reason := _building_reason(id)
				var costs: Dictionary = sim._costs(Skirmish.HUMAN, id)
				choices.append({"id": "build_" + id, "name": GameText.name(id), "text": Canon.rts(id).get("plain", WONDER_LINE), "costs": costs, "missing": _short_of(costs),
					"texture": _card_art(id), "enabled": reason.is_empty(), "reason": reason})
			hud_ui.show_choices("CHOOSE BUILDING", choices)
		elif action == "research":
			var choices: Array[Dictionary] = []
			for id in sim.content.techs:
				var reason := _research_reason(id)
				choices.append({"id": "research_" + id, "label": tr("%s · %s%s") % [GameText.name(str(id)), _cost_text(sim.tech_costs(Skirmish.HUMAN, str(id))), " — " + reason if not reason.is_empty() else ""], "enabled": reason.is_empty(), "reason": reason})
			hud_ui.show_choices("CHOOSE RESEARCH", choices)
		elif action == "advance":
			var choices: Array[Dictionary] = []
			for id in sim.cards_for(_next_age_id()):
				choices.append({"id": "age_" + id, "name": GameText.name(id), "text": Canon.card(id).plain, "joke": Canon.card(id).joke,
					"costs": sim.content.ages.transitions[_next_age_id()].costs, "texture": art.texture(str(Canon.card(id).art.icon)), "enabled": true, "reason": ""})
			hud_ui.show_choices(tr("%s AGE: PICK ONE") % _age_display(_next_age_id()).to_upper(), choices)
		elif action == "metro":
			var station := _nearest_station(sim.entities[selected_id].pos)
			_issue_order("metro", station, station)
		elif action == "auto_renew":
			_issue_order("auto_renew", "off" if sim.field_renewal[Skirmish.HUMAN] else "on", sim.entities[selected_id].pos)
		elif action == "mole":
			_issue_order("mole", "", sim.entities[selected_id].pos)
		elif action in ["bank", "convert"]:
			_issue_order("exchange", action, sim.entities[selected_id].pos)
		elif action in ["stop", "hold"]:
			_issue_order(action, "", sim.entities[selected_id].pos)
		else:
			target_mode = action
			placing = false
			sim.feedback = TouchWords.say(_target_prompt(), hud_ui.hands)
	_update_hud()
	queue_redraw()

## The line of the selected building, by the order that filled it.
func _queued_by_action() -> Dictionary:
	var waiting := {}
	if not sim.entities.has(selected_id) or selected_ids.size() > 1 or _selected_kind() not in ["command_post", "barracks", "registry"]:
		return waiting
	var queue: Array = sim.entities[selected_id].queue
	for index in queue.size():
		var order: Dictionary = queue[index]
		var action := _queue_action(order)
		if not waiting.has(action):
			waiting[action] = {"count": 0, "progress": 0.0, "last": index}
		waiting[action].count += 1
		waiting[action].last = index
		if index == 0:
			var total: int = sim.train_ticks(Skirmish.HUMAN, order.role) if order.kind == "unit" else int(sim.content.techs[order.role].duration_ticks) if order.kind == "tech" else int(sim.content.ages.transitions[_next_age_id()].duration_ticks)
			waiting[action].progress = 1.0 - float(order.remaining) / maxf(1.0, float(total))
	return waiting

func _queue_action(order: Dictionary) -> String:
	return {"tech": "research", "age": "advance"}.get(order.kind, "train_" + str(order.role))

## Right-click or long press on a button: the last one of those leaves the line.
func _take_from_queue(action: String) -> void:
	if paused:
		hud_ui.show_notice("Resume to issue orders")
		return
	var waiting := _queued_by_action()
	if waiting.has(action):
		_activate_command("cancel_queue_%d" % waiting[action].last)

## Everything the next age asks for, met or not, in the words of the "what is missing" panel.
func _age_needs() -> Dictionary:
	var id := _next_age_id()
	var needs := {"title": "", "note": "", "ready": false, "costs": {}, "have": {}, "things": []}
	if id.is_empty():
		needs.title = "FINAL AGE"
		needs.note = "There is no age after this one. All that's left is winning."
		return needs
	needs.title = tr("TO REACH THE %s AGE") % _age_display(id).to_upper()
	if sim._queued(Skirmish.HUMAN, "age", id):
		needs.note = "It's on its way. Paperwork takes a moment."
		return needs
	var transition: Dictionary = sim.content.ages.transitions[id]
	for resource_id in RESOURCE_IDS:
		if int(transition.costs.get(resource_id, 0)) > 0:
			needs.costs[resource_id] = int(transition.costs[resource_id])
			needs.have[resource_id] = sim.balance(Skirmish.HUMAN, resource_id)
	for building: String in transition.get("requires_buildings", []):
		var thing := {"name": GameText.name(building), "texture": _card_art(building), "ok": false, "status": "Missing", "action": "", "label": "Build it"}
		var mine := sim.entities.values().filter(func(e: Dictionary) -> bool: return e.side == Skirmish.HUMAN and e.kind == building)
		if mine.any(func(e: Dictionary) -> bool: return e.complete):
			thing.ok = true
			thing.status = "Done"
		elif not mine.is_empty():
			thing.status = "Being built"
		else:
			var reason := _building_reason(building)
			if reason.is_empty():
				thing.action = "need_build_" + building
			else:
				thing.status = reason
		needs.things.append(thing)
	for tech: String in transition.get("requires_techs", []):
		var study := {"name": GameText.name(tech), "texture": HudSkin.ICONS.research, "ok": tech in sim.researched[Skirmish.HUMAN], "status": "Done", "action": "", "label": "Research it"}
		if not study.ok:
			var desk := _open_registry()
			var short := _missing_costs(sim.tech_costs(Skirmish.HUMAN, tech))
			study.status = "Missing"
			if sim._queued(Skirmish.HUMAN, "tech", tech):
				study.status = "Being researched"
			elif desk == -1:
				study.status = tr("Requires a completed %s") % GameText.name("registry").to_lower()
			elif sim.entities[desk].queue.size() >= 3:
				study.status = "Queue full"
			elif not short.is_empty():
				study.status = short
			else:
				study.action = "need_research_" + tech
		needs.things.append(study)
	var full: bool = sim.entities.has(selected_id) and sim.entities[selected_id].queue.size() >= 3
	needs.ready = not full and _short_of(transition.costs).is_empty() and needs.things.all(func(thing: Dictionary) -> bool: return thing.ok)
	if full:
		needs.note = "Three in line is the limit. Wait for one to come out, or cancel one."
	elif needs.ready:
		needs.note = "It's all here, stamps and copies included."
	return needs

func _open_registry() -> int:
	for id in sim.entities:
		if sim.entities[id].side == Skirmish.HUMAN and sim.entities[id].kind == "registry" and sim.entities[id].complete:
			return id
	return -1

## A button in the "what is missing" panel: pick who can do it and start.
func _go_get(what: String) -> void:
	hud_ui.hide_needs()
	var who := -1
	if what.begins_with("build_"):
		var idle := _idle_workers()
		who = idle[0] if not idle.is_empty() else sim._find(Skirmish.HUMAN, "worker")
	else:
		who = _open_registry()
	if who == -1:
		hud_ui.show_notice("Nobody is free for that. Recruit a worker first.", true)
		return
	selected_id = who
	selected_ids.assign([who])
	selected_source_tile = Vector2i(-1, -1)
	_activate_command(what)

func _nearest_station(from: Vector2i) -> Vector2i:
	var nearest: Vector2i = sim.metro_stations[0]
	for station in sim.metro_stations:
		if sim._distance(from, station) < sim._distance(from, nearest):
			nearest = station
	return nearest

## The station under the pointer, sign included, or NO_TILE.
func _station_at(screen: Vector2, tile: Vector2i) -> Vector2i:
	var board := _screen_to_board(screen)
	for station in sim.metro_stations:
		var rect := Rect2(_tile_to_screen(station) - art.pivot("prop_metro"), art.texture("prop_metro").get_size())
		if station == tile or rect.has_point(board) and art.hit_test("prop_metro", board - rect.position, 2):
			return station
	return Skirmish.NO_TILE

## The empty building under the pointer, by its picture or its ground. {} when there is none.
func _lot_at(screen: Vector2, tile: Vector2i) -> Dictionary:
	var board := _screen_to_board(screen)
	for lot in sim.lots:
		if lot.building != -1 or not sim.is_explored(Skirmish.HUMAN, lot.pos):
			continue
		var corner := _lot_ground(lot) - art.pivot(LOT_ART)
		if sim._contains(lot.pos, tile) or Rect2(corner, art.texture(LOT_ART).get_size()).has_point(board) and art.hit_test(LOT_ART, board - corner, 2):
			return lot
	return {}

func _lot_status(lot: Dictionary) -> String:
	if lot.claim > 0:
		return tr("Your block: %d%% of the way" if not sim._is_enemy(Skirmish.HUMAN, lot.claim_side) else "Their block: %d%% of the way") % (100 * int(lot.claim) / int(sim.content.city.value_ticks))
	return tr("%d Varos with a Mirrey") % int(sim.content.tricks.armored.varos)

func _lot_ground(lot: Dictionary) -> Vector2:
	return _tile_to_screen(lot.pos) + Vector2(0, 36)

func _cancelable_construction_id() -> int:
	if not sim.entities.has(selected_id):
		return -1
	var selected: Dictionary = sim.entities[selected_id]
	if selected.side != Skirmish.HUMAN:
		return -1
	if selected.kind in sim.content.buildings and not selected.complete:
		return selected_id
	if selected.kind == "worker" and selected.target_id != -1 and sim.entities.has(selected.target_id):
		var building: Dictionary = sim.entities[selected.target_id]
		if building.side == Skirmish.HUMAN and building.kind in sim.content.buildings and not building.complete:
			return int(selected.target_id)
	return -1

func _cancel_worker_id() -> int:
	if sim.entities.has(selected_id) and sim.entities[selected_id].kind == "worker":
		return selected_id
	return sim._find(Skirmish.HUMAN, "worker")

func _refund_text(costs: Dictionary, percent: int) -> String:
	var refunded := {}
	for resource_id in RESOURCE_IDS:
		refunded[resource_id] = int(costs.get(resource_id, 0)) * percent / 100
	return _cost_text(refunded)

func _show_cancel_choices() -> void:
	var choices: Array[Dictionary] = []
	var construction_id := _cancelable_construction_id()
	if construction_id != -1:
		var building: Dictionary = sim.entities[construction_id]
		choices.append({"id": "cancel_build_%d" % construction_id,
			"label": tr("Cancel %s · refund %s") % [GameText.name(building.kind), _refund_text(sim._costs(Skirmish.HUMAN, building.kind), 50)],
			"enabled": _cancel_worker_id() != -1, "reason": "A worker is needed to cancel construction"})
	elif sim.entities.has(selected_id) and sim.entities[selected_id].kind in sim.content.buildings:
		var queue: Array = sim.entities[selected_id].queue
		for index in queue.size():
			var order: Dictionary = queue[index]
			var percent := 50 if index == 0 else 100
			choices.append({"id": "cancel_queue_%d" % index,
				"label": tr("Cancel %s · refund %s") % [GameText.name(str(order.role), _club(Skirmish.HUMAN)), _refund_text(sim._order_costs(Skirmish.HUMAN, order), percent)],
				"enabled": true, "reason": ""})
	if not choices.is_empty():
		hud_ui.show_choices("CANCEL PAID ORDER", choices)

func _target_prompt() -> String:
	match target_mode:
		"move": return "Move: click a clear ground tile. Esc cancels."
		"attack_move": return "Advance: click clear ground; fighters engage visible enemies."
		"gather": return "Gather: click a Comida, Materiales, Varos or Terrenos source. Esc cancels."
		"plant": return "Plant field: click clear ground or a depleted field. Costs 4 Materiales and 2 Varos."
		"build": return tr(TouchWords.say("Build %s: click a clear 2×2 site. Esc cancels.", hud_ui.hands)) % GameText.name(build_kind).to_lower()
		"repair": return "Repair: click a damaged building to fix it, or an unfinished one to help. Esc cancels."
		"attack": return "Attack: click an enemy unit or post. Esc cancels."
		"steal": return "Steal: click an enemy worker. Esc cancels."
		"trick":
			match _selected_kind():
				"ranged": return "Meeting: click where the people are. Esc cancels."
				"melee": return ("Taco stand: click a spot on an avenue. Esc cancels." if _club(Skirmish.HUMAN) == Skirmish.POBLANOS else "Sit-in: click a spot on an avenue. Esc cancels.")
				"armored": return "Daddy's card: click an empty building. Esc cancels."
				"siege": return {Skirmish.OAXAQUENOS: "Mural: click an enemy building. Esc cancels.", Skirmish.VERACRUZANOS: "Block party: click an enemy building. Esc cancels."}.get(_club(Skirmish.HUMAN), "Render: click an enemy building. Esc cancels.")
		"rally": return "Meet at: click ground or a resource. Click the building itself to clear it."
	return ""

func _complete_target_order(screen: Vector2, tile: Vector2i) -> void:
	var result: Dictionary = {"ok": false}
	match target_mode:
		"move", "attack_move":
			result = _issue_order(target_mode, tile, tile)
		"build": result = _issue_order("build", {"kind": build_kind, "pos": tile}, tile)
		"plant":
			# Clicking anywhere on a field's art means that field.
			var field_site := _source_site_at(screen, tile)
			var at: Vector2i = field_site.source.pos if field_site.get("field", false) else tile
			result = _issue_order("plant", at, at)
		"gather":
			var source_site := _source_site_at(screen, tile)
			if not source_site.is_empty():
				result = _issue_source_order(source_site)
			else:
				_flash_order(tile, TouchWords.say("Click a labeled resource source.", hud_ui.hands), false)
		"rally":
			var meet_site := _source_site_at(screen, tile)
			var meet_at: Vector2i = meet_site.source.pos if not meet_site.is_empty() else tile
			result = _issue_order("rally", meet_at, meet_at)
		"repair":
			var building_id: int = _pick_visual_entity(screen, Skirmish.HUMAN)
			if building_id == -1:
				building_id = sim.entity_at(tile)
			if building_id != -1 and sim.entities[building_id].side == Skirmish.HUMAN and sim.entities[building_id].kind in sim.content.buildings:
				# One button: an unfinished building gets a hand, a finished one gets repaired.
				var job := "repair" if sim.entities[building_id].complete else "assist"
				result = _issue_order(job, building_id, sim.entities[building_id].pos)
			else:
				_flash_order(tile, TouchWords.say("Click a friendly building.", hud_ui.hands), false)
		"trick":
			var spot := tile
			if _selected_kind() == "armored":
				var lot := _lot_at(screen, tile)
				spot = lot.pos if not lot.is_empty() else tile
			elif _selected_kind() in ["siege", "ranged"]:
				var picked: int = _pick_visual_entity(screen, -1)
				if picked != -1:
					spot = sim.entities[picked].pos
			result = _issue_trick(spot)
		"attack", "steal":
			var enemy_id: int = _pick_visual_entity(screen, -1)
			if enemy_id == -1:
				enemy_id = sim.entity_at(tile)
			if enemy_id != -1 and sim._is_enemy(Skirmish.HUMAN, sim.entities[enemy_id].side) and sim.is_entity_visible(Skirmish.HUMAN, sim.entities[enemy_id]):
				result = _issue_order(target_mode, enemy_id, sim.entities[enemy_id].pos)
			else:
				_flash_order(tile, TouchWords.say("Click an enemy unit or post." if target_mode == "attack" else "Click an enemy worker.", hud_ui.hands), false)
	if result.ok:
		target_mode = ""
		placing = false

func _update_city() -> void:
	# From the first rent on: what is due and when, then the next payday or the traffic left.
	var rent := ""
	var next := ""
	var due := sim.rent_due(Skirmish.HUMAN)
	var rush := sim.rush_ticks_left()
	if int(sim.age_index[Skirmish.HUMAN]) > 0:
		rent = "%d · %s" % [due, _countdown(sim.ticks_to_rent())]
	if rush > 0:
		next = _countdown(rush)
	elif int(sim.age_index[Skirmish.HUMAN]) >= int(sim.content.city.payday_age):
		next = "%d · %s" % [sim.payday_due(Skirmish.HUMAN), _countdown(sim.ticks_to_payday())]
	hud_ui.set_city(rent, sim.rent_late[Skirmish.HUMAN] or due > sim.balance(Skirmish.HUMAN, "varos"), next, rush > 0, "rush" if rush > 0 else "payday")
	hud_ui.rent_badge.tooltip_text = tr("Rent: how much, and when") + "\n" + tr(Canon.city("rent").plain) if not sim.rent_late[Skirmish.HUMAN] else tr("Behind on rent: recruiting and research run at half speed until you pay in full.")
	hud_ui.payday_badge.tooltip_text = tr("Rush hour: time left" if rush > 0 else "Payday: how much, and when") + "\n" + tr(Canon.city("rush_hour").plain if rush > 0 else Canon.city("payday").plain)
	if not sim.mission_id.is_empty() and sim.march_ticks_left() > 0:
		hud_ui.set_city(rent, sim.rent_late[Skirmish.HUMAN] or due > sim.balance(Skirmish.HUMAN, "varos"), _countdown(sim.march_ticks_left()), true, "alert")
		hud_ui.payday_badge.tooltip_text = tr("March: time left") + "\n" + tr(sim.mission_definition.twist.plain)
	var event: Dictionary = sim.city_event()
	if not event.is_empty():
		var on: bool = event.left > 0
		hud_ui.set_city(rent, sim.rent_late[Skirmish.HUMAN] or due > sim.balance(Skirmish.HUMAN, "varos"), _countdown(event.left if on else event.starts_in), on, event.id)
		hud_ui.payday_badge.tooltip_text = tr("%s: time left" if on else "%s: it starts in") % tr(Canon.city(event.id).name) + "\n" + tr(_event_plain(event.id))
	var picked: Array[String] = []
	for card_id in sim.age_cards[Skirmish.HUMAN]:
		picked.append("%s: %s" % [GameText.name(str(card_id)), tr(Canon.card(str(card_id)).plain)])
	if not picked.is_empty():
		hud_ui.age_badge.tooltip_text += "\n" + "\n".join(picked)

func _countdown(ticks: int) -> String:
	return "%d:%02d" % [ceili(ticks / 10.0) / 60, ceili(ticks / 10.0) % 60]

func _observe_city() -> void:
	var clock := int(sim.content.city.clock_ticks)
	var shift := clock - int(sim.content.city.payday_tick)
	var home := sim._find(Skirmish.HUMAN, "command_post")
	var at: Vector2i = sim.entities[home].pos if home != -1 else Vector2i(-1, -1)
	if sim.tick_number / clock > last_presented_tick / clock and last_rent_due > 0:
		if sim.rent_late[Skirmish.HUMAN]:
			hud_ui.show_notice("Rent came up short: recruiting and research at half speed.", true)
			_emit_cue("threat", "%s:rent:%d" % [match_id, sim.tick_number], at)
		else:
			hud_ui.show_notice(tr("Rent paid: %d Varos.") % last_rent_due)
			income_floats.append({"tile": at, "text": "-%d" % last_rent_due, "color": Color("e8786a"), "seconds": 1.6})
	if (sim.tick_number + shift) / clock > (last_presented_tick + shift) / clock and sim.city_busy:
		if last_payday_due > 0:
			hud_ui.show_notice(tr("Payday: %d Varos. And 20 seconds of rush hour.") % last_payday_due)
			income_floats.append({"tile": at, "text": "+%d" % last_payday_due, "color": RESOURCE_COLORS.varos, "seconds": 1.6})
			_emit_cue("economy", "%s:payday:%d" % [match_id, sim.tick_number], at)
		else:
			hud_ui.show_notice("Rush hour: avenues at half speed for 20 seconds.")
	last_rent_due = sim.rent_due(Skirmish.HUMAN)
	last_payday_due = sim.payday_due(Skirmish.HUMAN)

func _event_plain(id: String) -> String:
	var plain := str(Canon.city(id).plain)
	return plain if sim.objective_id != "conquest" else str(CONQUEST_WORDS.get(id, plain))

## Heard twice: 20 seconds before, so there is time to do something about it, and when it starts.
func _observe_city_event() -> void:
	if sim.is_timed() and not one_minute_said and sim.result == "" and sim.time_left() <= 600:
		one_minute_said = true
		hud_ui.show_notice("One minute left. Whoever has the plaza wins." if sim.is_quick() else "One minute left. Whoever has the center wins.", true, _center_tile())
	var event: Dictionary = sim.city_event()
	var now := "" if event.is_empty() else "%s:%s" % [event.id, "on" if event.left > 0 else "soon"]
	if now == last_city_event:
		return
	last_city_event = now
	if event.is_empty() or replay_active or offline_replay:
		return
	var words: Dictionary = Canon.city(event.id)
	var plain := _event_plain(event.id)
	if event.left > 0:
		hud_ui.show_notice(tr("%s: %d seconds. %s") % [tr(words.name), ceili(float(event.left) / 10.0), tr(plain)], true)
	else:
		hud_ui.show_notice(tr("In %d seconds: %s. %s") % [ceili(float(event.starts_in) / 10.0), tr(words.name), tr(plain)], true)
	_emit_cue("objective", "%s:event:%s:%d" % [match_id, now, sim.tick_number], Vector2i(-1, -1))

func _observe_twist() -> void:
	if sim.mission_id.is_empty():
		return
	var twist: Dictionary = sim.mission_definition.twist
	match str(twist.kind):
		"march":
			var marching: bool = sim.march_ticks_left() > 0
			if marching and not last_marching:
				hud_ui.show_notice("The march is here: Asambleístas hit 50% harder for 30 seconds.", true)
			last_marching = marching
		"rent_hike":
			var rate: int = sim.rent_rate(Skirmish.HUMAN)
			if rate > last_rent_rate and last_rent_rate > 0:
				hud_ui.show_notice(tr("The rent went up: %d Varos per building.") % rate, true)
			last_rent_rate = rate
		"developer":
			var warning := int(twist.arrives) - 300
			if last_presented_tick < warning and sim.tick_number >= warning:
				hud_ui.show_notice("The Developer arrives in 30 seconds. Get your crew together.", true)
			if sim.mission_boss == -1:
				return
			if last_boss.is_empty() and sim.entities.has(sim.mission_boss):
				hud_ui.show_notice("The Developer is here, and he brought permits.", true, sim.entities[sim.mission_boss].pos)
				hud_ui.minimap.ping(sim.entities[sim.mission_boss].pos, 12.0)
				_say_boss("select", sim.entities[sim.mission_boss])
			elif not last_boss.is_empty() and sim.boss_defeated():
				hud_ui.show_notice("The Developer is gone. The neighborhood exhales.", true)
				_say_boss("defeat", last_boss)
			if sim.entities.has(sim.mission_boss):
				if sim.tick_number / int(twist.every) > last_presented_tick / int(twist.every):
					boss_pulse = 1.0
					if sim.tick_number / int(twist.every) % 3 == 0:
						_say_boss("ability", sim.entities[sim.mission_boss])
				last_boss = sim.entities[sim.mission_boss].duplicate(true)
			else:
				last_boss = {"pos": last_boss.get("pos", Vector2i.ZERO)}

func _say_boss(moment: String, who: Dictionary) -> void:
	if replay_active or offline_replay:
		return
	bark = {"id": sim.mission_boss if moment != "defeat" else -1, "tile": who.pos, "text": Canon.fresh(Canon.boss("desarrollador"), moment), "seconds": BARK_SECONDS}
	bark_ready_msec = Time.get_ticks_msec() + 4000
	queue_redraw()

func _observe_metro() -> void:
	var riders: Array[int] = []
	for rider in sim.metro_riders:
		if rider.entity.side == Skirmish.HUMAN:
			riders.append(int(rider.entity.id))
	var arrived := false
	for id in last_riders:
		if id in riders or not sim.entities.has(id):
			continue
		if id in riding_selection:
			riding_selection.erase(id)
			# Whoever rode selected comes out selected, unless you moved on to someone else.
			if selected_ids.is_empty() or selected_ids.all(func(other: int) -> bool: return other in last_group_out):
				selected_ids.append(id)
				selected_id = selected_ids[0]
				last_group_out.append(id)
				arrived = true
	if arrived:
		selected_source_tile = Vector2i(-1, -1)
	if riders.is_empty() and last_riders.is_empty():
		last_group_out.clear()
	last_riders = riders

func _update_hud() -> void:
	hud_due = false
	if hud_ui == null:
		return
	var ui = hud_ui
	ui.visible = not choosing_faction
	if choosing_faction:
		return
	if selected_id != -1 and not sim.entities.has(selected_id):
		selected_id = -1
		selected_ids.clear()
	# The short match counts down: what matters is how much is left.
	var seconds := ceili(float(sim.time_left()) / 10.0) if sim.is_timed() else floori(float(sim.tick_number) / 10.0)
	ui.timer_label.get_parent().tooltip_text = "Time left. At zero, whoever has the plaza wins" if sim.is_quick() else "Time left. At zero, whoever has the center wins" if sim.is_timed() else "Match time"
	ui.timer_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	ui.club = sim.factions[Skirmish.HUMAN]
	_refresh_worker_call()
	ui.faction_icon.texture = HudSkin.CRESTS[sim.factions[Skirmish.HUMAN]]
	ui.age_icon.texture = art.texture(["building_command_post_blue", "building_barracks_blue", "building_cdmx_registry", "building_cdmx_roma_command_post"][sim.age_index[Skirmish.HUMAN]])
	ui.faction_badge.tooltip_text = tr("%s · %s") % [GameText.name(sim.factions[Skirmish.HUMAN]), tr(MAP_NAMES[sim.map_id])]
	ui.minimap.tooltip_text = tr("%s map • click to center view") % tr(MAP_NAMES[sim.map_id])
	var stockpiles := {}
	var source_notes := {}
	for resource_id in RESOURCE_IDS:
		stockpiles[resource_id] = sim.balance(Skirmish.HUMAN, resource_id)
		var source: Dictionary = _source(resource_id)
		source_notes[resource_id] = tr("%d at source; %d refreshes left") % [int(source.get("amount", 0)), int(source.get("refreshes_left", 0))]
	ui.set_economy(stockpiles, _age_display(_age_id()), "%d/%d" % [int(sim.age_index[Skirmish.HUMAN]) + 1, sim.content.ages.order.size()], sim._population_used(Skirmish.HUMAN), sim._population_cap(Skirmish.HUMAN), source_notes)
	_update_city()
	ui.objective_brief = _objective_brief()
	ui.set_objective_caption(not campaign_mode and sim.objective_id == "wonder")
	ui.objective_title.text = _district_note()
	if campaign_mode:
		var mission := CampaignMissions.find_mission(sim.mission_id)
		if mission.ok:
			var step_index: int = mini(sim.mission_steps.size(), mission.data.steps.size() - 1)
			ui.objective_title.text = mission.data.steps[step_index].label
			ui.objective_title.tooltip_text = tr(mission.data.twist.plain)
	ui.objective_progress.value = sim.district_progress
	ui.objective_progress.tooltip_text = _district_note() + ("\n" + tr("Hold it with fighters: at %d seconds you see around it, at %d it pays 1 Varo every 2 seconds, at %d you win.") % [int(sim.content.objectives.district_vision_ticks) / 10, int(sim.content.objectives.district_varos_ticks) / 10, int(sim.content.objectives.district_hold_ticks) / 10] if sim.is_quick() else "\n" + tr("Hold it with fighters: at 30 seconds you see around it, at 60 it pays 1 Varo every 2 seconds, at 120 you win.") if sim.map_id in CENTER_NAMES and sim.objective_id == "la_roma" else "\n" + tr(Canon.city("cibeles").plain) if sim.objective_id == "la_roma" and not campaign_mode else "")
	ui.objective_progress.max_value = int(sim.content.objectives.district_hold_ticks)
	ui.objective_alternative.text = "or destroy enemy command post"
	if not campaign_mode and sim.objective_id == "conquest":
		ui.objective_progress.value = 0
		ui.objective_progress.max_value = 1
		ui.objective_alternative.text = _posts_note() if sim.team_mode else "Center hold is disabled."
	if not campaign_mode and sim.objective_id == "wonder":
		ui.objective_progress.max_value = int(sim.content.objectives.wonder_hold_ticks)
		ui.objective_progress.value = sim.wonder_progress[Skirmish.HUMAN]
		ui.objective_alternative.text = "or destroy enemy post"
	if campaign_mode:
		var chapter_goal := CampaignMissions.find_mission(sim.mission_id)
		if chapter_goal.ok:
			ui.objective_alternative.text = _twist_status()
			ui.objective_progress.max_value = chapter_goal.data.steps.size()
			ui.objective_progress.value = sim.mission_steps.size()
			if sim.entities.has(sim.mission_boss):
				ui.objective_progress.max_value = sim.max_health(sim.entities[sim.mission_boss])
				ui.objective_progress.value = sim.entities[sim.mission_boss].hp
	ui.minimap.sim = sim
	ui.minimap.board_id = _board_id()
	var visible_view := get_viewport().get_visible_rect().size
	var hud_bottom: float = ui.play_bottom()
	ui.minimap.view_span = Vector2(20, 20) if visible_view.x >= 1000 else Vector2(clampf(visible_view.x / 48.0, 5, 20), clampf((hud_bottom - 60.0) / 24.0, 5, 20))
	ui.minimap.queue_redraw()
	var group_signature := str(selected_ids)
	if group_signature != last_group_signature:
		last_group_signature = group_signature
		if selected_ids.size() > 1:
			var portraits: Array[Dictionary] = []
			for id in selected_ids:
				if sim.entities.has(id):
					portraits.append({"id": id, "texture": _actor_texture(sim.entities[id])})
			ui.set_group(portraits)
		else:
			ui.set_group([])
	if selected_source_tile.x >= 0 and selected_source_tile not in sim.metro_stations and sim.lot_at(selected_source_tile).is_empty() and not _knows_source(selected_source_tile):
		selected_source_tile = Vector2i(-1, -1)
	if selected_id == -1 and selected_source_tile in sim.metro_stations:
		var metro: Dictionary = Canon.city("metro")
		ui.set_selection(art.texture("prop_metro"), tr(metro.name), 0, 0, tr("Open now") if sim._metro_open(Skirmish.HUMAN) else tr("Requires %s age") % _age_display("godin"), tr("Go in here, come out at the other station."))
	elif selected_id == -1 and selected_source_tile.x >= 0 and not sim.lot_at(selected_source_tile).is_empty():
		if sim.lot_at(selected_source_tile).building != -1:
			selected_source_tile = Vector2i(-1, -1)
		else:
			var vacant: Dictionary = Canon.city("lot")
			ui.set_selection(art.texture(LOT_ART), tr(vacant.name), 0, 0, _lot_status(sim.lot_at(selected_source_tile)), tr(vacant.plain))
	elif selected_id == -1 and selected_source_tile.x >= 0:
		var chosen_site := _source_site_at(Vector2(-999, -999), selected_source_tile)
		if not chosen_site.is_empty():
			var source: Dictionary = chosen_site.source
			var resource_id: String = chosen_site.id
			var is_field := bool(chosen_site.get("field", false))
			var amount := int(source.get("amount", 0))
			var refreshes := int(source.get("refreshes_left", 0))
			var max_amount := int(sim.content.resources[resource_id].amount)
			var state := tr("Full") if amount >= max_amount / 2 else tr("Half") if amount > 0 else tr("Refreshing") if refreshes > 0 and not is_field else tr("Depleted")
			var refresh_ticks := int(source.get("refresh_remaining", 0))
			if refresh_ticks <= 0:
				refresh_ticks = int(sim.content.resources[resource_id].refresh_ticks)
			var next_refresh := tr(" • next refresh in %ds") % ceili(float(refresh_ticks) / 10.0) if amount == 0 and refreshes > 0 and not is_field else ""
			ui.set_selection(art.texture("prop_cdmx_food_field" if is_field else "prop_site_" + resource_id), tr("%s SOURCE") % GameText.name(resource_id).to_upper(), 0, 0,
				tr("%s • %d remaining%s") % [state, amount, next_refresh] if sim.is_visible(Skirmish.HUMAN, source.pos) else "Out of sight. Workers can still go there.",
				(tr("Send a worker here to plant again · %s") % _cost_text(Skirmish.FIELD_COST) if amount <= 0 else tr("Replants itself · %s") % _cost_text(Skirmish.FIELD_COST) if sim.field_renewal[Skirmish.HUMAN] else "") if is_field else tr("%d refreshes left • finite site") % refreshes)
		else:
			selected_source_tile = Vector2i(-1, -1)
	if selected_id == -1 and selected_source_tile.x < 0:
		ui.set_selection(art.texture("building_cdmx_roma_command_post"), "NO SELECTION", 0, 0,
			"" if visible_view.x < 620.0 else ("Select a unit" if visible_view.y < 720.0 else "Select a unit or post"), "")
	elif selected_id != -1:
		var actor: Dictionary = sim.entities[selected_id]
		var max_hp: int = sim._starting_health(Skirmish.HUMAN, actor.kind)
		var activity: String = GameText.name(str(actor.job))
		if int(actor.blocked_ticks) >= 90:
			activity = tr("Route blocked • rechecking")
		if actor.kind == "housing" and actor.complete:
			var block: int = sim.value_side(actor.pos)
			if block != -1 and sim._is_enemy(Skirmish.HUMAN, block):
				activity = tr("Rival block: room for %d, not %d") % [int(sim.content.city.value_housing), int(sim.content.population.housing_bonus)]
		var load_note := ""
		if actor.kind in ["worker", Skirmish.RAIDER_KIND]:
			if actor.carry > 0:
				activity += " • %d" % actor.carry
				load_note = tr("Carrying %d %s") % [actor.carry, GameText.name(str(actor.get("carry_resource", "resource")))]
			elif not str(actor.get("source_resource", "")).is_empty():
				load_note = tr("%s source") % GameText.name(str(actor.source_resource))
		var stats := ""
		if actor.kind in Skirmish.COMBAT_KINDS:
			var rule: Dictionary = sim.content.units[actor.kind]
			stats = tr("Attack %d • range %d • armor %d • %s") % [sim._unit_damage(Skirmish.HUMAN, actor.kind), sim.unit_range(actor.kind), int(rule.armor), GameText.name(str(rule.attack_class)).to_lower()]
			# A Broker who hits like a Broker says nothing, and an alebrije isn't one.
			if str(rule.attack_class) == str(actor.kind):
				stats = stats.get_slice(" • ", 0) + " • " + stats.get_slice(" • ", 1) + " • " + stats.get_slice(" • ", 2)
			if not rule.bonuses.is_empty():
				stats += tr(" • counter: %s") % ", ".join(rule.bonuses.keys().map(func(k: String) -> String: return GameText.name(k).to_lower()))
		elif actor.kind == "worker":
			stats = tr("Carry cap %d") % sim._carry_limit(Skirmish.HUMAN)
			if not load_note.is_empty():
				stats = load_note + "\n" + stats
		elif actor.kind == "bicitaxi":
			stats = tr("Steals %d per trip • sight %d • fast") % [int(sim.content.units.bicitaxi.steal), int(sqrt(Skirmish.sight_reach_squared(int(sim.content.units.bicitaxi.sight))))]
		elif actor.kind == Skirmish.SUPPORT_KIND:
			stats = tr("Heals %d every %d s • range %d") % [int(sim.content.units.support.heal), int(sim.content.units.support.cooldown_ticks) / 10, int(sim.content.units.support.range)]
		else:
			stats = tr("Construction %d%%") % roundi(100.0 * actor.progress / maxi(1, int(sim.content.buildings[actor.kind].build_ticks))) if not actor.complete else tr(Canon.rts(str(actor.kind)).get("plain", "Ready"))
			if not actor.queue.is_empty():
				var first: Dictionary = actor.queue[0]
				stats = tr("Queue %d: %s %ds") % [actor.queue.size(), GameText.name(str(first.role), _club(Skirmish.HUMAN)), ceili(float(first.remaining) / 10.0)]
		ui.set_selection(_actor_texture(actor), ("× %d" if ui.thumbs() else tr("%d UNITS")) % selected_ids.size() if selected_ids.size() > 1 else GameText.name(str(actor.kind), _club(actor.side)),
			actor.hp if selected_ids.size() <= 1 else _crew_health()[0] if ui.thumbs() else 0, max_hp if selected_ids.size() <= 1 else _crew_health()[1] if ui.thumbs() else 0,
			"Group selected" if selected_ids.size() > 1 else activity, tr("%d selected • tap a portrait for one") % selected_ids.size() if selected_ids.size() > 1 else stats)
		var about: Dictionary = Canon.rts(str(actor.kind), _club(actor.side))
		var about_text := "%s\n%s" % [tr(about.plain), tr(about.joke)] if not about.is_empty() and selected_ids.size() <= 1 else ""
		for spot: Control in [ui.selection_portrait, ui.selection_stats]:
			spot.mouse_filter = Control.MOUSE_FILTER_PASS
			spot.tooltip_text = about_text
	for action in command_buttons:
		var state := _command_state(action)
		var costs := _action_costs(action)
		ui.set_action(action, state, costs, _short_of(costs), target_mode == action or (placing and action == "build_" + build_kind), _card_art(action.get_slice("_", 1)) if action.begins_with("train_") or action.begins_with("build_") else null)
	ui.set_prompt(tr(TouchWords.say(_target_prompt(), ui.hands)) if target_mode != "" else "")
	ui.set_bar_visible(selected_id != -1 or selected_source_tile.x >= 0)
	ui.reflow_commands()
	_refresh_crews()
	ui.set_idle(_idle_workers().size() if sim.result == "" and not replay_active and not offline_replay else 0)
	ui.set_queued(_queued_by_action())
	if ui.need_panel.visible:
		if _selected_kind() == "command_post" and selected_ids.size() <= 1 and sim.result == "":
			ui.show_needs(_age_needs())
		else:
			ui.hide_needs()
	var support := "%s · %s\n%s\n%s" % [AlphaConfig.CHANNEL, AlphaConfig.BUILD_ID, _sync_brief(), tr(sync_note)]
	ui.diagnostics_label.text = support
	var attention := false
	if not outbox.state.is_empty():
		for item in outbox.state.events:
			if item.status == "needs_attention":
				attention = true
	var alert := AlphaConfig.CHANNEL != "public" and (attention or sync_note.contains("could not") or sync_note.contains("unavailable") or sync_note.contains("not accepted") or (AlphaConfig.CHANNEL != "development" and invite_code.is_empty()))
	ui.set_menu_alert(alert)
	if alert and last_alert_state != "attention":
		ui.show_notice("Sync needs attention • open menu", true)
	last_alert_state = "attention" if alert else "clear"
	_step_ending()
	if ending != null and not ending.is_settled:
		ui.show_result("", "")
	elif campaign_mode and sim.mission_result != "":
		ui.show_result(sim.mission_result, "Mission complete" if sim.mission_result == "win" else "Mission failed")
		var story: Dictionary = sim.mission_definition.story
		var last_act: bool = sim.mission_id == CampaignMissions.FINALE
		var act := int(sim.mission_definition.act)
		if sim.mission_result == "win":
			ui.show_act_result(tr("Act %s complete") % tr(str(sim.mission_definition.title)), tr(story.outro), "" if last_act else "NEXT ACT", _story_frames(act, true), reduced_motion)
		else:
			ui.show_act_result(tr("DEFEAT"), tr(str(Canon.age(str(sim.mission_definition.age)).joke)), "TRY AGAIN", _story_frames(act), reduced_motion)
		ui._layout_dialogs()
	elif sim.result != "":
		ui.show_result(sim.result, sim.result_reason, str(RESULT_TIPS.get("%s_%s" % [sim.result_reason, sim.result], RESULT_TIPS.get("last_call_moment" if sim.moment and sim.result_reason.begins_with("last_call") else "last_call" if sim.is_quick() and (sim.result_reason == "time_limit" or sim.result_reason.begins_with("last_call")) else sim.result_reason, ""))))
		if sim.objective_id == "conquest":
			ui.result_reason.text = tr("Conquest • %s") % tr(ui.result_reason.text)
		elif sim.objective_id == "wonder":
			var wonder_result := "Project defended for 90 seconds." if sim.result == "win" else "Enemy project held for 90 seconds."
			if sim.result_reason == "command_post":
				wonder_result = "Enemy command post destroyed." if sim.result == "win" else "Your command post fell."
			elif sim.result_reason == "simultaneous_wonders":
				wonder_result = "Both projects finished together."
			elif sim.result_reason != "wonder":
				wonder_result = ui.result_reason.text
			ui.result_reason.text = tr("Wonder • %s") % tr(wonder_result)
		if tabla != null:
			var fight_of_day: bool = tabla.dailies.has(match_id)
			ui.show_points(tabla.words(match_id), fight_of_day or sim.moment, sim.moment or fight_of_day and tabla.can_share(), sim.moment)
	else:
		ui.show_result("", "")
		if order_flash_seconds > 0 and not order_flash_text.is_empty():
			ui.show_notice(order_flash_text, not order_flash_ok and not order_flash_pending)

func _sync_brief() -> String:
	if AlphaConfig.CHANNEL == "public":
		return "Matches are saved on this device. Anonymous play stats (a random device ID and match results, no name or account) help us improve the game. The matches you finish against the computer are sent to be checked for the leaderboard."
	if outbox.state.is_empty():
		return "Local storage unavailable."
	var pending := 0
	var synced := 0
	var excluded := 0
	var attention := 0
	for item in outbox.state.events:
		match item.status:
			"pending": pending += 1
			"accepted":
				if item.get("receipt") is Dictionary and item.receipt.get("status") == "excluded":
					excluded += 1
				else:
					synced += 1
			"needs_attention": attention += 1
	return tr("%d pending · %d synced · %d excluded · %d need attention.") % [pending, synced, excluded, attention]

## In 2 v 2, how the four posts are doing; enemy ones only while someone sees them.
func _posts_note() -> String:
	var health: Array[String] = []
	for side in [Skirmish.HUMAN, Skirmish.ALLY, Skirmish.COMPUTER, Skirmish.SECOND_OPPONENT]:
		var post: int = sim._find(side, "command_post")
		var known: bool = post != -1 and (side in [Skirmish.HUMAN, Skirmish.ALLY] or sim.is_entity_visible(Skirmish.HUMAN, sim.entities[post]))
		health.append(str(sim.entities[post].hp) if known else "0" if post == -1 else tr("unseen"))
	return tr("Our posts: %s / %s HP\nEnemy posts: %s / %s") % health

func _district_note() -> String:
	if sim.objective_id == "conquest":
		return "Conquest — destroy enemy command post"
	if sim.objective_id == "wonder":
		return tr("You: %s\nAI: %s") % [_wonder_status(Skirmish.HUMAN), _wonder_status(Skirmish.COMPUTER)]
	match sim.district_state:
		"human_hold": return (tr("Double time! ") if sim.event_on("emos_punks") else "") + tr("Your hold %d / %d seconds") % [int(sim.district_progress / 10), int(sim.content.objectives.district_hold_ticks / 10)]
		"computer_hold": return (tr("Double time! ") if sim.event_on("emos_punks") else "") + tr("Enemy hold %d / %d seconds — contest it") % [int(sim.district_progress / 10), int(sim.content.objectives.district_hold_ticks / 10)]
		"locked": return tr("Opens in %s. Then a fighter inside for %d seconds wins.") % [_clock(sim.hold_unlock_tick() - sim.tick_number), int(sim.content.objectives.district_hold_ticks / 10)]
		"contested": return "Contested — the clock is stopped"
		"match_day": return "Match day — the clock is stopped until the final whistle"
		"draining": return tr("Your hold is running out: %d seconds") % int(sim.district_progress / 10) if sim.district_side == Skirmish.HUMAN else tr("Enemy hold is running out: %d seconds") % int(sim.district_progress / 10)
		"terminal": return tr("Complete: %s (%s).") % [GameText.name(sim.result), sim.result_reason.replace("_", " ")]
	return "Neutral — bring a fighter to center"

func _clock(ticks: int) -> String:
	var seconds := ceili(float(maxi(0, ticks)) / 10.0)
	return "%d:%02d" % [seconds / 60, seconds % 60]

func _objective_brief() -> String:
	if campaign_mode:
		var mission := CampaignMissions.find_mission(sim.mission_id)
		if not mission.ok:
			return ""
		return tr("%d/%d · %s") % [mini(sim.mission_steps.size() + 1, mission.data.steps.size()), mission.data.steps.size(), tr(mission.data.steps[mini(sim.mission_steps.size(), mission.data.steps.size() - 1)].label)]
	if sim.objective_id == "conquest":
		return "Destroy the enemy post"
	if sim.objective_id == "wonder":
		return "Build and defend the project"
	var left := _clock(int(sim.content.objectives.district_hold_ticks) - sim.district_progress)
	match sim.district_state:
		"human_hold":
			var goals: Dictionary = sim.content.objectives
			if sim.district_progress < int(goals.district_vision_ticks):
				return tr("Hold %s: %s to see around it") % [_center_name(), _clock(int(goals.district_vision_ticks) - sim.district_progress)]
			if sim.district_progress < int(goals.district_varos_ticks):
				return tr("Hold %s: %s to get paid") % [_center_name(), _clock(int(goals.district_varos_ticks) - sim.district_progress)]
			return tr("Hold %s: %s to win") % [_center_name(), left]
		"computer_hold": return tr("Enemy holds %s: %s left") % [_center_name(), left]
		"contested": return tr("Fight at %s") % _center_name()
		"match_day": return tr("Match day: %s left") % _countdown(int(sim.city_event().get("left", 0)))
		"draining": return tr("Losing %s. Get back in!") % _center_name() if sim.district_side == Skirmish.HUMAN else tr("Hold %s with fighters") % _center_name()
	if sim.tick_number < sim.hold_unlock_tick():
		return tr("%s opens in %s") % [_center_name(), _clock(sim.hold_unlock_tick() - sim.tick_number)]
	return tr("Hold %s with fighters") % _center_name()

func _twist_status() -> String:
	# One plain line on what the act's twist is doing right now.
	match str(sim.mission_definition.twist.kind):
		"march":
			var left: int = sim.march_ticks_left()
			return tr("The march holds the avenues: %s") % _countdown(left) if left > 0 else tr("Next march in %s") % _countdown(sim.ticks_to_march())
		"rent_hike":
			return tr("Varos of rent per building: %d. It goes up every rent day.") % sim.rent_rate(Skirmish.HUMAN)
		"developer":
			if sim.boss_defeated():
				return tr("The Developer is gone. For now.")
			if sim.mission_boss == -1:
				return tr("The Developer arrives in %s") % _countdown(maxi(0, int(sim.mission_definition.twist.arrives) - sim.tick_number))
			return tr("The Developer: %d of %d health") % [sim.entities[sim.mission_boss].hp, sim.max_health(sim.entities[sim.mission_boss])]
	return tr("Rush hour · %s") % _countdown(sim.rush_ticks_left()) if sim.rush_ticks_left() > 0 else tr("Next rush hour in %s") % _countdown(sim.ticks_to_payday())

func _wonder_status(side: int) -> String:
	var id := sim._find(side, "wonder")
	if id == -1:
		return tr("none") if side == Skirmish.HUMAN else tr("not holding")
	if not sim.entities[id].complete:
		return tr("building %d%%") % int(100.0 * float(sim.entities[id].progress) / float(sim.content.buildings.wonder.build_ticks)) if side == Skirmish.HUMAN else tr("not holding")
	return tr("built · %ds left") % ceili(float(maxi(0, int(sim.content.objectives.wonder_hold_ticks) - sim.wonder_progress[side])) / 10.0)

func _send_next() -> void:
	if AlphaConfig.CHANNEL == "public":
		if funnel_sync != null:
			funnel_sync.kick()
		return
	if syncing:
		return
	if AlphaConfig.CHANNEL != "development" and invite_code.is_empty():
		sync_note = "Enter the private alpha invite code to sync saved play."
		_update_hud()
		return
	var event: Dictionary = outbox.first_pending()
	if event.is_empty():
		sync_note = "" if outbox.attention_count() > 0 else "Nothing pending."
		_update_hud()
		return
	syncing = true
	syncing_event = event
	var headers := ["Content-Type: application/json"]
	if AlphaConfig.CHANNEL != "development":
		headers.append("X-Aomx-Invite-Code: " + invite_code)
	var error := request.request(AlphaConfig.ENDPOINT, headers,
		HTTPClient.METHOD_POST, JSON.stringify(event))
	if error != OK:
		syncing = false
		syncing_event = {}
		sync_note = "Service unavailable. Events remain saved on this device."
		_update_hud()

func _on_request_completed(result_code: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	syncing = false
	var sent_event := syncing_event
	syncing_event = {}
	if response_code == 401:
		sync_note = "Invite code was not accepted. Re-enter it; saved play is still pending."
		_update_hud()
		return
	if result_code != HTTPRequest.RESULT_SUCCESS or response_code not in [200, 422]:
		sync_note = "Service unavailable. Events remain saved on this device."
		_update_hud()
		return
	var receipt = JSON.parse_string(body.get_string_from_utf8())
	if not receipt is Dictionary or not outbox.apply_receipt(receipt):
		sync_note = "Receipt could not be saved. Retry later."
		_update_hud()
		return
	if receipt.status in ["accepted", "excluded"]:
		sync_note = "Event synced to the audit."
		if sent_event.get("type") == "game_opened":
			campaign_check_after_open = true
			_check_campaign_flag()
		_send_next()
	else:
		sync_note = tr("Needs attention: %s. Local copy retained.") % receipt.get("reason", "rejected")
		_send_next()
	_update_hud()

func _save_invite_code() -> void:
	var candidate := invite_input.text.strip_edges()
	if candidate.length() < 24 or candidate.length() > 80:
		sync_note = "Check the invite code and try again."
		_update_hud()
		return
	var file := FileAccess.open("user://alpha-invite-code.txt", FileAccess.WRITE)
	if file == null:
		sync_note = "Could not save the invite code. Check device storage."
		_update_hud()
		return
	file.store_string(candidate)
	file.flush()
	file.close()
	invite_code = candidate
	invite_input.clear()
	sync_note = "Invite code saved. Saved play will sync when online."
	_check_campaign_flag()
	_check_wonder_flag()
	_send_next()

func _check_wonder_flag() -> void:
	if AlphaConfig.CHANNEL == "public":
		return
	if wonder_check_pending or invite_code.is_empty() or not outbox.state.has("player_id"):
		return
	var headers := ["Content-Type: application/json", "X-Aomx-Invite-Code: " + invite_code]
	var endpoint := AlphaConfig.ENDPOINT.replace("/v1/events", "/v1/modes/flag")
	wonder_check_pending = wonder_flag_request.request(endpoint, headers,
		HTTPClient.METHOD_POST, JSON.stringify({"player_id": str(outbox.state.player_id)})) == OK

func _on_wonder_flag_completed(result_code: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	wonder_check_pending = false
	if result_code != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not outbox.state.has("player_id"):
		return
	var decision = JSON.parse_string(body.get_string_from_utf8())
	if decision is Dictionary and WonderFlagCache.write(str(outbox.state.player_id), AlphaConfig.CHANNEL, decision, wonder_flag_path):
		wonder_flag = WonderFlagCache.read(str(outbox.state.player_id), AlphaConfig.CHANNEL, wonder_flag_path)
		if choosing_faction:
			_refresh_wonder_setup()
			_layout_setup()

func _campaign_allowed() -> bool:
	return AlphaConfig.CHANNEL in ["development", "public"] or (bool(campaign_flag.get("enabled", false)) and not campaign_online_blocked)

func _check_campaign_flag() -> void:
	if AlphaConfig.CHANNEL in ["development", "public"] or campaign_check_pending or invite_code.is_empty() or not outbox.state.has("player_id"):
		return
	campaign_check_after_open = false
	var headers := ["Content-Type: application/json", "X-Aomx-Invite-Code: " + invite_code]
	var endpoint := AlphaConfig.ENDPOINT.replace("/v1/events", "/v1/campaign/flag")
	campaign_check_pending = campaign_flag_request.request(endpoint, headers,
		HTTPClient.METHOD_POST, JSON.stringify({"player_id": str(outbox.state.player_id)})) == OK

func _on_campaign_flag_completed(result_code: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	campaign_check_pending = false
	if campaign_check_after_open:
		_check_campaign_flag()
		return
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return
	if response_code in [401, 403]:
		campaign_online_blocked = true
		if choosing_faction:
			_refresh_campaign_setup()
			setup_save_error.text = "Invite code was not accepted for this campaign. Saved progress is kept."
		return
	if response_code != 200 or not outbox.state.has("player_id"):
		return
	var decision = JSON.parse_string(body.get_string_from_utf8())
	var served := decision is Dictionary and CampaignFlagCache.write(str(outbox.state.player_id), AlphaConfig.CHANNEL, decision, campaign_flag_path)
	campaign_online_blocked = not served
	if served:
		campaign_flag = CampaignFlagCache.read(str(outbox.state.player_id), AlphaConfig.CHANNEL, campaign_flag_path)
	if choosing_faction:
		_refresh_campaign_setup()
		if not _campaign_allowed():
			setup_save_error.text = "Campaign is currently unavailable. Saved progress is kept."

func _copy_support_id() -> void:
	if outbox.state.has("player_id"):
		DisplayServer.clipboard_set(str(outbox.state.player_id))
		sync_note = "Support ID copied. Share it only with the alpha operator for help or deletion."
		_update_hud()

func _tile_to_screen(tile: Vector2i) -> Vector2:
	return ORIGIN + Vector2((tile.x - tile.y) * TILE_W * 0.5, (tile.x + tile.y) * TILE_H * 0.5)

func _board_view_offset() -> Vector2:
	var view := get_viewport().get_visible_rect().size
	if view.x >= 1000.0 and view.y >= 700.0:
		return (view - Vector2(1280, 800)) * 0.5
	var playable_top: float = (hud_ui.get_global_transform() * (hud_ui.top.position + Vector2(0, hud_ui.top.size.y))).y if hud_ui != null else 0.0
	var playable_bottom: float = hud_ui.play_bottom_on_glass() if hud_ui != null else view.y - 180.0
	return Vector2(view.x * 0.5 - BOARD_CENTER.x, (playable_top + playable_bottom) * 0.5 - BOARD_CENTER.y)

func _screen_to_board(screen: Vector2) -> Vector2:
	return BOARD_CENTER + (screen - BOARD_CENTER - board_pan - _board_view_offset()) / board_zoom

func _screen_to_tile(screen: Vector2) -> Vector2i:
	return _board_to_tile(_screen_to_board(screen))

func _playfield_screen_rect() -> Rect2:
	var view := get_viewport_rect().size
	if hud_ui == null:
		return Rect2(Vector2.ZERO, view)
	var top_edge: float = (hud_ui.get_global_transform() * (hud_ui.top.position + Vector2(0, hud_ui.top.size.y))).y
	var bottom_edge: float = hud_ui.play_bottom_on_glass()
	return Rect2(Vector2(0, top_edge), Vector2(view.x, maxf(0.0, bottom_edge - top_edge)))

func _draw_depth(e: Dictionary) -> int:
	# A 2x2 building sits between the tiles behind it (sum 0 or less from its
	# corner) and the ones in front of it (sum 2 or more).
	return e.pos.x + e.pos.y + (1 if e.kind in sim.content.buildings else 0)

func _sorted_entity_ids() -> Array:
	# Depth first and then id, packed into one number: a plain sort is many times faster than asking for every pair.
	var order := PackedInt64Array()
	for id: int in sim.entities:
		order.append((_draw_depth(sim.entities[id]) << 32) + id)
	order.sort()
	var ids: Array = []
	for packed in order:
		ids.append(packed & 0xffffffff)
	return ids

func _actor_ground(entity: Dictionary) -> Vector2:
	if art_style == "pixel" and pixel_glide.has(entity.get("id", -1)):
		var glide: Dictionary = pixel_glide[entity.id]
		return glide.from.lerp(_tile_to_screen(entity.pos), clampf((pixel_clock - glide.start) / glide.ms, 0.0, 1.0))
	return _tile_to_screen(entity.pos) + (Vector2(0, 36) if entity.kind in sim.content.buildings else Vector2.ZERO)

func _actor_art_id(entity: Dictionary) -> String:
	# Units wear their team's color where a colored sprite exists; buildings use
	# the neighborhood set on every map and fly a team pennant.
	var kind := str(entity.kind)
	if kind in sim.content.buildings:
		var building_id := "building_cdmx_" + ("roma_command_post" if kind == "command_post" else kind)
		if art_style == "pixel" and not entity.get("complete", true):
			return "px_building_site_%d" % clampi(3 * int(entity.get("progress", 0)) / maxi(1, int(sim.content.buildings[kind].build_ticks)), 0, 2)
		if kind == "wonder" and art_style == "pixel":
			return "px_building_wonder"
		if entity.get("complete", true):
			# Damage shows in two stages: cracks below 70%, scaffolding and a tarp below 40%.
			var full_health := float(sim._starting_health(entity.side, kind))
			var share := float(entity.get("hp", full_health)) / maxf(1.0, full_health)
			var damaged := "mq_building_%s%s" % ["roma_command_post" if kind == "command_post" else kind, "_d2" if share < 0.4 else "_d1" if share < 0.7 else ""]
			var own_look := _club_building_art(damaged.trim_prefix("mq_building_"), entity.side)
			if own_look != "":
				return own_look
			if art.records.has(damaged):
				return damaged
		return building_id if art.records.has(building_id) else "mq_building_" + kind if art.records.has("mq_building_" + kind) else "building_cdmx_registry"
	# The side's age picks the archetype's tier: ages 1-2 street, age 3 upgraded, age 4 final form.
	var tier: int = [1, 1, 2, 3][clampi(int(sim.age_index.get(entity.side, 0)), 0, 3)]
	if sim.mission_boss != -1 and int(entity.get("id", -1)) == sim.mission_boss:
		# The Developer fills the siege role for whichever club the rival is, and he is nobody's folk art.
		return _usual_look(kind, entity.side, tier)
	# Asked several times a frame for everybody, and the answer only changes with the club, the team, the age and the art.
	if looks_of != art.style:
		looks_of = art.style
		looks.clear()
	var club := _club(entity.side)
	if not looks.has(club):
		looks[club] = {}
	if not looks[club].has(kind):
		looks[club][kind] = {}
	var look := Vector2i(sim._team(entity.side), tier)
	if not looks[club][kind].has(look):
		looks[club][kind][look] = _unit_look(kind, entity.side, tier)
	return looks[club][kind][look]

func _unit_look(kind: String, side: int, tier: int) -> String:
	var own := _club_unit_art(kind, _faction_color(side), _club(side), tier)
	return own if own != "" else _usual_look(kind, side, tier)

func _usual_look(kind: String, side: int, tier: int) -> String:
	if art.style == "maqueta":
		var maqueta_id := "mq_unit_%s_%s_t%d" % [kind, _faction_color(side), tier]
		if art.records.has(maqueta_id):
			return maqueta_id
	return _canon_art_id(kind, _faction_color(side))

func _step_maqueta_life(delta: float, settled := false) -> void:
	if sim == null:
		return
	if fx_sim != _board_id():
		fx_sim = _board_id()
		for store in [fx_hp, fx_hit, fx_known]:
			store.clear()
		fx_debris.clear()
		fx_rubble.clear()
		_seed_critters()
	var busy := not fx_debris.is_empty() or not fx_rubble.is_empty() or not critters.is_empty()
	for id in sim.entities if not settled else {}:
		var e: Dictionary = sim.entities[id]
		var hp := int(e.hp)
		var seen: bool = e.side == Skirmish.HUMAN or sim.is_entity_visible(Skirmish.HUMAN, e)
		if fx_hp.has(id) and hp < int(fx_hp[id]) and seen:
			fx_hit[id] = 0.22
			busy = true
			if e.kind in sim.content.buildings and not reduced_effects:
				_spawn_debris(_actor_ground(e) + Vector2(0, -26), DEBRIS_COLORS.get(e.kind, ["e9dcc8"]), 7)
		fx_hp[id] = hp
		if e.kind in sim.content.buildings and e.get("complete", true) and seen:
			fx_known[id] = _actor_ground(e)
	for id in fx_known.keys() if not settled else []:
		if not sim.entities.has(id):
			# A fallen building leaves a fenced lot for sale for 20 seconds.
			fx_rubble.append({"ground": fx_known[id], "seconds": 20.0})
			if not reduced_effects:
				_spawn_debris(fx_known[id] + Vector2(0, -20), ["d8cbb5", "b5523b", "fbf6ee"], 16)
			fx_known.erase(id)
	for id in fx_hp.keys() if not settled else []:
		if not sim.entities.has(id):
			fx_hp.erase(id)
			fx_hit.erase(id)
	for id in fx_hit.keys():
		fx_hit[id] = float(fx_hit[id]) - delta
		if fx_hit[id] <= 0.0:
			fx_hit.erase(id)
	for i in range(fx_debris.size() - 1, -1, -1):
		var chip: Dictionary = fx_debris[i]
		chip.pos += chip.vel * delta
		chip.vz = float(chip.vz) - 420.0 * delta
		chip.z = float(chip.z) + float(chip.vz) * delta
		if chip.z < 0.0:
			chip.z = 0.0
			chip.vz = -float(chip.vz) * 0.25
			chip.vel *= 0.5
		chip.life = float(chip.life) - delta
		if chip.life <= 0.0:
			fx_debris.remove_at(i)
	for i in range(fx_rubble.size() - 1, -1, -1):
		fx_rubble[i].seconds = float(fx_rubble[i].seconds) - delta
		if fx_rubble[i].seconds <= 0.0:
			fx_rubble.remove_at(i)
	_step_critters(delta)
	if busy or not fx_hit.is_empty():
		queue_redraw()

func _spawn_debris(at: Vector2, colors: Array, count: int) -> void:
	for index in count:
		fx_debris.append({"pos": at + Vector2(fx_rng.randf_range(-22, 22), fx_rng.randf_range(-6, 6)), "vel": Vector2(fx_rng.randf_range(-60, 60), fx_rng.randf_range(-10, 25)),
			"z": fx_rng.randf_range(4, 30), "vz": fx_rng.randf_range(60, 150), "color": Color(colors[index % colors.size()]), "life": fx_rng.randf_range(0.8, 1.4)})

func _seed_critters() -> void:
	critters.clear()
	if sim.map_id not in CRITTER_MAPS:
		_seed_dogs()
		return
	# Placed from the map, so the same map always starts with the same street life.
	fx_rng.seed = hash(sim.map_id)
	for kind in ["palomas", "firulais", "tlacuache"]:
		var tile := _critter_tile()
		if tile.x >= 0:
			critters.append({"kind": kind, "pos": _tile_to_screen(tile), "target": _tile_to_screen(tile), "wait": fx_rng.randf_range(0.5, 3.0), "facing": 1, "away": 0.0})
	_seed_dogs()

## Nobody owns them, everybody feeds them. Three more, on the blocks around home.
func _seed_dogs() -> void:
	if art_style != "pixel":
		return
	var post: int = sim._find(Skirmish.HUMAN, "command_post")
	if post == -1:
		return
	for index in 3:
		var tile := _critter_tile(sim.entities[post].pos + Vector2i(3, 3))
		if tile.x >= 0:
			critters.append({"kind": "firulais", "pos": _tile_to_screen(tile), "target": _tile_to_screen(tile), "wait": 6.0 + index * 5.0, "facing": 1 if index % 2 else -1, "away": 0.0, "rest": "sleep"})

func _critter_tile(center: Vector2i = _center_tile()) -> Vector2i:
	for attempt in 40:
		var tile := center + Vector2i(fx_rng.randi_range(-7, 7), fx_rng.randi_range(-7, 7))
		if tile.x > 0 and tile.y > 0 and tile.x < sim.map_width - 1 and tile.y < sim.map_height - 1 and not sim._wall(tile) and not _terrain_id(tile).contains("asphalt"):
			return tile
	return Vector2i(-1, -1)

## Units step from tile to tile; in pixel art they walk the distance instead of jumping it.
func _start_glide(e: Dictionary, from: Vector2i) -> void:
	if art_style != "pixel" or reduced_motion:
		return
	var here := _tile_to_screen(from)
	var last := -10000.0
	if pixel_glide.has(e.id):
		var glide: Dictionary = pixel_glide[e.id]
		last = glide.start
		here = glide.from.lerp(here, clampf((pixel_clock - last) / glide.ms, 0.0, 1.0))
	# The Metro moves people further than anybody walks.
	if maxi(absi(e.pos.x - from.x), absi(e.pos.y - from.y)) > 2:
		pixel_glide.erase(e.id)
		return
	pixel_glide[e.id] = {"from": here, "start": pixel_clock, "ms": clampf(pixel_clock - last, 200.0, 600.0) if pixel_clock - last < 900.0 else 300.0}

func _step_pixel_life(delta: float, settled := false) -> void:
	if art_style != "pixel" or sim == null:
		return
	if pixel_sim != _board_id():
		pixel_sim = _board_id()
		pixel_life.clear()
		pixel_glide.clear()
		pixel_fallen.clear()
		building_life.clear()
		if pixel_actor.together == null and not choosing_faction:
			_gather_cast()
		for club in sim.factions.values():
			for kind in ["roma_command_post", "barracks", "depot", "housing", "registry"]:
				for tail in ["", "_d1", "_d2", "_fall"]:
					art.ensure("px_building_%s_%s%s" % [kind, club, tail])
	if not paused:
		pixel_clock += delta * 1000.0
	if (settled or hud_ui.hands) and life_seen == [pixel_sim, sim.tick_number, selected_id, selected_ids.size()] and sim.entities.size() == pixel_life_count:
		# Nothing changes between two steps of the match: only what is already moving moves.
		for id in pixel_life:
			if sim.entities.has(id):
				queue_redraw()
				break
		pixel_fallen = pixel_fallen.filter(func(gone: Dictionary) -> bool: return pixel_clock - gone.start < 4200.0)
		return
	life_seen = [pixel_sim, sim.tick_number, selected_id, selected_ids.size()]
	pixel_life_count = sim.entities.size()
	building_life.step(sim, pixel_clock, {"art_of": _actor_art_id, "club_of": func(e: Dictionary) -> String: return _club(e.side), "ground_of": _actor_ground, "seen": _is_building_seen}, reduced_effects or reduced_motion)
	var busy := not pixel_fallen.is_empty() or not pixel_glide.is_empty()
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.kind in sim.content.buildings:
			continue
		var art_id := _actor_art_id(e)
		if not art_id.begins_with("px_"):
			continue
		busy = true
		var life: Dictionary = pixel_life.get(id, {"hp": int(e.hp), "cooldown": 0, "hurt": -10000.0, "strike": -10000.0, "greet": -10000.0, "chosen": false, "born": pixel_clock})
		if int(e.hp) < int(life.hp):
			life.hurt = pixel_clock
		if e.job == "attack" and int(e.cooldown) > int(life.cooldown):
			life.strike = pixel_clock
			life.every = float(e.cooldown) * 100.0
		if e.kind == Skirmish.SUPPORT_KIND and int(e.cooldown) > int(life.cooldown):
			life.strike = pixel_clock
		var chosen: bool = id == selected_id or id in selected_ids
		if chosen and not life.chosen:
			life.greet = pixel_clock
		life.merge({"hp": int(e.hp), "cooldown": int(e.cooldown), "chosen": chosen, "side": e.side, "art": art_id, "pos": e.pos,
			"ground": _actor_ground(e), "heading": unit_heading.get(id, Vector2(1, 0.5)), "seen": not sim._is_enemy(Skirmish.HUMAN, e.side) or sim.is_entity_visible(Skirmish.HUMAN, e)}, true)
		pixel_life[id] = life
	for id in pixel_life.keys():
		if sim.entities.has(id):
			continue
		var gone: Dictionary = pixel_life[id]
		# Going down into the Metro is not dying.
		if gone.seen and not sim.metro_riders.any(func(rider: Dictionary) -> bool: return int(rider.entity.id) == id):
			gone.start = pixel_clock
			pixel_fallen.append(gone)
		pixel_life.erase(id)
	for id in pixel_glide.keys():
		if not sim.entities.has(id) or pixel_clock - pixel_glide[id].start > pixel_glide[id].ms + 150.0:
			pixel_glide.erase(id)
	pixel_fallen = pixel_fallen.filter(func(gone: Dictionary) -> bool: return pixel_clock - gone.start < 4200.0)
	if busy:
		queue_redraw()

func _step_feel() -> void:
	if sim == null or choosing_faction or replay_active or offline_replay:
		return
	var screen := get_viewport_rect()
	var seen := Rect2(_screen_to_board(Vector2.ZERO), screen.size / board_zoom)
	feel.step(sim, _board_id(), pixel_clock, seen, _actor_ground, hud_ui.hands, reduced_effects or reduced_motion)
	position = feel.jolt()
	order_dust = order_dust.filter(func(puff: Dictionary) -> bool: return pixel_clock - float(puff.start) < BuildingLife.PUFF * 5)
	if not feel.blows.is_empty() or not order_dust.is_empty():
		queue_redraw()

## Four chips of light that jump out of whoever took the blow.
func _draw_blows() -> void:
	for blow in feel.blows:
		var share := clampf((pixel_clock - float(blow.start)) / Feel.BLOW_MS, 0.0, 1.0)
		var out := 5.0 + 11.0 * sqrt(share)
		var size := 6.0 if share < 0.35 else 4.0 if share < 0.7 else 3.0
		for ray: Vector2 in ([Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)] if blow.turn == 0 else [Vector2(0.75, 0.75), Vector2(-0.75, 0.75), Vector2(0.75, -0.75), Vector2(-0.75, -0.75)]):
			var at: Vector2 = (blow.at + Vector2(0, -20) + ray * out).round()
			_draw_block(Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color("fff6df") if share < 0.45 else Color("ffcf4a"))

func _is_building_seen(e: Dictionary) -> bool:
	return not sim._is_enemy(Skirmish.HUMAN, e.side) or sim.is_entity_visible(Skirmish.HUMAN, e)

## Smoke over a building in trouble, copies out of a busy registry, dust where somebody is building.
func _draw_building_life(e: Dictionary, art_id: String, ground: Vector2) -> void:
	if art_style != "pixel" or reduced_motion:
		return
	var step := int(pixel_clock / 110.0) + int(e.id)
	if e.complete and art_id.ends_with("_d2"):
		_draw_fx("smoke", ground + Vector2(-14 + int(e.id) % 3 * 12, art.top(art_id) - art.pivot(art_id).y + 22), step % 8)
	if e.kind == "registry" and building_life.is_busy(e, not sim._is_enemy(Skirmish.HUMAN, e.side)):
		_draw_fx("copies", ground + Vector2(26, -34), step % 6)
	if not e.complete and sim.entities.values().any(func(other: Dictionary) -> bool: return other.job == "build" and other.path.is_empty() and other.side == e.side and sim._distance(other.pos, e.pos) <= 3):
		_draw_fx("puff", ground + Vector2([-26, 8, 30][step / 5 % 3], [-14, -2, -16][step / 5 % 3]), step % 5)

func _draw_fx(kind: String, at: Vector2, beat: int) -> void:
	var id := "px_fx_" + kind
	draw_texture(art.frame(id, "f%d" % beat), at.round() - art.pivot(id))

## It goes down in its own dust, and what is left is a lot for sale (fx_rubble).
func _draw_fall(fall: Dictionary) -> void:
	var since: float = pixel_clock - fall.start
	var id := BuildingLife.fall_art(fall.kind, fall.club)
	if not art.ensure(id):
		id = BuildingLife.fall_art(fall.kind)
	if since < BuildingLife.FALL * 6.0 and not reduced_motion:
		draw_texture(art.frame(id, "f%d" % int(since / BuildingLife.FALL)), fall.ground - art.pivot(id))
	if since > 150.0 and not reduced_motion and not reduced_effects:
		_draw_fx("dust", fall.ground, clampi(int((since - 150.0) / BuildingLife.DUST), 0, 6))

## What a pixel character is doing right now: [action, milliseconds into it].
func _pixel_act(e: Dictionary) -> Array:
	var life: Dictionary = pixel_life.get(e.id, {})
	if life.is_empty():
		return ["idle", 0.0]
	var who := str(life.art).get_slice("_", 2)
	var hit := float(pixel_actor.actors[who].hit)
	var acts: Dictionary = pixel_actor.actors[who].acts
	if reduced_motion:
		return ["chop", hit] if _is_striking(e) and acts.has("chop") else ["idle", 0.0]
	if sim.result != "" and sim.result == ("victory" if sim._team(e.side) == 0 else "defeat"):
		return ["party", pixel_clock]
	if pixel_glide.has(e.id):
		return ["carry" if int(e.carry) > 0 and acts.has("carry") else "walk", pixel_clock * 1.5]
	if e.job == "steal" and acts.has("steal"):
		return ["steal", pixel_clock]
	if e.job in ["gather", "build", "repair", "plant"] and acts.has("work"):
		return ["work", pixel_clock + float(posmod(int(e.id) * 137, 500))]
	if e.kind == Skirmish.SUPPORT_KIND and pixel_clock - float(life.strike) < pixel_actor.length(who, "chop"):
		return ["chop", pixel_clock - float(life.strike)]
	if e.job == "trick" and acts.has("serve"):
		return ["serve", pixel_clock]
	if e.job == "attack" and acts.has("chop") and not sim.is_stunned(e):
		# The blade lands when the damage does, and the next swing winds up just before the next blow.
		var since: float = pixel_clock - float(life.strike)
		var every: float = life.get("every", 1000.0)
		if since < every + 150.0:
			return ["chop", since - (every - hit) if since >= every - hit else since + hit]
	if pixel_clock - float(life.hurt) < pixel_actor.length(who, "hurt"):
		return ["hurt", pixel_clock - float(life.hurt)]
	if pixel_clock - float(life.greet) < pixel_actor.length(who, "salute"):
		return ["salute", pixel_clock - float(life.greet)]
	# Left alone, he shows off now and then; everybody on their own clock.
	var own := pixel_clock + float(posmod(int(e.id) * 2711, 11000))
	var spare := fmod(own, 11000.0)
	if e.job == "idle" and spare < pixel_actor.length(who, "flourish"):
		return ["flourish", spare]
	return ["idle", own]

func _pixel_pose(e: Dictionary, art_id: String) -> Dictionary:
	var doing := _pixel_act(e)
	if sim.canal_tiles.has(e.pos):
		doing = ["volley" if doing[0] == "chop" else "sail", doing[1]]
	if not cast_of.has(art_id):
		cast_of[art_id] = [art_id.get_slice("_", 2), art_id.get_slice("_", 3)]
	var cast: Array = cast_of[art_id]
	return pixel_actor.pose(cast[0], cast[1], doing[0], unit_heading.get(e.id, Vector2(1, 0.5)), doing[1])

func _draw_pixel_fallen(visible_board: Rect2) -> void:
	var view := BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset()
	for gone in pixel_fallen:
		if not visible_board.grow(110).has_point(gone.ground) or not sim.is_visible(Skirmish.HUMAN, gone.pos):
			continue
		var ago: float = pixel_clock - gone.start
		var pose := pixel_actor.pose(str(gone.art).get_slice("_", 2), str(gone.art).get_slice("_", 3), "defeat", gone.heading, 100000.0 if reduced_motion else ago)
		if pose.flip:
			draw_set_transform(view + Vector2(gone.ground.x * 2.0 * board_zoom, 0), 0.0, Vector2(-board_zoom, board_zoom))
		draw_texture(pose.texture, gone.ground - pose.origin, Color(1, 1, 1, clampf((4200.0 - ago) / 900.0, 0.0, 1.0)))
		if pose.flip:
			draw_set_transform(view, 0.0, Vector2.ONE * board_zoom)

func _step_critters(delta: float) -> void:
	for critter in critters:
		if float(critter.away) > 0.0:
			# Palomas that took off come back somewhere else a few seconds later.
			critter.away = float(critter.away) - delta
			critter.pos += Vector2(70, -90) * delta
			if critter.away <= 0.0:
				var tile := _critter_tile()
				critter.pos = _tile_to_screen(tile if tile.x >= 0 else _center_tile())
				critter.target = critter.pos
				critter.away = -6.0
			continue
		if float(critter.away) < 0.0:
			critter.away = minf(0.0, float(critter.away) + delta)
			continue
		if critter.kind == "palomas":
			for id in sim.entities:
				var e: Dictionary = sim.entities[id]
				if e.kind not in sim.content.buildings and _actor_ground(e).distance_to(critter.pos) < 40.0:
					critter.away = 2.5
					break
		if critter.wait > 0.0:
			critter.wait = float(critter.wait) - delta
			if critter.wait <= 0.0:
				var next := _board_to_tile(critter.pos) + Vector2i(fx_rng.randi_range(-2, 2), fx_rng.randi_range(-2, 2))
				if next.x > 0 and next.y > 0 and next.x < sim.map_width - 1 and next.y < sim.map_height - 1 and not sim._wall(next):
					critter.target = _tile_to_screen(next)
			continue
		var step: Vector2 = critter.target - critter.pos
		var speed := 14.0 if critter.kind == "palomas" else 24.0
		if step.length() <= speed * delta:
			critter.pos = critter.target
			critter.wait = fx_rng.randf_range(1.5, 4.5)
			if critter.kind == "firulais" and art_style == "pixel":
				critter.rest = ["sleep", "scratch", "idle"][fx_rng.randi_range(0, 2)]
				if critter.rest == "sleep":
					critter.wait = fx_rng.randf_range(9.0, 18.0)
		else:
			critter.pos += step.normalized() * speed * delta
			critter.facing = 1 if step.x >= 0.0 else -1

func _draw_maqueta_ground(visible_board: Rect2) -> void:
	for lot in fx_rubble:
		var ground: Vector2 = lot.ground
		if art_style == "pixel" and not reduced_motion and float(lot.seconds) > 19.4:
			continue  # it is still coming down
		if visible_board.grow(110).has_point(ground):
			var tint := Color(1, 1, 1, clampf(float(lot.seconds) / 2.0, 0.0, 1.0))
			draw_texture(art.texture("mq_prop_rubble"), ground - art.pivot("mq_prop_rubble"), tint)
	var now := float(Time.get_ticks_msec()) / 1000.0
	for critter in critters:
		var at: Vector2 = critter.pos
		if float(critter.away) < 0.0 or not visible_board.grow(40).has_point(at) or not sim.is_visible(Skirmish.HUMAN, _board_to_tile(at)):
			continue
		var id: String = "mq_critter_" + str(critter.kind)
		var moving: bool = float(critter.away) > 0.0 or critter.pos != critter.target
		var pose := ("walk_a" if int(now * 6.0) % 2 == 0 else "walk_b") if moving and not reduced_motion else "idle"
		if not moving and art_style == "pixel" and critter.get("rest", "idle") != "idle":
			pose = "%s_%d" % [critter.rest, 0 if reduced_motion else int(now * 2.0) % 6 if critter.rest == "sleep" else int(now * 10.0) % 2]
		var alpha := clampf(float(critter.away) / 2.5, 0.0, 1.0) if float(critter.away) > 0.0 else 1.0
		var texture: Texture2D = art.frame(id, pose)
		if int(critter.facing) < 0:
			draw_set_transform(BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset() + Vector2(at.x * 2.0 * board_zoom, 0), 0.0, Vector2(-board_zoom, board_zoom))
		draw_texture(texture, at - art.pivot(id), Color(1, 1, 1, alpha))
		if int(critter.facing) < 0:
			draw_set_transform(BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset(), 0.0, Vector2.ONE * board_zoom)

## Maqueta units carry idle, walk and attack poses; the first sprites have one pose.
func _pose_texture(e: Dictionary, art_id: String, is_building: bool) -> Texture2D:
	if is_building:
		return art.texture(art_id) if art_style != "pixel" else art.frame(art_id, building_life.pose(e, not sim._is_enemy(Skirmish.HUMAN, e.side), pixel_clock, reduced_motion))
	var pose := "idle"
	if _is_striking(e):
		pose = "attack"
	elif (e.job in ["gather", "build", "plant", "repair"] or not e.path.is_empty()) and not reduced_motion:
		pose = "walk_a" if (sim.tick_number / 2) % 2 == 0 else "walk_b"
	return art.frame(art_id, pose)

func _is_striking(e: Dictionary) -> bool:
	return (e.job == "attack" or e.kind == Skirmish.SUPPORT_KIND) and e.cooldown > 0 and e.cooldown > int(sim.content.units[e.kind].get("cooldown_ticks", 1)) - 3

func _team_tint(side: int) -> Color:
	return Color("4fa8e8") if sim._team(side) == 0 else Color("e8584a")

func _actor_texture(entity: Dictionary) -> Texture2D:
	var id := _actor_art_id(entity)
	if art.records.has(id):
		return art.texture(id)
	return art.texture("building_barracks_" + _faction_color(entity.side))

func _pick_visual_entity(screen: Vector2, side: int) -> int:
	var board := _screen_to_board(screen)
	var ids := _sorted_entity_ids()
	ids.reverse()
	# A nearby HQ can overhang a worker; prefer the smaller unit where hit areas overlap.
	for want_building in [false, true]:
		for id in ids:
			var entity: Dictionary = sim.entities[id]
			var is_building: bool = entity.kind in sim.content.buildings
			if (not sim._is_enemy(Skirmish.HUMAN, entity.side) if side == -1 else entity.side != side) or is_building != want_building or (side == -1 and not sim.is_entity_visible(Skirmish.HUMAN, entity)):
				continue
			var art_id := _actor_art_id(entity)
			var scale := 1.0 if is_building or art_id.begins_with("px_") else UNIT_ART_SCALE
			var delta := (board - _actor_ground(entity)) / scale
			# Looking at the drawing itself is the slow part: only for whoever is near enough to be under the pointer.
			if art.records.has(art_id) and maxf(absf(delta.x), absf(delta.y)) > art.texture(art_id).get_size()[art.texture(art_id).get_size().max_axis_index()] + 4.0:
				continue
			if not is_building and unit_facing.get(id, 1) < 0:
				delta.x = -delta.x
			if (art.records.has(art_id) and art.hit_test(art_id, art.pivot(art_id) + delta)) or (is_building and not art.records.has(art_id) and Rect2(Vector2(-38, -58), Vector2(76, 72)).has_point(delta)):
				return id
	# Near misses still count: take the closest unit within a fingertip.
	var nearest := -1
	var best := PICK_RADIUS
	for id in ids:
		var entity: Dictionary = sim.entities[id]
		if entity.kind in sim.content.buildings or entity.hp <= 0:
			continue
		if not sim._is_enemy(Skirmish.HUMAN, entity.side) if side == -1 else entity.side != side:
			continue
		if side == -1 and not sim.is_entity_visible(Skirmish.HUMAN, entity):
			continue
		var distance := board.distance_to(_actor_ground(entity) + Vector2(0, -16))
		if distance < best:
			best = distance
			nearest = id
	return nearest

func _source(id: String) -> Dictionary:
	return sim.resource_sources[Skirmish.HUMAN].get(id, {})

func _source_sites(side: int) -> Array[Dictionary]:
	var sites: Array[Dictionary] = []
	for id in RESOURCE_IDS:
		sites.append({"id": id, "source": sim.resource_sources[side][id]})
		if sim.expansion_sources[side].has(id):
			sites.append({"id": id, "source": sim.expansion_sources[side][id]})
	for field in sim.food_fields[side]:
		sites.append({"id": "comida", "source": field, "field": true})
	if side == Skirmish.HUMAN:
		for source in sim.map_sites:
			sites.append({"id": source.resource_id, "source": source})
	return sites

func _pickable_source_sites() -> Array[Dictionary]:
	var sites := _source_sites(Skirmish.HUMAN)
	if sim.team_mode:
		for side in [Skirmish.COMPUTER, Skirmish.ALLY, Skirmish.SECOND_OPPONENT]:
			for site in _source_sites(side):
				if not site.get("field", false):
					sites.append(site)
	return sites

func _pick_visual_site(screen: Vector2) -> Dictionary:
	var board := _screen_to_board(screen)
	for site in _pickable_source_sites():
		var source: Dictionary = site.source
		if not _knows_source(source.pos):
			continue
		var art_id := "prop_cdmx_food_field" if site.get("field", false) else "prop_site_" + str(site.id)
		var rect := Rect2(_tile_to_screen(source.pos) - art.pivot(art_id), art.texture(art_id).get_size())
		if rect.grow(2).has_point(board) and art.hit_test(art_id, board - rect.position, 2):
			return site
	var nearest: Dictionary = {}
	var best := PICK_RADIUS + 6.0
	for site in _pickable_source_sites():
		if _knows_source(site.source.pos):
			var distance := board.distance_to(_tile_to_screen(site.source.pos) + Vector2(0, -14))
			if distance < best:
				best = distance
				nearest = site
	return nearest

func _knows_source(tile: Vector2i) -> bool:
	return hud_ui.minimap.knows_source(sim, tile)

func _pick_visual_source(screen: Vector2) -> String:
	return str(_pick_visual_site(screen).get("id", ""))

func _source_site_at(screen: Vector2, tile: Vector2i) -> Dictionary:
	var site := _pick_visual_site(screen)
	if not site.is_empty():
		return site
	for candidate in _pickable_source_sites():
		var source: Dictionary = candidate.source
		if source.get("pos", Vector2i(-1, -1)) == tile and _knows_source(tile):
			return candidate
	return {}

func _source_at(screen: Vector2, tile: Vector2i) -> String:
	return str(_source_site_at(screen, tile).get("id", ""))

## Whoever takes up as much pavement as a cart.
func _is_wide(e: Dictionary, art_id: String) -> bool:
	return e.kind == Skirmish.RAIDER_KIND or art_id.begins_with("px_unit_alebrije") or art_id.begins_with("px_unit_trajinera")

## What a siege shot looks like. The rules only keep where it left from, so whoever stood there says.
func _slow_shot(projectile: Dictionary) -> String:
	var key := [projectile.origin, projectile.launch]
	if not shot_looks.has(key):
		if shot_looks.size() > 40:
			shot_looks.clear()
		shot_looks[key] = "aviso"
		for e: Dictionary in sim.entities.values():
			if e.kind == "siege" and e.pos == projectile.origin:
				var who := _actor_art_id(e).get_slice("_", 2)
				shot_looks[key] = {"alebrije": "molcajete", "trajinera": "nota"}.get(who, "aviso")
	return shot_looks[key]

func _projectile_visible(projectile: Dictionary) -> bool:
	var flight := clampf(float(sim.tick_number - int(projectile.launch)) / float(int(projectile.arrival) - int(projectile.launch)), 0.0, 1.0)
	var world: Vector2 = Vector2(projectile.origin).lerp(Vector2(projectile.tile), flight)
	return sim.is_visible(Skirmish.HUMAN, Vector2i(roundi(world.x), roundi(world.y)))

func _refresh_hover(settled := false) -> void:
	# A finger points at nothing until it touches, and looking is not free in a big fight.
	if choosing_faction or placing or hud_ui.hands:
		if hovered_entity_id != -1 or not hovered_source_id.is_empty() or not hover_hint.text.is_empty():
			hovered_entity_id = -1
			hovered_source_id = ""
			hover_hint.text = ""
			queue_redraw()
		return
	var screen := get_viewport().get_mouse_position()
	var next_entity := _pick_visual_entity(screen, Skirmish.HUMAN)
	var next_site: Dictionary = {}
	if next_entity == -1:
		next_site = _pick_visual_site(screen)
	var next_source: String = str(next_site.get("id", ""))
	if not settled:
		hover_fights = _command_state("attack").visible or _command_state("steal").visible
	if next_entity == -1 and next_site.is_empty() and hover_fights:
		next_entity = _pick_visual_entity(screen, -1)
	if next_entity != hovered_entity_id or next_source != hovered_source_id:
		hovered_entity_id = next_entity
		hovered_source_id = next_source
		queue_redraw()

## What lies under everybody, drawn once at three times its size: the shadow and the team's diamond in one picture.
func _bake_foot(half_width: float, shadow: float, color: Color, fill: float, line: float) -> Image:
	const SCALE := 3.0
	var size := Vector2i(FOOT * SCALE)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var body := Color("4fa8e8") if color.b > color.r else color
	var rim := PackedVector2Array(UNIT_SHADOW.map(func(point: Vector2) -> Vector2: return point * shadow))
	for y in size.y:
		for x in size.x:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / SCALE - FOOT * 0.5
			var far := (absf(at.x) + absf(at.y) * 2.0 - half_width) / sqrt(5.0) * 1.0
			var paint := Color(0.106, 0.063, 0.157, 0.35) if Geometry2D.is_point_in_polygon(at, rim) else Color(0, 0, 0, 0)
			paint = paint.blend(Color(body, fill * color.a * clampf(0.5 - far * SCALE, 0.0, 1.0)))
			paint = paint.blend(Color(color, color.a * clampf(0.5 + (line * 0.5 - absf(far)) * SCALE, 0.0, 1.0)))
			# 248 to 254 mean light in this art: an edge must not say that by accident.
			paint.a = minf(paint.a, 0.96) if paint.a < 0.997 else 1.0
			image.set_pixel(x, y, paint)
	return image

func _gather_cast() -> void:
	var marks := {"white": Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)}
	marks.white.fill(Color.WHITE)
	for shadow: Array in [["", 1.0], ["_cart", 1.7]]:
		marks["chosen" + shadow[0]] = _bake_foot(21.0, shadow[1], MARK_BLUE, 0.6, 2.0)
		marks["ours" + shadow[0]] = _bake_foot(13.0, shadow[1], Color(Color("4fa8e8"), 0.6), 0.55, 1.0)
		marks["theirs" + shadow[0]] = _bake_foot(13.0, shadow[1], Color(Color("e8584a"), 0.6), 0.55, 1.0)
	pixel_actor.gather(marks)
	# Its middle, so that the edge of a bar is as white as the rest.
	pixel_actor.mark.white.region = pixel_actor.mark.white.region.grow(-1.0)

## A plain rectangle that travels with the crowd's sheet, so a health bar doesn't break the row of people being drawn.
func _draw_block(rect: Rect2, color: Color) -> void:
	if pixel_actor.together != null and art_style == "pixel":
		draw_texture_rect(pixel_actor.mark.white, rect, false, color)
	else:
		draw_rect(rect, color)

func _draw_ground_mark(center: Vector2, half_width: float, color: Color, fill: float, line: float = 2.0) -> void:
	# Every mark on the ground is the same diamond; size and strength carry the meaning.
	var points := PackedVector2Array([center + Vector2(0, -half_width * 0.5), center + Vector2(half_width, 0),
		center + Vector2(0, half_width * 0.5), center + Vector2(-half_width, 0)])
	var body := Color("4fa8e8") if color.b > color.r else color
	draw_colored_polygon(points, Color(body, fill * color.a))
	draw_polyline(points + PackedVector2Array([points[0], points[1]]), color, line)

func _draw_traffic() -> void:
	# A jam on every avenue in sight. Decoration only: people walk through it, slowly.
	if sim == null:
		return
	_draw_truce_and_gates()
	if sim.rush_ticks_left() == 0 and sim.march_ticks_left() == 0 and sim.plantones.is_empty() and not sim.event_on("obra_eterna"):
		return
	var works: bool = sim.event_on("obra_eterna")
	var jam: bool = sim.rush_ticks_left() > 0
	var marching: bool = sim.march_ticks_left() > 0
	var bounds := _view_tile_bounds().intersection(Rect2i(0, 0, sim.map_width, sim.map_height))
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var tile := Vector2i(x, y)
			var ground := _tile_to_screen(tile)
			if not sim.is_avenue(tile) or not sim.is_visible(Skirmish.HUMAN, tile) or not sim._walkable(tile) or sim._in_district(tile):
				continue
			var sitting := -1
			var at_heart := false
			for planton in sim.plantones:
				if sim._distance(tile, planton.pos) <= int(sim.content.tricks.melee.radius):
					sitting = planton.side
					at_heart = at_heart or tile == planton.pos
			if sitting != -1:
				traffic_layer.draw_colored_polygon(_diamond(ground), Color(_team_tint(sitting), 0.3))
				if art_style == "pixel" and _club(sitting) == Skirmish.POBLANOS:
					# His stand, and tables all the way down the street.
					if at_heart:
						_draw_street_prop("px_prop_stand", ground + Vector2(-16, -8))
					elif sim._unit_at(tile) == -1:
						_draw_street_prop("px_prop_table_%d" % posmod(tile.x * 5 + tile.y * 11, 4), ground)
				elif sim._unit_at(tile) == -1:
					_draw_marchers(ground, posmod(tile.x * 5 + tile.y * 11, 4))
				continue
			if works and posmod(tile.x * 7 + tile.y * 13, 5) == 0 and sim._unit_at(tile) == -1:
				if art_style == "pixel":
					_draw_street_prop("px_prop_cone", ground)
					continue
				for cone in [Vector2(-8, 2), Vector2(6, -3)]:
					var foot: Vector2 = ground + cone
					traffic_layer.draw_colored_polygon(PackedVector2Array([foot + Vector2(-4, 0), foot + Vector2(4, 0), foot + Vector2(0, -12)]), Color("f0742c"))
					traffic_layer.draw_line(foot + Vector2(-2.6, -4.5), foot + Vector2(2.6, -4.5), Color("fff6df"), 2.0)
			if not marching and not jam:
				continue
			traffic_layer.draw_colored_polygon(_diamond(ground), Color(0.55, 0.35, 0.85, 0.2) if marching else Color(0.91, 0.35, 0.29, 0.16))
			if marching:
				_draw_marchers(ground, posmod(tile.x * 5 + tile.y * 11, 4))
				continue
			var pick := posmod(tile.x * 7 + tile.y * 13, 9)
			if pick < 4:
				_draw_car(ground, not sim.is_avenue(tile + Vector2i.RIGHT) and not sim.is_avenue(tile + Vector2i.LEFT), CAR_COLORS[pick])

## The ground nobody fights on, and in the smooth look the people too: there the tunnels and the monument have no drawings of their own.
func _draw_truce_and_gates() -> void:
	if sim.event_on("school_visit"):
		for y in range(int(sim.content.map.district_min[1]), int(sim.content.map.district_max[1]) + 1):
			for x in range(int(sim.content.map.district_min[0]), int(sim.content.map.district_max[0]) + 1):
				var tile := Vector2i(x, y)
				if sim._wall(tile) or not sim.is_explored(Skirmish.HUMAN, tile):
					continue
				traffic_layer.draw_colored_polygon(_diamond(_tile_to_screen(tile)), Color(0.62, 0.86, 0.42, 0.3))
				if art_style != "pixel" and posmod(tile.x * 3 + tile.y * 5, 4) == 0 and sim._unit_at(tile) == -1:
					_draw_marchers(_tile_to_screen(tile), 2)
	elif sim.event_on("emos_punks"):
		var second := _map_event_second()
		for y in range(int(sim.content.map.district_min[1]), int(sim.content.map.district_max[1]) + 1):
			for x in range(int(sim.content.map.district_min[0]), int(sim.content.map.district_max[0]) + 1):
				var tile := Vector2i(x, y)
				if sim._wall(tile) or not sim.is_explored(Skirmish.HUMAN, tile):
					continue
				traffic_layer.draw_colored_polygon(_diamond(_tile_to_screen(tile)), Color(0.98, 0.72, 0.2, 0.26))
				if art_style != "pixel" and sim._unit_at(tile) == -1 and (absi(x - 18 - y) > 1 or second > MapEvents.DANCE_AT) and posmod(x + y, 2) == 0:
					_draw_marchers(_tile_to_screen(tile), 2 + int(x - 18 > y))
	elif sim.city_event().get("id") == "axolotl":
		var wet: Dictionary = sim.wet_tiles()
		for tile: Vector2i in wet:
			if not sim._wall(tile) and sim.is_explored(Skirmish.HUMAN, tile):
				# The last three seconds it breaks up: nearly dry.
				var id := "px_terrain_wet_%d" % posmod(tile.x + tile.y * 2, 3)
				traffic_layer.draw_texture(art.frame(id, "f%d" % int(wet[tile] <= 30)), _tile_to_screen(tile) - art.pivot(id))
		var rows: Array = sim.axolotl_walk()
		var ahead := maxi(0, int(sim.content.map.happening.ticks) - int(sim.city_event().left)) / int(sim.content.map.happening.step_ticks) + 1 if sim.city_event().left > 0 else 0
		for index in range(ahead, rows.size()):
			for side in 2:
				var tile: Vector2i = rows[index][side]
				if posmod(index, 2) == side and not sim._wall(tile) and sim.is_explored(Skirmish.HUMAN, tile):
					_draw_street_prop("px_terrain_step_%d" % side, _tile_to_screen(tile))
	elif sim.gates_shut():
		for tile: Vector2i in _fan_tiles():
			if sim.is_explored(Skirmish.HUMAN, tile):
				traffic_layer.draw_colored_polygon(_diamond(_tile_to_screen(tile)), Color(0.91, 0.35, 0.29, 0.34) if sim.gates.has(tile) else Color(0.92, 0.64, 0.17, 0.25))
				if art_style != "pixel" and sim._unit_at(tile) == -1:
					_draw_marchers(_tile_to_screen(tile), 2)

func _draw_street_prop(id: String, ground: Vector2) -> void:
	traffic_layer.draw_texture(art.texture(id), ground - art.pivot(id))

func _draw_marchers(ground: Vector2, variant: int) -> void:
	if art_style == "pixel":
		_draw_street_prop("px_prop_march_%d" % (variant % 4), ground)
		return
	# Two or three people and one sign per tile. Small on purpose: the crowd is scenery, your crew isn't.
	for i in 2 + variant % 2:
		var at: Vector2 = ground + [Vector2(-9, 1), Vector2(6, 5), Vector2(3, -5)][i]
		var shirt: Color = CAR_COLORS[(variant + i) % 4]
		traffic_layer.draw_rect(Rect2(at + Vector2(-2.5, -9), Vector2(5, 7)), shirt)
		traffic_layer.draw_circle(at + Vector2(0, -11.5), 2.6, Color("8a5a3c"))
	if variant < 2:
		var pole := ground + Vector2(6, 5)
		traffic_layer.draw_line(pole + Vector2(3, -6), pole + Vector2(3, -23), Color("5b4632"), 1.5)
		traffic_layer.draw_rect(Rect2(pole + Vector2(-5, -31), Vector2(16, 9)), Color("fff6df"))
		traffic_layer.draw_line(pole + Vector2(-2, -28), pole + Vector2(8, -28), Color("c8394a"), 1.5)
		traffic_layer.draw_line(pole + Vector2(-2, -25), pole + Vector2(5, -25), Color("c8394a"), 1.5)

func _draw_car(ground: Vector2, along_y: bool, paint: Color) -> void:
	if art_style == "pixel":
		_draw_street_prop("px_car_%s_%s" % [["taxi", "pesero", "auto", "vocho"][maxi(0, CAR_COLORS.find(paint))], "b" if along_y else "a"], ground)
		return
	# Two boxes on the tile's axes: a body and a cabin, with the brake lights on.
	var long := Vector2(-11, 5.5) if along_y else Vector2(11, 5.5)
	var wide := Vector2(5.5, 2.75) if along_y else Vector2(-5.5, 2.75)
	for box in [[1.0, 1.0, 0.0, 6.0, paint], [0.5, 0.85, 6.0, 5.0, Color("2b3440")]]:
		var up := Vector2(0, -float(box[2]))
		var top := up + Vector2(0, -float(box[3]))
		var l: Vector2 = long * float(box[0])
		var w: Vector2 = wide * float(box[1])
		var color: Color = box[4]
		for side in [[l + w, l - w], [l + w, w - l]]:
			traffic_layer.draw_colored_polygon(PackedVector2Array([ground + side[0] + up, ground + side[1] + up, ground + side[1] + top, ground + side[0] + top]), color.darkened(0.3 if side[1] == l - w else 0.15))
		traffic_layer.draw_colored_polygon(PackedVector2Array([ground + l + w + top, ground + l - w + top, ground - l - w + top, ground - l + w + top]), color if box[2] == 0.0 else paint.lightened(0.15))
	for light in [0.7, -0.7]:
		traffic_layer.draw_circle(ground + long + wide * light + Vector2(0, -3.5), 1.3, Color("ff5a4a"))

## Every tile someone's rule reaches, as one soft patch on the ground.
func _draw_reach(from: Vector2i, reach: int, building: bool, tint: Color) -> void:
	for y in range(from.y - reach, from.y + reach + 2):
		for x in range(from.x - reach, from.x + reach + 2):
			var tile := Vector2i(x, y)
			var away: int = sim._distance_to_footprint(tile, from) if building else sim._distance(tile, from)
			if away <= reach and tile.x >= 0 and tile.y >= 0 and tile.x < sim.map_width and tile.y < sim.map_height:
				draw_colored_polygon(_diamond(_tile_to_screen(tile)), tint)

## Valet spots, how far each speaker is heard, and where the trick being aimed would land.
func _draw_street_rules(visible_board: Rect2) -> void:
	for lot in sim.lots:
		if lot.building != -1 or not sim.is_explored(Skirmish.HUMAN, lot.pos):
			continue
		var spot := _tile_to_screen(lot.valet)
		if visible_board.grow(48).has_point(spot):
			draw_polyline(_diamond(spot) + PackedVector2Array([spot + Vector2(0, -TILE_H * 0.5)]), Color("ffe23a", 0.85), 1.5)
			draw_string(ThemeDB.fallback_font, spot + Vector2(-20, 3), "VALET", HORIZONTAL_ALIGNMENT_CENTER, 40, 8, Color("ffe23a"))
	for e in sim.entities.values():
		if e.kind == "bocina" and e.complete and (not sim._is_enemy(Skirmish.HUMAN, e.side) or sim.is_entity_visible(Skirmish.HUMAN, e)):
			_draw_reach(e.pos, sim.bocina_radius(e), true, Color(_team_tint(e.side), 0.22 if e.id == selected_id else 0.1))
		elif e.kind == "talavera" and e.id == selected_id:
			_draw_reach(e.pos, int(sim.content.verbs.talavera.radius), true, Color(MARK_BLUE, 0.22))
	if target_mode == "trick" and sim.content.tricks.has(_selected_kind()):
		var aim := _screen_to_tile(get_global_mouse_position())
		var rule: Dictionary = sim.content.tricks[_selected_kind()]
		if int(rule.radius) > 0:
			_draw_reach(aim, int(rule.radius), false, Color(MARK_BLUE, 0.3))

## Rain and blackouts cover the whole board, under the numbers and the orders.
func _draw_sky(visible_board: Rect2) -> void:
	if sim.event_on("se_fue_la_luz"):
		draw_rect(visible_board, Color(0.04, 0.04, 0.16, 0.34))
	elif art_style == "pixel":
		_draw_pixel_rain(visible_board)
	elif sim.event_on("lluvia"):
		draw_rect(visible_board, Color(0.16, 0.24, 0.4, 0.16))
		var fall := 0.0 if reduced_motion else fmod(float(Time.get_ticks_msec()) * 0.35, 90.0)
		var from := (visible_board.position / 90.0).floor() * 90.0
		for row in ceili(visible_board.size.y / 90.0) + 2:
			for column in ceili(visible_board.size.x / 60.0) + 2:
				var drop := from + Vector2(column * 60.0 + posmod(row * 37 + column * 11, 40), (row - 1) * 90.0 + posmod(column * 53, 90) + fall)
				draw_line(drop, drop + Vector2(-5, 16), Color(0.8, 0.9, 1.0, 0.34), 1.3)

## Two sheets of it, the near one longer and faster, and where some of it lands.
func _draw_pixel_rain(visible_board: Rect2) -> void:
	if rain.pour <= 0.0:
		return
	draw_rect(visible_board, Color(0.14, 0.2, 0.42, 0.17 * rain.pour))
	var clock := 0.0 if reduced_motion else pixel_clock
	for sheet in 1 if reduced_effects else 2:
		var cell := Vector2(44, 60) if sheet == 0 else Vector2(34, 50)
		var fall := fmod(clock * (0.42 if sheet == 0 else 0.3), cell.y * 8.0)
		var size := Vector2(1, 9) if sheet == 0 else Vector2(1, 5)
		var tint := Color(0.75, 0.9, 1.0, 0.55 if sheet == 0 else 0.34)
		var first := Vector2i(((visible_board.position - Vector2(0, fall)) / cell).floor())
		for row in ceili(visible_board.size.y / cell.y) + 2:
			for column in ceili(visible_board.size.x / cell.x) + 2:
				var spot := first + Vector2i(column, row)
				var lot := posmod(spot.x * 41 + posmod(spot.y, 8) * 67 + spot.x * posmod(spot.y, 8) * 13, 100)
				if lot >= int(rain.pour * 100.0):
					continue
				var drop := (Vector2(spot) * cell + Vector2(lot * 37 % int(cell.x), lot * 53 % int(cell.y) + fall)).round()
				draw_rect(Rect2(drop, size), tint)
				draw_rect(Rect2(drop + Vector2(-1, size.y), Vector2(1, size.y - 2)), tint)
	if reduced_effects or reduced_motion:
		return
	var turn := int(clock / 90.0)
	for n in int(visible_board.get_area() / 9000.0 * rain.pour):
		var life := turn + n
		var seed := posmod((life / 3) * 7919 + n * 104729, 1000003)
		var at := visible_board.position + Vector2(seed % maxi(1, int(visible_board.size.x)), seed / 7 % maxi(1, int(visible_board.size.y)))
		draw_texture(art.frame("px_fx_splash", "f%d" % (life % 3)), at.round())

func _spot_to_screen(spot: Vector2) -> Vector2:
	return ORIGIN + Vector2((spot.x - spot.y) * TILE_W * 0.5, (spot.x + spot.y) * TILE_H * 0.5)

## The rain keeps the match's time: a paused street doesn't dry.
func _step_rain(delta: float) -> void:
	if sim == null or art_style != "pixel" or choosing_faction:
		rain.clear()
	elif not paused and not hud_ui.restart_scrim.visible:
		rain.step(sim.event_on("lluvia") and sim.result == "", delta)
	var heard: bool = rain.pour > 0.0 and not paused and not hud_ui.sound_mute.button_pressed and hud_ui.sound_volume.value > 0
	if heard:
		rain_voice.volume_db = linear_to_db(maxf(0.001, float(hud_ui.sound_volume.value) / 100.0 * rain.pour)) - 15.0
		if not rain_voice.playing:
			rain_voice.play()
	elif rain_voice.playing:
		rain_voice.stop()

func _draw_puddles(visible_board: Rect2) -> void:
	if rain.wet <= 0.0 or art_style != "pixel":
		return
	for tile: Vector2i in rain_tiles():
		var at := _tile_to_screen(tile)
		if not visible_board.grow(40).has_point(at) or not sim.is_explored(Skirmish.HUMAN, tile) or sim.building_tiles.has(tile):
			continue
		var pool: Dictionary = rain.puddle(tile)
		if not pool.is_empty():
			var id := "px_fx_puddle_%d" % pool.shape
			draw_texture(art.frame(id, rain.puddle_frame(pool.size, tile, pixel_clock, reduced_motion or reduced_effects)), at + pool.off - art.pivot(id), Color.WHITE if sim.is_visible(Skirmish.HUMAN, tile) else Color(0.6, 0.64, 0.74))

## Water stays on the asphalt; gardens drink it.
func rain_tiles() -> Array:
	if rain_board != _board_id():
		rain_board = _board_id()
		rain_ground.clear()
		for y in sim.map_height:
			for x in sim.map_width:
				if sim.is_avenue(Vector2i(x, y)) and not sim._wall(Vector2i(x, y)) and not sim._in_district(Vector2i(x, y)):
					rain_ground.append(Vector2i(x, y))
	return rain_ground

func _draw_umbrella(foot: Vector2, who: int, color: String, alpha := 1.0) -> void:
	var beat: int = rain.umbrella(who, pixel_clock, reduced_motion)
	if beat >= 0:
		var id := "px_fx_umbrella_" + color
		draw_texture(art.frame(id, "f%d" % beat), (foot + Vector2(5, -17) - art.pivot(id)).round(), Color(1, 1, 1, alpha))

func _step_street_life() -> void:
	# Only when it changes: in a browser, saying "go on" to a sound starts it again.
	var hushed: bool = paused or hud_ui.restart_scrim.visible
	if street_voice.stream_paused != hushed:
		street_voice.stream_paused = hushed
	if sim == null or art_style != "pixel" or choosing_faction:
		street_passing.clear()
		street_voice.stop()
		if sim != null and not choosing_faction and sim.result == "":
			_walk_axolotl(_map_event_second())
		return
	var second := float(sim.tick_number) * TICK_SECONDS + accumulator + online_ahead
	if online_ahead > 0.0 and street_sim == _board_id() and second < street_second and street_second - second < 1.0:
		second = street_second
	if street_sim != _board_id():
		street_sim = _board_id()
		street_second = second
		street_life = null
		street_spots.clear()
		street_search = -1
		street_rush = sim.rush_ticks_left() > 0
		visit.clear()
		street_voice.stop()
	var before := street_second
	street_second = second
	street_passing.clear()
	if sim.result != "":
		return
	if street_life == null:
		var post: int = sim._find(Skirmish.HUMAN, "command_post")
		if post == -1:
			return
		var open: Array = []
		for y in sim.map_height:
			for x in sim.map_width:
				if sim.is_avenue(Vector2i(x, y)) and not sim._wall(Vector2i(x, y)) and not sim._in_district(Vector2i(x, y)):
					open.append(Vector2i(x, y))
		street_life = StreetLife.new(Vector2i(sim.map_width, sim.map_height), open, sim.entities[post].pos)
		street_life.busy = sim.source_tiles.keys() + [sim.entities[post].pos, sim.entities[post].pos + Vector2i.ONE]
	var beat := 0 if reduced_motion else int(Time.get_ticks_msec() / 140)
	var heard_at := _center_tile()
	# Rush hour has its own voice: whoever is stuck behind a pesero.
	var rush: bool = sim.rush_ticks_left() > 0
	if rush and not street_rush:
		_street_cry("pesero", sim.entities[sim._find(Skirmish.HUMAN, "command_post")].pos if sim._find(Skirmish.HUMAN, "command_post") != -1 else heard_at)
	street_rush = rush
	for index in StreetLife.DAY.size():
		var who: Dictionary = StreetLife.DAY[index]
		var since: float = second - float(who.at)
		if since < 0.0:
			continue
		if who.has("speed") and not street_life.routes.has(index):
			# They know the block: no way through what stands in the road, if you can see it too.
			for tile: Vector2i in sim.building_tiles:
				if sim.is_visible(Skirmish.HUMAN, tile):
					street_life.roads.erase(tile)
		var said: String = tr(who.cry) if second >= street_life.said_at(index) and second < street_life.said_at(index) + StreetLife.CRY_SECONDS else ""
		if who.has("speed"):
			var truck := street_life.drive(index, since)
			if truck.is_empty():
				continue
			heard_at = Vector2i(truck.tile.round())
			if who.has("with"):
				_influencer(who.id, truck, float(truck.stopped), false, said)
				if truck.has("friend"):
					_influencer(who.with, truck.friend, float(truck.stopped), true, "")
				if street_life.is_said(index, before, second):
					_street_cry(who.sound, heard_at)
				continue
			var way: String = ["e", "se", "s", "sw", "w", "nw", "n", "ne"][truck.way]
			_pass_by("px_prop_truck_%s_%s" % [who.id, way], "", truck.tile, false, "" if truck.has("bell") else said)
			if truck.has("bell"):
				var bell: Dictionary = truck.bell
				var up: bool = bell.way in [5, 6, 7]
				var pose := "%s_%d" % [("back" if up else "walk") if truck.moving else "act", beat]
				_pass_by("px_prop_bellman", pose, bell.tile, bell.way in [3, 4, 5], said)
		elif who.has("stay") and since < float(who.stay):
			var spot := _stand_spot(who.id)
			if spot.x >= 0:
				heard_at = spot
				_pass_by("px_prop_stand_" + str(who.id), "f%d" % beat, Vector2(spot), false, said)
				if not street_passing.is_empty() and street_passing[-1].art == "px_prop_stand_" + str(who.id):
					street_passing[-1].stand = true
		if street_life.is_said(index, before, second):
			_street_cry(who.sound, heard_at)
	_step_map_event(second - before)
	street_passing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
	if not street_passing.is_empty():
		queue_redraw()

## Seconds since this map's own event began, below zero while it is only announced. Far below when there is none about.
func _map_event_second() -> float:
	var rule: Dictionary = sim.content.map.get("happening", {})
	if not sim.events_on or rule.is_empty():
		return -999.0
	var turn := maxi(0, floori(float(sim.city_tick() - int(rule.first) + int(rule.notice)) / float(rule.every)))
	return float(sim.city_tick() - int(rule.first) - turn * int(rule.every)) * TICK_SECONDS + accumulator + online_ahead

func _step_map_event(passed: float) -> void:
	var second := _map_event_second()
	if second < -float(sim.content.map.get("happening", {}).get("notice", 0)) * TICK_SECONDS or second > maxf(MapEvents.LASTS, float(sim.content.map.get("happening", {}).get("ticks", 0)) * TICK_SECONDS) + MapEvents.CREDITS:
		return
	var just := func(moment: float) -> bool: return passed > 0.0 and passed < 1.5 and second >= moment and second - passed < moment
	if sim.content.map.get("happening", {}).get("id") == "axolotl":
		_walk_axolotl(second)
		if just.call(-2.0) or just.call(float(sim.axolotl_walk().size()) * 0.5 * float(sim.content.map.happening.step_ticks) * TICK_SECONDS):
			_street_cry("ajolote", Vector2i(_axolotl_at(second).round()))
		return
	if sim.map_id == "estadio":
		var corner := Vector2(sim._point(sim.content.map.district_min)) + Vector2(-1.0, 0.0)
		for person: Dictionary in MapEvents.players(second, corner):
			if person.who == "":
				_pass_by("px_prop_balon", "f%d" % person.roll, person.tile, false, "")
				if not street_passing.is_empty() and street_passing[-1].art == "px_prop_balon":
					street_passing[-1].foot += Vector2(0, person.up)
					street_passing[-1].person = true
			else:
				var shouts: bool = person.act == "cheer" and person.who == "once" and absf(second - MapEvents.goal_second() - 2.6) < 1.4
				_walk_by(person, tr("Goooal!") if shouts and not street_passing.any(func(other: Dictionary) -> bool: return other.said != "") else "")
		_fans(second)
		if just.call(0.0) or just.call(MapEvents.LASTS):
			_street_cry("silbato", _center_tile())
		if just.call(MapEvents.goal_second() + 0.6):
			_street_cry("gol", _center_tile())
		return
	if sim.map_id == "insurgentes":
		for person: Dictionary in MapEvents.roundabout(second):
			var said := ""
			if person.order == 0 and second > 2.0 and second < 2.0 + StreetLife.CRY_SECONDS:
				said = tr("It's not a phase, mom!")
			elif person.order == 1 and second > 8.5 and second < 8.5 + StreetLife.CRY_SECONDS:
				said = tr("Comb your hair!")
			_walk_by(person, said)
		if just.call(2.0):
			_street_cry("etapa", _center_tile())
		if just.call(8.5):
			_street_cry("peinate", _center_tile())
		if just.call(MapEvents.SONG_AT + 1.0) or just.call(MapEvents.SONG_AT + 14.6):
			_street_cry("tambores", _center_tile())
		return
	if visit.is_empty():
		visit = _plan_visit()
	if visit.bus.is_empty():
		return
	var stop := float(visit.bus.stop)
	var gone := stop * clampf((second + 20.0) / 12.0, 0.0, 1.0) + maxf(0.0, second - MapEvents.LASTS - 1.0) * 2.4
	if gone < visit.bus.tiles.size() - 1:
		var bus := StreetLife._place(visit.bus.tiles, gone)
		_pass_by("px_prop_truck_escuela_" + ["e", "se", "s", "sw", "w", "nw", "n", "ne"][bus.way], "", bus.tile, false, "")
	if second > -12.0 and second < MapEvents.LASTS:
		for tile: Vector2i in visit.cones:
			if sim._unit_at(tile) == -1:
				_pass_by("px_prop_cone", "", Vector2(tile), false, "")
	var ahead := {}
	for person: Dictionary in MapEvents.class_out(second, visit.paths, visit.spots):
		var calling: bool = person.number == 0 and second > MapEvents.BUS_IN + 1.5 and second < MapEvents.BUS_IN + 1.5 + StreetLife.CRY_SECONDS
		var shown := street_passing.size()
		_walk_by(person, tr("Nobody lets go of the rope!") if calling else "")
		if street_passing.size() > shown and person.line:
			# The rope: from one hand to the next, as long as they stay in line.
			if not ahead.is_empty() and person.number == ahead.number + 1 and ahead.tile.distance_to(person.tile) < 1.6:
				street_passing[-1].rope = ahead.tile
			ahead = person
	if just.call(MapEvents.BUS_IN + 1.5):
		_street_cry("maestra", _center_tile())

## The middle of it, in tiles. The paint comes out under its belly, so each row is wet by the time it has passed over.
func _axolotl_at(second: float) -> Vector2:
	var rows: Array = sim.axolotl_walk()
	var first := (Vector2(rows[0][0]) + Vector2(rows[0][1])) * 0.5
	var along := Vector2(rows[1][0] - rows[0][0])
	return first + along * (second / (float(sim.content.map.happening.step_ticks) * TICK_SECONDS) + 0.5)

## Everybody sees it, fog or no fog: it is four tiles long and it is purple.
func _walk_axolotl(second: float) -> void:
	var rows: Array = sim.axolotl_walk()
	if rows.is_empty():
		return
	var gone := second / (float(sim.content.map.happening.step_ticks) * TICK_SECONDS)
	var alpha := clampf(minf(gone + 1.5, rows.size() + 0.5 - gone), 0.0, 1.0)
	if alpha <= 0.0:
		return
	var along: Vector2i = rows[1][0] - rows[0][0]
	var id := "px_prop_ajolote_" + ("se" if along.x + along.y > 0 else "ne")
	var beat := 0 if reduced_motion else posmod(int(gone * 8.0), 8)
	var said := tr("Blub.") if gone > 2.0 and gone < 5.0 or absf(gone - rows.size() * 0.6) < 1.5 else ""
	var tile := _axolotl_at(second)
	street_passing.append({"art": id, "texture": art.frame(id, "f%d" % beat), "tile": tile, "flip": along == Vector2i.DOWN or along == Vector2i.LEFT, "said": said,
		"depth": tile.x + tile.y, "alpha": alpha, "foot": art.pivot(id), "tall": 150.0, "person": true})

func _walk_by(person: Dictionary, said: String) -> void:
	var way: Vector2 = person.heading
	var pose := pixel_actor.pose(person.who, "street", person.act, Vector2(way.x - way.y, (way.x + way.y) * 0.5), 0.0 if reduced_motion else float(person.ms))
	_pass_by(person.who, "", person.tile, pose.flip, said, pose)

## The tunnels fill up while it is announced and are packed until the whistle. Everybody knows, so no fog hides it.
func _fans(second: float) -> void:
	if second < -15.0 or second > MapEvents.LASTS + 3.0:
		return
	for tile: Vector2i in _fan_tiles():
		var pick := posmod(tile.x * 7 + tile.y * 3, 4)
		if second < -12.0 + pick * 3.0 or second > MapEvents.LASTS + pick or sim._unit_at(tile) != -1 or not sim.is_explored(Skirmish.HUMAN, tile):
			continue
		var beat := 0 if reduced_motion else int(Time.get_ticks_msec() / 130) + pick
		var texture: Texture2D = art.frame("px_prop_hinchas_%d" % pick, "f%d" % (beat % 4))
		street_passing.append({"art": "px_prop_hinchas_%d" % pick, "texture": texture, "tile": Vector2(tile), "flip": false, "said": "", "depth": float(tile.x + tile.y),
			"alpha": 1.0 if sim.is_visible(Skirmish.HUMAN, tile) else 0.6, "foot": art.pivot("px_prop_hinchas_%d" % pick), "tall": 40.0, "person": true})

## The gates, and the ones who did not fit behind them.
func _fan_tiles() -> Array:
	var tiles: Array = sim.gates.keys()
	for gate: Vector2i in sim.gates:
		for step: Vector2i in Skirmish.ROUTE_STEPS:
			var outside: Vector2i = gate + step
			if not sim.gates.has(outside) and not sim.pitch.has(outside) and sim._walkable(outside) and outside not in tiles:
				tiles.append(outside)
	return tiles

## Where the bus stops, where each child goes to look at things, and the way there.
func _plan_visit() -> Dictionary:
	var plan := {"bus": {}, "paths": [], "spots": [], "cones": []}
	var low := sim._point(sim.content.map.district_min)
	var high := sim._point(sim.content.map.district_max)
	var middle := Vector2(low + high) * 0.5
	var hub := Vector2i(-1, -1)
	for tile: Vector2i in street_life.roads:
		if tile.y > high.y and (hub.x < 0 or Vector2(tile).distance_squared_to(middle) < Vector2(hub).distance_squared_to(middle)):
			hub = tile
	if hub.x < 0:
		return plan
	plan.bus = street_life.trip(hub)
	if not plan.bus.is_empty():
		# On the straight before the corner, so its side is what one sees.
		plan.bus.stop -= 1
		hub = plan.bus.tiles[plan.bus.stop]
	for corner: Vector2i in [low, Vector2i(high.x, low.y), Vector2i(low.x, high.y), high]:
		if sim._walkable(corner):
			plan.cones.append(corner)
	var free: Array = []
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			if sim._walkable(Vector2i(x, y)) and Vector2i(x, y) not in plan.cones:
				free.append(Vector2i(x, y))
	for number in MapEvents.CHILDREN + 1:
		# Spread out: each one goes to the free tile farthest from those already taken.
		var spot: Vector2i = free[0]
		var room := -1.0
		for tile: Vector2i in free:
			var near := 99.0
			for other: Vector2 in plan.spots:
				near = minf(near, other.distance_to(Vector2(tile)))
			near += MapEvents._chance(tile.x, tile.y) * 0.4
			if near > room:
				room = near
				spot = tile
		var path: Array = sim._route_until(hub, func(tile: Vector2i) -> bool: return tile == spot)
		if path.is_empty():
			continue
		plan.paths.append([hub] + path.slice(0, -1))
		plan.spots.append(Vector2(spot) + Vector2(posmod(number * 5, 7) - 3, posmod(number * 3, 7) - 3) * 0.08)
	return plan

## Her or him. Walking they look where they go; for the pictures they turn to the light, which is you.
func _influencer(id: String, place: Dictionary, stopped: float, friend: bool, said: String) -> void:
	var heading := Vector2.from_angle(float(place.way) * PI / 4.0) * Vector2(1.0, 0.5)
	var act := ["walk", pixel_clock]
	if stopped >= 0.0:
		act = StreetLife.shoot(stopped, friend)
		heading = Vector2(-1.0, 0.5) if friend and act[0] == "pose" else Vector2(0.0, 0.5) if act[0] == "pose" else Vector2(1.0, 0.5)
	if reduced_motion:
		act[1] = 0.0
	var pose := pixel_actor.pose(id, "street", act[0], heading, act[1])
	_pass_by(id, "", place.tile, pose.flip, said, pose)

## Seen only where you have eyes, and it fades at the edge of what you see.
func _pass_by(art_id: String, pose: String, tile: Vector2, flip: bool, said: String, drawn := {}) -> void:
	if sim.building_tiles.has(Vector2i(tile.round())):
		return
	var seen := 0.0
	for near: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		if sim.is_visible(Skirmish.HUMAN, Vector2i((tile + near).round())):
			seen += 0.2
	if sim.moment and tile.distance_to(Vector2(_center_tile())) < 9.0:
		seen = 1.0  # a mission's own crowd shows whole, even behind the station
	if seen < 0.15:
		return
	var texture: Texture2D = drawn.texture if not drawn.is_empty() else art.texture(art_id)
	if pose != "":
		var drawings: Array = art.records[art_id].frames
		var action := pose.get_slice("_", 0)
		var turns: Array = drawings.filter(func(name: String) -> bool: return name.get_slice("_", 0) == action) if "_" in pose else drawings
		texture = art.frame(art_id, turns[int(pose) % turns.size()] if "_" not in pose else turns[int(pose.get_slice("_", 1)) % turns.size()])
	street_passing.append({"art": art_id, "texture": texture, "tile": tile, "flip": flip, "said": said, "depth": tile.x + tile.y, "alpha": clampf(seen * 1.6, 0.0, 1.0),
		"foot": drawn.origin if not drawn.is_empty() else art.pivot(art_id), "tall": 44.0 if not drawn.is_empty() else art.pivot(art_id).y, "person": not drawn.is_empty()})

## A free corner of pavement near home, clear of the counter and of anything you have built.
func _stand_spot(id: String) -> Vector2i:
	if street_spots.has(id):
		return street_spots[id] if sim._walkable(street_spots[id]) else Vector2i(-1, -1)
	if sim.tick_number / 10 == street_search:
		return Vector2i(-1, -1)
	street_search = sim.tick_number / 10
	var best := Vector2i(-1, -1)
	var best_cost := 1 << 20
	var post: Vector2i = street_life.home
	for y in range(maxi(0, post.y - 9), mini(sim.map_height, post.y + 12)):
		for x in range(maxi(0, post.x - 9), mini(sim.map_width, post.x + 12)):
			var tile := Vector2i(x, y)
			if not _terrain_id(tile).contains("sidewalk") or not sim._walkable(tile) or not sim.is_visible(Skirmish.HUMAN, tile) or maxi(absi(x - post.x), absi(y - post.y)) < 3:
				continue
			var crowded := false
			for near in range(-2, 3):
				for far in range(-2, 3):
					var beside := tile + Vector2i(near, far)
					crowded = crowded or absi(near) < 2 and absi(far) < 2 and not sim._walkable(beside) and Rect2i(0, 0, sim.map_width, sim.map_height).has_point(beside)
			if crowded:
				continue
			# About six tiles from home is best: near, and not at your door. Never on top of the taco stand.
			var cost: int = absi(maxi(absi(x - post.x), absi(y - post.y)) - 6) * 2
			for site in _source_sites(Skirmish.HUMAN):
				if not site.source.is_empty() and sim._distance(site.source.pos, tile) < 4:
					cost += 6 if sim._distance(site.source.pos, tile) > 2 else 100
			for lamp in street_lamps:
				cost += 5 if sim._distance(lamp, tile) < 5 else 0
			if cost < mini(best_cost, 100):
				best = tile
				best_cost = cost
	if best.x >= 0:
		street_spots[id] = best
	return best

func _street_cry(sound: String, from: Vector2i) -> void:
	if hud_ui.sound_mute.button_pressed or hud_ui.sound_volume.value <= 0:
		return
	var view := get_viewport_rect().size
	var far: float = Vector2(_screen_to_tile(view * 0.5) - from).length()
	street_voice.stream = load("res://assets/audio/street/%s.mp3" % sound)
	# Behind the game's own sounds, and quieter from the other side of town.
	street_voice.volume_db = linear_to_db(maxf(0.001, float(hud_ui.sound_volume.value) / 100.0)) - 7.0 - minf(12.0, maxf(0.0, far - 8.0) * 0.6)
	street_voice.play()

func _draw_passing(passing: Dictionary) -> void:
	var foot := _spot_to_screen(passing.tile)
	foot = (foot * board_zoom).round() / board_zoom
	if passing.has("rope"):
		var hand := _spot_to_screen(passing.rope) + Vector2(0, -8)
		var sag := (foot + Vector2(0, -8) + hand) * 0.5 + Vector2(0, 3)
		draw_polyline(PackedVector2Array([foot + Vector2(0, -8), sag, hand]), Color("deb77a"), 1.0)
	if passing.flip:
		draw_set_transform(BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset() + Vector2(foot.x * 2.0 * board_zoom, 0), 0.0, Vector2(-board_zoom, board_zoom))
	draw_texture(passing.texture, foot - passing.foot, Color(1, 1, 1, passing.alpha))
	if passing.flip:
		draw_set_transform(BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset(), 0.0, Vector2.ONE * board_zoom)
	if passing.person or passing.art == "px_prop_bellman":
		_draw_umbrella(foot, str(passing.art).length(), "gold" if passing.art == "px_prop_bellman" else "pink", passing.alpha)

## On the far corner of a crossing, where it never stands in front of anyone.
func _draw_lamp_post(tile: Vector2i) -> void:
	draw_texture(art.texture("px_prop_lamp"), _tile_to_screen(tile) + Vector2(0, -15) - art.pivot("px_prop_lamp"), _scenery_tint(tile))

func _draw_lot(lot: Dictionary) -> void:
	var corner := _lot_ground(lot) - art.pivot(LOT_ART)
	if lot.pos == selected_source_tile:
		_draw_sprite_outline(LOT_ART, Rect2(corner, art.texture(LOT_ART).get_size()), MARK_BLUE)
	if lot.claim > 0:
		# How far the block has gone up, in the color of whoever is doing it.
		var bar := _lot_ground(lot) + Vector2(-20, -art.pivot(LOT_ART).y - 8)
		draw_rect(Rect2(bar, Vector2(40, 6)), Color("242a2b"))
		draw_rect(Rect2(bar, Vector2(40.0 * float(lot.claim) / float(sim.content.city.value_ticks), 6)), _team_tint(lot.claim_side))
	draw_texture(art.texture(LOT_ART), corner, Color.WHITE if sim.is_visible(Skirmish.HUMAN, lot.pos) else Color(0.6, 0.64, 0.74))

func _draw_rally() -> void:
	if not sim.entities.has(selected_id) or sim.entities[selected_id].side != Skirmish.HUMAN or sim.entities[selected_id].rally == Skirmish.NO_TILE:
		return
	var door := _tile_to_screen(sim.entities[selected_id].pos) + Vector2(0, 24)
	var spot := _tile_to_screen(sim.entities[selected_id].rally)
	draw_dashed_line(door, spot, Color(MARK_BLUE, 0.7), 2.0, 7.0)
	_draw_ground_mark(spot, 15.0, MARK_BLUE, 0.35)
	draw_line(spot, spot + Vector2(0, -30), Color("2a2320"), 2.0)
	draw_colored_polygon(PackedVector2Array([spot + Vector2(1, -30), spot + Vector2(17, -25), spot + Vector2(1, -19)]), _team_tint(Skirmish.HUMAN))

func _draw_bark() -> void:
	if bark.is_empty() or str(bark.text).is_empty():
		return
	var speaker: Dictionary = sim.entities.get(int(bark.id), {})
	if not speaker.is_empty():
		bark.tile = speaker.pos
	elif int(bark.id) != -1:
		return
	_draw_bubble(bark.text, _tile_to_screen(bark.tile) + Vector2(0, -44), clampf(float(bark.seconds) * 3.0, 0.0, 1.0))

func _draw_bubble(text: String, over: Vector2, fade: float) -> void:
	# Drawn in screen pixels, so the line stays readable at any zoom.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	var font_size := roundi(15.0 * ui_scale)
	var view := get_viewport_rect().size
	var width := minf(260.0 * ui_scale, view.x - 24.0)
	var words := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
	var box := Vector2(words.x + 20.0, words.y + 12.0)
	var foot := _board_to_screen(over)
	var at := Vector2(clampf(foot.x - box.x * 0.5, 8.0, maxf(8.0, view.x - box.x - 8.0)), foot.y - box.y - 8.0)
	# Not under the top bar and the goal, as long as the speaker is on screen.
	if foot.y > 0.0:
		at.y = maxf(at.y, 78.0 * ui_scale)
	var paper := Color("fff3dc", 0.96 * fade)
	draw_style_box(HudSkin.bubble(paper), Rect2(at, box))
	var tail := clampf(foot.x, at.x + 12.0, at.x + box.x - 12.0)
	draw_colored_polygon(PackedVector2Array([Vector2(tail - 6, at.y + box.y - 1), Vector2(tail + 6, at.y + box.y - 1), Vector2(tail, at.y + box.y + 8)]), paper)
	draw_multiline_string(font, at + Vector2(10.0, 6.0 + font.get_ascent(font_size)), text, HORIZONTAL_ALIGNMENT_CENTER, box.x - 20.0, font_size, -1, Color("231a3d", fade))

func _building_covers() -> Array[Dictionary]:
	var covers: Array[Dictionary] = []
	for e in sim.entities.values():
		if e.kind not in sim.content.buildings or e.hp <= 0:
			continue
		if sim._is_enemy(Skirmish.HUMAN, e.side) and not sim.is_entity_visible(Skirmish.HUMAN, e):
			continue
		var art_id := _actor_art_id(e)
		var corner := _actor_ground(e) - art.pivot(art_id)
		covers.append({"art": art_id, "corner": corner, "rect": Rect2(corner, art.texture(art_id).get_size()), "depth": _draw_depth(e)})
	for lot in sim.lots:
		if lot.building == -1 and sim.is_explored(Skirmish.HUMAN, lot.pos):
			var lot_corner := _lot_ground(lot) - art.pivot(LOT_ART)
			covers.append({"art": LOT_ART, "corner": lot_corner, "rect": Rect2(lot_corner, art.texture(LOT_ART).get_size()), "depth": lot.pos.x + lot.pos.y + 1})
	covers.append_array(scenery)
	for passing in street_passing:
		if passing.person:
			continue  # Nobody hides behind an influencer.
		var foot: Vector2 = _spot_to_screen(passing.tile) - passing.foot
		covers.append({"art": passing.art, "corner": foot, "rect": Rect2(foot, passing.texture.get_size()), "depth": passing.depth})
	return covers

## What the map itself puts on its closed tiles: houses, landmarks, trees. View only; the rules know them as walls.
func _read_scenery() -> void:
	if scenery_sim == _board_id():
		return
	scenery_sim = _board_id()
	scenery.clear()
	halves.clear()
	for half: Array in sim.content.map.get("halves", []):
		halves[Vector2i(int(half[0]), int(half[1]))] = int(half[2])
	for thing: Array in sim.content.map.get("scenery", []):
		var kind: String = thing[0]
		var tile := Vector2i(int(thing[1]), int(thing[2]))
		var id := "px_prop_" + kind
		if art.records[id].has("pieces"):
			for piece: String in art.records[id].frames:
				var spot := tile + Vector2i(int(piece.get_slice("_", 0)), int(piece.get_slice("_", 1)))
				var part := "%s/%s" % [id, piece]
				var from := _tile_to_screen(spot) - art.pivot(part)
				scenery.append({"art": part, "tile": spot, "corner": from, "rect": Rect2(from, art.texture(part).get_size()), "depth": spot.x + spot.y})
			continue
		var foot := _tile_to_screen(tile)
		if HOUSES.any(func(name: String) -> bool: return kind.begins_with(name)):
			foot += Vector2(0, 36)
		elif kind in ["station", "cibeles"]:
			foot += Vector2(0, 12)  # the middle of its four tiles
		var corner := foot - art.pivot(id)
		scenery.append({"art": id, "tile": tile, "corner": corner, "rect": Rect2(corner, art.texture(id).get_size()), "depth": tile.x + tile.y + (0 if kind in ["tree", "jacaranda", "statue", "roca", "columna", "leon", "estela", "ahuehuete", "lancha_0", "lancha_1", "lancha_2", "ahuejote", "lirio_0", "lirio_1", "trajinera_0", "trajinera_1", "trajinera_2"] else 1)})
	scenery.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth or a.depth == b.depth and a.tile.x < b.tile.x)

func _draw_scenery(thing: Dictionary) -> void:
	var seen := Color.WHITE if _fog_lit(thing.tile, sim.is_visible) else Color(0.6, 0.63, 0.7) if _fog_lit(thing.tile, sim.is_explored) else Color(0.2, 0.23, 0.32)
	if thing.art.begins_with("px_prop_stadium/"):
		var crowd := MapEvents.stand_state(Vector2(thing.tile) + Vector2(0.5, 0.5) - Vector2(_center_tile()), _map_event_second(), reduced_motion)
		if crowd >= 0:
			var full: String = "px_prop_stadium_%d/%s" % [crowd, thing.art.get_slice("/", 1)]
			draw_texture(art.texture(full), _tile_to_screen(thing.tile) - art.pivot(full), seen)
			return
	draw_texture(art.texture(thing.art), thing.corner, seen)

func _is_covered(e: Dictionary, art_id: String, rect: Rect2, covers: Array[Dictionary]) -> bool:
	# Sample the sprite: is enough of it behind buildings drawn in front of it?
	var depth := _draw_depth(e)
	var in_front: Array[Dictionary] = []
	for cover in covers:
		if cover.depth > depth and cover.rect.intersects(rect):
			in_front.append(cover)
	if in_front.is_empty():
		return false
	var flip: bool = unit_facing.get(int(e.id), 1) < 0
	var ground_x := _actor_ground(e).x
	var total := 0
	var covered := 0
	for row in range(1, 8):
		for column in range(1, 6):
			var share := Vector2(column / 6.0, row / 8.0)
			if not art.hit_test(art_id, share * art.texture(art_id).get_size(), 0):
				continue
			total += 1
			var point := rect.position + share * rect.size
			if flip:
				point.x = 2.0 * ground_x - point.x
			for cover in in_front:
				if cover.rect.has_point(point) and art.hit_test(cover.art, point - cover.corner, 0):
					covered += 1
					break
	return total > 0 and float(covered) / total >= HIDDEN_SHARE

func _draw_hidden_units() -> void:
	var view_origin := BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset()
	for unit in hidden_units:
		if unit.flip:
			hidden_layer.draw_set_transform(view_origin + Vector2(unit.x * 2.0 * board_zoom, 0), 0.0, Vector2(-board_zoom, board_zoom))
		else:
			hidden_layer.draw_set_transform(view_origin, 0.0, Vector2.ONE * board_zoom)
		hidden_layer.draw_texture_rect(unit.texture, unit.rect, false, unit.tint)

func _diamond(center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(0, -TILE_H * 0.5), center + Vector2(TILE_W * 0.5, 0),
		center + Vector2(0, TILE_H * 0.5), center + Vector2(-TILE_W * 0.5, 0)])

func _update_unit_facing() -> void:
	var present := {}
	for id in sim.entities:
		var e: Dictionary = sim.entities[id]
		if e.kind not in sim.content.units:
			continue
		present[id] = true
		if prior_unit_positions.has(id):
			var delta: Vector2i = e.pos - prior_unit_positions[id]
			if delta != Vector2i.ZERO:
				_start_glide(e, prior_unit_positions[id])
				unit_facing[id] = 1 if delta.x - delta.y >= 0 else -1
				unit_heading[id] = Vector2(delta.x - delta.y, (delta.x + delta.y) * 0.5).normalized()
			elif e.job == "attack" and sim.entities.has(e.target_id):
				var target_delta: Vector2i = sim.entities[e.target_id].pos - e.pos
				if target_delta.x != target_delta.y:
					unit_facing[id] = 1 if target_delta.x - target_delta.y > 0 else -1
				unit_heading[id] = Vector2(target_delta.x - target_delta.y, (target_delta.x + target_delta.y) * 0.5).normalized()
		prior_unit_positions[id] = e.pos
	for id in prior_unit_positions.keys():
		if not present.has(id):
			prior_unit_positions.erase(id)
			unit_facing.erase(id)
			unit_heading.erase(id)

func _wet(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < sim.map_width and tile.y < sim.map_height and sim.ground[tile.y][tile.x] == "w"

func _terrain_id(tile: Vector2i) -> String:
	var kind := "grass"
	if not sim.ground.is_empty():
		kind = {"a": "asphalt", "r": "asphalt", "s": "sidewalk", "m": "sidewalk", "p": "plaza", "v": "field", "t": "track", "w": "water", "b": "bridge", "c": "chinampa"}.get(sim.ground[tile.y][tile.x], "grass")
		if kind == "bridge":
			# The planks lie across the way over: water on either side says which way that is.
			return "%sterrain_bridge_%d" % ["" if art_style == "pixel" else "px_", 1 if _wet(tile + Vector2i.LEFT) or _wet(tile + Vector2i.RIGHT) else 0]
		if kind in ["field", "track", "water", "chinampa"]:
			return "%sterrain_%s_%d" % ["" if art_style == "pixel" else "px_", kind, posmod(tile.x * 13 + tile.y * 7, 4)]
	elif sim._in_district(tile):
		kind = "plaza"
	elif sim.map_id in ["la_roma_medium", "la_roma_large"]:
		var block_size := 16 if sim.map_id == "la_roma_medium" else 24
		var avenue_x := posmod(tile.x - 16, block_size)
		var avenue_y := posmod(tile.y - 16, block_size)
		if sim._wall(tile) or sim.is_avenue(tile):
			kind = "asphalt"
		elif avenue_x in [2, block_size - 1] or avenue_y in [2, block_size - 1]:
			kind = "sidewalk"
	elif sim._wall(tile) or sim.is_avenue(tile):
		kind = "asphalt"
	elif sim.is_avenue_edge(tile):
		kind = "sidewalk"
	var prefix := "terrain_cdmx_" if sim.map_id == "la_roma" else "terrain_"
	return "%s%s_%d" % [prefix, kind, 0 if sim.ground.is_empty() and sim.map_id in RulesContent.EXPANSION_MAP_IDS else posmod(tile.x * 13 + tile.y * 7, 4)]

func _faction_color(side: int) -> String:
	return "blue" if sim._team(side) == 0 else "red"

func _district_color() -> Color:
	match sim.district_state:
		"human_hold": return Color("398ac0") if _faction_color(Skirmish.HUMAN) == "blue" else Color("bf5f51")
		"computer_hold": return Color("398ac0") if _faction_color(Skirmish.COMPUTER) == "blue" else Color("bf5f51")
		"contested": return Color("b086d0")
		"match_day": return Color("eba22b")
		"draining": return Color("9aa7b5")
	return Color("e2c87e")

func _draw_sprite_outline(art_id: String, rect: Rect2, color: Color) -> void:
	_draw_texture_outline(art.texture(art_id), rect, color)

func _draw_texture_outline(texture: Texture2D, rect: Rect2, color: Color) -> void:
	for offset in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		draw_texture_rect(texture, Rect2(rect.position + offset, rect.size), false, color)

func _draw_source(site: Dictionary, visible_board: Rect2) -> void:
	var resource_id: String = site.id
	var source: Dictionary = site.source
	var ground := _tile_to_screen(source.pos)
	if not visible_board.grow(48).has_point(ground):
		return
	var visible := sim.is_visible(Skirmish.HUMAN, source.pos)
	var amount := int(source.get("amount", 0))
	var capacity := int(sim.content.resources[resource_id].amount)
	var state := 2 if amount >= capacity / 2 else 1 if amount > 0 else 0
	var art_id := "prop_cdmx_food_field" if site.get("field", false) else "prop_site_" + resource_id
	var art_rect := Rect2(ground - art.pivot(art_id), art.texture(art_id).get_size())
	var resource_tint: Color = RESOURCE_COLORS[resource_id]
	if visible:
		_draw_resource_backplate(ground, resource_id, Color(resource_tint, 0.32))
	if (resource_id == hovered_source_id or source.pos == selected_source_tile):
		_draw_sprite_outline(art_id, art_rect, MARK_BLUE)
	draw_texture(art.texture(art_id), art_rect.position, Color.WHITE if visible and state == 2 else resource_tint.darkened(0.2) if visible and state == 1 else Color(0.43, 0.47, 0.5, 0.8) if visible else Color(0.52, 0.57, 0.68, 0.9))
	if art_style == "pixel" and resource_id in Rain.TARPED and not site.get("field", false):
		var tarp: int = rain.tarp(source.pos, pixel_clock, reduced_motion)
		if tarp >= 0:
			draw_texture(art.frame("px_fx_lona", "f%d" % tarp), ground - art.pivot("px_fx_lona"), Color.WHITE if visible else Color(0.52, 0.57, 0.68, 0.9))
	if visible:
		var gauge := Rect2(ground + Vector2(-14, -art.pivot(art_id).y - 5.0), Vector2(28, 5))
		draw_rect(gauge, Color("17212a"))
		if amount > 0:
			draw_rect(Rect2(gauge.position, Vector2(gauge.size.x * clampf(float(amount) / maxi(1, capacity), 0, 1), gauge.size.y)), resource_tint)
		else:
			draw_line(gauge.position, gauge.end, Color("a3a9ae"), 1.5)

func _draw_resource_backplate(ground: Vector2, id: String, tint: Color) -> void:
	var center := ground + Vector2(0, -5)
	match id:
		"comida": draw_circle(center, 17, tint)
		"materiales": draw_rect(Rect2(center - Vector2(15, 11), Vector2(30, 22)), tint)
		"varos": draw_colored_polygon(PackedVector2Array([center + Vector2(0, -18), center + Vector2(18, 0), center + Vector2(0, 18), center + Vector2(-18, 0)]), tint)
		"terrenos": draw_colored_polygon(PackedVector2Array([center + Vector2(0, -19), center + Vector2(18, 14), center + Vector2(-18, 14)]), tint)

func _draw_city_edge(visible_board: Rect2, front: bool) -> void:
	# The match is one piece of a bigger city. Blocks behind the map stand right
	# at its edge; in front, streets come first so rooftops never hide play.
	var bounds := Rect2i(0, 0, sim.map_width, sim.map_height)
	var corners := [_board_to_tile(visible_board.position), _board_to_tile(Vector2(visible_board.end.x, visible_board.position.y)),
		_board_to_tile(Vector2(visible_board.position.x, visible_board.end.y + 130.0)), _board_to_tile(visible_board.end + Vector2(0, 130))]
	var low := Vector2i(-EDGE_TILES, -EDGE_TILES)
	var high := bounds.size + Vector2i(EDGE_TILES, EDGE_TILES)
	for axis in 2:
		var values := corners.map(func(tile: Vector2i) -> int: return tile[axis])
		low[axis] = maxi(low[axis], int(values.min()) - 1)
		high[axis] = mini(high[axis], int(values.max()) + 2)
	var blocks: Array[Vector3i] = []
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			var tile := Vector2i(x, y)
			if bounds.has_point(tile):
				continue
			var in_front := x >= bounds.size.x or y >= bounds.size.y
			if in_front != front:
				continue
			var center := _tile_to_screen(tile)
			var depth := maxi(maxi(-x, x - bounds.size.x + 1), maxi(-y, y - bounds.size.y + 1))
			var fade := clampf(1.0 - float(depth - 1) / float(EDGE_TILES - 1), 0.0, 1.0)
			var street := posmod(x, 4) == 0 or posmod(y, 4) == 0
			if visible_board.grow(30).has_point(center):
				terrain_layer.draw_texture(art.texture("terrain_asphalt_0" if street else "terrain_sidewalk_0"), center - (art.pivot("terrain_asphalt_0") if art_style == "pixel" else Vector2(24, 12)), Color(0.34, 0.38, 0.48, fade))
			if posmod(x, 4) == 1 and posmod(y, 4) == 1 and depth >= (8 if front else 2):
				blocks.append(Vector3i(x, y, depth))
	blocks.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.x + a.y < b.x + b.y if a.x + a.y != b.x + b.y else a.x < b.x)
	for block in blocks:
		var id: String = "prop_block_" + CITY_BLOCKS[posmod(block.x * 7 + block.y * 13 + block.x * block.y, CITY_BLOCKS.size())]
		var foot := _tile_to_screen(Vector2i(block.x + 1, block.y + 1)) + Vector2(0, 24 if art_style == "pixel" else 12)
		if visible_board.grow(130).has_point(foot):
			var fade := clampf(1.15 - float(block.z) / float(EDGE_TILES), 0.0, 1.0)
			var block_at := foot - art.pivot(id) if art.is_redrawn(id) else foot - Vector2(48, 123)
			# Pixel blocks sit close together, so they sink into the night instead of turning see-through.
			var night := lerpf(0.4, 1.0, fade)
			terrain_layer.draw_texture(art.texture(id), block_at, Color(0.5 * night, 0.54 * night, 0.66 * night) if art_style == "pixel" else Color(0.5, 0.54, 0.66, fade))

func _scenery_tint(tile: Vector2i) -> Color:
	return Color.WHITE if sim.is_visible(Skirmish.HUMAN, tile) else Color(0.6, 0.63, 0.7) if sim.is_explored(Skirmish.HUMAN, tile) else Color(0.2, 0.23, 0.32)

func _board_to_tile(point: Vector2) -> Vector2i:
	var dx := (point.x - ORIGIN.x) / (TILE_W * 0.5)
	var dy := (point.y - ORIGIN.y) / (TILE_H * 0.5)
	return Vector2i(roundi((dx + dy) * 0.5), roundi((dy - dx) * 0.5))

func _refresh_ground(view_origin: Vector2) -> void:
	# Terrain never changes during a match, so it is drawn once per region and
	# then only moved with the camera. Fog is a single small texture.
	for ground_layer: Node2D in [terrain_layer, fog_layer, traffic_layer]:
		ground_layer.position = view_origin
		ground_layer.scale = Vector2.ONE * board_zoom
	_update_daylight(view_origin)
	var bounds := _view_tile_bounds()
	if terrain_sim != _board_id() or not terrain_region.encloses(bounds):
		terrain_sim = _board_id()
		terrain_region = bounds.grow(TERRAIN_MARGIN)
		terrain_layer.queue_redraw()
	# The fog follows every second step of the match; moving the camera still updates it at once.
	var key := "%d:%d:%s" % [_board_id(), sim.tick_number / 2, bounds]
	if key != fog_key:
		fog_key = key
		_update_fog(bounds)
		fog_layer.queue_redraw()
	# The jam only changes with what you can see: once a second is plenty.
	var jam := "%d:%d:%s" % [_board_id(), sim.tick_number / 10, bounds] if sim.rush_ticks_left() > 0 or sim.march_ticks_left() > 0 or not sim.plantones.is_empty() or sim.event_on("obra_eterna") or sim.gates_shut() or sim.event_on("school_visit") or sim.event_on("emos_punks") or sim.city_event().get("id") == "axolotl" else ""
	if jam != traffic_key:
		traffic_key = jam
		traffic_layer.queue_redraw()

## The hour, and where the lamps are. Only what you can see gives light: a glow in the dark would give away the rival.
func _update_daylight(view_origin: Vector2) -> void:
	_read_scenery()
	if art_style != "pixel":
		return
	if lamps_sim != _board_id():
		lamps_sim = _board_id()
		lamps_key = ""
		street_lamps.clear()
		for y in sim.map_height:
			for x in sim.map_width:
				var tile := Vector2i(x, y)
				if _lamp_corner(tile) and not sim._wall(tile) and not street_lamps.any(func(near: Vector2i) -> bool: return maxi(absi(near.x - x), absi(near.y - y)) < (3 if sim.ground.is_empty() else 4)):
					street_lamps.append(tile)
	var hour := Daylight.at((float(sim.tick_number) + accumulator / TICK_SECONDS) * TICK_SECONDS)
	var turn := "%d:%d" % [lamps_sim, sim.tick_number / 5]
	if hour.dark > 0.0 and turn != lamps_turn:
		lamps_turn = turn
		var spots: Array = street_lamps.map(func(tile: Vector2i) -> Vector3: return Vector3(tile.x - 0.4, tile.y - 0.4, 2.6))
		for station: Vector2i in sim.metro_stations:
			spots.append(Vector3(station.x, station.y, 1.8))
		for passing in street_passing:
			if passing.has("stand"):
				# The bulb hangs over the counter, so its light falls a little up the street.
				spots.append(Vector3(passing.tile.x - 0.8, passing.tile.y - 0.8, 3.0))
		# Cibeles is lit for everyone, and tacos are a night business.
		spots.append(Vector3(_center_tile().x, _center_tile().y, 3.6))
		for side in sim._sides():
			for site in _source_sites(side):
				if site.id == "comida" and not site.has("field") and not site.source.is_empty() and _knows_source(site.source.pos):
					spots.append(Vector3(site.source.pos.x, site.source.pos.y, 2.2))
		for id in _sorted_entity_ids():
			var e: Dictionary = sim.entities[id]
			if e.hp > 0 and e.kind in sim.content.buildings and e.complete and (sim._team(e.side) == 0 or sim.is_entity_visible(Skirmish.HUMAN, e)):
				spots.append(Vector3(e.pos.x + 1.0, e.pos.y + 1.0, 2.6))
		var key := str(spots)
		if key != lamps_key:
			lamps_key = key
			lamps_texture = ImageTexture.create_from_image(Daylight.light_map(Vector2i(sim.map_width, sim.map_height), spots))
			crisp_pixel.set_shader_parameter("lamps", lamps_texture)
	var light := {"sun": hour.sun, "shade": hour.shade, "haze": hour.haze, "dark": hour.dark, "power": 0.0 if sim.event_on("se_fue_la_luz") else 1.0,
		"view_size": get_viewport_rect().size, "view_origin": view_origin, "zoom": board_zoom, "board_origin": ORIGIN,
		"lamp_low": Vector2.ONE * -Daylight.MARGIN, "lamp_size": Vector2(sim.map_width, sim.map_height) + Vector2.ONE * Daylight.MARGIN * 2.0}
	for what: String in light:
		if light_now.get(what) != light[what]:
			crisp_pixel.set_shader_parameter(what, light[what])
	light_now = light

func _view_tile_bounds() -> Rect2i:
	var view := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for corner in [view.position, Vector2(view.end.x, 0), Vector2(0, view.end.y), view.end]:
		var tile := _screen_to_tile(corner)
		low = low.min(tile)
		high = high.max(tile)
	return Rect2i(low, high - low + Vector2i.ONE)

func _update_fog(bounds: Rect2i) -> void:
	# What is on screen updates every tick. The rest only shows on the minimap,
	# so it refreshes a fifth at a time.
	var whole := Rect2i(0, 0, sim.map_width, sim.map_height)
	if fog_image == null or fog_sim != _board_id() or fog_image.get_size() != whole.size:
		fog_sim = _board_id()
		fog_image = Image.create_empty(whole.size.x, whole.size.y, false, Image.FORMAT_RGBA8)
		_paint_fog(whole)
		fog_texture = ImageTexture.create_from_image(fog_image)
		hud_ui.minimap.fog_texture = fog_texture
	else:
		_paint_fog(bounds.grow(1).intersection(whole))
		var band := ceili(float(whole.size.y) / 5.0)
		fog_band = posmod(fog_band + 1, 5)
		if absi(sim.tick_number - fog_tick) > 10:
			_paint_fog(whole)  # a replay turned a page
		else:
			_paint_fog(Rect2i(0, fog_band * band, whole.size.x, band).intersection(whole))
		fog_texture.update(fog_image)
	fog_tick = sim.tick_number
	hud_ui.minimap.queue_redraw()

func _paint_fog(area: Rect2i) -> void:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var tile := Vector2i(x, y)
			fog_image.set_pixel(x, y, Color(FOG_EXPLORED, 0.0) if _fog_lit(tile, sim.is_visible) else FOG_EXPLORED if _fog_lit(tile, sim.is_explored) else FOG_UNSEEN)

## Sight stops at walls, so the inside of a closed block never lights by the rules. For the picture only,
## a wall takes the light of the ground beside it.
func _fog_lit(tile: Vector2i, seen: Callable) -> bool:
	if seen.call(Skirmish.HUMAN, tile):
		return true
	if not sim._wall(tile):
		return false
	for reach in [1, 2, 3]:
		for way in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if seen.call(Skirmish.HUMAN, tile + way * reach):
				return true
	return false

func _draw_fog() -> void:
	if fog_texture == null:
		return
	var last := Vector2i(sim.map_width - 1, sim.map_height - 1)
	fog_layer.draw_polygon(PackedVector2Array([_tile_to_screen(Vector2i.ZERO) + Vector2(0, -12), _tile_to_screen(Vector2i(last.x, 0)) + Vector2(24, 0),
		_tile_to_screen(last) + Vector2(0, 12), _tile_to_screen(Vector2i(0, last.y)) + Vector2(-24, 0)]), PackedColorArray([Color.WHITE]),
		PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]), fog_texture)

func _draw_terrain() -> void:
	var view := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var margin := float(TERRAIN_MARGIN) * TILE_W * 0.5
	var area := Rect2(_screen_to_board(view.position), view.size / board_zoom).grow(margin)
	_draw_city_edge(area, false)
	_read_scenery()
	var tiles := terrain_region.intersection(Rect2i(0, 0, sim.map_width, sim.map_height))
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			var tile := Vector2i(x, y)
			var center := _tile_to_screen(tile)
			if not area.has_point(center):
				continue
			if art_style == "pixel":
				var ground_id := _terrain_id(tile)
				terrain_layer.draw_texture(art.texture(ground_id), center - art.pivot(ground_id))
			else:
				terrain_layer.draw_texture(art.texture(_terrain_id(tile)), center - Vector2(24, 12))
			if art_style == "pixel":
				continue
			if halves.has(tile):
				var rim := _diamond(center)  # top, right, bottom, left
				var corner: int = [2, 3, 0, 1][halves[tile]]
				terrain_layer.draw_colored_polygon(PackedVector2Array([rim[posmod(corner - 1, 4)], rim[corner], rim[(corner + 1) % 4]]), Color("484868"))
			if sim.elevated_tiles.has(tile):
				terrain_layer.draw_colored_polygon(_diamond(center), Color(0.9, 0.79, 0.42, 0.25))
			if sim._wall(tile) and scenery.is_empty():
				terrain_layer.draw_texture(art.texture("prop_barricade"), center - art.pivot("prop_barricade"))
	if art_style == "pixel":
		_draw_pixel_streets(area, tiles)
	_draw_city_edge(area, true)

## Kerbs, gutters, lane marks and crossings, read from the map itself: what makes a grid look like a street.
func _draw_pixel_streets(area: Rect2, tiles: Rect2i) -> void:
	var sides := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
	var bounds := Rect2i(0, 0, sim.map_width, sim.map_height)
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			var tile := Vector2i(x, y)
			var center := _tile_to_screen(tile)
			if not area.has_point(center):
				continue
			var kind := _terrain_id(tile)
			for edge: Array in [["field", "line"], ["water", "shore"]]:
				if kind.contains(edge[0]):
					for side in 4:
						if not bounds.has_point(tile + sides[side]) or not _terrain_id(tile + sides[side]).contains(edge[0]):
							var paint := "px_terrain_%s_%d" % [edge[1], side]
							terrain_layer.draw_texture(art.texture(paint), center - art.pivot(paint))
			if kind.contains("bridge"):
				for side in 4:
					if _wet(tile + sides[side]):
						var rope := "px_terrain_rail_%d" % side
						terrain_layer.draw_texture(art.texture(rope), center - art.pivot(rope))
			var road := kind.contains("asphalt")
			var open: Array = sides.map(func(way: Vector2i) -> bool: return not bounds.has_point(tile + way) or _terrain_id(tile + way).contains("asphalt"))
			# An avenue that cuts across the grid takes half of the tile in its notch.
			var half: int = halves.get(tile, -1)
			if half != -1:
				var wedge := "px_terrain_half_%d" % half
				terrain_layer.draw_texture(art.texture(wedge), center - art.pivot(wedge))
			for side in 4:
				var next: int = halves.get(tile + sides[side], -1)
				if half in [side, (side + 3) % 4] and half != -1 or next != -1 and next in [(side + 2) % 4, (side + 1) % 4]:
					continue
				if road != bool(open[side]):
					var edge := "px_terrain_%s_%d" % ["gutter" if road else "curb", side]
					terrain_layer.draw_texture(art.texture(edge), center - art.pivot(edge))
			if road and not sim._wall(tile):
				for axis in 2:
					# A street one tile wide that runs along this axis.
					if open[axis] and open[axis + 2] and not open[1 - axis] and not open[3 - axis]:
						var ahead: Vector2i = sides[axis]
						var crossing: bool = _is_crossing(tile + ahead) or _is_crossing(tile - ahead)
						var paint := "px_terrain_%s_%d" % ["zebra" if crossing else "lane", axis]
						terrain_layer.draw_texture(art.texture(paint), center - art.pivot(paint))
			if sim.elevated_tiles.has(tile):
				terrain_layer.draw_colored_polygon(_diamond(center), Color(0.9, 0.79, 0.42, 0.25))
			if sim._wall(tile) and scenery.is_empty():
				terrain_layer.draw_texture(art.texture("prop_barricade"), center - art.pivot("prop_barricade"))
	if GROUND_PAINT.has(sim.map_id):
		var painted: Array = GROUND_PAINT[sim.map_id]
		var middle := (_tile_to_screen(painted[1]) + _tile_to_screen(painted[1] + painted[2] - Vector2i.ONE)) * 0.5
		terrain_layer.draw_texture(art.texture(painted[0]), middle - art.pivot(painted[0]))

## Lamps stand at crossings. Where the map has real sidewalks, on the corner and not in the traffic.
func _lamp_corner(tile: Vector2i) -> bool:
	if sim.ground.is_empty():
		return _is_crossing(tile)
	if sim.ground[tile.y][tile.x] != "s" or halves.has(tile) or sim.source_tiles.has(tile):
		return false
	var bounds := Rect2i(0, 0, sim.map_width, sim.map_height)
	for way: Vector2i in [Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if [tile + way, tile + Vector2i(way.x, 0), tile + Vector2i(0, way.y)].all(func(near: Vector2i) -> bool: return bounds.has_point(near) and sim.ground[near.y][near.x] in "ar"):
			return true
	return false

func _is_crossing(tile: Vector2i) -> bool:
	if not Rect2i(0, 0, sim.map_width, sim.map_height).has_point(tile) or not _terrain_id(tile).contains("asphalt"):
		return false
	var along := 0
	for pair in [[Vector2i.RIGHT, Vector2i.LEFT], [Vector2i.DOWN, Vector2i.UP]]:
		if pair.any(func(way: Vector2i) -> bool: return Rect2i(0, 0, sim.map_width, sim.map_height).has_point(tile + way) and _terrain_id(tile + way).contains("asphalt")):
			along += 1
	return along == 2

func _draw() -> void:
	_read_scenery()
	var view_origin := BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset()
	_refresh_ground(view_origin)
	draw_set_transform(view_origin, 0.0, Vector2.ONE * board_zoom)
	var playfield := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(24)
	var visible_board := Rect2(_screen_to_board(playfield.position), _screen_to_board(playfield.end) - _screen_to_board(playfield.position))
	var district_tint := _district_color()
	district_tint.a = 0.27 if sim.district_state in ["locked", "neutral"] else 0.45
	for y in range(int(sim.content.map.district_min[1]), int(sim.content.map.district_max[1]) + 1):
		for x in range(int(sim.content.map.district_min[0]), int(sim.content.map.district_max[0]) + 1):
			var tile := Vector2i(x, y)
			if sim.is_explored(Skirmish.HUMAN, tile) and (sim.ground.is_empty() or sim.ground[y][x] == "p"):
				var paint := _diamond(_tile_to_screen(tile))
				if halves.has(tile):
					paint.remove_at([2, 3, 0, 1][halves[tile]])
				draw_colored_polygon(paint, district_tint)
	if marker.x >= 0:
		# One mark per order: it lands wide, settles on the tile and fades.
		var left := clampf(marker_seconds / MARKER_SECONDS, 0.0, 1.0)
		_draw_ground_mark(_tile_to_screen(marker), 24.0 if reduced_motion else 24.0 + 10.0 * maxf(0.0, left * 2.0 - 1.0), Color(MARK_BLUE, minf(1.0, left * 2.0)), 0.25)
	# Trees and flowers are only for the eyes. They grow on the closed blocks, the same from both corners.
	for planted in STREET_GREEN.get(sim.map_id, {}):
		for spot in STREET_GREEN[sim.map_id][planted]:
			for tile in [spot, Vector2i(sim.map_width - 1, sim.map_height - 1) - spot]:
				if visible_board.grow(110).has_point(_tile_to_screen(tile)):
					# Not every tree in the Roma is a jacaranda.
					var grown: String = "px_prop_tree" if art_style == "pixel" and planted == "prop_jacaranda" and posmod(tile.x * 3 + tile.y * 5, 3) == 0 else planted
					draw_texture(art.texture(grown), _tile_to_screen(tile) - art.pivot(grown), _scenery_tint(tile))
	var medallion_id := "prop_cdmx_cibeles" if sim.map_id == "la_roma" else "prop_plaza_medallion"
	var center_tile := _center_tile()
	if scenery.is_empty() and visible_board.grow(110).has_point(_tile_to_screen(center_tile)):
		var landmark_tint := Color.WHITE if sim.is_visible(Skirmish.HUMAN, center_tile) else Color(0.5, 0.55, 0.64)
		draw_texture(art.texture(medallion_id), _tile_to_screen(center_tile) - art.pivot(medallion_id), landmark_tint)
	if sim.map_id in ["narvarte", "copilco", "romita"]:
		draw_string(HudSkin.SIGN, _tile_to_screen(_center_tile()) + Vector2(-120, -46), tr(MAP_NAMES[sim.map_id]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 240, 15, Color.WHITE)
	var stands: Array = []
	for side in sim._sides():
		for site in _source_sites(side):
			if not site.source.is_empty() and _knows_source(site.source.pos):
				stands.append(site)
	stands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.source.pos.x + a.source.pos.y < b.source.pos.x + b.source.pos.y)
	for station in sim.metro_stations:
		var ground := _tile_to_screen(station)
		if visible_board.grow(64).has_point(ground):
			var station_rect := Rect2(ground - art.pivot("prop_metro"), art.texture("prop_metro").get_size())
			if station == selected_source_tile:
				_draw_sprite_outline("prop_metro", station_rect, MARK_BLUE)
			draw_texture(art.texture("prop_metro"), station_rect.position, Color.WHITE if sim.is_visible(Skirmish.HUMAN, station) else Color(0.6, 0.64, 0.74))
	_draw_maqueta_ground(visible_board)
	_draw_puddles(visible_board)
	if art_style == "pixel":
		_draw_pixel_fallen(visible_board)
	_draw_street_rules(visible_board)
	_draw_rally()
	var ids := _sorted_entity_ids()
	var vacant: Array = sim.lots.filter(func(lot: Dictionary) -> bool: return lot.building == -1 and sim.is_explored(Skirmish.HUMAN, lot.pos) and visible_board.grow(110).has_point(_lot_ground(lot)))
	vacant.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.x + a.pos.y < b.pos.x + b.pos.y)
	var falling: Array = building_life.falls.duplicate() if art_style == "pixel" else []
	falling.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
	var closed: Array = scenery.filter(func(thing: Dictionary) -> bool: return visible_board.intersects(thing.rect))
	var posts: Array = street_lamps.filter(func(tile: Vector2i) -> bool: return visible_board.grow(64).has_point(_tile_to_screen(tile))) if art_style == "pixel" else []
	var passers := street_passing.duplicate()
	posts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + a.y < b.x + b.y)
	hidden_units.clear()
	hidden_layer.queue_redraw()
	var covers := _building_covers()
	var looked_at := [_board_id(), sim.tick_number, sim.entities.size(), board_zoom, art_style]
	if looked_at != covered_at:
		covered_at = looked_at
		covered_now.clear()
	var chosen := {selected_id: true}
	for id in selected_ids:
		chosen[id] = true
	for id in ids:
		var e: Dictionary = sim.entities[id]
		while not posts.is_empty() and posts[0].x + posts[0].y - 1 <= _draw_depth(e):
			_draw_lamp_post(posts.pop_front())
		while not closed.is_empty() and closed[0].depth <= _draw_depth(e):
			_draw_scenery(closed.pop_front())
		while not falling.is_empty() and float(falling[0].depth) <= _draw_depth(e):
			_draw_fall(falling.pop_front())
		while not passers.is_empty() and float(passers[0].depth) <= _draw_depth(e):
			_draw_passing(passers.pop_front())
		while not vacant.is_empty() and vacant[0].pos.x + vacant[0].pos.y + 1 <= _draw_depth(e):
			_draw_lot(vacant.pop_front())
		while not stands.is_empty() and stands[0].source.pos.x + stands[0].source.pos.y <= _draw_depth(e):
			_draw_source(stands.pop_front(), visible_board)
		if sim._is_enemy(Skirmish.HUMAN, e.side) and not sim.is_entity_visible(Skirmish.HUMAN, e):
			continue
		var is_building: bool = e.kind in sim.content.buildings
		var ground := _actor_ground(e)
		if not visible_board.grow(110).has_point(ground):
			continue
		var art_id := _actor_art_id(e)
		var is_boss: bool = id == sim.mission_boss
		var pixel: Dictionary = _pixel_pose(e, art_id) if not is_building and art_id.begins_with("px_") else {}
		var art_scale := 1.0 if is_building else (1.5 if is_boss else 1.0) if not pixel.is_empty() else BOSS_ART_SCALE if is_boss else UNIT_ART_SCALE
		var selected: bool = chosen.has(id)
		var bob := 0.0
		if not is_building and not reduced_motion and pixel.is_empty():
			bob = -3.0 if e.job in ["move", "attack", "gather", "deliver", "build"] and sim.tick_number % 4 < 2 else -1.0 if sim.tick_number % 12 < 6 else 0.0
		var sprite_rect := Rect2(ground - art.pivot(art_id) * art_scale + Vector2(0, bob),
			art.texture(art_id).get_size() * art_scale)
		var flip: bool = not is_building and unit_facing.get(id, 1) < 0
		if not pixel.is_empty():
			sprite_rect = Rect2((ground * board_zoom).round() / board_zoom - pixel.origin * art_scale, pixel.texture.get_size() * art_scale)
			flip = pixel.flip
		if is_boss:
			# What his next demolition reaches.
			var reach := float(sim.mission_definition.twist.radius)
			_draw_ground_mark(ground, 24.0 * (reach * 2.0 + 1.0), Color(_team_tint(e.side), 0.4 + 0.5 * boss_pulse), 0.12 + 0.3 * boss_pulse, 2.0)
		if not is_building:
			if not pixel.is_empty() and not is_boss and pixel_actor.together != null:
				var foot := ("chosen" if selected else "ours" if sim._team(e.side) == 0 else "theirs") + ("_cart" if _is_wide(e, art_id) else "")
				draw_texture_rect(pixel_actor.mark[foot], Rect2(ground - FOOT * 0.5, FOOT), false)
			elif not pixel.is_empty():
				draw_colored_polygon(PackedVector2Array(UNIT_SHADOW.map(func(rim: Vector2) -> Vector2: return ground + rim * (1.7 if _is_wide(e, art_id) else art_scale))), Color(0.106, 0.063, 0.157, 0.35))
			if not pixel.is_empty() and not is_boss and pixel_actor.together != null:
				pass
			elif selected:
				_draw_ground_mark(ground, 21.0, MARK_BLUE, 0.6)
			else:
				_draw_ground_mark(ground, 13.0, Color(_team_tint(e.side), 0.6), 0.55, 1.0)
			if not covered_now.has(id) or covered_now[id][0] != e.pos:
				covered_now[id] = [e.pos, _is_covered(e, art_id, sprite_rect if pixel.is_empty() else Rect2(ground - art.pivot(art_id), art.texture(art_id).get_size()), covers)]
			if covered_now[id][1]:
				hidden_units.append({"texture": _pose_texture(e, art_id, false) if pixel.is_empty() else pixel.texture, "rect": sprite_rect, "x": ground.x,
					"flip": flip, "tint": MARK_BLUE if sim._team(e.side) == 0 else _team_tint(e.side)})
		elif selected:
			_draw_ground_mark(_tile_to_screen(e.pos) + Vector2(0, 12), 56.0, MARK_BLUE, 0.35)
		if not is_building and sim.canal_tiles.has(e.pos):
			var wake := "px_prop_wake_%d" % (0 if reduced_motion else int(pixel_clock / 350.0) % 2)
			draw_texture(art.texture(wake), ground - art.pivot(wake))
		if flip:
			draw_set_transform(BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset() + Vector2(ground.x * 2.0 * board_zoom, 0),
				0.0, Vector2(-board_zoom, board_zoom))
		if id == hovered_entity_id and not selected:
			_draw_texture_outline(art.texture(art_id) if pixel.is_empty() else pixel.texture, sprite_rect, MARK_BLUE if sim._team(e.side) == 0 else _team_tint(e.side))
		var hit_left: float = fx_hit.get(id, 0.0)
		if hit_left > 0.0 and not reduced_motion:
			sprite_rect.position.x += sin(float(Time.get_ticks_msec()) * 0.08) * 2.5 * hit_left / 0.22
		draw_texture_rect(_pose_texture(e, art_id, is_building) if pixel.is_empty() else pixel.texture, sprite_rect, false, Color(1.9, 1.9, 1.9) if hit_left > 0.12 else Color.WHITE)
		if is_building:
			_draw_building_life(e, art_id, ground)
			var pole := ground + Vector2(0, art.top(art_id) - art.pivot(art_id).y)
			draw_line(pole + Vector2(0, 6), pole + Vector2(0, -16), Color("2a2320"), 2.0)
			draw_colored_polygon(PackedVector2Array([pole + Vector2(1, -16), pole + Vector2(19, -11), pole + Vector2(1, -5)]), _team_tint(e.side))
		if e.kind == "wonder" and art_style != "pixel":
			var crest := ground + Vector2(0, -67)
			draw_arc(crest, 19, 0, TAU, 24, Color("f7cf67"), 3.0)
			draw_string(ThemeDB.fallback_font, crest + Vector2(-11, 7), GameText.name("wonder").substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, 22, 22, Color("fff2ae"))
		if is_building and (selected or id == hovered_entity_id) and e.kind not in ["command_post", "barracks"]:
			var label := GameText.name(str(e.kind)).to_upper()
			var label_width := maxf(70.0, ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 10.0)
			var label_origin := ground + Vector2(-label_width * 0.5, 3 if sim.map_id == "la_roma" else -54)
			draw_rect(Rect2(label_origin, Vector2(label_width, 16)), Color("1b2430"))
			draw_string(ThemeDB.fallback_font, label_origin + Vector2(0, 12), label, HORIZONTAL_ALIGNMENT_CENTER, label_width, 11, Color.WHITE)
		if flip:
			draw_set_transform(BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset(), 0.0, Vector2.ONE * board_zoom)
		if e.kind == "worker" and not pixel.is_empty():
			_draw_umbrella(ground, id, _faction_color(e.side))
		if e.kind in ["armored", "siege"] and pixel.is_empty() and (selected or id == hovered_entity_id):
			var badge_color := Color("79a9df") if e.kind == "armored" else Color("e9bc66")
			var badge := Rect2(ground + Vector2(-10, -46), Vector2(20, 16))
			draw_rect(badge, Color("1b2430"))
			draw_rect(badge, badge_color, false, 2.0)
			draw_string(ThemeDB.fallback_font, badge.position + Vector2(5, 12), GameText.name(str(e.kind), _club(e.side)).substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, 10, 12, Color.WHITE)
		if is_building and not e.complete:
			if art_style != "pixel":
				draw_rect(Rect2(ground + Vector2(-47, -27), Vector2(94, 26)), Color(0.63, 0.46, 0.28, 0.35))
			draw_rect(Rect2(ground + Vector2(-22, -33), Vector2(44, 4)), Color("3b3029"))
			draw_rect(Rect2(ground + Vector2(-22, -33), Vector2(44.0 * e.progress / maxi(1, int(sim.content.buildings[e.kind].build_ticks)), 4)), Color("e5c36f"))
		if is_building and e.hp <= 0:
			draw_rect(Rect2(ground - art.pivot(art_id), art.texture(art_id).get_size()), Color(0.15, 0.1, 0.1, 0.6))
		var max_hp: int = sim.max_health(e)
		if sim.map_id == "la_roma" and is_building and e.hp > 0 and e.hp < max_hp / 2 and not art.is_redrawn(art_id):
			draw_line(ground + Vector2(-30, -54), ground + Vector2(24, -18), Color("f0a275"), 2.0)
			draw_line(ground + Vector2(24, -53), ground + Vector2(-14, -16), Color("f0a275"), 2.0)
		if selected or id == hovered_entity_id or e.hp < max_hp or e.job == "attack":
			var bar_width := 64.0 if is_boss else 42.0 if is_building else 24.0
			var bar_y := -art.pivot(art_id).y * art_scale - 4.0
			var bar_h := 5.0 if hud_ui.hands else 4.0
			if hud_ui.hands:
				_draw_block(Rect2(ground + Vector2(-bar_width * 0.5 - 1.0, bar_y - 1.0), Vector2(bar_width + 2.0, bar_h + 2.0)), Color("120d22"))
			_draw_block(Rect2(ground + Vector2(-bar_width * 0.5, bar_y), Vector2(bar_width, bar_h)), Color("242a2b"))
			_draw_block(Rect2(ground + Vector2(-bar_width * 0.5, bar_y), Vector2(bar_width * clampf(float(e.hp) / max_hp, 0, 1), bar_h)),
				Color("67d69a") if sim._team(e.side) == 0 else Color("e76b62"))
		if e.job == "trick" and e.progress > 0 and sim.content.tricks.has(e.kind):
			var share := clampf(float(e.progress) / float(sim.content.tricks[e.kind].ticks), 0.0, 1.0)
			var trick_bar := ground + Vector2(-16, -art.pivot(art_id).y * art_scale - 11.0)
			draw_rect(Rect2(trick_bar, Vector2(32, 5)), Color("242a2b"))
			draw_rect(Rect2(trick_bar, Vector2(32.0 * (1.0 - share if e.kind == "melee" else share), 5)), Color("f7cf67"))
		if not is_building and sim.is_stunned(e):
			# In a meeting: a slide on a screen nobody asked for.
			var slide := Rect2(ground + Vector2(-9, -art.pivot(art_id).y * art_scale - 20.0), Vector2(18, 13))
			draw_rect(slide, Color("fff6df"))
			draw_rect(slide, Color("2a2320"), false, 1.5)
			for bar in 3:
				draw_rect(Rect2(slide.position + Vector2(3 + bar * 4.5, 9 - bar * 2.5), Vector2(3, 2 + bar * 2.5)), Color("c8394a"))
		if is_boss:
			boss_name_at = ground + Vector2(-60, -art.pivot(art_id).y * art_scale - 10.0)
		if not is_building and _is_striking(e) and pixel.is_empty():
			draw_circle(ground + Vector2(10 * art_scale * unit_facing.get(id, 1), -22 * art_scale + bob), 3.0, Color("ffe2a1"))
		if not is_building and e.carry > 0 and pixel.is_empty():
			draw_circle(ground + Vector2(-11 * art_scale * unit_facing.get(id, 1), -22 * art_scale + bob), 3.0, Color("f9c45e"))
	for thing in closed:
		_draw_scenery(thing)
	for passing in passers:
		_draw_passing(passing)
	for tile in posts:
		_draw_lamp_post(tile)
	for lot in vacant:
		_draw_lot(lot)
	for site in stands:
		_draw_source(site, visible_board)
	for fall in falling:
		_draw_fall(fall)
	if art_style == "pixel":
		for puff in order_dust:
			_draw_fx("puff", puff.at, clampi(int((pixel_clock - float(puff.start)) / BuildingLife.PUFF), 0, 4))
		for puff in building_life.puffs:
			_draw_fx("puff", puff.at, mini(4, int((pixel_clock - puff.start) / BuildingLife.PUFF)))
	_draw_blows()
	for chip in fx_debris:
		var at: Vector2 = chip.pos - Vector2(0, chip.z)
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(chip.color, clampf(float(chip.life), 0.0, 1.0)))
	for projectile in sim.projectiles:
		if _projectile_visible(projectile):
			var flight := clampf(float(sim.tick_number - int(projectile.launch)) / float(int(projectile.arrival) - int(projectile.launch)), 0.0, 1.0)
			var point := _tile_to_screen(projectile.origin).lerp(_tile_to_screen(projectile.tile), flight)
			if art_style == "pixel":
				# A paper plane from the office, or from the slower ones a notice or a molcajete.
				var slow: bool = int(projectile.arrival) - int(projectile.launch) >= int(sim.content.units.siege.projectile_ticks)
				var what := _slow_shot(projectile) if slow else "avion"
				if what in ["molcajete", "nota"]:
					point.y -= 34.0 * sin(PI * flight) + 14.0 * (1.0 - flight)
				var way := _tile_to_screen(projectile.tile) - _tile_to_screen(projectile.origin)
				var shot := pixel_actor.pose(what, "blue", "idle", way, 0.0 if reduced_motion else pixel_clock)
				var view := BOARD_CENTER * (1.0 - board_zoom) + board_pan + _board_view_offset()
				if shot.flip:
					draw_set_transform(view + Vector2(point.x * 2.0 * board_zoom, 0), 0.0, Vector2(-board_zoom, board_zoom))
				draw_texture(shot.texture, point - shot.origin)
				if shot.flip:
					draw_set_transform(view, 0.0, Vector2.ONE * board_zoom)
			else:
				draw_circle(point + Vector2(0, -18), 5.0, Color("ffe2a1"))
	_draw_sky(visible_board)
	for income in income_floats:
		var tint: Color = income.color
		tint.a = clampf(float(income.seconds) * 2.0, 0.0, 1.0)
		var rise := (1.1 - float(income.seconds)) * 22.0 if not reduced_motion else 0.0
		var text_at := _tile_to_screen(income.tile) + Vector2(-20, -44 - rise)
		draw_string_outline(ThemeDB.fallback_font, text_at, income.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, 4, Color(0.06, 0.08, 0.1, tint.a))
		draw_string(ThemeDB.fallback_font, text_at, income.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, tint)
	for effect in cue_effects:
		var at: Vector2i = effect.tile
		if not sim.is_visible(Skirmish.HUMAN, at):
			continue
		var center := _tile_to_screen(at)
		var critical: bool = effect.kind in ["threat", "destruction", "objective"]
		var tint := Color("ffb47c") if critical else Color("9ee7cf")
		tint.a = clampf(float(effect.seconds) / 0.55, 0.0, 1.0)
		_draw_ground_mark(center, 30.0 if critical else 22.0, tint, 0.0, 3.0)
		draw_rect(Rect2(center + Vector2(-9, -40), Vector2(18, 18)), Color(0.06, 0.09, 0.12, tint.a * 0.8))
		draw_string(ThemeDB.fallback_font, center + Vector2(-7, -26), "!" if critical else "+",
			HORIZONTAL_ALIGNMENT_CENTER, 14, 17, tint)
	if placing and (not hud_ui.hands or touch_aim != Vector2.INF):
		var preview_tile := _screen_to_tile(touch_aim if touch_aim != Vector2.INF else get_global_mouse_position())
		var valid: bool = sim._clear_footprint(preview_tile, Skirmish.HUMAN) and _building_reason(build_kind).is_empty()
		for oy in range(2):
			for ox in range(2):
				draw_colored_polygon(_diamond(_tile_to_screen(preview_tile + Vector2i(ox, oy))),
					Color(0.8, 0.9, 0.3, 0.55) if valid else Color(0.9, 0.25, 0.2, 0.55))
	# Accepted orders get the blue marker. Only a refusal explains itself on the board.
	if order_flash_seconds > 0.0 and order_flash_tile.x >= 0 and not order_flash_ok and not order_flash_pending:
		var flash_center := _tile_to_screen(order_flash_tile)
		var flash_color := Color("ff8b7e")
		_draw_ground_mark(flash_center, 24.0, flash_color, 0.2)
		draw_string(ThemeDB.fallback_font, flash_center + Vector2(-100, -26), tr(order_flash_text),
			HORIZONTAL_ALIGNMENT_CENTER, 200, 18, flash_color)
	if sim.entities.has(sim.mission_boss) and boss_name_at != Vector2.INF:
		var boss_name := tr(str(Canon.boss("desarrollador").name))
		draw_string_outline(ThemeDB.fallback_font, boss_name_at, boss_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, 6, Color("1b2430"))
		draw_string(ThemeDB.fallback_font, boss_name_at, boss_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color("fff6df"))
	for passing in street_passing:
		if passing.said != "":
			_draw_bubble(passing.said, _spot_to_screen(passing.tile) - Vector2(0, passing.tall), passing.alpha)
	_draw_bark()
	if drag_active and drag_start.distance_to(drag_current) > 12:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(drag_start, drag_current - drag_start).abs(), Color("7eeaff"), false, 2.0)
	if not touch_circle.is_empty():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if touch_circle.size() < 3:
			draw_arc(touch_circle[0], 34.0, 0, TAU, 32, MARK_BLUE, 3.0)
		else:
			draw_polyline(touch_circle, MARK_BLUE, 4.0)
			draw_line(touch_circle[-1], touch_circle[0], Color(MARK_BLUE, 0.4), 2.0)
	if hud_ui.lesson.visible and hud_ui.lesson.spot.x >= 0 and hud_ui.lesson.done_for == 0.0:
		# The lesson points at what it talks about.
		draw_set_transform(view_origin, 0.0, Vector2.ONE * board_zoom)
		var beat := 0.0 if reduced_motion else absf(sin(Time.get_ticks_msec() * 0.005))
		var tip := _tile_to_screen(hud_ui.lesson.spot) + Vector2(0, -58.0 - 9.0 * beat)
		for part: Array in [[4.0, HudSkin.INK], [0.0, Color("ffcf3f")]]:
			var fat: float = part[0]
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-7.0 - fat, -26.0 - fat), tip + Vector2(7.0 + fat, -26.0 - fat), tip + Vector2(7.0 + fat, -12.0 - fat), tip + Vector2(16.0 + fat * 1.6, -12.0 - fat),
				tip + Vector2(0, 4.0 + fat * 1.4), tip + Vector2(-16.0 - fat * 1.6, -12.0 - fat), tip + Vector2(-7.0 - fat, -12.0 - fat)]), part[1])
