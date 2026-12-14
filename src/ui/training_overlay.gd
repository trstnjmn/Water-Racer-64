class_name TrainingOverlay
extends CanvasLayer
## Steuerungs-Legende für den Trainingsmodus (WL-009, hier als Overlay).

const ROW_KEYS: Array[String] = [
	"training.row.throttle", "training.row.steer", "training.row.jump",
	"training.row.boost", "training.row.ball_cam", "training.row.pause"
]
const KEYS: Array[String] = ["W / S", "A / D", "LEERTASTE", "SHIFT", "Y", "ESC"]
const ICONS: Array[int] = [
	WlIcons.Icon.JETSKI, WlIcons.Icon.WAVE, WlIcons.Icon.BOOST,
	WlIcons.Icon.BOOST, WlIcons.Icon.BALL, WlIcons.Icon.INPUT,
]

const DRILL_KEYS: Array[String] = [
	"training.drill.touch", "training.drill.boost", "training.drill.goal"
]

var _panel: WlPanel
var _match: MatchManager
var _row_labels: Array[Label] = []
var _drill_labels: Array[Label] = []
var _title_label: Label
var _drills_title_label: Label
var _last_drill_state: String = ""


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
	_panel.offset_top = -360.0
	_panel.offset_right = 358.0
	_panel.offset_bottom = -18.0
	_panel.accent = WlPalette.CYAN
	_panel.padding = 16.0
	_panel.crosshairs = true
	root.add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)

	_title_label = Label.new()
	_title_label.text = WlI18n.t("training.title")
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	column.add_child(_title_label)

	for index: int in ROW_KEYS.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon: WlIcon = WlIcon.new()
		icon.icon = ICONS[index]
		icon.tint = WlPalette.CYAN_DIM
		icon.side = 24.0
		row.add_child(icon)
		var label: Label = Label.new()
		label.text = WlI18n.t(ROW_KEYS[index])
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_row_labels.append(label)
		var key: Label = Label.new()
		key.text = KEYS[index]
		key.add_theme_font_override("font", WlType.font_mono())
		key.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		key.add_theme_color_override("font_color", WlPalette.ORANGE_SOFT)
		row.add_child(key)
		column.add_child(row)

	_drills_title_label = Label.new()
	_drills_title_label.text = WlI18n.t("training.drills")
	_drills_title_label.add_theme_font_override("font", WlType.font_display())
	_drills_title_label.add_theme_font_size_override("font_size", 20)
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


func setup(match_manager: MatchManager) -> void:
	_match = match_manager


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("training.title")
	_drills_title_label.text = WlI18n.t("training.drills")
	for index: int in range(mini(_row_labels.size(), ROW_KEYS.size())):
		_row_labels[index].text = WlI18n.t(ROW_KEYS[index])
	_last_drill_state = ""
	_update_drills()


func set_training_visible(enabled: bool) -> void:
	visible = enabled
	if enabled:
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
