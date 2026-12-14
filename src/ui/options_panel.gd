class_name OptionsPanel
extends WlPanel
## Procedural options panel shared by the main menu and the pause menu.
## Blueprint-Stil (D03): abgeschrägtes Panel, Wireframe-Icons, Mono-Labels.
##
## Only options that actually drive existing systems are exposed. Time of day
## and weather are fully wired; the Spec 2.4 gimmicks remain "later phases" and
## are therefore not offered as dead buttons.

const PANEL_WIDTH: float = 430.0

var _settings: MatchSettings
var _time_option: OptionButton
var _weather_option: OptionButton
var _duration: OptionButton
var _goal_limit: OptionButton
var _mercy: OptionButton
var _language: OptionButton
var _quality: OptionButton
var _fov_slider: HSlider
var _camera_smooth_slider: HSlider
var _look_sensitivity_slider: HSlider
var _look_deadzone_slider: HSlider
var _remap_panel: InputRemapPanel
var _font_scale_slider: HSlider
var _infinite_boost: CheckButton
var _auto_updates: CheckButton
var _check_updates_button: Button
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

	var title: Label = _make_label(WlI18n.t("options.title"), 18)
	root.add_child(title)

	_duration = OptionButton.new()
	_duration.name = "DurationOption"
	_duration.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in MatchSettings.DURATION_LABELS:
		_duration.add_item(label)
	_duration.item_selected.connect(_on_duration_selected)
	root.add_child(_make_row(WlI18n.t("options.duration"), _duration, WlIcons.Icon.CLOCK))

	_goal_limit = OptionButton.new()
	_goal_limit.name = "GoalLimitOption"
	_goal_limit.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in MatchSettings.GOAL_LIMIT_LABELS:
		_goal_limit.add_item(label)
	_goal_limit.item_selected.connect(_on_goal_limit_selected)
	root.add_child(_make_row(WlI18n.t("options.goal_limit"), _goal_limit, WlIcons.Icon.GOAL))

	_mercy = OptionButton.new()
	_mercy.name = "MercyOption"
	_mercy.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in MatchSettings.MERCY_LABELS:
		_mercy.add_item(label)
	_mercy.item_selected.connect(_on_mercy_selected)
	root.add_child(_make_row(WlI18n.t("options.mercy"), _mercy, WlIcons.Icon.GOAL))

	_language = OptionButton.new()
	_language.name = "LanguageOption"
	_language.custom_minimum_size = Vector2(180.0, 0.0)
	_language.add_item("Deutsch")
	_language.add_item("English")
	_language.item_selected.connect(_on_language_selected)
	root.add_child(_make_row("Sprache / Language", _language, WlIcons.Icon.SOUND))

	root.add_child(_make_label("GRAFIK & KAMERA", 13))

	_quality = OptionButton.new()
	_quality.name = "GraphicsQuality"
	_quality.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in ["Niedrig", "Mittel", "Hoch"]:
		_quality.add_item(label)
	_quality.item_selected.connect(_on_quality_selected)
	root.add_child(_make_row(WlI18n.t("options.quality"), _quality, WlIcons.Icon.GEAR))

	_fov_slider = _make_slider(70.0, 130.0, 1.0)
	_fov_slider.value_changed.connect(_on_fov_changed)
	root.add_child(_make_row(WlI18n.t("options.fov"), _fov_slider, WlIcons.Icon.RADAR))

	_camera_smooth_slider = _make_slider(5.0, 35.0, 1.0)
	_camera_smooth_slider.value_changed.connect(_on_camera_smooth_changed)
	root.add_child(_make_row(WlI18n.t("options.camera"), _camera_smooth_slider, WlIcons.Icon.RADAR))

	_look_sensitivity_slider = _make_slider(0.4, 2.0, 0.05)
	_look_sensitivity_slider.value_changed.connect(_on_look_sensitivity_changed)
	root.add_child(_make_row(WlI18n.t("options.sensitivity"), _look_sensitivity_slider, WlIcons.Icon.INPUT))

	_look_deadzone_slider = _make_slider(0.02, 0.4, 0.01)
	_look_deadzone_slider.value_changed.connect(_on_look_deadzone_changed)
	root.add_child(_make_row(WlI18n.t("options.deadzone"), _look_deadzone_slider, WlIcons.Icon.INPUT))

	_remap_panel = InputRemapPanel.new()
	_remap_panel.name = "InputRemap"
	root.add_child(_remap_panel)

	_time_option = OptionButton.new()
	_time_option.name = "TimeOfDayOption"
	_time_option.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in EnvironmentManager.TIME_LABELS:
		_time_option.add_item(label)
	_time_option.item_selected.connect(_on_time_selected)
	root.add_child(_make_row(WlI18n.t("options.time"), _time_option, WlIcons.Icon.SUN))

	_weather_option = OptionButton.new()
	_weather_option.name = "WeatherOption"
	_weather_option.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in EnvironmentManager.WEATHER_LABELS:
		_weather_option.add_item(label)
	_weather_option.item_selected.connect(_on_weather_selected)
	root.add_child(_make_row(WlI18n.t("options.weather"), _weather_option, WlIcons.Icon.RAIN))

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
	root.add_child(_make_row(WlI18n.t("options.local_players"), _local_players, WlIcons.Icon.INPUT))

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

	root.add_child(_make_label("GAMEPLAY & UPDATES", 13))

	_infinite_boost = CheckButton.new()
	_infinite_boost.name = "InfiniteBoost"
	_infinite_boost.text = "Unendlich Boost (Pads ausgeblendet)"
	_infinite_boost.toggled.connect(_on_infinite_boost_toggled)
	root.add_child(_infinite_boost)

	_auto_updates = CheckButton.new()
	_auto_updates.name = "AutoUpdates"
	_auto_updates.text = "Automatisch nach Updates suchen"
	_auto_updates.toggled.connect(_on_auto_updates_toggled)
	root.add_child(_auto_updates)

	_check_updates_button = WlButton.new()
	_check_updates_button.name = "CheckUpdatesButton"
	_check_updates_button.text = "JETZT NACH UPDATE SUCHEN"
	_check_updates_button.custom_minimum_size = Vector2(0.0, 38.0)
	_check_updates_button.pressed.connect(_on_check_updates_pressed)
	root.add_child(_check_updates_button)

	_font_scale_slider = _make_slider(0.8, 1.6, 0.05)
	_font_scale_slider.value_changed.connect(_on_font_scale_changed)
	root.add_child(_make_row("Schriftgröße", _font_scale_slider, WlIcons.Icon.SOUND))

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
	_remap_panel.setup(settings)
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
	_language.select(clampi(_settings.language, 0, 1))
	_quality.select(clampi(_settings.graphics_quality, 0, 2))
	_fov_slider.set_value_no_signal(_settings.camera_fov)
	_camera_smooth_slider.set_value_no_signal(_settings.camera_stiffness)
	_look_sensitivity_slider.set_value_no_signal(_settings.look_sensitivity)
	_look_deadzone_slider.set_value_no_signal(_settings.look_deadzone)
	_time_option.select(_settings.time_of_day)
	_weather_option.select(_settings.weather)
	_ball_cam.set_pressed_no_signal(_settings.ball_cam_default)
	_local_players.select(clampi(_settings.local_players - 2, 0, 2))
	_fill_bots.set_pressed_no_signal(_settings.fill_bots)
	_reduce_motion.set_pressed_no_signal(_settings.reduce_motion)
	_ui_sound.set_pressed_no_signal(_settings.ui_sound_enabled)
	_font_scale_slider.set_value_no_signal(_settings.font_scale)
	_infinite_boost.set_pressed_no_signal(_settings.infinite_boost)
	_auto_updates.set_pressed_no_signal(_settings.auto_updates)
	for index: int in range(_gimmick_checks.size()):
		_gimmick_checks[index].set_pressed_no_signal(_settings.is_gimmick_enabled(index))
	for bus: StringName in _sliders:
		var slider: HSlider = _sliders[bus] as HSlider
		slider.set_value_no_signal(_settings.get_volume(bus))


