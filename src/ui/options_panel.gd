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
var _radar_visible: CheckButton
var _check_updates_button: Button
var _ball_cam: CheckButton
var _local_players: OptionButton
var _fill_bots: CheckButton
var _reduce_motion: CheckButton
var _ui_sound: CheckButton
var _gimmick_checks: Array[CheckButton] = []
var _sliders: Dictionary = {}
var _tabs: TabContainer
var _groups: Array[VBoxContainer] = []

## Controls mit uebersetzbarem Text, damit ein Sprachwechsel ohne Neuaufbau
## der Optionsseite wirkt (GameRoot._refresh_localization).
var _text_labels: Array[Label] = []
var _text_label_keys: Array[String] = []
var _text_buttons: Array[Button] = []
var _text_button_keys: Array[String] = []

const DURATION_KEYS: Array[String] = [
	"options.duration.2", "options.duration.3", "options.duration.5",
	"options.duration.unlimited"
]
const GOAL_LIMIT_KEYS: Array[String] = [
	"options.goal_limit.none", "options.goal_limit.3", "options.goal_limit.5",
	"options.goal_limit.7", "options.goal_limit.10"
]
const MERCY_KEYS: Array[String] = [
	"options.mercy.off", "options.mercy.3", "options.mercy.5", "options.mercy.7"
]
const QUALITY_KEYS: Array[String] = [
	"options.quality.low", "options.quality.medium", "options.quality.high"
]
const LANGUAGE_KEYS: Array[String] = ["options.language.de", "options.language.en"]
const GIMMICK_KEYS: Array[String] = [
	"options.gimmick.dolphin_waves", "options.gimmick.dolphin_opponent",
	"options.gimmick.ducks", "options.gimmick.whale"
]
const TAB_KEYS: Array[String] = [
	"options.tab.audio", "options.tab.game", "options.tab.graphics",
	"options.tab.controls", "options.tab.system"
]
const TAB_COUNT: int = 5


func is_capturing() -> bool:
	return _remap_panel != null and _remap_panel.is_capturing()


## LB/RB: Tabs wechseln, Fokus wandert in die neu sichtbare Gruppe.
func switch_tab(direction: int) -> void:
	if _tabs == null or TAB_COUNT == 0:
		return
	var next: int = posmod(_tabs.current_tab + direction, TAB_COUNT)
	_tabs.current_tab = next
	_focus_first_control(next)


func _focus_first_control(tab: int) -> void:
	if tab < 0 or tab >= _groups.size():
		return
	var candidates: Array[Node] = _groups[tab].find_children("*", "Control", true, false)
	for node: Node in candidates:
		var control: Control = node as Control
		if control != null and control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree():
			control.grab_focus()
			return


func _add_to_tab(index: int, node: Control) -> void:
	if index >= 0 and index < _groups.size():
		_groups[index].add_child(node)


## Blueprint-Look statt Godot-Standardtabs (weisse Unterlinie).
func _style_tabs() -> void:
	if _tabs == null:
		return
	var unselected: StyleBoxFlat = _make_tab_style(WlPalette.NAVY_DEEP, WlPalette.CYAN_DIM)
	var selected: StyleBoxFlat = _make_tab_style(
		WlPalette.alpha(WlPalette.CYAN, 0.18), WlPalette.CYAN
	)
	var hovered: StyleBoxFlat = _make_tab_style(
		WlPalette.alpha(WlPalette.CYAN_SOFT, 0.12), WlPalette.CYAN_SOFT
	)
	var panel_style: StyleBoxFlat = _make_tab_style(WlPalette.NAVY_DEEP, WlPalette.CYAN_DIM)
	_tabs.add_theme_stylebox_override("tab_selected", selected)
	_tabs.add_theme_stylebox_override("tab_unselected", unselected)
	_tabs.add_theme_stylebox_override("tab_hovered", hovered)
	_tabs.add_theme_stylebox_override("tab_disabled", unselected)
	_tabs.add_theme_stylebox_override("panel", panel_style)
	_tabs.add_theme_color_override("font_selected_color", WlPalette.CYAN)
	_tabs.add_theme_color_override("font_unselected_color", WlPalette.TEXT_MUTED)
	_tabs.add_theme_color_override("font_hovered_color", WlPalette.TEXT)
	_tabs.add_theme_color_override("font_disabled_color", WlPalette.TEXT_MUTED)
	_tabs.add_theme_font_override("font", WlType.font_display())
	_tabs.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)


