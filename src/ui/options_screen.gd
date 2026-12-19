class_name OptionsScreen
extends CanvasLayer
## Eigene, scrollbare Options-Seite statt eines aufklappenden Inline-Panels.
## Wird sowohl aus dem Hauptmenü als auch aus der Pause geöffnet.

signal back_requested

## Damit PauseMenu ui_cancel nicht gleichzeitig verarbeitet (sonst friert das
## Spiel mit gepausstem Baum und ohne sichtbares Menü ein).
static var is_open: bool = false

const PANEL_WIDTH: float = 900.0

var _settings: MatchSettings
var _options: OptionsPanel
var _back_button: Button
var _title_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 35
	_build()
	visible = false
	is_open = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	_options.setup(settings)


func show_options() -> void:
	if _options == null:
		return
	visible = true
	is_open = true
	_options.refresh()
	_back_button.grab_focus()


func hide_options() -> void:
	if not visible:
		return
	visible = false
	is_open = false
	_release_focus()


func _release_focus() -> void:
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func _input(event: InputEvent) -> void:
	if not visible or (_options != null and _options.is_capturing()):
		return
	var cancel: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventJoypadButton:
		var pad: InputEventJoypadButton = event as InputEventJoypadButton
		if pad.pressed and pad.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_options.switch_tab(-1)
			get_viewport().set_input_as_handled()
			return
		if pad.pressed and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_options.switch_tab(1)
			get_viewport().set_input_as_handled()
			return
		if pad.pressed and pad.button_index == JOY_BUTTON_B:
			cancel = true
	if cancel:
		# Erst nach diesem Frame schließen: sonst sieht PauseMenu im selben
		# Frame is_open = false und schaltet die Pause zusätzlich um.
		get_viewport().set_input_as_handled()
		call_deferred("_close_via_cancel")


func _close_via_cancel() -> void:
	if not visible:
		return
	hide_options()
	back_requested.emit()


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

	# Das Panel nutzt fast den ganzen Bildschirm. Der Scrollbereich bekommt
	# die verbleibende Höhe; Zurück bleibt immer oben sichtbar.
	var panel: WlPanel = WlPanel.new()
	panel.name = "OptionsPage"
	panel.anchor_left = 0.06
	panel.anchor_top = 0.04
	panel.anchor_right = 0.94
	panel.anchor_bottom = 0.96
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	panel.accent = WlPalette.CYAN
	panel.padding = 22.0
	panel.crosshairs = true
	root.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "PageContent"
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)

	_title_label = Label.new()
	_title_label.name = "Title"
	_title_label.text = WlI18n.t("options.title")
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", 30)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)

	_back_button = WlButton.new()
	_back_button.name = "BackButton"
	_back_button.text = WlI18n.t("options.back")
	_back_button.custom_minimum_size = Vector2(160.0, 42.0)
	_back_button.pressed.connect(_on_back_pressed)
	header.add_child(_back_button)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "OptionsScroll"
	scroll.custom_minimum_size = Vector2(0.0, 200.0)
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


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("options.title")
	_back_button.text = WlI18n.t("options.back")
	if _options != null:
		_options.refresh_localization()


func _on_back_pressed() -> void:
	hide_options()
	back_requested.emit()
