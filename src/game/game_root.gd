class_name GameRoot
extends Node3D
## Produktive Spiel-Verdrahtung (WL-003/WL-004).
##
## Baut Wasser, Arena, Ball, Jetskis, Kamera, Match, HUD, Menüs, Overlays und
## Gimmicks zur Laufzeit. Dev-Werkzeuge laufen über DevTools (Debug oder
## explizites --dev / Config-Datei).
##
## Die Dev-Szene src/debug/jet_ski_sandbox.tscn erbt von dieser Klasse.

const WATER_MESH_SCRIPT: GDScript = preload("res://src/water/water_mesh.gd")
const ARENA_SCRIPT: GDScript = preload("res://src/arena/arena.gd")
const GAME_BALL_SCRIPT: GDScript = preload("res://src/ball/game_ball.gd")
const BALL_MARKER_SCRIPT: GDScript = preload("res://src/ball/ball_marker.gd")
const AUDIO_MANAGER_SCRIPT: GDScript = preload("res://src/audio/audio_manager.gd")
const JET_SKI_SCRIPT: GDScript = preload("res://src/jetski/jet_ski.gd")
const MATCH_CAMERA_SCRIPT: GDScript = preload("res://src/camera/match_camera.gd")
const MATCH_MANAGER_SCRIPT: GDScript = preload("res://src/match/match_manager.gd")
const MATCH_HUD_SCRIPT: GDScript = preload("res://src/ui/match_hud.gd")
const COASTAL_ENVIRONMENT_SCRIPT: GDScript = preload("res://src/environment/coastal_environment.gd")
const BOT_CONTROLLER_SCRIPT: GDScript = preload("res://src/ai/bot_controller.gd")
const MAIN_MENU_SCRIPT: GDScript = preload("res://src/ui/main_menu.gd")
const PAUSE_MENU_SCRIPT: GDScript = preload("res://src/ui/pause_menu.gd")
const MATCH_RESULTS_SCRIPT: GDScript = preload("res://src/ui/match_results.gd")
const WAVE_SHIP_SPAWNER_SCRIPT: GDScript = preload("res://src/arena/wave_ship_spawner.gd")
## Dev-Skripte werden nur im Debug-Build dynamisch geladen, damit der Release
## die Dateien gar nicht enthalten muss.
const DEV_EVENT_PANEL_PATH: String = "res://src/debug/dev_event_panel.gd"
const ENVIRONMENT_MANAGER_SCRIPT: GDScript = preload("res://src/environment/environment_manager.gd")
const GIMMICK_MANAGER_SCRIPT: GDScript = preload("res://src/gimmicks/gimmick_manager.gd")
const DEV_FREE_CAMERA_PATH: String = "res://src/camera/dev_free_camera.gd"
const SPLIT_SCREEN_SCRIPT: GDScript = preload("res://src/ui/split_screen.gd")
const COUNTDOWN_OVERLAY_SCRIPT: GDScript = preload("res://src/ui/countdown_overlay.gd")
const GOAL_CELEBRATION_SCRIPT: GDScript = preload("res://src/ui/goal_celebration.gd")
const TRAINING_OVERLAY_SCRIPT: GDScript = preload("res://src/ui/training_overlay.gd")
const TRANSITION_OVERLAY_SCRIPT: GDScript = preload("res://src/ui/transition_overlay.gd")
const OPTIONS_SCREEN_SCRIPT: GDScript = preload("res://src/ui/options_screen.gd")
const PHYSICS_TUNE_PANEL_SCRIPT: GDScript = preload("res://src/dev/physics_tune_panel.gd")
const PHYSICS_DEBUG_PATH: String = "res://src/debug/physics_debug.gd"
const UPDATE_CHECKER_SCRIPT: GDScript = preload("res://src/net/update_checker.gd")
const UPDATE_DIALOG_SCRIPT: GDScript = preload("res://src/ui/update_dialog.gd")
const COVER_SPLASH_SCRIPT: GDScript = preload("res://src/ui/cover_splash.gd")
const MULTIPLAYER_SETUP_SCRIPT: GDScript = preload("res://src/ui/multiplayer_setup.gd")
const WATERCRAFT_SELECT_SCRIPT: GDScript = preload("res://src/ui/watercraft_select.gd")

## Open ocean beyond the pitch so the camera sees water to the horizon.
const WATER_SIZE: Vector2 = Vector2(320.0, 260.0)
const WATER_SEGMENTS: Vector2i = Vector2i(240, 195)

## WL-008: kurze Zeitlupe und Ball-Cam beim Tor.
@export var goal_slowmo_scale: float = 0.35
@export var goal_slowmo_sec: float = 0.9
@export var goal_cam_sec: float = 1.6

var _camera: Camera3D
var _water: MeshInstance3D
var _audio: Node
var _arena: Node3D
var _ball: RigidBody3D
var _ball_marker: Node3D
var _jet_ski: RigidBody3D
var _opponent_ski: RigidBody3D
var _match_manager: Node
var _bot: Node
var _hud: CanvasLayer
var _settings: MatchSettings
var _main_menu: MainMenu
var _pause_menu: PauseMenu
var _results: MatchResults
var _simulation_time: float = 0.0
## Im Hauptmenue wird die geteilte Simulationsuhr angehalten: keine Wellen,
## Schiffe, Gimmicks oder Kamera-Updates unter dem Menue.
var _simulation_running: bool = true
var _wave_manager: Node
var _match_active: bool = false
var _match_started: bool = false
var _results_pending: bool = false
var _ship_spawner: Node3D
var _dev_panel: Node
var _environment_manager: EnvironmentManager
var _coast: Node3D
var _gimmick_manager: GimmickManager
var _bot_a: Node
var _dev_cam: Node
var _split_screen: SplitScreen
var _countdown: CanvasLayer
var _goal_celebration: CanvasLayer
var _training_overlay: CanvasLayer
var _transition: CanvasLayer
var _options_screen: CanvasLayer
var _tune_panel: PhysicsTunePanel
var _physics_debug: Node
var _update_checker: UpdateChecker
var _update_dialog: CanvasLayer
var _cover: CoverSplash
var _multiplayer_setup: MultiplayerSetup
var _watercraft_select: WatercraftSelect
var _watercraft_selection_open: bool = false
var _startup_voice_timer: Timer
## Cover/Intro behält seine Startmusik; danach spielt das Hauptmenü options.ogg.
var _startup_cover_pending: bool = true
var _music_before_options: int = -1
var _update_checked: bool = false
var _settings_save_timer: Timer
var _goal_slowmo_timer: float = 0.0
var _goal_cam_timer: float = 0.0
var _saved_ball_cam: bool = false
## Slots 1..4 in fixed order; slot 1 is _jet_ski, slot 2 is _opponent_ski.
var _all_skis: Array[JetSki] = []
var _extra_bots: Array[Node] = []
## Tatsaechlich menschlich gesteuerte Slots (nach Pruefung der Gamepads).
var _local_human_slots: Array[bool] = [false, false, false, false]