func _make_tab_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style


func _on_tab_changed(tab: int) -> void:
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner == null or not is_ancestor_of(owner):
		return
	var current: Control = _groups[tab] if tab >= 0 and tab < _groups.size() else null
	if current == null or not current.is_ancestor_of(owner):
		owner.release_focus()


func _track_label(label: Label, key: String) -> void:
	_text_labels.append(label)
	_text_label_keys.append(key)
	label.text = WlI18n.t(key)


func _track_button(button: Button, key: String) -> void:
	_text_buttons.append(button)
	_text_button_keys.append(key)
	button.text = WlI18n.t(key)


func refresh_localization() -> void:
	if not is_node_ready():
		return
	for index: int in range(_text_labels.size()):
		if is_instance_valid(_text_labels[index]):
			_text_labels[index].text = WlI18n.t(_text_label_keys[index])
	for index: int in range(_text_buttons.size()):
		if is_instance_valid(_text_buttons[index]):
			_text_buttons[index].text = WlI18n.t(_text_button_keys[index])
	for index: int in range(_gimmick_checks.size()):
		if index < GIMMICK_KEYS.size():
			_gimmick_checks[index].text = WlI18n.t(GIMMICK_KEYS[index])
	_refresh_option_items()
	for index: int in range(_groups.size()):
		if index < TAB_KEYS.size():
			_groups[index].name = WlI18n.t(TAB_KEYS[index])
	if _remap_panel != null:
		_remap_panel.refresh_localization()


## OptionButton-Eintraege und Gimmick-Labels neu uebersetzen.
func _refresh_option_items() -> void:
	_set_items(_duration, DURATION_KEYS)
	_set_items(_goal_limit, GOAL_LIMIT_KEYS)
	_set_items(_mercy, MERCY_KEYS)
	_set_items(_quality, QUALITY_KEYS)
	_set_items(_language, LANGUAGE_KEYS)
	for index: int in range(3):
		_local_players.set_item_text(index, WlI18n.t("options.local_players_option") % (index + 2))


