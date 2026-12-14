class_name CountdownOverlay
extends CanvasLayer
## Großer 3-2-1-Kickoff-Countdown als Glow-Node-Overlay.

const COUNT: String = "3"

var _root: Control
var _number: Label
var _caption: Label


func _ready() -> void:
	layer = 22
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.name = "CountdownRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = WlType.build_theme()
	add_child(_root)

	_number = Label.new()
	_number.name = "Number"
	_number.text = COUNT
	_number.set_anchors_preset(Control.PRESET_CENTER)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.add_theme_font_override("font", WlType.font_display())
	_number.add_theme_font_size_override("font_size", 104)
	_number.add_theme_color_override("font_color", WlPalette.CYAN)
	_number.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
	_number.add_theme_constant_override("outline_size", 10)
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_number)

	_caption = Label.new()
	_caption.name = "Caption"
	_caption.text = WlI18n.t("countdown.kickoff")
	_caption.set_anchors_preset(Control.PRESET_CENTER)
	_caption.position = Vector2(0.0, 78.0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", WlType.font_mono())
	_caption.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
	_caption.add_theme_color_override("font_color", WlPalette.YELLOW)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_caption)


func refresh_localization() -> void:
	if _caption != null:
		_caption.text = WlI18n.t("countdown.kickoff")


func set_remaining(seconds: int) -> void:
	if seconds <= 0:
		hide_overlay()
		return
	visible = true
	_number.text = str(clampi(seconds, 1, 9))


func hide_overlay() -> void:
	visible = false
