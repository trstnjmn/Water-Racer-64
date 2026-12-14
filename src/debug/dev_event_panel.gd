class_name DevEventPanel
extends Window

signal debug_visual_toggled
## Togglebares Dev-Fenster (F3) als eigenes OS-Fenster, außerhalb des
## Spielfelds. F4-F7 feuern echte Systeme, F8 ist der Free-Cam-Hotkey.
##
## F3 shows or hides it. Buttons and F4-F7 shortcuts fire the project's real
## systems directly (ship, cross waves, match loop, ball, boost, audio), so a
## match can be exercised without restarting the scene. Everything is built in
## code, runs with PROCESS_MODE_ALWAYS (usable while paused), and every trigger
## guards its target with is_instance_valid()/has_method() so a missing system
## never crashes the dev build.
##
## Weather, time of day and gimmicks are Spec 2.4 "later phases" and are not
## implemented yet; their buttons are present but disabled and labelled as such.

const TOGGLE_ACTION: StringName = &"dev_panel_toggle"
const SHIP_ACTION: StringName = &"dev_ship"
const KICKOFF_ACTION: StringName = &"dev_kickoff"
const BALL_ACTION: StringName = &"dev_ball"
const BOOST_ACTION: StringName = &"dev_boost"

const PANEL_WIDTH: float = 330.0
const PANEL_MARGIN: float = 14.0

var _arena: WaveArena = null
var _ball: GameBall = null
var _ski: JetSki = null
var _manager: MatchManager = null
var _spawner: WaveShipSpawner = null
var _settings: MatchSettings = null
var _gimmicks: GimmickManager = null
var _sandbox: Node = null
var _clock: float = 0.0
var _status: Label


func _init() -> void:
	initial_position = Window.WINDOW_INITIAL_POSITION_ABSOLUTE
	title = "Wave League — Dev-Panel (F3)"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	always_on_top = true
	size = Vector2i(440, 700)
	var main_pos: Vector2i = DisplayServer.window_get_position(DisplayServer.MAIN_WINDOW_ID)
	var main_size: Vector2i = DisplayServer.window_get_size(DisplayServer.MAIN_WINDOW_ID)
	position = main_pos + Vector2i(main_size.x + 24, 40)
	_ensure_dev_actions()
	_build_ui()
	visible = false


## Nullable by design: a dev scene may omit any of these systems.
func setup(
	arena: WaveArena,
	ball: GameBall,
	ski: JetSki,
	manager: MatchManager,
	spawner: WaveShipSpawner,
	settings: MatchSettings,
	gimmicks: GimmickManager,
	sandbox: Node
) -> void:
	_arena = arena
	_ball = ball
	_ski = ski
	_manager = manager
	_spawner = spawner
	_settings = settings
	_gimmicks = gimmicks
	_sandbox = sandbox


func set_simulation_time(clock: float) -> void:
	_clock = clock


## Applies the options-panel state. F3 can still toggle locally afterwards.
func set_overlay_enabled(enabled: bool) -> void:
	visible = enabled
	if enabled:
		_set_status("Dev-Overlay  |  F9 Schiff  F5 Kickoff  F6 Ball  F7 Boost  F8 Free-Cam")


func toggle() -> void:
	visible = not visible
	if visible:
		_set_status("Dev-Overlay  |  F9 Schiff  F5 Kickoff  F6 Ball  F7 Boost  F8 Free-Cam")


func _ensure_dev_actions() -> void:
	_add_key_action(TOGGLE_ACTION, KEY_F3)
	_add_key_action(SHIP_ACTION, KEY_F9)
	_add_key_action(KICKOFF_ACTION, KEY_F5)
	_add_key_action(BALL_ACTION, KEY_F6)
	_add_key_action(BOOST_ACTION, KEY_F7)


func _add_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			if key.physical_keycode == keycode:
				return
	var new_event: InputEventKey = InputEventKey.new()
	new_event.physical_keycode = keycode
	InputMap.action_add_event(action, new_event)


func _valid(node: Object) -> bool:
	return node != null and is_instance_valid(node)


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = "› " + text


