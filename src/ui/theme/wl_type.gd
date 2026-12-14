class_name WlType
## Typografie und zentrales Theme des Blueprint-Stils.
##
## Zwei OFL-lizenzierte Fonts:
##   Chakra Petch Bold Italic  -> Display-Headlines (techno, schräg)
##   Share Tech Mono Regular   -> Labels, Zahlen, Callouts, Buttons
##
## Variations werden über `Control.theme_type_variation` gesetzt, damit
## bestehende Screens ohne neue Node-Typen umgestellt werden können.

const DISPLAY_PATH: String = "res://assets/fonts/ChakraPetch-BoldItalic.ttf"
const MONO_PATH: String = "res://assets/fonts/ShareTechMono-Regular.ttf"

const SIZE_TITLE: int = 52
const SIZE_HEADING: int = 30
const SIZE_NUMBER: int = 22
const SIZE_LABEL: int = 16
const SIZE_CAPTION: int = 13

enum Variation {
	TITLE,
	HEADING,
	NUMBER,
	LABEL,
	CAPTION,
}

const VARIATION_NAMES: Array[String] = [
	"WlTitle", "WlHeading", "WlNumber", "WlLabel", "WlCaption"
]
const VARIATION_SIZES: Array[int] = [
	SIZE_TITLE, SIZE_HEADING, SIZE_NUMBER, SIZE_LABEL, SIZE_CAPTION
]

static var _display_font: Font = null
static var _mono_font: Font = null
static var _theme: Theme = null
static var font_scale: float = 1.0
signal font_scale_changed


## Live-Skalierung der UI-Schrift (WL-014). Neue Themes nutzen den Faktor;
## bereits gebaute Screens übernehmen ihn beim nächsten Theme-Rebuild.
static func set_font_scale(value: float) -> void:
	var next: float = clampf(value, 0.8, 1.6)
	if is_equal_approx(font_scale, next):
		return
	font_scale = next
	_theme = null
	font_scale_changed.emit()


static func font_display() -> Font:
	if _display_font == null:
		_display_font = load(DISPLAY_PATH) as Font
	return _display_font


static func font_mono() -> Font:
	if _mono_font == null:
		_mono_font = load(MONO_PATH) as Font
	return _mono_font


## Setzt die Theme-Variation auf einem beliebigen Control.
static func apply_variation(control: Control, variation: int) -> void:
	var index: int = clampi(variation, 0, VARIATION_NAMES.size() - 1)
	control.theme_type_variation = StringName(VARIATION_NAMES[index])


## Baut das globale Theme einmalig. Code-First: keine .tres-Datei nötig.
static func build_theme() -> Theme:
	if _theme != null:
		return _theme

	var theme: Theme = Theme.new()
	var mono: Font = font_mono()
	var display: Font = font_display()
	theme.default_font = mono
	theme.default_font_size = int(round(float(SIZE_LABEL) * font_scale))

	# Eigene Variations: Headlines fett/schräg, alles andere Mono.
	for i: int in VARIATION_NAMES.size():
		var name: String = VARIATION_NAMES[i]
		var font: Font = display if i <= Variation.HEADING else mono
		theme.set_font("font", name, font)
		theme.set_font_size("font_size", name, int(round(float(VARIATION_SIZES[i]) * font_scale)))
		theme.set_color("font_color", name, WlPalette.TEXT)
		theme.set_color("font_outline_color", name, WlPalette.SHADOW)
		theme.set_constant("outline_size", name, 0)

	# Standard-Controls: Mono, enges Tracking, helle Lesefarbe.
	for type_name: String in ["Label", "Button", "OptionButton", "CheckButton", "CheckBox", "HSlider", "VSlider", "LineEdit", "RichTextLabel", "TabBar"]:
		theme.set_font("font", type_name, mono)
		theme.set_font_size("font_size", type_name, SIZE_LABEL)
		theme.set_color("font_color", type_name, WlPalette.TEXT)
		theme.set_color("font_outline_color", type_name, WlPalette.SHADOW)

	for type_name: String in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		theme.set_color("font_hover_color", type_name, WlPalette.CYAN_SOFT)
		theme.set_color("font_pressed_color", type_name, WlPalette.ORANGE_SOFT)
		theme.set_color("font_focus_color", type_name, WlPalette.CYAN_SOFT)
		theme.set_color("font_disabled_color", type_name, WlPalette.TEXT_MUTED)

	# Quadratische, dünn umrandete Buttons als Fallback. WlButton zeichnet
	# später die abgeschrägte Variante und überschreibt diese StyleBoxes.
	var normal: StyleBoxFlat = _button_style(WlPalette.alpha(WlPalette.NAVY_PANEL, 0.92), WlPalette.CYAN_DIM, 1)
	var hover: StyleBoxFlat = _button_style(WlPalette.alpha(WlPalette.CYAN, 0.16), WlPalette.CYAN, 2)
	var pressed: StyleBoxFlat = _button_style(WlPalette.alpha(WlPalette.ORANGE, 0.22), WlPalette.ORANGE, 2)
	var focus: StyleBoxFlat = _button_style(WlPalette.alpha(WlPalette.NAVY_PANEL, 0.94), WlPalette.CYAN, 2)
	var disabled: StyleBoxFlat = _button_style(WlPalette.alpha(WlPalette.NAVY_PANEL, 0.7), WlPalette.TEXT_MUTED, 1)

	for type_name: String in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		theme.set_stylebox("normal", type_name, normal)
		theme.set_stylebox("hover", type_name, hover)
		theme.set_stylebox("pressed", type_name, pressed)
		theme.set_stylebox("focus", type_name, focus)
		theme.set_stylebox("disabled", type_name, disabled)

	# Slider: Cyan-Schiene, orangener Griff.
	var slider_bg: StyleBoxFlat = StyleBoxFlat.new()
	slider_bg.bg_color = WlPalette.alpha(WlPalette.CYAN, 0.28)
	slider_bg.set_corner_radius_all(0)
	slider_bg.content_margin_top = 5.0
	slider_bg.content_margin_bottom = 5.0
	var slider_fg: StyleBoxFlat = StyleBoxFlat.new()
	slider_fg.bg_color = WlPalette.CYAN
	slider_fg.set_corner_radius_all(0)
	slider_fg.content_margin_top = 5.0
	slider_fg.content_margin_bottom = 5.0
	var grabber: StyleBoxFlat = StyleBoxFlat.new()
	grabber.bg_color = WlPalette.ORANGE
	grabber.border_color = WlPalette.TEXT
	grabber.set_border_width_all(1)
	grabber.set_corner_radius_all(0)
	grabber.content_margin_left = 6.0
	grabber.content_margin_right = 6.0
	grabber.content_margin_top = 4.0
	grabber.content_margin_bottom = 4.0

	for type_name: String in ["HSlider", "VSlider"]:
		theme.set_stylebox("slider", type_name, slider_bg)
		theme.set_stylebox("progress", type_name, slider_fg)
		theme.set_stylebox("grabber_area", type_name, slider_fg)
		theme.set_stylebox("grabber_area_highlight", type_name, slider_fg)
		theme.set_stylebox("grabber", type_name, grabber)
		theme.set_stylebox("grabber_highlight", type_name, grabber)

	# Container-Abstände: 8px-Raster.
	theme.set_constant("separation", "VBoxContainer", 8)
	theme.set_constant("separation", "HBoxContainer", 8)

	_theme = theme
	return theme


static func _button_style(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style
