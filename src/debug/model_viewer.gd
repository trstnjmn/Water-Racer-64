class_name ModelViewer
extends Node3D
## Eigenständige Debug-Szene zum Ansehen der Modelle und des Fahrer-Rigs.
## Editor: res://src/debug/model_viewer.tscn oeffnen und mit F6 starten.
## Kein Spiel-Wiring, keine Autoload-Abhaengigkeit ausser WaveManager; wird vom
## Export ausgeschlossen (src/debug/*).

const WHALE_PATH: String = "res://assets/models/whale.glb"
const DOLPHIN_PATH: String = "res://assets/models/dolphin.glb"
const BALL_PATH: String = "res://assets/models/water_ball.glb"
const MODEL_LOADER_SCRIPT: GDScript = preload("res://src/environment/model_loader.gd")
const JETSKI_SCRIPT: GDScript = preload("res://src/jetski/jet_ski.gd")

const MODEL_NAMES: Array[String] = ["Wal", "Delfin", "Ball", "Jetski + Fahrer"]

var _camera: Camera3D
var _model_root: Node3D
var _current: Node = null
var _jetski: JetSki = null
var _yaw: float = 0.6
var _pitch: float = -0.28
var _distance: float = 16.0
var _dragging: bool = false
var _auto_rotate: bool = false
var _animate_model: bool = false
var _viewer_rig: AnimalRig
var _lean_slider: HSlider
var _steer_slider: HSlider
var _status: Label


func _ready() -> void:
	_build_lighting()
	_build_grid()
	_model_root = Node3D.new()
	_model_root.name = "Model"
	add_child(_model_root)
	_camera = Camera3D.new()
	_camera.name = "ViewerCamera"
	_camera.fov = 55.0
	_camera.near = 0.05
	_camera.far = 300.0
	add_child(_camera)
	_camera.make_current()
	_build_ui()
	_select(0)


func _build_lighting() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.07, 0.12)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.55, 0.65)
	environment.ambient_light_energy = 0.8
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	add_child(world)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-45.0, -135.0, 0.0)
	sun.light_energy = 1.6
	sun.shadow_enabled = false
	add_child(sun)

	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "Fill"
	fill.rotation_degrees = Vector3(-20.0, 60.0, 0.0)
	fill.light_energy = 0.5
	fill.shadow_enabled = false
	add_child(fill)


func _build_grid() -> void:
	var lines: ImmediateMesh = ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = WlPalette.alpha(WlPalette.CYAN, 0.28)
	for index: int in range(-10, 11):
		var step: float = float(index) * 2.0
		lines.surface_add_vertex(Vector3(step, 0.0, -20.0))
		lines.surface_add_vertex(Vector3(step, 0.0, 20.0))
		lines.surface_add_vertex(Vector3(-20.0, 0.0, step))
		lines.surface_add_vertex(Vector3(20.0, 0.0, step))
	lines.surface_end()
	var grid: MeshInstance3D = MeshInstance3D.new()
	grid.name = "Grid"
	grid.mesh = lines
	grid.material_override = material
	add_child(grid)


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "ViewerUI"
	layer.layer = 10
	add_child(layer)
	var panel: WlPanel = WlPanel.new()
	panel.name = "Controls"
	panel.theme = WlType.build_theme()
	panel.accent = WlPalette.CYAN
	panel.padding = 14.0
	panel.bevel = 8.0
	panel.offset_left = 16.0
	panel.offset_top = 16.0
	panel.custom_minimum_size = Vector2(300.0, 0.0)
	layer.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	var title: Label = Label.new()
	title.text = "MODEL VIEWER"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", WlType.SIZE_HEADING)
	title.add_theme_color_override("font_color", WlPalette.TEXT)
	column.add_child(title)

	var picker: OptionButton = OptionButton.new()
	picker.name = "ModelPicker"
	for name: String in MODEL_NAMES:
		picker.add_item(name)
	picker.item_selected.connect(_select)
	column.add_child(picker)

	_lean_slider = _make_slider("Lean", -1.0, 1.0, column)
	_steer_slider = _make_slider("Steer", -1.0, 1.0, column)
	_lean_slider.value_changed.connect(_on_pose_changed)
	_steer_slider.value_changed.connect(_on_pose_changed)

	var auto: CheckButton = CheckButton.new()
	auto.text = "Auto-Rotate"
	auto.toggled.connect(func(value: bool) -> void: _auto_rotate = value)
	column.add_child(auto)

	var fluke: CheckButton = CheckButton.new()
	fluke.text = "Tier-Fluke animieren"
	fluke.toggled.connect(func(value: bool) -> void: _animate_model = value)
	column.add_child(fluke)

	var reset: Button = Button.new()
	reset.text = "Pose zurücksetzen"
	reset.pressed.connect(_reset_pose)
	column.add_child(reset)

	_status = Label.new()
	_status.text = ""
	_status.add_theme_font_override("font", WlType.font_mono())
	_status.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_status.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(_status)

	var help: Label = Label.new()
	help.text = "Linke Maustaste: drehen   ·   Rad: zoomen"
	help.add_theme_font_override("font", WlType.font_mono())
	help.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	help.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(help)


