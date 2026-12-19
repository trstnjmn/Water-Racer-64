class_name ModeSelect
extends Control
## Blueprint-Moduskarten als Ersatz für eine schlichte OptionButton.

signal mode_selected(index: int)

const LABEL_KEYS: Array[String] = [
	"mode.training", "mode.1v1", "mode.multiplayer"
]
const HINT_KEYS: Array[String] = [
	"mode.hint.training", "mode.hint.1v1", "mode.hint.multiplayer"
]

var _selected: int = 1
var _buttons: Array[WlButton] = []
var _list: VBoxContainer


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 138.0)


func _ready() -> void:
	_build()


func get_selected() -> int:
	return _selected


## Erste Modus-Karte als Fokusziel, wenn kein Start-Button mehr existiert.
func grab_focus_first() -> void:
	for button: WlButton in _buttons:
		if is_instance_valid(button) and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus()
			return


func select(index: int) -> void:
	_selected = clampi(index, 0, LABEL_KEYS.size() - 1)
	_refresh()


func _build() -> void:
	_list = VBoxContainer.new()
	_list.name = "ModeList"
	_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)

	for index: int in LABEL_KEYS.size():
		var button: WlButton = WlButton.new()
		button.name = "Mode%d" % index
		button.text = WlI18n.t(LABEL_KEYS[index])
		button.tooltip_text = WlI18n.t(HINT_KEYS[index])
		button.custom_minimum_size = Vector2(0.0, 40.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_on_mode_pressed.bind(index))
		_list.add_child(button)
		_buttons.append(button)
	_refresh()


func refresh_localization() -> void:
	if not is_node_ready():
		return
	for index: int in range(_buttons.size()):
		_buttons[index].text = WlI18n.t(LABEL_KEYS[index])
		_buttons[index].tooltip_text = WlI18n.t(HINT_KEYS[index])
	_refresh()


func _refresh() -> void:
	for index: int in range(_buttons.size()):
		var active: bool = index == _selected
		_buttons[index].accent = WlPalette.CYAN if active else WlPalette.TEXT_MUTED
		_buttons[index].selected = active


func _on_mode_pressed(index: int) -> void:
	select(index)
	mode_selected.emit(index)
