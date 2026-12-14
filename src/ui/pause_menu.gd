class_name PauseMenu
extends CanvasLayer
## In-match pause overlay.
##
## Runs with PROCESS_MODE_ALWAYS so it stays operable while the scene tree is
## paused. Esc (ui_cancel) and the gamepad Start button toggle it. The tree's
## paused flag is always restored before any scene/menu transition.

signal resumed
signal restart_requested
signal main_menu_requested
signal options_requested

const PAUSE_START_ACTION: StringName = &"pause_start"
const PANEL_WIDTH: float = 560.0

var _settings: MatchSettings
var _match: MatchManager
var _active: bool = false
var _options_button: Button
var _resume_button: Button
var _restart_button: Button
var _menu_button: Button
var _title_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	_ensure_pause_start_action()
	_build_ui()
	visible = false


func setup(settings: MatchSettings, manager: MatchManager) -> void:
	_settings = settings
	_match = manager
	if not is_node_ready():
		await ready


## The sandbox enables this once a match is actually running.
func set_match_active(active: bool) -> void:
	_active = active
	if not active and visible:
		close()


func is_open() -> bool:
	return visible


func can_open() -> bool:
	# Also openable after the final whistle: the results overlay must never
	# become a dead end, Esc/Start has to stay a way back to the menu.
	return _active and _match != null


func toggle() -> void:
	if visible:
		close()
	elif can_open():
		open()


func open() -> void:
	if not can_open():
		return
	get_tree().paused = true
	visible = true
	_resume_button.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	_release_focus()


## Fokus nach dem Schließen der Options-Seite zurückgeben.
func refocus() -> void:
	if _resume_button != null:
		_resume_button.grab_focus()


func _release_focus() -> void:
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


## Polling rather than event handling: with PROCESS_MODE_ALWAYS this also runs
## while the tree is paused, and it works for keyboard, gamepad and synthetic
## input alike. Esc maps to the built-in ui_cancel action.
func _process(_delta: float) -> void:
	if not _active or OptionsScreen.is_open:
		return
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed(PAUSE_START_ACTION):
		toggle()


func _ensure_pause_start_action() -> void:
	if not InputMap.has_action(PAUSE_START_ACTION):
		InputMap.add_action(PAUSE_START_ACTION)
	for event: InputEvent in InputMap.action_get_events(PAUSE_START_ACTION):
		if event is InputEventJoypadButton:
			var button: InputEventJoypadButton = event as InputEventJoypadButton
			if button.button_index == JOY_BUTTON_START:
				return
	var new_event: InputEventJoypadButton = InputEventJoypadButton.new()
	new_event.button_index = JOY_BUTTON_START
	InputMap.action_add_event(PAUSE_START_ACTION, new_event)


func _build_ui() -> void:
	var root: Control = Control.new()
	root.name = "PauseRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.animate = false
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel: WlPanel = WlPanel.new()
	panel.name = "PausePanel"
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	panel.accent = WlPalette.CYAN
	panel.padding = 24.0
	panel.crosshairs = true
	center.add_child(panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.name = "PauseContent"
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)

	_title_label = Label.new()
	_title_label.text = WlI18n.t("pause.title")
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", 30)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_title_label)

	_resume_button = _make_button(WlI18n.t("pause.resume"), &"ResumeButton")
	_resume_button.pressed.connect(_on_resume_pressed)
	content.add_child(_resume_button)

	_restart_button = _make_button(WlI18n.t("pause.restart"), &"RestartButton")
	_restart_button.pressed.connect(_on_restart_pressed)
	content.add_child(_restart_button)

	_options_button = _make_button(WlI18n.t("pause.options"), &"OptionsButton")
	_options_button.pressed.connect(_on_options_pressed)
	content.add_child(_options_button)

	_menu_button = _make_button(WlI18n.t("pause.menu"), &"MainMenuButton")
	_menu_button.pressed.connect(_on_main_menu_pressed)
	content.add_child(_menu_button)


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("pause.title")
	_resume_button.text = WlI18n.t("pause.resume")
	_restart_button.text = WlI18n.t("pause.restart")
	_options_button.text = WlI18n.t("pause.options")
	_menu_button.text = WlI18n.t("pause.menu")


func _make_button(text: String, button_name: StringName) -> Button:
	var button: WlButton = WlButton.new()
	button.name = String(button_name)
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 40.0)
	button.focus_mode = Control.FOCUS_ALL
	return button


func _on_resume_pressed() -> void:
	close()
	resumed.emit()


func _on_restart_pressed() -> void:
	close()
	restart_requested.emit()


func _on_options_pressed() -> void:
	options_requested.emit()


func _on_main_menu_pressed() -> void:
	close()
	main_menu_requested.emit()