func _ready() -> void:
	_wave_manager = get_node_or_null("/root/WaveManager")
	DevTools.detect()
	PhysicsTuning.ensure_loaded()
	var version: String = String(ProjectSettings.get_setting("application/config/version", "dev"))
	DisplayServer.window_set_title("Wave League %s" % version)
	_create_environment()
	_create_wave_ship()
	_create_audio()
	_create_water()
	_create_arena()
	_create_ball()
	_create_ball_marker()
	_create_jet_ski()
	_create_opponent_jet_ski()
	_create_extra_players()
	_create_camera()
	if DevTools.enabled:
		_create_dev_camera()
	_bind_arena()
	_create_match()
	_create_bot()
	_create_extra_bots()
	_create_hud()
	_create_settings()
	_apply_watercraft_selection()
	_create_split_screen()
	_create_menus()
	_scope_joypad_actions()
	_create_overlay_screens()
	_create_gimmick_manager()
	if DevTools.enabled:
		_create_dev_panel()
	_create_environment_manager()
	if _hud != null and _environment_manager != null:
		_hud.call("set_environment", _environment_manager)
	PhysicsTuning.apply_all(self)
	_apply_gameplay_options()
	_apply_mode(_settings.mode)
	_settings.apply_all(_camera as MatchCamera)
	_show_main_menu()
	_create_cover_splash()
	_create_startup_voice_timer()
	if DevTools.enabled:
		print("Jet-ski sandbox: W/Up throttle, S/Down brake/reverse, A/D or arrows steer, Space jump, Shift boost, Y camera toggle, right stick look, Esc pause, R kickoff reset. Boost pads float on the waves.")


func _process(delta: float) -> void:
	_update_goal_presentation(delta)
	if not _simulation_running:
		return
	_simulation_time += delta
	if _water != null:
		_water.call("set_simulation_time", _simulation_time)
	if _arena != null:
		_arena.call("set_simulation_time", _simulation_time)
	if _ball != null:
		_ball.call("set_simulation_time", _simulation_time)
	if _ball_marker != null:
		_ball_marker.call("set_simulation_time", _simulation_time)
	if _jet_ski != null:
		_jet_ski.call("set_simulation_time", _simulation_time)
	if _opponent_ski != null:
		_opponent_ski.call("set_simulation_time", _simulation_time)
	if _camera != null:
		_camera.call("set_simulation_time", _simulation_time)
	if _ship_spawner != null:
		_ship_spawner.call("set_simulation_time", _simulation_time)
	if _dev_panel != null:
		_dev_panel.call("set_simulation_time", _simulation_time)
	if _environment_manager != null:
		_environment_manager.call("set_simulation_time", _simulation_time)
	if _gimmick_manager != null:
		_gimmick_manager.call("set_simulation_time", _simulation_time)
	if _split_screen != null:
		_split_screen.call("set_simulation_time", _simulation_time)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if not key.pressed or key.echo:
			return
		if not DevTools.enabled:
			return
		if key.physical_keycode == KEY_F3 and _dev_panel != null:
			_dev_panel.call("toggle")
			return
		if key.physical_keycode == KEY_F4 and _tune_panel != null:
			_tune_panel.call("toggle")
			return
		if key.physical_keycode == KEY_F8:
			toggle_dev_free_cam()
			return
		if DevTools.enabled and key.physical_keycode == KEY_R and _match_active and _arena != null:
			_arena.call("force_kickoff")


func _create_environment() -> void:
	_coast = Node3D.new()
	_coast.name = "CoastalEnvironment"
	_coast.set_script(COASTAL_ENVIRONMENT_SCRIPT)
	add_child(_coast)


## Modular mood/weather manager. Created after the coastline so it can find the
## authored WorldEnvironment, Sun and SkyFill and only tune their parameters.
func _create_environment_manager() -> void:
	_environment_manager = ENVIRONMENT_MANAGER_SCRIPT.new() as EnvironmentManager
	_environment_manager.name = "EnvironmentManager"
	add_child(_environment_manager)
	_environment_manager.setup(
		_coast,
		_jet_ski as JetSki,
		_ball as GameBall,
		_camera as Camera3D
	)
	_environment_manager.set_time_of_day(_settings.time_of_day)
	_environment_manager.set_weather(_settings.weather)


## Toggleable dev overlay (F3); handed nullable references so a missing system
## cannot crash the dev build.
func _create_dev_panel() -> void:
	var script: GDScript = load(DEV_EVENT_PANEL_PATH) as GDScript
	if script == null:
		return
	_dev_panel = script.new() as Node
	_dev_panel.name = "DevEventPanel"
	add_child(_dev_panel)
	_dev_panel.call(
		"setup",
		_arena as WaveArena,
		_ball as GameBall,
		_jet_ski as JetSki,
		_match_manager as MatchManager,
		_ship_spawner as WaveShipSpawner,
		_settings,
		_gimmick_manager,
		self
	)
	var debug_script: GDScript = load(PHYSICS_DEBUG_PATH) as GDScript
	if debug_script == null:
		return
	_physics_debug = debug_script.new() as Node
	_physics_debug.name = "PhysicsDebug"
	add_child(_physics_debug)
	_physics_debug.call("setup", self)
	_dev_panel.connect("debug_visual_toggled", Callable(_physics_debug, "toggle"))
	_dev_panel.call("set_overlay_enabled", _settings.dev_overlay_enabled)


## Modular Spec 2.4 gimmicks, created before the dev panel so it can trigger
## them directly.
func _create_gimmick_manager() -> void:
	_gimmick_manager = GIMMICK_MANAGER_SCRIPT.new() as GimmickManager
	_gimmick_manager.name = "GimmickManager"
	add_child(_gimmick_manager)
	_gimmick_manager.setup(_arena as WaveArena, _jet_ski as JetSki, _ball as GameBall)
	for index: int in range(GimmickManager.COUNT):
		_gimmick_manager.set_enabled(index, _settings.is_gimmick_enabled(index))


func _create_settings() -> void:
	_settings = MatchSettings.new()
	_settings.load_from_user()
	_settings.settings_changed.connect(_on_settings_changed)
	# Debounce: ein Slider-Ziehen erzeugt viele settings_changed-Events, aber nur
	# eine Schreiboperation 0,5 s nach der letzten Änderung.
	_settings.settings_changed.connect(_queue_settings_save)
	_settings_save_timer = Timer.new()
	_settings_save_timer.name = "SettingsSaveTimer"
	_settings_save_timer.one_shot = true
	_settings_save_timer.wait_time = 0.5
	add_child(_settings_save_timer)
	_settings_save_timer.timeout.connect(_save_settings)
	WlI18n.set_language(_settings.language)
	_apply_radar_visibility()


## Felduebersicht gemaess den geladenen Optionen schalten.
func _apply_radar_visibility() -> void:
	if _settings == null or _hud == null:
		return
	_hud.call("set_radar_visible", _settings.radar_visible)


