class_name InputRemapPanel
extends VBoxContainer
## Kleines Remap-Panel: Button anklicken, dann neue Taste drücken.
## Esc bricht den Capture-Vorgang ab.

const ACTIONS: PackedStringArray = [
	"steer_left", "steer_right", "throttle", "brake_reverse",
	"jump", "boost", "ball_cam_toggle"
]
const LABEL_KEYS: PackedStringArray = [
	"options.key.steer_left", "options.key.steer_right", "options.key.throttle",
	"options.key.brake_reverse", "options.key.jump", "options.key.boost",
	"options.key.ball_cam_toggle"
]

var _settings: MatchSettings
var _buttons: Dictionary = {}
var _row_labels: Array[Label] = []
var _title_label: Label
var _capturing: String = ""


func is_capturing() -> bool:
	return not _capturing.is_empty()


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	_refresh()


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_build()
	_refresh()


func _build() -> void:
	_title_label = Label.new()
	_title_label.text = WlI18n.t("options.keys")
	_title_label.add_theme_font_override("font", WlType.font_mono())
	_title_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	add_child(_title_label)

	for index: int in range(ACTIONS.size()):
		var action: String = ACTIONS[index]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label: Label = Label.new()
		label.text = WlI18n.t(LABEL_KEYS[index])
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_row_labels.append(label)
		var button: WlButton = WlButton.new()
		button.name = "Remap%s" % action
		button.custom_minimum_size = Vector2(150.0, 34.0)
		button.pressed.connect(_begin_capture.bind(action))
		row.add_child(button)
		_buttons[action] = button
		add_child(row)


## Esc zuerst prüfen: sonst wird KEY_ESCAPE als neue Belegung gespeichert.
func _input(event: InputEvent) -> void:
	if _capturing.is_empty():
		return
	if event.is_action_pressed("ui_cancel"):
		_capturing = ""
		_refresh()
		event.set_input_as_handled()
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and key.physical_keycode != 0:
			var action: String = _capturing
			_capturing = ""
			if _settings != null:
				_settings.set_binding(action, key.physical_keycode)
			_refresh()
			event.set_input_as_handled()


func _begin_capture(action: String) -> void:
	_capturing = action
	var button: Button = _buttons[action] as Button
	button.text = WlI18n.t("options.key.capture")


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("options.keys")
	for index: int in range(mini(_row_labels.size(), LABEL_KEYS.size())):
		_row_labels[index].text = WlI18n.t(LABEL_KEYS[index])
	if not _capturing.is_empty():
		var button: Button = _buttons[_capturing] as Button
		button.text = WlI18n.t("options.key.capture")
	else:
		_refresh()


func _refresh() -> void:
	for action: String in _buttons.keys():
		if _capturing == action:
			continue
		var button: Button = _buttons[action] as Button
		var keycode: int = 0
		if _settings != null:
			keycode = _settings.get_binding(action)
		button.text = OS.get_keycode_string(keycode) if keycode != 0 else "—"
