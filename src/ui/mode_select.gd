class_name ModeSelect
extends Control
## Blueprint-Moduskarten als Ersatz für eine schlichte OptionButton.

signal mode_selected(index: int)

const LABEL_KEYS: Array[String] = [
	"mode.training", "mode.1v1", "mode.bot_vs_bot", "mode.local", "mode.2v2"
]
const HINT_KEYS: Array[String] = [
	"mode.hint.training", "mode.hint.1v1", "mode.hint.bot_vs_bot",
	"mode.hint.local", "mode.hint.2v2"
]

var _selected: int = 1
var _buttons: Array[WlButton] = []
var _caption_label: Label


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 96.0)


func _ready() -> void:
	_build()


func get_selected() -> int:
	return _selected


func select(index: int) -> void:
	_selected = clampi(index, 0, LABEL_KEYS.size() - 1)
	_refresh()


func _build() -> void:
	var root: VBoxContainer = VBoxContainer.new()
	root.name = "ModeRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	var glyph: WlIcon = WlIcon.new()
	glyph.icon = WlIcons.Icon.RADAR
	glyph.tint = WlPalette.CYAN
	glyph.side = 20.0
	header.add_child(glyph)
	_caption_label = Label.new()
	_caption_label.text = WlI18n.t("menu.modus")
	_caption_label.add_theme_font_override("font", WlType.font_mono())
	_caption_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_caption_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	header.add_child(_caption_label)
	root.add_child(header)

	var grid: GridContainer = GridContainer.new()
	grid.name = "ModeGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)

	for index: int in LABEL_KEYS.size():
		var button: WlButton = WlButton.new()
		button.name = "Mode%d" % index
		button.text = WlI18n.t(LABEL_KEYS[index])
		button.tooltip_text = WlI18n.t(HINT_KEYS[index])
		button.custom_minimum_size = Vector2(0.0, 38.0)
		button.pressed.connect(_on_mode_pressed.bind(index))
		grid.add_child(button)
		_buttons.append(button)
	_refresh()


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_caption_label.text = WlI18n.t("menu.modus")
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
