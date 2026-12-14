class_name TitleScreen
extends Control
## Dekorativer Titel-Layer fürs Hauptmenü: zeigt das autorisierte Logo
## (assets/Pictures/Logo.png) als großes, transluzentes Wasserzeichen.
## Kein Input, kein eigener Flow.

const LOGO_PATH: String = "res://assets/Pictures/Logo.png"

var _logo: TextureRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var texture: Texture2D = load(LOGO_PATH) as Texture2D
	if texture == null:
		return
	_logo = TextureRect.new()
	_logo.name = "Logo"
	_logo.texture = texture
	_logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_logo.modulate.a = 0.75
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
