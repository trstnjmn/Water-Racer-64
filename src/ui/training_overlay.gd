class_name TrainingOverlay
extends CanvasLayer
## Steuerungs-Legende für den Trainingsmodus (WL-009).
## Zeigt Tastatur- UND Controller-Belegung und laesst sich per Button oder
## H / Back ein- und ausblenden.

const ROW_KEYS: Array[String] = [
	"training.row.throttle", "training.row.steer", "training.row.jump",
	"training.row.boost", "training.row.ball_cam", "training.row.pause",
	"training.row.handbrake", "training.row.air_roll"
]
const KEYBOARD: Array[String] = [
	"W / S", "A / D", "LEERTASTE", "SHIFT", "Y", "ESC", "STRG", "Q / E · Z / V"
]
const CONTROLLER: Array[String] = [
	"RT / LT", "L-STICK", "A", "RB", "Y", "START", "LB", "X / B · D-PAD"
]
const ICONS: Array[int] = [
	WlIcons.Icon.JETSKI, WlIcons.Icon.WAVE, WlIcons.Icon.BOOST,
	WlIcons.Icon.BOOST, WlIcons.Icon.BALL, WlIcons.Icon.INPUT,
	WlIcons.Icon.INPUT, WlIcons.Icon.INPUT
]

const DRILL_KEYS: Array[String] = [
	"training.drill.touch", "training.drill.boost", "training.drill.goal"
]
const TOGGLE_ACTION: StringName = &"toggle_training_help"

## Sessionweit gemerkt: einmal ausgeblendet bleibt die Legende auch nach
## einem Neustart des Trainings weg.
static var help_visible: bool = true

var _panel: WlPanel
var _match: MatchManager
var _row_labels: Array[Label] = []
var _drill_labels: Array[Label] = []
var _title_label: Label
var _drills_title_label: Label
var _toggle_button: WlButton
var _training_active: bool = false
var _last_drill_state: String = ""


func _ready() -> void:
	layer = 21
	_ensure_toggle_action()
	_build()
	visible = false


func _ensure_toggle_action() -> void:
	if not InputMap.has_action(TOGGLE_ACTION):
		InputMap.add_action(TOGGLE_ACTION)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_H
		InputMap.action_add_event(TOGGLE_ACTION, key)
		var back: InputEventJoypadButton = InputEventJoypadButton.new()
		back.button_index = JOY_BUTTON_BACK
		InputMap.action_add_event(TOGGLE_ACTION, back)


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
	_panel.offset_top = -470.0
	_panel.offset_right = 520.0
	_panel.offset_bottom = -18.0
	_panel.accent = WlPalette.CYAN
	_panel.padding = 14.0
	_panel.bevel = 8.0
	_panel.crosshairs = true
	root.add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	_title_label = Label.new()
	_title_label.text = WlI18n.t("training.title")
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	_toggle_button = WlButton.new()
	_toggle_button.name = "ToggleHelp"
	_toggle_button.custom_minimum_size = Vector2(96.0, 26.0)
	_toggle_button.pressed.connect(toggle_help)
	header.add_child(_toggle_button)
	_update_toggle_text()

	var caption: Label = Label.new()
	caption.text = "TASTATUR / CONTROLLER"
	caption.add_theme_font_override("font", WlType.font_mono())
	caption.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", WlPalette.CYAN_DIM)
	column.add_child(caption)

	for index: int in ROW_KEYS.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon: WlIcon = WlIcon.new()
		icon.icon = ICONS[index]
		icon.tint = WlPalette.CYAN_DIM
		icon.side = 20.0
		row.add_child(icon)
		var label: Label = Label.new()
		label.text = WlI18n.t(ROW_KEYS[index])
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_row_labels.append(label)
		row.add_child(_key_label(KEYBOARD[index], WlPalette.TEXT_MUTED))
		row.add_child(_key_label(CONTROLLER[index], WlPalette.ORANGE_SOFT))
		column.add_child(row)

	_drills_title_label = Label.new()
	_drills_title_label.text = WlI18n.t("training.drills")
	_drills_title_label.add_theme_font_override("font", WlType.font_display())
	_drills_title_label.add_theme_font_size_override("font_size", 18)
	_drills_title_label.add_theme_color_override("font_color", WlPalette.ORANGE_SOFT)
	column.add_child(_drills_title_label)

	for key: String in DRILL_KEYS:
		var label: Label = Label.new()
		label.text = "[ ] " + WlI18n.t(key)
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		column.add_child(label)
		_drill_labels.append(label)


func _key_label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label


func _update_toggle_text() -> void:
	if _toggle_button != null:
		_toggle_button.text = WlI18n.t("training.hide" if help_visible else "training.show")


func toggle_help() -> void:
	help_visible = not help_visible
	visible = _training_active and help_visible
	_update_toggle_text()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		toggle_help()
		event.set_input_as_handled()


func setup(match_manager: MatchManager) -> void:
	_match = match_manager


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("training.title")
	_drills_title_label.text = WlI18n.t("training.drills")
	for index: int in range(mini(_row_labels.size(), ROW_KEYS.size())):
		_row_labels[index].text = WlI18n.t(ROW_KEYS[index])
	_update_toggle_text()
	_last_drill_state = ""
	_update_drills()


func set_training_visible(enabled: bool) -> void:
	_training_active = enabled
	visible = enabled and help_visible
	if visible:
		_update_drills()


func _process(_delta: float) -> void:
	if visible:
		_update_drills()


func _update_drills() -> void:
	if _match == null or _drill_labels.size() != DRILL_KEYS.size():
		return
	var stats: Array = _match.get_stats()
	var touched: bool = false
	var boosted: bool = false
	var scored: bool = false
	for stat: Object in stats:
		if float(stat.get("possession_sec")) > 0.0 or int(stat.get("shots")) > 0:
			touched = true
		if float(stat.get("boost_used_sec")) > 0.1:
			boosted = true
		if int(stat.get("goals")) > 0:
			scored = true
	var values: Array[bool] = [touched, boosted, scored]
	var key: String = "%d%d%d" % [int(touched), int(boosted), int(scored)]
	if key == _last_drill_state:
		return
	_last_drill_state = key
	for index: int in range(_drill_labels.size()):
		var mark: String = "x" if values[index] else " "
		_drill_labels[index].text = "[%s] %s" % [mark, WlI18n.t(DRILL_KEYS[index])]
		_drill_labels[index].add_theme_color_override(
			"font_color", WlPalette.SUCCESS if values[index] else WlPalette.TEXT
		)
