class_name ModeSelect
extends Control
## Blueprint-Moduskarten als Ersatz für eine schlichte OptionButton.

signal mode_selected(index: int)

const LABELS: Array[String] = ["TRAINING", "1V1 VS. BOT", "BOT VS. BOT", "LOKAL 2–4", "2 VS. 2"]
const HINTS: Array[String] = [
	"Freies Training mit Instant-Reset",
	"Du gegen einen deterministischen Bot",
	"Zwei Bots, Zuschauermodus",
	"2–4 Spieler an einem System",
	"Du + Bot gegen zwei Bots",
]
const ICONS: Array[int] = [
	WlIcons.Icon.JETSKI,
	WlIcons.Icon.BALL,
	WlIcons.Icon.DOLPHIN,
	WlIcons.Icon.INPUT,
]

var _selected: int = 1
var _buttons: Array[WlButton] = []


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 96.0)


func _ready() -> void:
	_build()


func get_selected() -> int:
	return _selected


func select(index: int) -> void:
	_selected = clampi(index, 0, LABELS.size() - 1)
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
	var caption: Label = Label.new()
	caption.text = "MODUS WÄHLEN"
	caption.add_theme_font_override("font", WlType.font_mono())
	caption.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	header.add_child(caption)
	root.add_child(header)

	var grid: GridContainer = GridContainer.new()
	grid.name = "ModeGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)

	for index: int in LABELS.size():
		var button: WlButton = WlButton.new()
		button.name = "Mode%d" % index
		button.text = LABELS[index]
		button.tooltip_text = HINTS[index]
		button.custom_minimum_size = Vector2(0.0, 38.0)
		button.pressed.connect(_on_mode_pressed.bind(index))
		grid.add_child(button)
		_buttons.append(button)
	_refresh()


func _refresh() -> void:
	for index: int in _buttons.size():
		_buttons[index].accent = WlPalette.CYAN if index == _selected else WlPalette.TEXT_MUTED


func _on_mode_pressed(index: int) -> void:
	select(index)
	mode_selected.emit(index)