func _make_slider(min_value: float, max_value: float, step: float) -> HSlider:
	var slider: HSlider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.custom_minimum_size = Vector2(260.0, 22.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return slider


func _on_infinite_boost_toggled(enabled: bool) -> void:
	if _settings != null:
		_settings.set_infinite_boost(enabled)


func _on_auto_updates_toggled(enabled: bool) -> void:
	if _settings != null:
		_settings.set_auto_updates(enabled)


func _on_check_updates_pressed() -> void:
	if UpdateChecker.instance != null:
		UpdateChecker.instance.check()


func _on_font_scale_changed(value: float) -> void:
	if _settings != null:
		_settings.set_font_scale(value)


func _on_language_selected(index: int) -> void:
	if _settings != null:
		_settings.set_language(index)


func _on_quality_selected(index: int) -> void:
	if _settings != null:
		_settings.set_graphics_quality(index)


func _on_fov_changed(value: float) -> void:
	if _settings != null:
		_settings.set_camera_fov(value)


func _on_camera_smooth_changed(value: float) -> void:
	if _settings != null:
		_settings.set_camera_stiffness(value)


func _on_look_sensitivity_changed(value: float) -> void:
	if _settings != null:
		_settings.set_look_sensitivity(value)


func _on_look_deadzone_changed(value: float) -> void:
	if _settings != null:
		_settings.set_look_deadzone(value)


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
