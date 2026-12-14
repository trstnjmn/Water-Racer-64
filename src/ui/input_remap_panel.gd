class_name InputRemapPanel
extends VBoxContainer
## Kleines Remap-Panel: Button anklicken, dann neue Taste drücken.
## Esc bricht den Capture-Vorgang ab.

const ACTIONS: PackedStringArray = [
	"steer_left", "steer_right", "throttle", "brake_reverse",
	"jump", "boost", "ball_cam_toggle"
]
const LABELS: PackedStringArray = [
	"Lenken links", "Lenken rechts", "Gas", "Bremse / Rückwärts",
	"Springen", "Boost", "Ball-Cam"
]

var _settings: MatchSettings
var _buttons: Dictionary = {}
var _capturing: String = ""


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
	var title: Label = Label.new()
	title.text = "TASTEN (Klick → neue Taste, Esc = Abbruch)"
	title.add_theme_font_override("font", WlType.font_mono())
	title.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	title.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	add_child(title)

	for index: int in range(ACTIONS.size()):
		var action: String = ACTIONS[index]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label: Label = Label.new()
		label.text = LABELS[index]
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button: WlButton = WlButton.new()
		button.name = "Remap%s" % action
		button.custom_minimum_size = Vector2(150.0, 34.0)
		button.pressed.connect(_begin_capture.bind(action))
		row.add_child(button)
		_buttons[action] = button
		add_child(row)


func _input(event: InputEvent) -> void:
	if _capturing.is_empty():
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
	elif event.is_action_pressed("ui_cancel"):
		_capturing = ""
		_refresh()
		event.set_input_as_handled()


func _begin_capture(action: String) -> void:
	_capturing = action
	var button: Button = _buttons[action] as Button
	button.text = "TASTE DRÜCKEN …"


func _refresh() -> void:
	for action: String in _buttons.keys():
		if _capturing == action:
			continue
		var button: Button = _buttons[action] as Button
		var keycode: int = 0
		if _settings != null:
			keycode = _settings.get_binding(action)
		button.text = OS.get_keycode_string(keycode) if keycode != 0 else "—"
