class_name MainMenu
extends CanvasLayer
## Procedural, directly operable main menu.
##
## Blueprint-Stil (D03): Raster-Hintergrund, abgeschrägtes Panel, klare
## Fokus-Ringe. Die Signale und der externen Aufrufer bleiben unverändert.

signal start_requested
signal resume_requested
signal quit_requested
signal options_requested
signal multiplayer_requested

const TITLE_TEXT: String = "WAVE LEAGUE"
const PANEL_WIDTH: float = 680.0

var _settings: MatchSettings
var _panel: WlPanel
var _content: VBoxContainer
var _mode_select: ModeSelect
var _start_button: Button
var _resume_button: Button
var _options_button: Button
var _quit_button: Button
var _subtitle_label: Label


func _ready() -> void:
	layer = 20
	_build_ui()
	visible = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	_mode_select.select(clampi(settings.mode, 0, ModeSelect.LABEL_KEYS.size() - 1))


func _process(_delta: float) -> void:
	# Nach dem Schließen einer Unterseite darf nie ein „focus-loses" Menü
	# zurückbleiben — sonst wirken Tastatur und Gamepad tot.
	if not visible or OptionsScreen.is_open or UpdateDialog.is_open:
		return
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner == null or not is_ancestor_of(owner):
		_start_button.grab_focus()


func show_menu(can_resume: bool) -> void:
	visible = true
	_resume_button.disabled = not can_resume
	_start_button.grab_focus()


func hide_menu() -> void:
	visible = false
	_release_focus()


## A hidden CanvasLayer can keep a focused Button, which would swallow
## ui_accept / jump input during the match.
## Fokus nach dem Schließen der Options-Seite zurückgeben.
func refocus() -> void:
	if _start_button != null:
		_start_button.grab_focus()


func _release_focus() -> void:
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func _build_ui() -> void:
	var root: Control = Control.new()
	root.name = "MenuRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	var title_backdrop: TitleScreen = TitleScreen.new()
	title_backdrop.name = "TitleBackdrop"
	title_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_panel = WlPanel.new()
	_panel.name = "MenuPanel"
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	_panel.accent = WlPalette.CYAN
	_panel.padding = 26.0
	_panel.crosshairs = true
	center.add_child(_panel)

	_content = VBoxContainer.new()
	_content.name = "MenuContent"
	_content.add_theme_constant_override("separation", 12)
	_panel.add_child(_content)

	var title: Label = _make_label(TITLE_TEXT, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)
	_subtitle_label = _make_label(WlI18n.t("menu.subtitle"), 14)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	_content.add_child(_subtitle_label)

	_mode_select = ModeSelect.new()
	_mode_select.name = "ModeSelect"
	_mode_select.mode_selected.connect(_on_mode_selected)
	_content.add_child(_mode_select)

	_start_button = _make_button(WlI18n.t("menu.start"), &"StartButton")
	_start_button.pressed.connect(_on_start_pressed)
	_content.add_child(_start_button)

	_resume_button = _make_button(WlI18n.t("menu.resume"), &"ResumeButton")
	_resume_button.pressed.connect(_on_resume_pressed)
	_content.add_child(_resume_button)

	_options_button = _make_button(WlI18n.t("menu.options"), &"OptionsButton")
	_options_button.pressed.connect(_on_options_pressed)
	_content.add_child(_options_button)

	_quit_button = _make_button(WlI18n.t("menu.quit"), &"QuitButton")
	_quit_button.pressed.connect(_on_quit_pressed)
	_content.add_child(_quit_button)


## Sprache live umschalten, ohne das Menü neu aufzubauen.
func refresh_localization() -> void:
	if not is_node_ready():
		return
	_subtitle_label.text = WlI18n.t("menu.subtitle")
	_start_button.text = WlI18n.t("menu.start")
	_resume_button.text = WlI18n.t("menu.resume")
	_options_button.text = WlI18n.t("menu.options")
	_quit_button.text = WlI18n.t("menu.quit")
	_mode_select.refresh_localization()


func _make_button(text: String, button_name: StringName) -> Button:
	var button: WlButton = WlButton.new()
	button.name = String(button_name)
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 40.0)
	button.focus_mode = Control.FOCUS_ALL
	return button


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override(
		"font", WlType.font_display() if font_size >= 26 else WlType.font_mono()
	)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", WlPalette.TEXT)
	return label


func _on_mode_selected(index: int) -> void:
	if index == 2:
		multiplayer_requested.emit()
	else:
		if _settings != null:
			_settings.set_mode(index)
		var audio: AudioManager = AudioManager.instance
		if audio != null:
			audio.play_ui(AudioManager.Event.COUNTDOWN, -14.0)


func _on_start_pressed() -> void:
	start_requested.emit()


func _on_resume_pressed() -> void:
	resume_requested.emit()


func _on_options_pressed() -> void:
	options_requested.emit()


func _on_quit_pressed() -> void:
	quit_requested.emit()