func _input(event: InputEvent) -> void:
	# Dieses Fenster ist bewusst Tastatur/Maus-only: ein Gamepad darf hier
	# keine Buttons oder Slider auslösen (passiert sonst versehentlich im Match).
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# F3/F4/F8 liegen jetzt in GameRoot, damit sie auch bei geschlossenem
	# Fenster funktionieren. Hier nur die Auslöser im sichtbaren Fenster.
	if not visible or _clock < 0.0:
		return
	if event.is_action_pressed(SHIP_ACTION):
		_trigger_ship_pass()
	elif event.is_action_pressed(KICKOFF_ACTION):
		_trigger_kickoff()
	elif event.is_action_pressed(BALL_ACTION):
		_trigger_ball_impulse()
	elif event.is_action_pressed(BOOST_ACTION):
		_trigger_boost_full()
	else:
		return
	get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "DevPanel"
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = PANEL_MARGIN
	panel.offset_top = PANEL_MARGIN
	panel.offset_right = PANEL_MARGIN + PANEL_WIDTH
	panel.offset_bottom = -PANEL_MARGIN
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.10, 0.92)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.name = "DevContent"
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)

	var title: Label = Label.new()
	title.text = "DEV EVENTS   (F3)"
	title.add_theme_font_size_override("font_size", 17)
	root.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "DevScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var content: VBoxContainer = VBoxContainer.new()
	content.name = "Sections"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

	_section(content, "DEV-KAMERA / MODUS")
	_button(content, "◇ Dev-Free-Cam (F8)", Callable(self, "_trigger_free_cam"))
	_section(content, "F8 · WASD/Pfeile bewegen · Q/E oder U/O Höhe · Shift schneller · rechte Maustaste umsehen")
	_button(content, "▷ Bot vs. Bot starten", Callable(self, "_trigger_bot_vs_bot"))

	_section(content, "SCHIFF & QUERWELLE")
	_button(content, "Schiff: nächste Seite  (F4)", Callable(self, "_trigger_ship_pass"))
	_button(content, "Schiffshorn", Callable(self, "_trigger_ship_horn"))
	_button(content, "Querwellen-Impuls", Callable(self, "_trigger_cross_wave"))

	_section(content, "MATCH")
	_button(content, "Kickoff-Reset  (F5)", Callable(self, "_trigger_kickoff"))
	_button(content, "Match neu starten", Callable(self, "_trigger_restart"))
	_button(content, "Tor Team A", Callable(self, "_trigger_goal_a"))
	_button(content, "Tor Team B", Callable(self, "_trigger_goal_b"))
	_button(content, "Overtime", Callable(self, "_trigger_overtime"))
	_button(content, "Match-Ende (Team A)", Callable(self, "_trigger_end"))
	_button(content, "Timer zurücksetzen", Callable(self, "_trigger_timer"))

	_section(content, "BALL & JET-SKI")
	_button(content, "Ball zur Mitte", Callable(self, "_trigger_ball_center"))
	_button(content, "Ball droppen", Callable(self, "_trigger_ball_drop"))
	_button(content, "Ball-Impuls  (F6)", Callable(self, "_trigger_ball_impulse"))
	_button(content, "Boost 100 %  (F7)", Callable(self, "_trigger_boost_full"))
	_button(content, "Boost 0 %", Callable(self, "_trigger_boost_empty"))
	_button(content, "Jetski zurücksetzen", Callable(self, "_trigger_ski_reset"))
	_button(content, "◇ Proben & Hitbox ein/aus", Callable(self, "_toggle_debug_visual"))

	_section(content, "AUDIO")
	_button(content, "Horn", Callable(self, "_audio_horn"))
	_button(content, "Countdown-Ton", Callable(self, "_audio_countdown"))
	_button(content, "Tor-Sound", Callable(self, "_audio_goal"))
	_button(content, "Boost-Pad-Sound", Callable(self, "_audio_pad"))

	_section(content, "UMWELT / WETTER")
	_button(content, "Sonniger Tag", Callable(self, "_trigger_time_sunny"))
	_button(content, "Sonnenuntergang", Callable(self, "_trigger_time_sunset"))
	_button(content, "Klar", Callable(self, "_trigger_weather_clear"))
	_button(content, "Regen", Callable(self, "_trigger_weather_rain"))
	_button(content, "Sturm", Callable(self, "_trigger_weather_storm"))

	_section(content, "GIMMICKS")
	for index: int in range(GimmickManager.COUNT):
		var label: String = GimmickManager.LABELS[index]
		_button(content, "◇ " + label + " ein/aus", Callable(self, "_toggle_gimmick").bind(index))
		_button(content, "▷ " + label + " auslösen", Callable(self, "_fire_gimmick").bind(index))

	_status = Label.new()
	_status.name = "DevStatus"
	_status.text = "› bereit"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 12)
	root.add_child(_status)


