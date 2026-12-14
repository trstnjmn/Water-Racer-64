class_name OptionsPanel
extends WlPanel
## Procedural options panel shared by the main menu and the pause menu.
## Blueprint-Stil (D03): abgeschrägtes Panel, Wireframe-Icons, Mono-Labels.
##
## Only options that actually drive existing systems are exposed. Time of day
## and weather are fully wired; the Spec 2.4 gimmicks remain "later phases" and
## are therefore not offered as dead buttons.

const TITLE_TEXT: String = "OPTIONEN"
const PANEL_WIDTH: float = 430.0

var _settings: MatchSettings
var _time_option: OptionButton
var _weather_option: OptionButton
var _duration: OptionButton
var _goal_limit: OptionButton
var _mercy: OptionButton
var _ball_cam: CheckButton
var _local_players: OptionButton
var _fill_bots: CheckButton
var _reduce_motion: CheckButton
var _ui_sound: CheckButton
var _gimmick_checks: Array[CheckButton] = []
var _sliders: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	accent = WlPalette.CYAN
	padding = 18.0
	bevel = 8.0
	theme = WlType.build_theme()

	var root: VBoxContainer = VBoxContainer.new()
	root.name = "OptionsContent"
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var title: Label = _make_label(TITLE_TEXT, 18)
	root.add_child(title)

	_duration = OptionButton.new()
	_duration.name = "DurationOption"
	_duration.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in MatchSettings.DURATION_LABELS:
		_duration.add_item(label)
	_duration.item_selected.connect(_on_duration_selected)
	root.add_child(_make_row("Match-Dauer", _duration, WlIcons.Icon.CLOCK))

	_goal_limit = OptionButton.new()
	_goal_limit.name = "GoalLimitOption"
	_goal_limit.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in MatchSettings.GOAL_LIMIT_LABELS:
		_goal_limit.add_item(label)
	_goal_limit.item_selected.connect(_on_goal_limit_selected)
	root.add_child(_make_row("Tor-Limit", _goal_limit, WlIcons.Icon.GOAL))

	_mercy = OptionButton.new()
	_mercy.name = "MercyOption"
	_mercy.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in MatchSettings.MERCY_LABELS:
		_mercy.add_item(label)
	_mercy.item_selected.connect(_on_mercy_selected)
	root.add_child(_make_row("Mercy-Regel", _mercy, WlIcons.Icon.GOAL))

	_time_option = OptionButton.new()
	_time_option.name = "TimeOfDayOption"
	_time_option.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in EnvironmentManager.TIME_LABELS:
		_time_option.add_item(label)
	_time_option.item_selected.connect(_on_time_selected)
	root.add_child(_make_row("Tageszeit", _time_option, WlIcons.Icon.SUN))

	_weather_option = OptionButton.new()
	_weather_option.name = "WeatherOption"
	_weather_option.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in EnvironmentManager.WEATHER_LABELS:
		_weather_option.add_item(label)
	_weather_option.item_selected.connect(_on_weather_selected)
	root.add_child(_make_row("Wetter", _weather_option, WlIcons.Icon.RAIN))

	_ball_cam = CheckButton.new()
	_ball_cam.name = "BallCamDefault"
	_ball_cam.text = "Ball-Cam als Standard"
	_ball_cam.toggled.connect(_on_ball_cam_toggled)
	root.add_child(_ball_cam)

	_local_players = OptionButton.new()
	_local_players.name = "LocalPlayersOption"
	_local_players.custom_minimum_size = Vector2(180.0, 0.0)
	for count: int in [2, 3, 4]:
		_local_players.add_item("%d Spieler" % count)
	_local_players.item_selected.connect(_on_local_players_selected)
	root.add_child(_make_row("Lokale Spieler", _local_players, WlIcons.Icon.INPUT))

	_fill_bots = CheckButton.new()
	_fill_bots.name = "FillBots"
	_fill_bots.text = "Freie Slots mit Bots füllen"
	_fill_bots.toggled.connect(_on_fill_bots_toggled)
	root.add_child(_fill_bots)

	_reduce_motion = CheckButton.new()
	_reduce_motion.name = "ReduceMotion"
	_reduce_motion.text = "Bewegung reduzieren"
	_reduce_motion.toggled.connect(_on_reduce_motion_toggled)
	root.add_child(_reduce_motion)

	_ui_sound = CheckButton.new()
	_ui_sound.name = "UiSound"
	_ui_sound.text = "Menü-Töne"
	_ui_sound.toggled.connect(_on_ui_sound_toggled)
	root.add_child(_ui_sound)

	root.add_child(_make_label("GIMMICKS  (einzeln schaltbar)", 13))
	for index: int in range(GimmickManager.COUNT):
		var check: CheckButton = CheckButton.new()
		check.name = "Gimmick%d" % index
		check.text = GimmickManager.LABELS[index]
		check.toggled.connect(_on_gimmick_toggled.bind(index))
		root.add_child(check)
		_gimmick_checks.append(check)

	var volumes: Array[StringName] = [&"Master", &"SFX", &"Musik"]
	var buses: Array[StringName] = [&"Master", &"SFX", &"Music"]
	for index: int in range(volumes.size()):
		var slider: HSlider = HSlider.new()
		slider.name = "Volume%s" % buses[index]
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.custom_minimum_size = Vector2(260.0, 22.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(_on_volume_changed.bind(buses[index]))
		_sliders[buses[index]] = slider
		root.add_child(_make_row(String(volumes[index]) + "-Lautstärke", slider, WlIcons.Icon.SOUND))


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	_refresh()


## Re-reads shared settings, e.g. after the pause menu changed them.
func refresh() -> void:
	_refresh()


func _refresh() -> void:
	if _settings == null:
		return
	_duration.select(_settings.duration_index())
	_goal_limit.select(_settings.goal_limit_index())
	_mercy.select(_settings.mercy_index())
	_time_option.select(_settings.time_of_day)
	_weather_option.select(_settings.weather)
	_ball_cam.set_pressed_no_signal(_settings.ball_cam_default)
	_local_players.select(clampi(_settings.local_players - 2, 0, 2))
	_fill_bots.set_pressed_no_signal(_settings.fill_bots)
	_reduce_motion.set_pressed_no_signal(_settings.reduce_motion)
	_ui_sound.set_pressed_no_signal(_settings.ui_sound_enabled)
	for index: int in range(_gimmick_checks.size()):
		_gimmick_checks[index].set_pressed_no_signal(_settings.is_gimmick_enabled(index))
	for bus: StringName in _sliders:
		var slider: HSlider = _sliders[bus] as HSlider
		slider.set_value_no_signal(_settings.get_volume(bus))


func _make_row(text: String, control: Control, icon: int = -1) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if icon >= 0:
		var glyph: WlIcon = WlIcon.new()
		glyph.icon = icon
		glyph.tint = WlPalette.CYAN_DIM
		glyph.side = 22.0
		glyph.tooltip_text = WlIcons.icon_name(icon)
		row.add_child(glyph)
	var label: Label = _make_label(text, 14)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(control)
	return row


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", WlPalette.TEXT)
	return label


func _on_duration_selected(index: int) -> void:
	if _settings == null or index < 0 or index >= MatchSettings.DURATION_VALUES.size():
		return
	_settings.set_duration(MatchSettings.DURATION_VALUES[index])


func _on_goal_limit_selected(index: int) -> void:
	if _settings == null or index < 0 or index >= MatchSettings.GOAL_LIMIT_VALUES.size():
		return
	_settings.set_goal_limit(MatchSettings.GOAL_LIMIT_VALUES[index])


func _on_mercy_selected(index: int) -> void:
	if _settings == null or index < 0 or index >= MatchSettings.MERCY_VALUES.size():
		return
	_settings.set_mercy_goal_diff(MatchSettings.MERCY_VALUES[index])


func _on_time_selected(index: int) -> void:
	if _settings == null:
		return
	_settings.set_time_of_day(index)


func _on_weather_selected(index: int) -> void:
	if _settings == null:
		return
	_settings.set_weather(index)


func _on_ball_cam_toggled(enabled: bool) -> void:
	if _settings == null:
		return
	_settings.set_ball_cam_default(enabled)
	_settings.apply_all(get_viewport().get_camera_3d() as MatchCamera)


func _on_local_players_selected(index: int) -> void:
	if _settings == null:
		return
	_settings.set_local_players(index + 2)


func _on_fill_bots_toggled(enabled: bool) -> void:
	if _settings == null:
		return
	_settings.set_fill_bots(enabled)


func _on_reduce_motion_toggled(enabled: bool) -> void:
	if _settings == null:
		return
	_settings.set_reduce_motion(enabled)


func _on_ui_sound_toggled(enabled: bool) -> void:
	if _settings == null:
		return
	_settings.set_ui_sound(enabled)


func _on_gimmick_toggled(enabled: bool, index: int) -> void:
	if _settings == null:
		return
	_settings.set_gimmick(index, enabled)


func _on_volume_changed(value: float, bus: StringName) -> void:
	if _settings == null:
		return
	_settings.set_volume(bus, value)