func _set_items(button: OptionButton, keys: Array[String]) -> void:
	for index: int in range(mini(button.item_count, keys.size())):
		button.set_item_text(index, WlI18n.t(keys[index]))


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

	var title: Label = _make_label("", 18)
	_track_label(title, "options.title")
	root.add_child(title)

	_tabs = TabContainer.new()
	_tabs.name = "OptionsTabs"
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(_on_tab_changed)
	_style_tabs()
	root.add_child(_tabs)
	for index: int in range(TAB_COUNT):
		var group: VBoxContainer = VBoxContainer.new()
		group.name = WlI18n.t(TAB_KEYS[index])
		group.add_theme_constant_override("separation", 10)
		_tabs.add_child(group)
		_groups.append(group)

	_duration = OptionButton.new()
	_duration.name = "DurationOption"
	_duration.custom_minimum_size = Vector2(180.0, 0.0)
	for key: String in DURATION_KEYS:
		_duration.add_item(WlI18n.t(key))
	_duration.item_selected.connect(_on_duration_selected)
	_add_to_tab(1, _make_row("options.duration", _duration, WlIcons.Icon.CLOCK))

	_goal_limit = OptionButton.new()
	_goal_limit.name = "GoalLimitOption"
	_goal_limit.custom_minimum_size = Vector2(180.0, 0.0)
	for key: String in GOAL_LIMIT_KEYS:
		_goal_limit.add_item(WlI18n.t(key))
	_goal_limit.item_selected.connect(_on_goal_limit_selected)
	_add_to_tab(1, _make_row("options.goal_limit", _goal_limit, WlIcons.Icon.GOAL))

	_mercy = OptionButton.new()
	_mercy.name = "MercyOption"
	_mercy.custom_minimum_size = Vector2(180.0, 0.0)
	for key: String in MERCY_KEYS:
		_mercy.add_item(WlI18n.t(key))
	_mercy.item_selected.connect(_on_mercy_selected)
	_add_to_tab(1, _make_row("options.mercy", _mercy, WlIcons.Icon.GOAL))

	_language = OptionButton.new()
	_language.name = "LanguageOption"
	_language.custom_minimum_size = Vector2(180.0, 0.0)
	for key: String in LANGUAGE_KEYS:
		_language.add_item(WlI18n.t(key))
	_language.item_selected.connect(_on_language_selected)
	_add_to_tab(4, _make_row("options.language", _language, WlIcons.Icon.SOUND))

	var graphics_label: Label = _make_label("", 13)
	_track_label(graphics_label, "options.graphics_camera")
	_add_to_tab(2, graphics_label)

	_quality = OptionButton.new()
	_quality.name = "GraphicsQuality"
	_quality.custom_minimum_size = Vector2(180.0, 0.0)
	for key: String in QUALITY_KEYS:
		_quality.add_item(WlI18n.t(key))
	_quality.item_selected.connect(_on_quality_selected)
	_add_to_tab(2, _make_row("options.quality", _quality, WlIcons.Icon.GEAR))

	_fov_slider = _make_slider(70.0, 130.0, 1.0)
	_fov_slider.value_changed.connect(_on_fov_changed)
	_add_to_tab(2, _make_row("options.fov", _fov_slider, WlIcons.Icon.RADAR))

	_camera_smooth_slider = _make_slider(5.0, 35.0, 1.0)
	_camera_smooth_slider.value_changed.connect(_on_camera_smooth_changed)
	_add_to_tab(2, _make_row("options.camera", _camera_smooth_slider, WlIcons.Icon.RADAR))

	_look_sensitivity_slider = _make_slider(0.4, 2.0, 0.05)
	_look_sensitivity_slider.value_changed.connect(_on_look_sensitivity_changed)
	_add_to_tab(2, _make_row("options.sensitivity", _look_sensitivity_slider, WlIcons.Icon.INPUT))

	_look_deadzone_slider = _make_slider(0.02, 0.4, 0.01)
	_look_deadzone_slider.value_changed.connect(_on_look_deadzone_changed)
	_add_to_tab(2, _make_row("options.deadzone", _look_deadzone_slider, WlIcons.Icon.INPUT))

	_remap_panel = InputRemapPanel.new()
	_remap_panel.name = "InputRemap"
	_add_to_tab(3, _remap_panel)

	_time_option = OptionButton.new()
	_time_option.name = "TimeOfDayOption"
	_time_option.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in EnvironmentManager.TIME_LABELS:
		_time_option.add_item(label)
	_time_option.item_selected.connect(_on_time_selected)
	_add_to_tab(1, _make_row("options.time", _time_option, WlIcons.Icon.SUN))

	_weather_option = OptionButton.new()
	_weather_option.name = "WeatherOption"
	_weather_option.custom_minimum_size = Vector2(180.0, 0.0)
	for label: String in EnvironmentManager.WEATHER_LABELS:
		_weather_option.add_item(label)
	_weather_option.item_selected.connect(_on_weather_selected)
	_add_to_tab(1, _make_row("options.weather", _weather_option, WlIcons.Icon.RAIN))

	_ball_cam = CheckButton.new()
	_ball_cam.name = "BallCamDefault"
	_track_button(_ball_cam, "options.ball_cam_default")
	_ball_cam.toggled.connect(_on_ball_cam_toggled)
	_add_to_tab(2, _ball_cam)

	_local_players = OptionButton.new()
	_local_players.name = "LocalPlayersOption"
	_local_players.custom_minimum_size = Vector2(180.0, 0.0)
	for count: int in [2, 3, 4]:
		_local_players.add_item(WlI18n.t("options.local_players_option") % count)
	_local_players.item_selected.connect(_on_local_players_selected)
	_add_to_tab(3, _make_row("options.local_players", _local_players, WlIcons.Icon.INPUT))

	_fill_bots = CheckButton.new()
	_fill_bots.name = "FillBots"
	_track_button(_fill_bots, "options.fill_bots_check")
	_fill_bots.toggled.connect(_on_fill_bots_toggled)
	_add_to_tab(3, _fill_bots)

	_reduce_motion = CheckButton.new()
	_reduce_motion.name = "ReduceMotion"
	_track_button(_reduce_motion, "options.reduce_motion_check")
	_reduce_motion.toggled.connect(_on_reduce_motion_toggled)
	_add_to_tab(4, _reduce_motion)

	_ui_sound = CheckButton.new()
	_ui_sound.name = "UiSound"
	_track_button(_ui_sound, "options.ui_sound_check")
	_ui_sound.toggled.connect(_on_ui_sound_toggled)
	_add_to_tab(0, _ui_sound)

	var gameplay_label: Label = _make_label("", 13)
	_track_label(gameplay_label, "options.gameplay_updates")
	_add_to_tab(1, gameplay_label)

	_infinite_boost = CheckButton.new()
	_infinite_boost.name = "InfiniteBoost"
	_track_button(_infinite_boost, "options.infinite_boost")
	_infinite_boost.toggled.connect(_on_infinite_boost_toggled)
	_add_to_tab(1, _infinite_boost)

	_auto_updates = CheckButton.new()
	_auto_updates.name = "AutoUpdates"
	_track_button(_auto_updates, "options.auto_updates")
	_auto_updates.toggled.connect(_on_auto_updates_toggled)
	_add_to_tab(4, _auto_updates)

	_radar_visible = CheckButton.new()
	_radar_visible.name = "RadarVisible"
	_track_button(_radar_visible, "options.radar_visible")
	_radar_visible.toggled.connect(_on_radar_visible_toggled)
	_add_to_tab(2, _radar_visible)

	_check_updates_button = WlButton.new()
	_check_updates_button.name = "CheckUpdatesButton"
	_track_button(_check_updates_button, "options.check_updates")
	_check_updates_button.custom_minimum_size = Vector2(0.0, 38.0)
	_check_updates_button.pressed.connect(_on_check_updates_pressed)
	_add_to_tab(4, _check_updates_button)

	_font_scale_slider = _make_slider(0.8, 1.6, 0.05)
	_font_scale_slider.value_changed.connect(_on_font_scale_changed)
	_add_to_tab(4, _make_row("options.font_scale", _font_scale_slider, WlIcons.Icon.SOUND))

	var gimmicks_label: Label = _make_label("", 13)
	_track_label(gimmicks_label, "options.gimmicks_label")
	_add_to_tab(1, gimmicks_label)
	for index: int in range(GimmickManager.COUNT):
		var check: CheckButton = CheckButton.new()
		check.name = "Gimmick%d" % index
		_track_button(check, GIMMICK_KEYS[index])
		check.toggled.connect(_on_gimmick_toggled.bind(index))
		_add_to_tab(1, check)
		_gimmick_checks.append(check)

	var volume_keys: Array[String] = ["options.master", "options.sfx", "options.music"]
	var buses: Array[StringName] = [&"Master", &"SFX", &"Music"]
	for index: int in range(volume_keys.size()):
		var slider: HSlider = HSlider.new()
		slider.name = "Volume%s" % buses[index]
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.custom_minimum_size = Vector2(260.0, 22.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(_on_volume_changed.bind(buses[index]))
		_sliders[buses[index]] = slider
		_add_to_tab(0, _make_row(volume_keys[index], slider, WlIcons.Icon.SOUND))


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
	_radar_visible.set_pressed_no_signal(_settings.radar_visible)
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


func _on_radar_visible_toggled(enabled: bool) -> void:
	if _settings != null:
		_settings.set_radar_visible(enabled)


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


func _make_row(label_key: String, control: Control, icon: int = -1) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if icon >= 0:
		var glyph: WlIcon = WlIcon.new()
		glyph.icon = icon
		glyph.tint = WlPalette.CYAN_DIM
		glyph.side = 22.0
		glyph.tooltip_text = WlIcons.icon_name(icon)
		row.add_child(glyph)
	var label: Label = _make_label("", 14)
	_track_label(label, label_key)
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