func _make_slider(label: String, minimum: float, maximum: float, parent: Control) -> HSlider:
	var row: VBoxContainer = VBoxContainer.new()
	var caption: Label = Label.new()
	caption.text = label
	caption.add_theme_font_override("font", WlType.font_mono())
	caption.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	caption.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	row.add_child(caption)
	var slider: HSlider = HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 0.01
	slider.custom_minimum_size = Vector2(260.0, 22.0)
	row.add_child(slider)
	parent.add_child(row)
	return slider


func _select(index: int) -> void:
	for child: Node in _model_root.get_children():
		child.queue_free()
	_current = null
	_jetski = null
	_viewer_rig = null
	var model: Node = null
	match index:
		0:
			model = _load_authored(WHALE_PATH, 10.0, -2.0, 90.0)
		1:
			model = _load_authored(DOLPHIN_PATH, 8.0, -1.0, 180.0)
		2:
			model = _load_authored(BALL_PATH, 3.0, -1.5, 0.0)
		3:
			model = _make_jetski()
	if model != null and model.get_parent() == null:
		_model_root.add_child(model)
	_current = model
	_status.text = MODEL_NAMES[clampi(index, 0, MODEL_NAMES.size() - 1)]


func _load_authored(path: String, size: float, base_y: float, yaw: float) -> Node:
	var holder: Node3D = Node3D.new()
	holder.name = path.get_file().get_basename()
	# ModelLoader._local_bounds() braucht einen gueltigen global_transform.
	_model_root.add_child(holder)
	var loaded: Node3D = MODEL_LOADER_SCRIPT.attach(holder, path.get_file(), size, base_y)
	if loaded == null:
		_status.text = "Modell fehlt: " + path.get_file()
	else:
		holder.rotation_degrees.y = yaw
		var meshes: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
		if not meshes.is_empty():
			var mesh: MeshInstance3D = meshes[0] as MeshInstance3D
			if mesh != null:
				_viewer_rig = AnimalRig.create(mesh, 2)
				_viewer_rig.swim_speed = 5.0
	return holder


func _make_jetski() -> JetSki:
	var ski: JetSki = JETSKI_SCRIPT.new() as JetSki
	ski.name = "ViewerJetSki"
	ski.set_physics_process(false)
	ski.freeze = true
	ski.set("is_player_controlled", false)
	_jetski = ski
	return ski


func _on_pose_changed(_value: float) -> void:
	if _jetski == null:
		return
	var controls: JetSkiControls = _jetski.controls
	controls.lean = _lean_slider.value
	controls.steer = _steer_slider.value
	_jetski.call("_update_rider_pose", 1.0)


func _reset_pose() -> void:
	_lean_slider.set_value_no_signal(0.0)
	_steer_slider.set_value_no_signal(0.0)
	if _jetski != null:
		_jetski.controls.reset()
		_jetski.call("_update_rider_pose", 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse.pressed
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = clampf(_distance * 0.9, 4.0, 50.0)
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = clampf(_distance * 1.1, 4.0, 50.0)
	elif event is InputEventMouseMotion and _dragging:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw -= motion.relative.x * 0.006
		_pitch = clampf(_pitch - motion.relative.y * 0.006, -1.2, 1.2)


func _process(delta: float) -> void:
	if _animate_model and _viewer_rig != null:
		_viewer_rig.swim(delta, 1.0)
	if _auto_rotate:
		_yaw += delta * 0.5
	var target: Vector3 = Vector3(0.0, 1.2, 0.0)
	var offset: Vector3 = Vector3(
		sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)
	) * _distance
	_camera.global_position = target + offset
	_camera.look_at(target, Vector3.UP)