## Makes the options-panel dev switch effective immediately, also from the
## pause menu while the tree is paused.
func _apply_gameplay_options() -> void:
	if _settings == null:
		return
	for ski: JetSki in _all_skis:
		if is_instance_valid(ski):
			ski.set("infinite_boost", _settings.infinite_boost)
	if is_instance_valid(_arena):
		var pads: Array = _arena.call("get_boost_pads") as Array
		for pad: Node3D in pads:
			if is_instance_valid(pad):
				pad.call("set_enabled", not _settings.infinite_boost)
	if _update_checker != null:
		_update_checker.auto_check_enabled = _settings.auto_updates


func _on_settings_changed() -> void:
	_settings.apply_graphics(_water)
	if _split_screen != null:
		_split_screen.call("apply_settings", _settings)
	_apply_gameplay_options()
	_apply_radar_visibility()
	_refresh_localization()
	if _dev_panel != null:
		_dev_panel.call("set_overlay_enabled", _settings.dev_overlay_enabled)
	if _environment_manager != null:
		_environment_manager.set_time_of_day(_settings.time_of_day)
		_environment_manager.set_weather(_settings.weather)
	if _gimmick_manager != null:
		for index: int in range(GimmickManager.COUNT):
			_gimmick_manager.set_enabled(index, _settings.is_gimmick_enabled(index))


func _create_wave_ship() -> void:
	_ship_spawner = Node3D.new()
	_ship_spawner.name = "WaveShipSpawner"
	_ship_spawner.set_script(WAVE_SHIP_SPAWNER_SCRIPT)
	add_child(_ship_spawner)


func _create_audio() -> void:
	_audio = Node.new()
	_audio.name = "AudioManager"
	_audio.set_script(AUDIO_MANAGER_SCRIPT)
	add_child(_audio)
	_audio.call("play_music", AudioManager.Event.MUSIC, -20.0)


func _create_water() -> void:
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.set_script(WATER_MESH_SCRIPT)
	_water.set("animate", false)
	_water.set("water_size", WATER_SIZE)
	_water.set("mesh_segments", WATER_SEGMENTS)
	add_child(_water)


func _create_arena() -> void:
	_arena = Node3D.new()
	_arena.name = "WaveArena"
	_arena.set_script(ARENA_SCRIPT)
	add_child(_arena)


func _create_ball() -> void:
	_ball = RigidBody3D.new()
	_ball.name = "GameBall"
	_ball.set_script(GAME_BALL_SCRIPT)
	_ball.position = Vector3(0.0, 2.2, 0.0)
	add_child(_ball)


func _create_ball_marker() -> void:
	_ball_marker = Node3D.new()
	_ball_marker.name = "BallMarker"
	_ball_marker.set_script(BALL_MARKER_SCRIPT)
	add_child(_ball_marker)
	_ball_marker.call("setup", _ball)


func _create_jet_ski() -> void:
	_jet_ski = RigidBody3D.new()
	_jet_ski.name = "JetSki"
	_jet_ski.set_script(JET_SKI_SCRIPT)
	_jet_ski.set("hull_color", Color(0.10, 0.55, 1.0))
	_jet_ski.position = Vector3(0.0, 1.2, -12.0)
	_jet_ski.rotation.y = PI
	add_child(_jet_ski)
	_jet_ski.call("set_player_input", 0, -1)
	_all_skis.append(_jet_ski as JetSki)


func _create_opponent_jet_ski() -> void:
	_opponent_ski = RigidBody3D.new()
	_opponent_ski.name = "OpponentJetSki"
	_opponent_ski.set_script(JET_SKI_SCRIPT)
	_opponent_ski.set("is_player_controlled", false)
	_opponent_ski.set("hull_color", Color(1.0, 0.40, 0.08))
	_opponent_ski.position = Vector3(0.0, 1.2, 12.0)
	add_child(_opponent_ski)
	_opponent_ski.call("set_player_input", 1, 1)
	_all_skis.append(_opponent_ski as JetSki)


## Slots 3 and 4 use gamepad devices 2 and 3; until a split match starts they
## stay parked so they never affect training / 1v1 / bot-vs-bot.
func _create_extra_players() -> void:
	var colors: Array[Color] = [Color(0.35, 0.95, 1.0), Color(0.95, 0.30, 0.55)]
	var positions: Array[Vector3] = [
		Vector3(-8.0, 1.2, -20.0), Vector3(8.0, 1.2, 20.0)
	]
	for index: int in range(2):
		var ski: JetSki = JET_SKI_SCRIPT.new() as JetSki
		var slot: int = index + 2
		ski.name = "Player%dJetSki" % (slot + 1)
		ski.set("hull_color", colors[index])
		ski.position = positions[index]
		add_child(ski)
		ski.call("set_player_input", slot, slot + 1)
		ski.call("set_parked", true)
		_all_skis.append(ski)


## Bots for split-screen slots 3 and 4 (created after MatchManager exists).
func _create_extra_bots() -> void:
	for index: int in range(2):
		var slot: int = index + 2
		var bot: Node = Node.new()
		bot.name = "BotController%d" % (slot + 1)
		bot.set_script(BOT_CONTROLLER_SCRIPT)
		add_child(bot)
		bot.set("team", 0 if slot % 2 == 0 else 1)
		bot.call("setup", _all_skis[slot], _ball, _match_manager, _arena)
		bot.set_physics_process(false)
		_extra_bots.append(bot)


func _create_split_screen() -> void:
	# Ein Control direkt unter GameRoot (Node3D) bekommt keine Viewport-Groesse
	# und bleibt 0x0 — dann rendern die SubViewports nur 2x2 Pixel und der
	# Splitscreen ist unsichtbar. Deshalb liegt er in einer eigenen CanvasLayer.
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "SplitLayer"
	layer.layer = 5
	add_child(layer)
	_split_screen = SPLIT_SCREEN_SCRIPT.new() as SplitScreen
	_split_screen.name = "SplitScreen"
	layer.add_child(_split_screen)
	_split_screen.setup(_all_skis, _ball, _settings.local_players)


func _create_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "MatchCamera"
	_camera.set_script(MATCH_CAMERA_SCRIPT)
	add_child(_camera)
	_camera.make_current()
	_camera.call("set_targets", _jet_ski, _ball)
	_camera.call("snap_to_target")


## Developer free camera; the regular MatchCamera keeps current until F8.
func _create_dev_camera() -> void:
	var script: GDScript = load(DEV_FREE_CAMERA_PATH) as GDScript
	if script == null:
		return
	_dev_cam = script.new() as Node
	_dev_cam.name = "DevFreeCamera"
	add_child(_dev_cam)
	_dev_cam.call("setup", _camera as MatchCamera)


func _create_match() -> void:
	_match_manager = Node.new()
	_match_manager.name = "MatchManager"
	_match_manager.set_script(MATCH_MANAGER_SCRIPT)
	add_child(_match_manager)
	_match_manager.connect("phase_changed", _on_phase_changed)
	_match_manager.connect("match_ended", _on_match_ended)
	# Configure participants once so restart() has valid references. The clock
	# is stopped immediately: the main menu owns when a match really begins.
	_match_manager.call("setup", _arena, _ball, [_jet_ski], [_opponent_ski])
	_match_manager.call("set_match_running", false)