func _section(parent: VBoxContainer, text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func _button(parent: VBoxContainer, text: String, handler: Callable) -> Button:
	var button: Button = _make_button(parent, text)
	button.pressed.connect(handler)
	return button


func _toggle_debug_visual() -> void:
	debug_visual_toggled.emit()
	_set_status("Proben & Hitbox umgeschaltet")


func _make_button(parent: VBoxContainer, text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 30.0)
	button.focus_mode = Control.FOCUS_ALL
	parent.add_child(button)
	return button


# --- Dev camera / mode ----------------------------------------------------


func _trigger_free_cam() -> void:
	if not _valid(_sandbox) or not _sandbox.has_method("toggle_dev_free_cam"):
		_set_status("Sandbox fehlt")
		return
	_sandbox.call("toggle_dev_free_cam")
	_set_status("Dev-Free-Cam umgeschaltet (F8)")


func _trigger_bot_vs_bot() -> void:
	if not _valid(_sandbox) or not _sandbox.has_method("start_bot_vs_bot"):
		_set_status("Sandbox fehlt")
		return
	_sandbox.call("start_bot_vs_bot")
	_set_status("Bot vs. Bot gestartet")


# --- Ship & cross waves ---------------------------------------------------


func _ship() -> WaveShip:
	if not _valid(_spawner) or not _spawner.has_method("get_ship"):
		return null
	return _spawner.get_ship()


func _trigger_ship_pass() -> void:
	if not _valid(_spawner) or not _spawner.has_method("trigger_pass"):
		_set_status("Schiff-Spawner fehlt")
		return
	_spawner.trigger_pass(_clock)
	_set_status("Schiff: " + _spawner.get_current_route_label())


func _trigger_ship_horn() -> void:
	var ship: WaveShip = _ship()
	if ship == null or not ship.has_method("trigger_horn"):
		_set_status("Schiff fehlt")
		return
	ship.trigger_horn()
	_set_status("Schiffshorn ausgelöst")


func _trigger_cross_wave() -> void:
	var ship: WaveShip = _ship()
	if ship == null or not ship.has_method("trigger_cross_wave"):
		_set_status("Schiff fehlt")
		return
	ship.trigger_cross_wave()
	_set_status("Querwelle: " + str(ship.cross_wave_direction))


# --- Match ----------------------------------------------------------------


func _trigger_kickoff() -> void:
	if not _valid(_arena) or not _arena.has_method("force_kickoff"):
		_set_status("Arena fehlt")
		return
	_arena.force_kickoff()
	_set_status("Kickoff-Reset")


func _trigger_restart() -> void:
	if not _valid(_manager) or not _manager.has_method("restart"):
		_set_status("MatchManager fehlt")
		return
	_manager.restart()
	_set_status("Match neu gestartet")


func _trigger_goal_a() -> void:
	_trigger_goal(MatchManager.TEAM_A, "Team A")


func _trigger_goal_b() -> void:
	_trigger_goal(MatchManager.TEAM_B, "Team B")


func _trigger_goal(team: int, name: String) -> void:
	if not _valid(_manager) or not _manager.has_method("trigger_goal"):
		_set_status("MatchManager fehlt")
		return
	_manager.trigger_goal(team)
	_set_status("Tor " + name + " (nur PLAYING/OVERTIME)")


func _trigger_overtime() -> void:
	if not _valid(_manager) or not _manager.has_method("trigger_overtime"):
		_set_status("MatchManager fehlt")
		return
	_manager.trigger_overtime()
	_set_status("Overtime")


func _trigger_end() -> void:
	if not _valid(_manager) or not _manager.has_method("trigger_end_match"):
		_set_status("MatchManager fehlt")
		return
	_manager.trigger_end_match(MatchManager.TEAM_A)
	_set_status("Match-Ende")


func _trigger_timer() -> void:
	if not _valid(_manager) or not _manager.has_method("reset_match_timer"):
		_set_status("MatchManager fehlt")
		return
	_manager.reset_match_timer()
	_set_status("Timer zurückgesetzt")


# --- Ball & jet-ski -------------------------------------------------------


func _trigger_ball_center() -> void:
	if not _valid(_ball) or not _ball.has_method("reset_state"):
		_set_status("Ball fehlt")
		return
	_ball.reset_state(Vector3(0.0, 2.2, 0.0))
	_set_status("Ball zur Mitte")


func _trigger_ball_drop() -> void:
	if not _valid(_arena) or not _arena.has_method("drop_ball_for_kickoff"):
		_set_status("Arena fehlt")
		return
	_arena.drop_ball_for_kickoff()
	_set_status("Ball droppen")


func _trigger_ball_impulse() -> void:
	if not _valid(_ball) or not _ball.has_method("apply_central_impulse"):
		_set_status("Ball fehlt")
		return
	# The ball's water drag is strong enough to cancel an impulse in the same
	# physics tick. Lift it clear of the surface first so the kick is visible.
	_ball.freeze = false
	_ball.global_position.y = maxf(_ball.global_position.y, 3.0)
	_ball.apply_central_impulse(Vector3(0.0, 6.0, 18.0) * _ball.mass)
	_set_status("Ball-Impuls")


func _trigger_boost_full() -> void:
	_set_boost(100.0, "Boost 100 %")


func _trigger_boost_empty() -> void:
	_set_boost(0.0, "Boost 0 %")


func _set_boost(percent: float, label: String) -> void:
	if not _valid(_ski) or not _ski.has_method("set_boost_percent"):
		_set_status("Jetski fehlt")
		return
	_ski.set_boost_percent(percent)
	_set_status(label)


func _trigger_ski_reset() -> void:
	if not _valid(_ski) or not _ski.has_method("reset_state"):
		_set_status("Jetski fehlt")
		return
	var position: Vector3 = Vector3(0.0, 1.2, -12.0)
	var yaw: float = PI
	if _valid(_arena):
		position = _arena.jet_ski_kickoff_position
		yaw = _arena.jet_ski_kickoff_yaw
	_ski.reset_state(position, yaw)
	_set_status("Jetski zurückgesetzt")


# --- Environment ----------------------------------------------------------


func _trigger_time_sunny() -> void:
	_set_time(EnvironmentManager.TimeOfDay.SUNNY_DAY, "Sonniger Tag")


func _trigger_time_sunset() -> void:
	_set_time(EnvironmentManager.TimeOfDay.SUNSET_EVENING, "Sonnenuntergang")


func _set_time(value: int, label: String) -> void:
	if not _valid(_settings) or not _settings.has_method("set_time_of_day"):
		_set_status("MatchSettings fehlt")
		return
	_settings.set_time_of_day(value)
	_set_status("Umwelt: " + label)


func _trigger_weather_clear() -> void:
	_set_weather(EnvironmentManager.Weather.CLEAR, "Klar")


func _trigger_weather_rain() -> void:
	_set_weather(EnvironmentManager.Weather.RAIN, "Regen")


func _trigger_weather_storm() -> void:
	_set_weather(EnvironmentManager.Weather.STORM, "Sturm")


func _set_weather(value: int, label: String) -> void:
	if not _valid(_settings) or not _settings.has_method("set_weather"):
		_set_status("MatchSettings fehlt")
		return
	_settings.set_weather(value)
	_set_status("Umwelt: " + label)


# --- Gimmicks -------------------------------------------------------------


func _toggle_gimmick(index: int) -> void:
	if not _valid(_settings) or not _settings.has_method("set_gimmick"):
		_set_status("MatchSettings fehlt")
		return
	var enabled: bool = not _settings.is_gimmick_enabled(index)
	_settings.set_gimmick(index, enabled)
	_set_status("Gimmick " + GimmickManager.LABELS[index] + (": an" if enabled else ": aus"))


func _fire_gimmick(index: int) -> void:
	if not _valid(_gimmicks) or not _gimmicks.has_method("trigger"):
		_set_status("GimmickManager fehlt")
		return
	_gimmicks.trigger(index)
	_set_status("Gimmick ausgelöst: " + GimmickManager.LABELS[index])


# --- Audio ----------------------------------------------------------------


func _audio_horn() -> void:
	var audio: AudioManager = AudioManager.instance
	if audio == null or not audio.has_method("play_horn"):
		_set_status("AudioManager fehlt")
		return
	audio.play_horn(-2.0)
	_set_status("Audio: Horn")


func _audio_countdown() -> void:
	_play_ui(AudioManager.Event.COUNTDOWN, "Countdown-Ton")


func _audio_goal() -> void:
	_play_ui(AudioManager.Event.GOAL, "Tor-Sound")


func _audio_pad() -> void:
	_play_ui(AudioManager.Event.BOOST_PAD, "Boost-Pad-Sound")


func _play_ui(event: AudioManager.Event, label: String) -> void:
	var audio: AudioManager = AudioManager.instance
	if audio == null or not audio.has_method("play_ui"):
		_set_status("AudioManager fehlt")
		return
	audio.play_ui(event, -4.0, 1.0)
	_set_status("Audio: " + label)
