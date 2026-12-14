class_name CoverSplash
extends CanvasLayer
## Start-Cover ueber dem Hauptmenue: zeigt Cover.png, waehrend der
## "Wave Race"-Ansager spielt, und fordert zum Druecken von Start/A auf.
## Ein Tastendruck wird verbraucht, damit der fokussierte Start-Button des
## Menues nicht durch denselben Event ausgeloest wird.

signal dismissed

const COVER_PATH: String = "res://assets/Pictures/Cover.png"

var _hint: Label
var _time: float = 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = true


func _build() -> void:
	var root: Control = Control.new()
	root.name = "CoverRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = WlType.build_theme()
	root.gui_input.connect(_on_gui_input)
	add_child(root)

	var texture: Texture2D = load(COVER_PATH) as Texture2D
	if texture != null:
		var image: TextureRect = TextureRect.new()
		image.name = "CoverImage"
		image.texture = texture
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(image)

	var bar: ColorRect = ColorRect.new()
	bar.name = "HintBar"
	bar.color = WlPalette.alpha(WlPalette.NAVY_DEEP, 0.62)
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -96.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)

	_hint = Label.new()
	_hint.name = "PressStart"
	_hint.text = WlI18n.t("cover.press_start")
	_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.add_theme_font_override("font", WlType.font_display())
	_hint.add_theme_font_size_override("font_size", WlType.SIZE_HEADING)
	_hint.add_theme_color_override("font_color", WlPalette.TEXT)
	_hint.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hint)


## Start (Tastatur/Gamepad ueber ui_accept) und explizit A schliessen das Cover.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var accepted: bool = event.is_action_pressed("ui_accept")
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event as InputEventJoypadButton
		if button.pressed and button.button_index == JOY_BUTTON_A:
			accepted = true
	if not accepted:
		return
	get_viewport().set_input_as_handled()
	dismiss()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			dismiss()


func _process(delta: float) -> void:
	if not visible or _hint == null or not BlueprintBackdrop.motion_enabled:
		return
	_time += delta
	_hint.modulate.a = 0.65 + 0.35 * (0.5 + 0.5 * sin(_time * 4.0))


func dismiss() -> void:
	if not visible:
		return
	visible = false
	dismissed.emit()