func _create_bot() -> void:
	_bot = Node.new()
	_bot.name = "BotController"
	_bot.set_script(BOT_CONTROLLER_SCRIPT)
	add_child(_bot)
	_bot.call("setup", _opponent_ski, _ball, _match_manager, _arena)
	# Second bot for team A, used only in Bot vs. Bot / spectator mode.
	_bot_a = Node.new()
	_bot_a.name = "BotControllerA"
	_bot_a.set_script(BOT_CONTROLLER_SCRIPT)
	add_child(_bot_a)
	_bot_a.set("team", MatchManager.TEAM_A)
	_bot_a.call("setup", _jet_ski, _ball, _match_manager, _arena)


func _create_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "MatchHUD"
	_hud.set_script(MATCH_HUD_SCRIPT)
	add_child(_hud)
	_hud.call(
		"setup", _match_manager, _jet_ski, _ball, _camera,
		_all_skis, _arena, null, _jet_ski
	)


func _create_menus() -> void:
	_ensure_menu_input_actions()
	_main_menu = MAIN_MENU_SCRIPT.new() as MainMenu
	_main_menu.name = "MainMenu"
	add_child(_main_menu)
	_main_menu.setup(_settings)
	_main_menu.start_requested.connect(_start_match)
	_main_menu.resume_requested.connect(_resume_match)
	_main_menu.quit_requested.connect(_on_quit_requested)

	_pause_menu = PAUSE_MENU_SCRIPT.new() as PauseMenu
	_pause_menu.name = "PauseMenu"
	add_child(_pause_menu)
	_pause_menu.setup(_settings, _match_manager as MatchManager)
	_pause_menu.restart_requested.connect(_on_pause_restart_requested)
	_pause_menu.main_menu_requested.connect(_on_pause_main_menu_requested)

	_results = MATCH_RESULTS_SCRIPT.new() as MatchResults
	_results.name = "MatchResults"
	add_child(_results)
	_results.setup(_match_manager as MatchManager)
	_results.rematch_requested.connect(_on_pause_restart_requested)
	_results.menu_requested.connect(_on_pause_main_menu_requested)

	_options_screen = OPTIONS_SCREEN_SCRIPT.new()
	_options_screen.name = "OptionsScreen"
	add_child(_options_screen)
	_options_screen.call("setup", _settings)
	_main_menu.options_requested.connect(_show_options)
	_main_menu.multiplayer_requested.connect(_show_multiplayer_setup)
	_multiplayer_setup = MULTIPLAYER_SETUP_SCRIPT.new() as MultiplayerSetup
	_multiplayer_setup.name = "MultiplayerSetup"
	add_child(_multiplayer_setup)
	_multiplayer_setup.setup(_settings)
	_multiplayer_setup.start_requested.connect(_on_multiplayer_start)
	_multiplayer_setup.back_requested.connect(_on_multiplayer_back)
	_pause_menu.options_requested.connect(_show_options)
	_options_screen.connect("back_requested", _hide_options)
	_watercraft_select = WATERCRAFT_SELECT_SCRIPT.new() as WatercraftSelect
	_watercraft_select.name = "WatercraftSelect"
	add_child(_watercraft_select)
	_watercraft_select.setup(_settings)
	_watercraft_select.confirmed.connect(_on_watercraft_confirmed)
	_watercraft_select.cancelled.connect(_on_watercraft_cancelled)


## Alle Joypad-Events der InputMap auf Pad 0 festlegen. Sonst steuern die
## Paeds 2/3 (P3/P4) zusaetzlich Spieler 1 ueber die globalen Actions.
## P2-P4 lesen ihre Device-Werte direkt in JetSki._gather_assigned_gamepad_controls().
func _scope_joypad_actions() -> void:
	for action: StringName in InputMap.get_actions():
		var joypad_events: Array[InputEvent] = []
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				joypad_events.append(event)
		for event: InputEvent in joypad_events:
			InputMap.action_erase_event(action, event)
			event.device = 0
			InputMap.action_add_event(action, event)


func _show_multiplayer_setup() -> void:
	if _multiplayer_setup == null:
		return
	_main_menu.hide_menu()
	_multiplayer_setup.call("show_setup")


func _on_multiplayer_back() -> void:
	if _multiplayer_setup != null:
		_multiplayer_setup.call("hide_setup")
	_main_menu.show_menu(_match_started)
	_main_menu.call_deferred("refocus")


func _on_multiplayer_start() -> void:
	_settings.set_mode(MatchManager.Mode.LOCAL)
	_start_match()


func _show_options() -> void:
	if _options_screen == null:
		return
	_music_before_options = AudioManager.instance.current_music_track() if AudioManager.instance != null else -1
	_options_screen.call("show_options")
	if _audio != null:
		_audio.call("play_music_track", AudioManager.MusicTrack.OPTIONS, 0.8)


func _hide_options() -> void:
	if _options_screen != null:
		_options_screen.call("hide_options")
	# Beim Zurueck sofort speichern, falls der Debounce-Timer bei Pause noch lief.
	_save_settings()
	if _audio != null and _music_before_options >= 0:
		_audio.call("play_music_track", _music_before_options, 0.8)
		_music_before_options = -1
	if _pause_menu != null and _pause_menu.visible:
		_pause_menu.call_deferred("refocus")
	elif _main_menu != null and _main_menu.visible:
		_main_menu.call_deferred("refocus")


## Start-Cover wird einmalig nach dem Menue-Aufbau eingehaengt: es liegt
## ueber allen Dialogen, verbraucht den ersten Start/A-Druck und lasst danach
## das (bereits fokussierte) Hauptmenue bedienbar.
## Die Musik startet bereits mit dem Cover; der Ansager kommt erst nach
## 3 s. Timer ist pausen- und time_scale-fest, damit die Verzoegerung stimmt.
func _create_startup_voice_timer() -> void:
	_startup_voice_timer = Timer.new()
	_startup_voice_timer.name = "StartupVoiceTimer"
	_startup_voice_timer.one_shot = true
	_startup_voice_timer.wait_time = 3.0
	_startup_voice_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_startup_voice_timer.ignore_time_scale = true
	add_child(_startup_voice_timer)
	_startup_voice_timer.timeout.connect(_on_startup_voice_timeout)
	_startup_voice_timer.start()


func _on_startup_voice_timeout() -> void:
	if _audio != null:
		_audio.call("play_startup_voice")


func _create_cover_splash() -> void:
	_cover = COVER_SPLASH_SCRIPT.new() as CoverSplash
	_cover.name = "CoverSplash"
	add_child(_cover)
	_cover.dismissed.connect(_on_cover_dismissed)


func _on_cover_dismissed() -> void:
	# Schnell gestartet: Ansager nicht mehr mitten ins Match spielen lassen.
	if _startup_voice_timer != null:
		_startup_voice_timer.stop()
	_startup_cover_pending = false
	# Intro-Musik endet mit dem Cover; ab Hauptmenü läuft options.ogg.
	if _audio != null:
		_audio.call("play_music_track", AudioManager.MusicTrack.OPTIONS, 0.8)
	if _main_menu != null:
		_main_menu.call_deferred("refocus")


