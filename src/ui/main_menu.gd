class_name MainMenu
extends CanvasLayer
## Procedural, directly operable main menu.
##
## Blueprint-Stil (D03): Raster-Hintergrund, abgeschrägtes Panel, klare
## Fokus-Ringe. Die Signale und der externen Aufrufer bleiben unverändert.

signal start_requested
signal resume_requested
signal quit_requested

const TITLE_TEXT: String = "WAVE LEAGUE"
const SUBTITLE_TEXT: String = "Rocket League trifft Wave Race"
const MODE_LABELS: Array[String] = ["Training", "1v1 vs. Bot", "Bot vs. Bot", "Lokal 2–4"]
const PANEL_WIDTH: float = 460.0

var _settings: MatchSettings
var _panel: WlPanel
var _content: VBoxContainer
var _mode_select: ModeSelect
var _start_button: Button
var _resume_button: Button
var _options_button: Button
var _options: OptionsPanel
var _options_open: bool = false


func _ready() -> void:
	layer = 20
	_build_ui()
	visible = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	_options.setup(settings)
	_mode_select.select(clampi(settings.mode, 0, MODE_LABELS.size() - 1))


func show_menu(can_resume: bool) -> void:
	visible = true
	_resume_button.disabled = not can_resume
	_set_options_open(false)
	_options.refresh()
	_start_button.grab_focus()


func hide_menu() -> void:
	visible = false
	_release_focus()


## A hidden CanvasLayer can keep a focused Button, which would swallow
## ui_accept / jump input during the match.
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
	var subtitle: Label = _make_label(SUBTITLE_TEXT, 14)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	_content.add_child(subtitle)

	_mode_select = ModeSelect.new()
	_mode_select.name = "ModeSelect"
	_mode_select.mode_selected.connect(_on_mode_selected)
	_content.add_child(_mode_select)

	_start_button = _make_button("Match starten", &"StartButton")
	_start_button.pressed.connect(_on_start_pressed)
	_content.add_child(_start_button)

	_resume_button = _make_button("Fortsetzen", &"ResumeButton")
	_resume_button.pressed.connect(_on_resume_pressed)
	_content.add_child(_resume_button)

	_options_button = _make_button("Optionen", &"OptionsButton")
	_options_button.pressed.connect(_on_options_pressed)
	_content.add_child(_options_button)

	var quit_button: Button = _make_button("Beenden", &"QuitButton")
	quit_button.pressed.connect(_on_quit_pressed)
	_content.add_child(quit_button)

	_options = OptionsPanel.new()
	_options.name = "OptionsPanel"
	_content.add_child(_options)
	_options.visible = false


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


func _set_options_open(open: bool) -> void:
	_options_open = open
	_options.visible = open
	_options_button.text = "Optionen schließen" if open else "Optionen"
	var audio: AudioManager = AudioManager.instance
	if audio != null:
		audio.play_music_track(
			AudioManager.MusicTrack.OPTIONS if open else AudioManager.MusicTrack.TITLE,
			0.4
		)
	if open:
		_options_button.grab_focus()


func _on_mode_selected(index: int) -> void:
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
	_set_options_open(not _options_open)


func _on_quit_pressed() -> void:
	quit_requested.emit()
