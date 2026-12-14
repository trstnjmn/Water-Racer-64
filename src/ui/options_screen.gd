class_name OptionsScreen
extends CanvasLayer
## Eigene, scrollbare Options-Seite statt eines aufklappenden Inline-Panels.
## Wird sowohl aus dem Hauptmenü als auch aus der Pause geöffnet.

signal back_requested

const PANEL_WIDTH: float = 900.0
const SCROLL_HEIGHT: float = 620.0

var _settings: MatchSettings
var _options: OptionsPanel
var _back_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 35
	_build()
	visible = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	_options.setup(settings)


func show_options() -> void:
	if _options == null:
		return
	visible = true
	_options.refresh()
	_back_button.grab_focus()


func hide_options() -> void:
	if not visible:
		return
	visible = false
	_release_focus()


func _release_focus() -> void:
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		hide_options()
		back_requested.emit()
		event.set_input_as_handled()


func _build() -> void:
	var root: Control = Control.new()
	root.name = "OptionsRoot"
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
	panel.name = "OptionsPage"
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	panel.accent = WlPalette.CYAN
	panel.padding = 22.0
	panel.crosshairs = true
	center.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "PageContent"
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	var title: Label = Label.new()
	title.name = "Title"
	title.text = "OPTIONEN"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", WlPalette.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "OptionsScroll"
	scroll.custom_minimum_size = Vector2(0.0, SCROLL_HEIGHT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)

	_options = OptionsPanel.new()
	_options.name = "OptionsPanel"
	scroll.add_child(_options)
	# OptionsPanel setzt seine Breite in _ready — danach überschreiben.
	_options.custom_minimum_size = Vector2(PANEL_WIDTH - 70.0, 0.0)
	_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options.padding = 14.0

	_back_button = WlButton.new()
	_back_button.name = "BackButton"
	_back_button.text = "ZURÜCK"
	_back_button.custom_minimum_size = Vector2(0.0, 42.0)
	_back_button.pressed.connect(_on_back_pressed)
	column.add_child(_back_button)


func _on_back_pressed() -> void:
	hide_options()
	back_requested.emit()