## Verteilte Texte nach einem Sprachwechsel neu anwenden. Alle Screens werden
## ohnehin zur Laufzeit gebaut, daher genuegt ein erneutes Auftragen der
## WlI18n-Texte auf die vorhandenen Controls — kein Szenen-Neustart noetig.
func _refresh_localization() -> void:
	for screen: CanvasLayer in [
		_main_menu as CanvasLayer,
		_pause_menu as CanvasLayer,
		_results as CanvasLayer,
		_options_screen as CanvasLayer,
		_countdown as CanvasLayer,
		_goal_celebration as CanvasLayer,
		_training_overlay as CanvasLayer,
		_update_dialog as CanvasLayer,
		_multiplayer_setup as CanvasLayer,
		_watercraft_select as CanvasLayer,
		_hud as CanvasLayer,
	]:
		if is_instance_valid(screen) and screen.has_method("refresh_localization"):
			screen.call("refresh_localization")


func _create_overlay_screens() -> void:
	_update_checker = UPDATE_CHECKER_SCRIPT.new() as UpdateChecker
	_update_checker.name = "UpdateChecker"
	add_child(_update_checker)
	_update_dialog = UPDATE_DIALOG_SCRIPT.new()
	_update_dialog.name = "UpdateDialog"
	add_child(_update_dialog)
	_update_dialog.call("setup", _update_checker)

	_countdown = COUNTDOWN_OVERLAY_SCRIPT.new()
	_countdown.name = "CountdownOverlay"
	add_child(_countdown)
	_match_manager.connect("countdown_tick", Callable(_countdown, "set_remaining"))

	_goal_celebration = GOAL_CELEBRATION_SCRIPT.new()
	_goal_celebration.name = "GoalCelebration"
	add_child(_goal_celebration)

	_training_overlay = TRAINING_OVERLAY_SCRIPT.new()
	_training_overlay.name = "TrainingOverlay"
	add_child(_training_overlay)
	_training_overlay.call("setup", _match_manager)

	_match_manager.connect("goal_scored", _on_match_goal)

	_transition = TRANSITION_OVERLAY_SCRIPT.new()
	_transition.name = "TransitionOverlay"
	add_child(_transition)

	if DevTools.enabled:
		_tune_panel = PHYSICS_TUNE_PANEL_SCRIPT.new() as PhysicsTunePanel
		_tune_panel.name = "PhysicsTunePanel"
		add_child(_tune_panel)
		_tune_panel.call("setup", self, _jet_ski, _ball as GameBall)


## Echtzeit-Timer trotz Engine.time_scale, damit die Zeitlupe sauber endet.
func _update_goal_presentation(delta: float) -> void:
	var real_delta: float = delta / maxf(Engine.time_scale, 0.01)
	if _goal_slowmo_timer > 0.0:
		_goal_slowmo_timer -= real_delta
		if _goal_slowmo_timer <= 0.0:
			Engine.time_scale = 1.0
	if _goal_cam_timer > 0.0:
		_goal_cam_timer -= real_delta
		if _goal_cam_timer <= 0.0 and is_instance_valid(_camera):
			_camera.call("set_ball_cam_enabled", _saved_ball_cam)


func _on_match_goal(scoring_team: int) -> void:
	if is_instance_valid(_camera):
		_saved_ball_cam = bool(_camera.call("is_ball_cam_enabled"))
		_camera.call("set_ball_cam_enabled", true)
		_goal_cam_timer = goal_cam_sec
	Engine.time_scale = maxf(goal_slowmo_scale, 0.05)
	_goal_slowmo_timer = goal_slowmo_sec
	if _goal_celebration != null:
		_goal_celebration.call("show_goal", scoring_team)
	if _audio != null:
		_audio.call("play_crowd", 1.8)
		_audio.call("duck_music", -8.0, 0.9)
		_audio.call("play_ui", AudioManager.Event.VOICE_GOAL, -4.0)


## Godot 4's built-in ui_accept has no gamepad button, and ui_cancel defaults to
## JOY_BUTTON_B which this project already uses for boost / air-roll right.
## Fix both in memory so project.godot stays untouched: A confirms menus, B is
## left to the jet-ski, and pause listens to Escape (ui_cancel) plus Start.
func _ensure_menu_input_actions() -> void:
	if not InputMap.has_action("ui_accept"):
		InputMap.add_action("ui_accept")
	var has_a_button: bool = false
	for event: InputEvent in InputMap.action_get_events("ui_accept"):
		if event is InputEventJoypadButton:
			var button: InputEventJoypadButton = event as InputEventJoypadButton
			if button.button_index == JOY_BUTTON_A:
				has_a_button = true
	if not has_a_button:
		var a_event: InputEventJoypadButton = InputEventJoypadButton.new()
		a_event.button_index = JOY_BUTTON_A
		InputMap.action_add_event("ui_accept", a_event)

	var to_remove: Array[InputEvent] = []
	for event: InputEvent in InputMap.action_get_events("ui_cancel"):
		if event is InputEventJoypadButton:
			var cancel_button: InputEventJoypadButton = event as InputEventJoypadButton
			if cancel_button.button_index == JOY_BUTTON_B:
				to_remove.append(event)
	for event: InputEvent in to_remove:
		InputMap.action_erase_event("ui_cancel", event)


## Baut die Team-Listen aus den Slot-Indizes: gerade Slots -> Team A,
## ungerade -> Team B. Geparkte Slots werden ignoriert.
func _build_teams(mode: int) -> Dictionary:
	var team_a: Array[JetSki] = []
	var team_b: Array[JetSki] = []
	if mode == MatchManager.Mode.LOCAL or mode == MatchManager.Mode.LOCAL_SPLIT:
		var count: int = (
			clampi(_settings.multiplayer_players, 2, 4)
			if mode == MatchManager.Mode.LOCAL
			else clampi(_settings.local_players, 2, 4)
		)
		# Der alte Split-Pfad entparkt bei fill_bots alle vier Slots; das Roster
		# muss dieselbe Anzahl abdecken, sonst bleibt P4 ohne Team/Stats.
		var active_count: int = (
			count if mode == MatchManager.Mode.LOCAL
			else (_all_skis.size() if _settings.fill_bots else count)
		)
		for index: int in range(mini(active_count, _all_skis.size())):
			var ski: JetSki = _all_skis[index]
			if not is_instance_valid(ski) or not ski.visible:
				continue
			if index % 2 == 0:
				team_a.append(ski)
			else:
				team_b.append(ski)
	elif mode == MatchManager.Mode.TWO_V_TWO:
		team_a.append(_all_skis[0])
		team_a.append(_all_skis[2])
		team_b.append(_all_skis[1])
		team_b.append(_all_skis[3])
	else:
		team_a.append(_jet_ski)
		if mode != MatchManager.Mode.TRAINING:
			team_b.append(_opponent_ski)
	return {"a": team_a, "b": team_b}


