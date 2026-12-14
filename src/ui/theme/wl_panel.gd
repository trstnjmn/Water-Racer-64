class_name WlPanel
extends PanelContainer
## Abgeschrägtes Blueprint-Panel. Prozedural, kein .tscn, kein Bildasset.

@export var accent: Color = WlPalette.CYAN:
	set(value):
		accent = value
		_apply()
@export var fill_color: Color = WlPalette.NAVY_PANEL_SOLID:
	set(value):
		fill_color = value
		_apply()
@export var bevel: float = 8.0:
	set(value):
		bevel = maxf(0.0, value)
		_apply()
@export var border_width: float = 1.0:
	set(value):
		border_width = maxf(0.5, value)
		_apply()
@export var inner_line: bool = true:
	set(value):
		inner_line = value
		_apply()
@export var crosshairs: bool = false:
	set(value):
		crosshairs = value
		_apply()
@export var padding: float = 20.0:
	set(value):
		padding = maxf(0.0, value)
		_apply()

var _style: WlFrameStyle = null


func _init() -> void:
	_style = WlFrameStyle.new()
	add_theme_stylebox_override("panel", _style)
	_apply()


func _apply() -> void:
	if _style == null:
		return
	_style.accent = accent
	_style.fill_color = fill_color
	_style.bevel = bevel
	_style.border_width = border_width
	_style.inner_line = inner_line
	_style.crosshairs = crosshairs
	_style.padding = padding
	queue_redraw()
