class_name TrainingOverlay
extends CanvasLayer
## Steuerungs-Legende für den Trainingsmodus (WL-009, hier als Overlay).

const ROWS: Array[String] = [
	"Gas / Bremse", "Lenken", "Springen / Doppelsprung",
	"Boost", "Ball-Cam umschalten", "Pause",
]
const KEYS: Array[String] = ["W / S", "A / D", "LEERTASTE", "SHIFT", "Y", "ESC"]
const ICONS: Array[int] = [
	WlIcons.Icon.JETSKI, WlIcons.Icon.WAVE, WlIcons.Icon.BOOST,
	WlIcons.Icon.BOOST, WlIcons.Icon.BALL, WlIcons.Icon.INPUT,
]

var _panel: WlPanel


func _ready() -> void:
	layer = 21
	_build()
	visible = false


func _build() -> void:
	var root: Control = Control.new()
	root.name = "TrainingRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	_panel = WlPanel.new()
	_panel.name = "TrainingPanel"
	_panel.anchor_left = 0.0
	_panel.anchor_top = 1.0
	_panel.anchor_right = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 18.0
	_panel.offset_top = -280.0
	_panel.offset_right = 358.0
	_panel.offset_bottom = -18.0
	_panel.accent = WlPalette.CYAN
	_panel.padding = 16.0
	_panel.crosshairs = true
	root.add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)

	var title: Label = Label.new()
	title.text = "TRAINING // STEUERUNG"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", WlPalette.TEXT)
	column.add_child(title)

	for index: int in ROWS.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon: WlIcon = WlIcon.new()
		icon.icon = ICONS[index]
		icon.tint = WlPalette.CYAN_DIM
		icon.side = 24.0
		row.add_child(icon)
		var label: Label = Label.new()
		label.text = ROWS[index]
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var key: Label = Label.new()
		key.text = KEYS[index]
		key.add_theme_font_override("font", WlType.font_mono())
		key.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		key.add_theme_color_override("font_color", WlPalette.ORANGE_SOFT)
		row.add_child(key)
		column.add_child(row)


func set_training_visible(enabled: bool) -> void:
	visible = enabled