## Mehrspieler-Roster: pro Slot Mensch oder Bot. Ein Slot ab 1 wird nur dann
## als Mensch uebernommen, wenn der zugehoerige Gamepad realmente verbunden ist;
## sonst faehrt ein Bot (sonst waere die Kamera nicht steuerbar).
func _apply_local_roster() -> void:
	var count: int = clampi(_settings.multiplayer_players, 2, 4)
	var pads: Array[int] = Input.get_connected_joypads()
	for index: int in range(_all_skis.size()):
		var ski: JetSki = _all_skis[index]
		var active: bool = index < count
		var human: bool = active and _settings.is_slot_human(index)
		if index > 0 and human and not pads.has(index):
			human = false
		_local_human_slots[index] = human
		ski.call("set_parked", not active)
		ski.set("is_player_controlled", human)
		ski.call("set_player_input", index, -1 if index == 0 else index)
	_update_decor_visibility()


func _bot_for_slot(index: int) -> Node:
	match index:
		0:
			return _bot_a
		1:
			return _bot
		2:
			return _extra_bots[0] if _extra_bots.size() > 0 else null
		_:
			return _extra_bots[1] if _extra_bots.size() > 1 else null


func _apply_local_mode(split: bool) -> void:
	var teams: Dictionary = _build_teams(MatchManager.Mode.LOCAL)
	_arena.call("set_participants", _ball, teams["a"], teams["b"])
	_match_manager.call("set_teams", teams["a"], teams["b"])
	_match_manager.call("set_mode", MatchManager.Mode.LOCAL)
	var focus: JetSki = _jet_ski
	var use_split: bool = split
	if split:
		# Jeder aktive Slot bekommt eine Ansicht — auch bot-gesteuerte. Sonst
		# fehlt z. B. bei nur einem Gamepad die P2-Ansicht komplett.
		var views: int = clampi(_settings.multiplayer_players, 2, 4)
		if int(_split_screen.get("_player_count")) != views:
			_split_screen.setup(_all_skis, _ball, views)
		if (_split_screen.get("_cameras") as Array).is_empty():
			push_warning("Split requested but no view cameras were built; using single view")
			use_split = false
	if use_split:
		_split_screen.activate()
		_camera.current = false
		_camera.set("use_input", false)
		_hud.visible = false
	else:
		_split_screen.deactivate()
		_camera.current = true
		_camera.set("use_input", true)
		_hud.visible = true
		_camera.call("set_targets", focus, _ball)
		_camera.call("snap_to_target")
		_hud.call(
			"setup", _match_manager, focus, _ball, _camera,
			_all_skis, _arena, null, focus
		)
	_apply_bot_processing()


## Applies the selected mode to every participant before a match starts.
## Bot vs. Bot keeps both hulls alive and visible: the "player" hull is driven
## by Bot A, so only human input is disabled while its physics, audio and spray
## stay active. Camera/HUD follow the team-B bot as the spectator focus.
func _apply_mode(mode: int) -> void:
	var split: bool = (
		mode == MatchManager.Mode.LOCAL_SPLIT
		or (mode == MatchManager.Mode.LOCAL and _settings.multiplayer_split)
	)
	_update_decor_visibility()
	if mode == MatchManager.Mode.LOCAL:
		_apply_local_roster()
		_apply_local_mode(split)
		return
	if split:
		_apply_split_players()
		var teams: Dictionary = _build_teams(mode)
		_arena.call("set_participants", _ball, teams["a"], teams["b"])
		_match_manager.call("set_teams", teams["a"], teams["b"])
		_match_manager.call("set_mode", mode)
		_split_screen.activate()
		_camera.current = false
		# Die Hauptkamera darf in geteilten Views keinen Input mehr polln.
		_camera.set("use_input", false)
		_hud.visible = false
		_apply_bot_processing()
		return

	if mode == MatchManager.Mode.TWO_V_TWO:
		_apply_two_v_two(mode)
		return

	_split_screen.deactivate()
	_camera.current = true
	_camera.set("use_input", true)
	_hud.visible = true
	var bot_vs_bot: bool = mode == MatchManager.Mode.BOT_VS_BOT
	var versus_bot: bool = mode == MatchManager.Mode.ONE_V_ONE or bot_vs_bot

	for ski: JetSki in _all_skis:
		ski.call("set_parked", ski != _jet_ski and ski != _opponent_ski)
	_opponent_ski.call("set_parked", not versus_bot)
	# Bot A drives the former player hull, so it must stay visible, physical and
	# audible; only human input is switched off.
	_jet_ski.call("set_parked", false)
	_jet_ski.set("is_player_controlled", not bot_vs_bot)
	_jet_ski.call("set_player_input", 0, -1)
	_opponent_ski.call("set_player_input", 1, -1)
	_bot.set_physics_process(versus_bot and _match_active)
	_bot_a.set_physics_process(bot_vs_bot and _match_active)
	for bot: Node in _extra_bots:
		bot.set_physics_process(false)
	# Both bots must be reset to their kickoff sides on a kickoff / goal.
	var teams: Dictionary = _build_teams(mode)
	_arena.call("set_participants", _ball, teams["a"], teams["b"])
	_match_manager.call("set_teams", teams["a"], teams["b"])
	_match_manager.call("set_mode", mode)

	var focus_ski: RigidBody3D = _opponent_ski if bot_vs_bot else _jet_ski
	_camera.call("set_targets", focus_ski, _ball)
	_camera.call("snap_to_target")
	_hud.call(
		"setup", _match_manager, focus_ski, _ball, _camera,
		_all_skis, _arena, null, _jet_ski
	)


## 2v2: Slot 1 ist der Spieler, alle anderen Slots werden von Bots gefahren.
func _apply_two_v_two(mode: int) -> void:
	_split_screen.deactivate()
	_camera.current = true
	_camera.set("use_input", true)
	_hud.visible = true
	for ski: JetSki in _all_skis:
		ski.call("set_parked", false)
	_jet_ski.set("is_player_controlled", true)
	for index: int in range(1, _all_skis.size()):
		_all_skis[index].set("is_player_controlled", false)
	_bot.set_physics_process(_match_active)
	_bot_a.set_physics_process(false)
	for bot: Node in _extra_bots:
		bot.set_physics_process(_match_active)

	var teams: Dictionary = _build_teams(mode)
	_arena.call("set_participants", _ball, teams["a"], teams["b"])
	_match_manager.call("set_teams", teams["a"], teams["b"])
	_match_manager.call("set_mode", mode)
	_camera.call("set_targets", _jet_ski, _ball)
	_camera.call("snap_to_target")
	_hud.call(
		"setup", _match_manager, _jet_ski, _ball, _camera,
		_all_skis, _arena, null, _jet_ski
	)


## Enables [member MatchSettings.local_players] human slots; remaining slots
## are either bot-driven or parked, depending on fill_bots.
## Kulisse bleibt bei 1–2 Views (auch 2-Spieler-Split und 2v2) sichtbar.
## Erst ab 3 geteilten Views wird sie aus Performance-Grunden ausgeblendet;
## Beleuchtung und Sky bleiben in jedem Fall aktiv.
func _update_decor_visibility() -> void:
	if not is_instance_valid(_coast):
		return
	var mode: int = _settings.mode
	var split: bool = (
		mode == MatchManager.Mode.LOCAL_SPLIT
		or (mode == MatchManager.Mode.LOCAL and _settings.multiplayer_split)
	)
	var players: int = (
		clampi(_settings.multiplayer_players, 2, 4)
		if mode == MatchManager.Mode.LOCAL
		else clampi(_settings.local_players, 2, 4)
	)
	var decor_visible: bool = not split or players <= 2
	_coast.call("set_decor_visible", decor_visible)
	if _ship_spawner != null:
		_ship_spawner.call("set_ship_visible", decor_visible)


