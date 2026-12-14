class_name PhysicsTunePanel
extends CanvasLayer
## Debug-Overlay (F4) zum Live-Tuning aller Physik-Parameter.
## Nur im Debug-Build verfügbar; Werte landen in einer versionierten JSON.

const PARAMS: Array[Dictionary] = [
	{"path": "jetski/roll_stiffness", "label": "Roll-Steifigkeit", "min": 100.0, "max": 2000.0, "step": 10.0, "src": "jetski", "prop": "roll_stiffness", "default": 840.0},
	{"path": "jetski/roll_damping", "label": "Roll-Dämpfung", "min": 20.0, "max": 600.0, "step": 5.0, "src": "jetski", "prop": "roll_damping", "default": 312.0},
	{"path": "jetski/max_roll_torque", "label": "Max Roll-Torque", "min": 100.0, "max": 2500.0, "step": 25.0, "src": "jetski", "prop": "max_roll_torque", "default": 900.0},
	{"path": "jetski/max_roll_angle", "label": "Max Roll-Winkel", "min": 0.05, "max": 0.9, "step": 0.01, "src": "jetski", "prop": "max_roll_angle", "default": 0.4},
	{"path": "jetski/water_pitch_level_stiffness", "label": "Pitch-Level Steifigkeit", "min": 20.0, "max": 800.0, "step": 10.0, "src": "jetski", "prop": "water_pitch_level_stiffness", "default": 260.0},
	{"path": "jetski/water_pitch_level_damping", "label": "Pitch-Level Dämpfung", "min": 10.0, "max": 600.0, "step": 5.0, "src": "jetski", "prop": "water_pitch_level_damping", "default": 120.0},
	{"path": "jetski/max_water_pitch_level_torque", "label": "Max Pitch-Level Torque", "min": 50.0, "max": 1600.0, "step": 25.0, "src": "jetski", "prop": "max_water_pitch_level_torque", "default": 520.0},
	{"path": "jetski/water_pitch_stiffness", "label": "Lean-Pitch Steifigkeit", "min": 20.0, "max": 800.0, "step": 10.0, "src": "jetski", "prop": "water_pitch_stiffness", "default": 220.0},
	{"path": "jetski/water_pitch_rate", "label": "Lean-Pitch Rate", "min": 0.1, "max": 4.0, "step": 0.05, "src": "jetski", "prop": "water_pitch_rate", "default": 1.1},
	{"path": "jetski/adhesion_damping", "label": "Surface-Adhesion", "min": 0.0, "max": 25.0, "step": 0.25, "src": "jetski", "prop": "adhesion_damping", "default": 5.0},
	{"path": "jetski/adhesion_max_accel", "label": "Adhesion Max Accel", "min": 0.0, "max": 100.0, "step": 1.0, "src": "jetski", "prop": "adhesion_max_accel", "default": 30.0},
	{"path": "jetski/landing_submerge_factor", "label": "Landungs-Tauchfaktor", "min": 0.0, "max": 0.4, "step": 0.005, "src": "jetski", "prop": "landing_submerge_factor", "default": 0.05},
	{"path": "jetski/landing_vertical_damping", "label": "Landungs-Dämpfung", "min": 0.0, "max": 2500.0, "step": 25.0, "src": "jetski", "prop": "landing_vertical_damping", "default": 900.0},
	{"path": "jetski/landing_spin_damp", "label": "Landungs-Spin-Dämpfung", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "landing_spin_damp", "default": 0.65},
	{"path": "jetski/submerge_recovery_depth", "label": "Recovery-Tiefe", "min": 0.05, "max": 2.0, "step": 0.05, "src": "jetski", "prop": "submerge_recovery_depth", "default": 0.35},
	{"path": "jetski/submerge_recovery_delay", "label": "Recovery-Verzögerung", "min": 0.0, "max": 1.5, "step": 0.05, "src": "jetski", "prop": "submerge_recovery_delay", "default": 0.25},
	{"path": "jetski/submerge_recovery_accel", "label": "Recovery-Auftrieb", "min": 0.0, "max": 40.0, "step": 0.5, "src": "jetski", "prop": "submerge_recovery_accel", "default": 11.0},
	{"path": "jetski/self_right_stiffness", "label": "Self-Right Steifigkeit", "min": 50.0, "max": 1500.0, "step": 25.0, "src": "jetski", "prop": "self_right_stiffness", "default": 552.0},
	{"path": "jetski/self_right_damping", "label": "Self-Right Dämpfung", "min": 20.0, "max": 800.0, "step": 10.0, "src": "jetski", "prop": "self_right_damping", "default": 228.0},
	{"path": "jetski/flip_impulse", "label": "Flip-Impuls", "min": 0.0, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "flip_impulse", "default": 3.5},
	{"path": "jetski/flip_forward_boost", "label": "Flip-Vorwärts", "min": 0.0, "max": 12.0, "step": 0.1, "src": "jetski", "prop": "flip_forward_boost", "default": 3.0},
	{"path": "jetski/flip_up_fraction", "label": "Flip-Höhenanteil", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski", "prop": "flip_up_fraction", "default": 0.35},
	{"path": "jetski_probe/buoyancy_force", "label": "Ski Auftrieb", "min": 200.0, "max": 5000.0, "step": 25.0, "src": "jetski_probe", "prop": "buoyancy_force", "default": 1725.0},
	{"path": "jetski_probe/vertical_damping", "label": "Ski Vertikal-Dämpfung", "min": 20.0, "max": 2500.0, "step": 10.0, "src": "jetski_probe", "prop": "vertical_damping", "default": 713.0},
	{"path": "jetski_probe/angular_drag", "label": "Ski Angular-Drag", "min": 0.0, "max": 400.0, "step": 5.0, "src": "jetski_probe", "prop": "angular_drag", "default": 114.0},
	{"path": "jetski_probe/linear_drag", "label": "Ski Linear-Drag", "min": 0.0, "max": 200.0, "step": 5.0, "src": "jetski_probe", "prop": "linear_drag", "default": 25.0},
	{"path": "jetski_probe/normal_influence", "label": "Ski Normal-Einfluss", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski_probe", "prop": "normal_influence", "default": 0.2},
	{"path": "jetski_probe/wave_follow", "label": "Ski Wellen-Follow", "min": 0.0, "max": 1.0, "step": 0.01, "src": "jetski_probe", "prop": "wave_follow", "default": 1.0},
	{"path": "jetski_probe/max_submersion_depth", "label": "Ski Max-Eintauchung", "min": 0.1, "max": 2.5, "step": 0.05, "src": "jetski_probe", "prop": "max_submersion_depth", "default": 0.8},
	{"path": "ball/water_drag", "label": "Ball Wasser-Drag", "min": 0.0, "max": 8.0, "step": 0.05, "src": "ball", "prop": "water_drag", "default": 0.8},
	{"path": "ball/deep_water_lift", "label": "Ball Tiefen-Auftrieb", "min": 0.0, "max": 25.0, "step": 0.25, "src": "ball", "prop": "deep_water_lift", "default": 6.0},
	{"path": "ball/upright_stiffness", "label": "Ball Aufrichte-Steifigkeit", "min": 0.0, "max": 200.0, "step": 2.0, "src": "ball", "prop": "upright_stiffness", "default": 55.0},
	{"path": "ball/upright_damping", "label": "Ball Aufrichte-Dämpfung", "min": 0.0, "max": 100.0, "step": 1.0, "src": "ball", "prop": "upright_damping", "default": 16.0},
	{"path": "ball/max_upright_torque", "label": "Ball Max Torque", "min": 0.0, "max": 200.0, "step": 2.0, "src": "ball", "prop": "max_upright_torque", "default": 40.0},
	{"path": "ball/max_speed", "label": "Ball Max-Speed", "min": 5.0, "max": 80.0, "step": 1.0, "src": "ball", "prop": "max_speed", "default": 32.0},
	{"path": "ball_probe/buoyancy_force", "label": "Ball Auftrieb", "min": 0.0, "max": 12.0, "step": 0.1, "src": "ball_probe", "prop": "buoyancy_force", "default": 3.2},
	{"path": "ball_probe/vertical_damping", "label": "Ball Vertikal-Dämpfung", "min": 0.0, "max": 12.0, "step": 0.05, "src": "ball_probe", "prop": "vertical_damping", "default": 1.4},
	{"path": "ball_probe/linear_drag", "label": "Ball Linear-Drag", "min": 0.0, "max": 3.0, "step": 0.01, "src": "ball_probe", "prop": "linear_drag", "default": 0.08},
	{"path": "ball_probe/angular_drag", "label": "Ball Angular-Drag", "min": 0.0, "max": 12.0, "step": 0.05, "src": "ball_probe", "prop": "angular_drag", "default": 1.5},
	{"path": "ball_probe/normal_influence", "label": "Ball Normal-Einfluss", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball_probe", "prop": "normal_influence", "default": 0.1},
	{"path": "ball_probe/wave_follow", "label": "Ball Wellen-Follow", "min": 0.0, "max": 1.0, "step": 0.01, "src": "ball_probe", "prop": "wave_follow", "default": 0.35},
	{"path": "ball_probe/max_submersion_depth", "label": "Ball Max-Eintauchung", "min": 0.1, "max": 2.5, "step": 0.05, "src": "ball_probe", "prop": "max_submersion_depth", "default": 0.65},
]

var _ski: JetSki
var _ball: GameBall
var _root: Node
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _status: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 31
	visible = false
	_build()


func setup(root: Node, jet_ski: JetSki, ball: GameBall) -> void:
	_root = root
	_ski = jet_ski
	_ball = ball
	if not is_node_ready():
		await ready
	_refresh_values()


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh_values()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		visible = false
		event.set_input_as_handled()


func _source_node(src: String) -> Object:
	match src:
		"jetski": return _ski
		"ball": return _ball
		"jetski_probe":
			if _ski == null:
				return null
			var found: Array[Node] = _ski.find_children("*", "BuoyancyProbe", true, false)
			return found[0] if not found.is_empty() else null
		"ball_probe":
			if _ball == null:
				return null
			var found_ball: Array[Node] = _ball.find_children("*", "BuoyancyProbe", true, false)
			return found_ball[0] if not found_ball.is_empty() else null
	return null


func _build() -> void:
	var root: Control = Control.new()
	root.name = "TuneRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.animate = false
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	var panel: WlPanel = WlPanel.new()
	panel.name = "TunePanel"
	panel.anchor_left = 0.15
	panel.anchor_top = 0.04
	panel.anchor_right = 0.85
	panel.anchor_bottom = 0.96
	panel.accent = WlPalette.ORANGE
	panel.padding = 20.0
	root.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = Label.new()
	title.text = "PHYSIK-TUNING  (F4)"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", WlPalette.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	column.add_child(buttons)
	_add_button(buttons, "SPEICHERN", _on_save_user)
	_add_button(buttons, "EXPORT JSON", _on_export_repo)
	_add_button(buttons, "LADEN", _on_load_user)
	_add_button(buttons, "RESET", _on_reset)
	_add_button(buttons, "SCHLIESSEN", _on_close)

	_status = Label.new()
	_status.add_theme_font_override("font", WlType.font_mono())
	_status.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_status.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(_status)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 200.0)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)

	for param: Dictionary in PARAMS:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label: Label = Label.new()
		label.text = String(param["label"])
		label.custom_minimum_size = Vector2(240.0, 0.0)
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		row.add_child(label)

		var slider: HSlider = HSlider.new()
		slider.min_value = float(param["min"])
		slider.max_value = float(param["max"])
		slider.step = float(param["step"])
		slider.custom_minimum_size = Vector2(380.0, 22.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var path: String = String(param["path"])
		slider.value_changed.connect(_on_value_changed.bind(path))
		_sliders[path] = slider
		row.add_child(slider)

		var value_label: Label = Label.new()
		value_label.custom_minimum_size = Vector2(80.0, 0.0)
		value_label.add_theme_font_override("font", WlType.font_mono())
		value_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		value_label.add_theme_color_override("font_color", WlPalette.CYAN_SOFT)
		_value_labels[path] = value_label
		row.add_child(value_label)
		rows.add_child(row)


func _add_button(parent: HBoxContainer, text: String, callback: Callable) -> void:
	var button: WlButton = WlButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(140.0, 36.0)
	button.pressed.connect(callback)
	parent.add_child(button)


func _on_value_changed(value: float, path: String) -> void:
	PhysicsTuning.set_value(path, value)
	PhysicsTuning.apply_all(_root)
	_update_value_label(path)
	if _status != null:
		_status.text = "Live geändert: " + path


func _update_value_label(path: String) -> void:
	if not _value_labels.has(path):
		return
	var label: Label = _value_labels[path] as Label
	label.text = "%0.3f" % PhysicsTuning.get_value(path, 0.0)


func _refresh_values() -> void:
	for param: Dictionary in PARAMS:
		var path: String = String(param["path"])
		var source: Object = _source_node(String(param["src"]))
		var fallback: float = float(source.get(String(param["prop"]))) if source != null else float(param["default"])
		PhysicsTuning.register(path, fallback)
		var value: float = PhysicsTuning.get_value(path, fallback)
		var slider: HSlider = _sliders[path] as HSlider
		slider.set_value_no_signal(value)
		_update_value_label(path)


func _on_save_user() -> void:
	var ok: bool = PhysicsTuning.save_to(PhysicsTuning.USER_PATH, _root)
	_status.text = "Gespeichert: %s" % PhysicsTuning.USER_PATH if ok else "Speichern fehlgeschlagen"


func _on_export_repo() -> void:
	var ok: bool = PhysicsTuning.save_to(PhysicsTuning.REPO_PATH, _root)
	_status.text = "Exportiert: %s" % PhysicsTuning.REPO_PATH if ok else "Export fehlgeschlagen"


func _on_load_user() -> void:
	if PhysicsTuning.load_from(PhysicsTuning.USER_PATH):
		PhysicsTuning.apply_all(_root)
		_refresh_values()
		_status.text = "Geladen: %s" % PhysicsTuning.USER_PATH
	else:
		_status.text = "Keine Datei: %s" % PhysicsTuning.USER_PATH


func _on_reset() -> void:
	PhysicsTuning.reset()
	PhysicsTuning.apply_all(_root)
	_refresh_values()
	_status.text = "Zurückgesetzt auf Code-Defaults"


func _on_close() -> void:
	visible = false
