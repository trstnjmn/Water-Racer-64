class_name WlButton
extends Button
## Blueprint-Button mit sichtbarem Fokus-Ring für Tastatur und Gamepad.

@export var accent: Color = WlPalette.CYAN:
	set(value):
		accent = value
		_apply()
@export var bevel: float = 6.0:
	set(value):
		bevel = maxf(0.0, value)
		_apply()
@export var padding: float = 12.0:
	set(value):
		padding = maxf(0.0, value)
		_apply()
## Ausgewählte Karten (z. B. Moduswahl) bekommen im Ruhezustand eine
## hellere, gefuellte Umrandung statt des sonst dezenten Rahmens.
@export var selected: bool = false:
	set(value):
		selected = value
		_apply()

var _normal: WlFrameStyle = null
var _hover: WlFrameStyle = null
var _pressed: WlFrameStyle = null
var _focus: WlFrameStyle = null
var _disabled: WlFrameStyle = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	_normal = _make_style()
	_hover = _make_style()
	_pressed = _make_style()
	_focus = _make_style()
	_disabled = _make_style()

	add_theme_stylebox_override("normal", _normal)
	add_theme_stylebox_override("hover", _hover)
	add_theme_stylebox_override("pressed", _pressed)
	add_theme_stylebox_override("focus", _focus)
	add_theme_stylebox_override("disabled", _disabled)

	add_theme_font_override("font", WlType.font_mono())
	add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
	add_theme_color_override("font_color", WlPalette.TEXT)
	add_theme_color_override("font_hover_color", WlPalette.CYAN_SOFT)
	add_theme_color_override("font_pressed_color", WlPalette.ORANGE_SOFT)
	add_theme_color_override("font_focus_color", WlPalette.CYAN_SOFT)
	add_theme_color_override("font_disabled_color", WlPalette.TEXT_MUTED)

	focus_entered.connect(_on_focus_entered)
	pressed.connect(WlUiAudio.play_press)
	_apply()


func _on_focus_entered() -> void:
	WlUiAudio.play_focus()


func _make_style() -> WlFrameStyle:
	var style: WlFrameStyle = WlFrameStyle.new()
	style.inner_line = false
	style.crosshairs = false
	return style


func _apply() -> void:
	if _normal == null:
		return

	if selected:
		_configure(_normal, WlPalette.alpha(accent, 0.18), accent, 2.0, bevel, padding, true)
	else:
		_configure(_normal, WlPalette.NAVY_PANEL_TRANSPARENT, WlPalette.alpha(accent, 0.42), 1.0, bevel, padding, true)
	_configure(_hover, WlPalette.alpha(accent, 0.16), accent, 1.5, bevel, padding, true)
	_configure(_pressed, WlPalette.alpha(WlPalette.ORANGE, 0.24), WlPalette.ORANGE, 2.0, bevel, padding, false)
	_configure(_focus, WlPalette.alpha(WlPalette.NAVY_PANEL, 0.94), accent, 2.0, bevel, padding, true)
	_configure(_disabled, WlPalette.alpha(WlPalette.NAVY_PANEL, 0.7), WlPalette.TEXT_MUTED, 1.0, bevel, padding, false)

	queue_redraw()


func _configure(
	style: WlFrameStyle,
	fill: Color,
	border: Color,
	width: float,
	cut: float,
	pad: float,
	with_glow: bool
) -> void:
	style.fill_color = fill
	style.accent = border
	style.border_width = width
	style.bevel = cut
	style.padding = pad
	style.glow = with_glow