func _apply_split_players() -> void:
	var count: int = clampi(_settings.local_players, 2, 4)
	if int(_split_screen.get("_player_count")) != count:
		_split_screen.setup(_all_skis, _ball, count)
	for index: int in range(_all_skis.size()):
		var ski: JetSki = _all_skis[index]
		var is_player: bool = index < count
		ski.call("set_parked", not (is_player or (_settings.fill_bots and index < 4)))
		ski.set("is_player_controlled", is_player)
		ski.call("set_player_input", index, -1 if index == 0 else index)
	_update_decor_visibility()


func start_local_split() -> void:
	_settings.set_mode(MatchManager.Mode.LOCAL_SPLIT)
	_start_match()


## Jeder Matchstart (Menue, Mehrspieler, Pause/Restart, Rematch, Dev) fuehrt
## zuerst ueber die Fahrzeugauswahl.
func _start_match() -> void:
	_open_watercraft_selection()


func _open_watercraft_selection() -> void:
	if _watercraft_select == null:
		_begin_match_now()
		return
	Engine.time_scale = 1.0
	_simulation_running = false
	_match_active = false
	_match_started = false
	_watercraft_selection_open = true
	if _startup_voice_timer != null:
		_startup_voice_timer.stop()
	_goal_slowmo_timer = 0.0
	_goal_cam_timer = 0.0
	_match_manager.call("set_match_running", false)
	if _transition != null:
		_transition.call("wipe")
	_main_menu.hide_menu()
	if _multiplayer_setup != null:
		_multiplayer_setup.call("hide_setup")
	_pause_menu.close()
	get_tree().paused = true
	_hide_results()
	if _countdown != null:
		_countdown.call("hide_overlay")
	if _goal_celebration != null:
		_goal_celebration.call("hide_goal")
	if _training_overlay != null:
		_training_overlay.call("set_training_visible", false)
	if _split_screen != null:
		_split_screen.call("deactivate")
	if _camera != null:
		_camera.call("set_countdown_hold", false)
	_watercraft_select.call(
		"show_select",
		_watercraft_slots_for_selection(),
		_watercraft_selection_uses_split()
	)
	if _audio != null:
		_audio.call("play_music_track", AudioManager.MusicTrack.WATERCRAFT_SELECT, 0.35)
		_audio.call("play_watercraft_select_voice")


func _watercraft_slots_for_selection() -> Array[int]:
	var slots: Array[int] = []
	if _settings == null:
		slots.append(0)
		return slots
	match _settings.mode:
		MatchManager.Mode.LOCAL:
			var players: int = clampi(_settings.multiplayer_players, 2, 4)
			for index: int in range(players):
				if index == 0 or _settings.is_slot_human(index):
					slots.append(index)
		MatchManager.Mode.LOCAL_SPLIT:
			var local_players: int = clampi(_settings.local_players, 2, 4)
			for index: int in range(local_players):
				slots.append(index)
		_:
			slots.append(0)
	if slots.is_empty():
		slots.append(0)
	return slots


## Splitscreen-Modi bekommen pro menschlichem Spieler einen eigenen
## Auswahlbereich mit separater Bestaetigung. Nicht-Split zeigt ebenfalls pro
## Spieler eine eigene 3D-Auswahlflaeche, nur ohne geteilte Ansicht.
func _watercraft_selection_uses_split() -> bool:
	if _settings == null:
		return false
	match _settings.mode:
		MatchManager.Mode.LOCAL_SPLIT:
			return _settings.local_players >= 2
		MatchManager.Mode.LOCAL:
			return _settings.multiplayer_split
		_:
			return false


func _apply_watercraft_selection() -> void:
	if _settings == null:
		return
	for index: int in range(_all_skis.size()):
		var ski: JetSki = _all_skis[index]
		if is_instance_valid(ski):
			ski.set_watercraft_variant(_settings.get_watercraft_slot(index))


func _on_watercraft_confirmed() -> void:
	_begin_match_now()


func _on_watercraft_cancelled() -> void:
	_watercraft_selection_open = false
	if _watercraft_select != null:
		_watercraft_select.call("hide_select")
	_show_main_menu()


func _begin_match_now() -> void:
	_watercraft_selection_open = false
	if _watercraft_select != null:
		_watercraft_select.call("hide_select")
	Engine.time_scale = 1.0
	get_tree().paused = false
	_simulation_running = true
	_startup_cover_pending = false
	if _startup_voice_timer != null:
		_startup_voice_timer.stop()
	_goal_slowmo_timer = 0.0
	_goal_cam_timer = 0.0
	if _transition != null:
		_transition.call("wipe")
	_apply_watercraft_selection()
	_apply_mode(_settings.mode)
	# Nach dem Menue zurueckgesetzte Systeme wieder aktivieren. apply_state()
	# wirkt auch dann, wenn sich die Gimmick-Flags seitdem nicht geaendert haben.
	if _environment_manager != null:
		_environment_manager.call("set_simulation_enabled", true)
	if _gimmick_manager != null:
		_gimmick_manager.call("apply_state")
	_match_manager.call("set_rules", _settings.goal_limit, _settings.mercy_goal_diff)
	# Waehrend des Matches nie Title/Options: zufaellige Match-Songs.
	_audio.call("play_random_match_track", 0.8)
	_match_manager.call("set_match_duration", _settings.duration_sec)
	_match_manager.call("restart")
	if _audio != null:
		_audio.call("play_random_prerace_voice")
	_settings.apply_all(_camera as MatchCamera)
	if _split_screen != null:
		_split_screen.call("apply_settings", _settings)
	_main_menu.hide_menu()
	_pause_menu.close()
	_hide_results()
	_match_active = true
	_match_started = true
	_pause_menu.set_match_active(true)
	_apply_bot_processing()
	_camera.call("snap_to_target")


## Bot processing follows the active mode and only ever runs during a match.
func _apply_bot_processing() -> void:
	var mode: int = _settings.mode
	if mode == MatchManager.Mode.LOCAL:
		var count: int = clampi(_settings.multiplayer_players, 2, 4)
		for index: int in range(count):
			var bot: Node = _bot_for_slot(index)
			if bot != null:
				bot.set_physics_process(
					not _local_human_slots[index] and _match_active
				)
		for index: int in range(count, 4):
			var unused: Node = _bot_for_slot(index)
			if unused != null:
				unused.set_physics_process(false)
		return
	if mode == MatchManager.Mode.TWO_V_TWO:
		_bot.set_physics_process(_match_active)
		_bot_a.set_physics_process(false)
		for bot: Node in _extra_bots:
			bot.set_physics_process(_match_active)
		return
	if mode == MatchManager.Mode.LOCAL_SPLIT:
		# Slots 1 and 2 are always human; only slots 3/4 can be bot-filled.
		_bot_a.set_physics_process(false)
		_bot.set_physics_process(false)
		var count: int = clampi(_settings.local_players, 2, 4)
		for index: int in range(_extra_bots.size()):
			_extra_bots[index].set_physics_process(
				_settings.fill_bots and count <= index + 2 and _match_active
			)
		return
	var versus_bot: bool = mode == MatchManager.Mode.ONE_V_ONE or mode == MatchManager.Mode.BOT_VS_BOT
	_bot.set_physics_process(versus_bot and _match_active)
	_bot_a.set_physics_process(mode == MatchManager.Mode.BOT_VS_BOT and _match_active)
	for bot: Node in _extra_bots:
		bot.set_physics_process(false)


## Dev-panel / hotkey entry points.
func toggle_dev_free_cam() -> void:
	if _dev_cam != null:
		_dev_cam.call("toggle")


func start_bot_vs_bot() -> void:
	_settings.set_mode(MatchManager.Mode.BOT_VS_BOT)
	_start_match()


func _resume_match() -> void:
	_main_menu.hide_menu()
	get_tree().paused = false
	_simulation_running = true
	_match_manager.call("set_match_running", true)
	_match_active = true
	_pause_menu.set_match_active(true)
	_apply_bot_processing()


func _show_main_menu() -> void:
	if (
		not OS.is_debug_build()
		and _settings.auto_updates
		and not _update_checked
		and _update_checker != null
	):
		_update_checked = true
		_update_checker.call("check")
	Engine.time_scale = 1.0
	_goal_slowmo_timer = 0.0
	_goal_cam_timer = 0.0
	_watercraft_selection_open = false
	if _watercraft_select != null:
		_watercraft_select.call("hide_select")
	_hide_options()
	if _transition != null:
		_transition.call("wipe")
	if _audio != null:
		var menu_track: int = (
			AudioManager.MusicTrack.TITLE if _startup_cover_pending
			else AudioManager.MusicTrack.OPTIONS
		)
		_audio.call("play_music_track", menu_track, 0.8)
	_pause_menu.set_match_active(false)
	if _countdown != null:
		_countdown.call("hide_overlay")
	if _goal_celebration != null:
		_goal_celebration.call("hide_goal")
	if _training_overlay != null:
		_training_overlay.call("set_training_visible", false)
	_hide_results()
	get_tree().paused = false
	_simulation_running = false
	if is_instance_valid(_coast):
		_coast.call("set_decor_visible", true)
	if _ship_spawner != null:
		_ship_spawner.call("set_ship_visible", true)
	_match_manager.call("set_match_running", false)
	_match_active = false

	# Alles, was unter dem Menue weiterlaufen koennte, bewusst stoppen:
	# Bots, alle Fahrzeuge inkl. P3/P4, Wellen-Impulse, Wetterwind und Viewports.
	_bot.set_physics_process(false)
	_bot_a.set_physics_process(false)
	for bot: Node in _extra_bots:
		bot.set_physics_process(false)
	for ski: JetSki in _all_skis:
		if is_instance_valid(ski):
			ski.call("set_controls_enabled", false)
			ski.call("set_parked", true)
	if _split_screen != null:
		_split_screen.call("deactivate")
	if _gimmick_manager != null:
		_gimmick_manager.call("deactivate_all")
	if _environment_manager != null:
		_environment_manager.call("set_simulation_enabled", false)
	if _wave_manager != null:
		_wave_manager.call("clear_dynamic_impulses")
	if is_instance_valid(_arena):
		# Ball einfrieren und alle Teilnehmer auf die Kickoff-Pose zurueck.
		_arena.call("force_kickoff", false)

	if _dev_cam != null:
		_dev_cam.call("set_active", false)
	# Kein Resume aus dem Hauptmenue: das Match ist beendet, nicht pausiert.
	_match_started = false
	_main_menu.show_menu(false)


func _on_pause_restart_requested() -> void:
	_start_match()


func _on_pause_main_menu_requested() -> void:
	_show_main_menu()


func _queue_settings_save() -> void:
	if _settings_save_timer != null:
		_settings_save_timer.start(0.5)


func _save_settings() -> void:
	if _settings != null:
		_settings.save_to_user()


func _on_quit_requested() -> void:
	_save_settings()
	get_tree().quit()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	# Auch beim Fenster-Schließen (ohne Menü-Klick) nichts verlieren.
	_save_settings()


func _bind_arena() -> void:
	_arena.call("set_participants", _ball, [_jet_ski], [_opponent_ski])
	_arena.connect("goal_scored", _on_goal_scored)
	_arena.connect("kickoff_started", _on_kickoff_started)


func _on_goal_scored(goal_index: int) -> void:
	if DevTools.enabled:
		print("Sandbox: goal event on side ", goal_index)


## The ball is hidden and frozen during COUNTDOWN, so the camera must not look
## at it until the timer expires and drop_ball_for_kickoff() releases it.
func _on_phase_changed(phase: int) -> void:
	if _camera != null:
		_camera.call("set_countdown_hold", phase == MatchManager.Phase.COUNTDOWN)
	if _countdown != null:
		if phase == MatchManager.Phase.COUNTDOWN:
			var seconds: int = maxi(ceili((_match_manager as MatchManager).get_phase_time_left()), 0)
			_countdown.call("set_remaining", seconds)
		else:
			_countdown.call("hide_overlay")
	if _training_overlay != null:
		_training_overlay.call(
			"set_training_visible",
			_match_active and _settings.mode == MatchManager.Mode.TRAINING
		)
	# Any restart path (results, pause menu, dev panel) leaves ENDED and must
	# clear a still-visible results overlay.
	if phase != MatchManager.Phase.ENDED:
		_hide_results()


func _on_kickoff_started() -> void:
	if _bot != null:
		_bot.call("reset")
	if _bot_a != null:
		_bot_a.call("reset")
	for bot: Node in _extra_bots:
		if bot != null:
			bot.call("reset")
	if _camera != null:
		_camera.call("snap_to_target")
	if _settings != null:
		_settings.apply_all(_camera as MatchCamera)
	if _gimmick_manager != null:
		_gimmick_manager.reset()


func _on_match_ended(_winner: int) -> void:
	if _gimmick_manager != null:
		_gimmick_manager.reset()
	if _audio != null:
		_audio.call("play_music_track", AudioManager.MusicTrack.SPLIT_RESULTS, 0.8)
		_audio.call(
			"play_ui",
			AudioManager.Event.VOICE_WIN if _winner == MatchManager.TEAM_A
			else AudioManager.Event.VOICE_LOSE,
			-4.0
		)
	_results_pending = true
	_show_results_after_delay()


## Brief pause so the final whistle and the "BLUE WINS" scoreboard land before
## the overlay covers the pitch. Guarded because a restart can happen first.
func _show_results_after_delay() -> void:
	await get_tree().create_timer(1.0).timeout
	if not _results_pending or not _match_active or _results == null:
		return
	_results.show_results()


func _hide_results() -> void:
	_results_pending = false
	if _results != null:
		_results.hide_results()
