class_name WatercraftPreview
extends SubViewportContainer
## 3D-Vorschau der drei Wasserfahrzeuge fuer den Auswahlbildschirm.
##
## Alle drei Rider schwimmen als echte Modelle auf einer animierten
## Gerstner-Wasserflaeche. Die aktuell gewaehlten Fahrzeuge werden angehoben,
## leicht vergroessert und mit einem cyanfarbenen Ring hervorgehoben. Die
## Vorschau ist zugleich die Auswahlflaeche: Mausbewegung hebt ein Modell
## hervor, ein Klick waehlt es und bestaetigt den Spieler. Die Vorschau nutzt
## eine eigene World3D und rendert nur, solange das Menue offen ist.

signal variant_hovered(index: int)
signal variant_clicked(index: int)

const PREVIEW_WATER_SHADER: Shader = preload("res://src/water/gerstner_water.gdshader")
const WATERCRAFT_COUNT: int = 3
const WATERCRAFT_KEYS: Array[String] = [
	"watercraft.dolphin", "watercraft.jetski", "watercraft.shark"
]
const MODEL_SIZE: float = 2.45
const MODEL_BASE_Y: float = -0.17
const MODEL_SPACING: float = 2.4
const MODEL_YAW: Array[float] = [0.18, 0.0, -0.18]
const PICK_HEIGHT: float = 0.6
const WAVE_DIRECTION_AMPLITUDE: Array[Vector4] = [
	Vector4(1.0, 0.15, 0.055, 4.2),
	Vector4(0.72, 0.69, 0.032, 3.0),
	Vector4(-0.36, 0.93, 0.02, 2.1),
	Vector4(0.94, -0.34, 0.012, 1.5),
]
const WAVE_SHAPE: Array[Vector4] = [
	Vector4(0.18, 1.0, 0.0, 0.0),
	Vector4(0.15, 1.05, 1.7, 0.0),
	Vector4(0.12, 0.95, 3.1, 0.0),
	Vector4(0.08, 1.1, 5.2, 0.0),
]

var _built: bool = false
var _active: bool = false
var _compact: bool = false
var _time: float = 0.0
var _model_size: float = MODEL_SIZE
var _model_base_y: float = MODEL_BASE_Y
var _model_spacing: float = MODEL_SPACING
var _label_height: float = 2.2
var _viewport_initial_size: Vector2i = Vector2i(470, 430)
var _water_segments: Vector2i = Vector2i(84, 72)
var _camera_position: Vector3 = Vector3(0.0, 3.1, 9.6)
var _camera_target: Vector3 = Vector3(0.0, 0.55, 0.0)
var _camera_fov: float = 38.0
var _viewport: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _water_material: ShaderMaterial
var _holders: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _highlight_rings: Array[MeshInstance3D] = []
var _highlight_materials: Array[StandardMaterial3D] = []
var _positions: Array[Vector3] = []
var _phases: Array[float] = [0.0, 1.4, 2.8]
var _selected: Array[bool] = [false, false, false]
var _selection_blend: Array[float] = [0.0, 0.0, 0.0]


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	setup(_compact)


## Muss vor dem Einhaengen in den Baum aufgerufen werden, damit _ready() die
## kompakte Geometrie direkt aufbaut.
func configure_compact(compact: bool) -> void:
	if _built:
		return
	_compact = compact


## Render-Aufloesung fuer die grosse geteilte Ansicht vorgeben.
func configure_viewport_size(size: Vector2i) -> void:
	if _built or size.x <= 0 or size.y <= 0:
		return
	_viewport_initial_size = size


## [param compact] verkleinert Abstand, Wasseraufloesung und Kamera fuer die
## geteilten Spielerbereiche, ohne die Vorschau in der Einzelansicht zu aendern.
func setup(compact: bool = false) -> void:
	if _built:
		return
	_built = true
	_compact = compact
	if _compact:
		_model_size = 2.15
		_model_base_y = -0.15
		_model_spacing = 2.05
		_label_height = 1.9
		_viewport_initial_size = Vector2i(560, 170)
		_water_segments = Vector2i(52, 26)
		_camera_position = Vector3(0.0, 2.35, 5.8)
		_camera_target = Vector3(0.0, 0.45, 0.0)
		_camera_fov = 34.0
	set_process(false)
	_build_viewport()
	_build_environment()
	_build_water()
	_build_models()
	_build_camera()
	_refresh_selection_visuals()


func set_active(active: bool) -> void:
	_active = active
	set_process(active)
	if not _built:
		return
	if _viewport != null:
		_viewport.render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
		)
	if active:
		_refresh_selection_visuals()


func set_selected_variants(selected: Array[bool]) -> void:
	if not _built:
		return
	for index: int in range(WATERCRAFT_COUNT):
		_selected[index] = selected[index] if index < selected.size() else false
	_refresh_selection_visuals()


func refresh_localization() -> void:
	if not _built:
		return
	for index: int in range(_labels.size()):
		_labels[index].text = WlI18n.t(WATERCRAFT_KEYS[index])


func get_model_holder(index: int) -> Node3D:
	if index < 0 or index >= _holders.size():
		return null
	return _holders[index]


func is_variant_selected(index: int) -> bool:
	return index >= 0 and index < _selected.size() and _selected[index]


## Container-lokale Bildschirmposition eines Modells, auch fuer Headless-Checks.
func get_variant_screen_position(index: int) -> Vector2:
	if not _built or _camera == null or index < 0 or index >= _positions.size():
		return Vector2(-1.0, -1.0)
	var projected: Vector2 = _camera.unproject_position(
		_positions[index] + Vector3(0.0, PICK_HEIGHT, 0.0)
	)
	var ratio: Vector2 = _container_to_viewport_ratio()
	if is_zero_approx(ratio.x) or is_zero_approx(ratio.y):
		return Vector2(-1.0, -1.0)
	return Vector2(projected.x / ratio.x, projected.y / ratio.y)


## Liefert das Modell unter einer Container-lokalen Mausposition oder -1.
func pick_variant_at(local_pos: Vector2) -> int:
	if not _built or _camera == null:
		return -1
	var ratio: Vector2 = _container_to_viewport_ratio()
	if is_zero_approx(ratio.x) or is_zero_approx(ratio.y):
		return -1
	var viewport_pos: Vector2 = Vector2(local_pos.x * ratio.x, local_pos.y * ratio.y)
	var centers: Array[float] = []
	for index: int in range(_positions.size()):
		centers.append(
			_camera.unproject_position(
				_positions[index] + Vector3(0.0, PICK_HEIGHT, 0.0)
			).x
		)
	if centers.size() < WATERCRAFT_COUNT:
		return -1
	var gap: float = absf(centers[2] - centers[0]) * 0.5
	if gap <= 0.0:
		return -1
	if viewport_pos.x < centers[0] - gap or viewport_pos.x > centers[2] + gap:
		return -1
	var best: int = -1
	var best_distance: float = INF
	for index: int in range(centers.size()):
		var distance: float = absf(centers[index] - viewport_pos.x)
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


func _container_to_viewport_ratio() -> Vector2:
	if _viewport == null:
		return Vector2.ZERO
	var container_size: Vector2 = size
	if container_size.x <= 0.0 or container_size.y <= 0.0:
		return Vector2.ZERO
	return Vector2(
		float(_viewport.size.x) / container_size.x,
		float(_viewport.size.y) / container_size.y
	)


func _gui_input(event: InputEvent) -> void:
	if not _active or not _built:
		return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	var mouse: InputEventMouse = event as InputEventMouse
	var index: int = pick_variant_at(mouse.position)
	if index < 0:
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			variant_clicked.emit(index)
	else:
		variant_hovered.emit(index)


func _process(delta: float) -> void:
	if not _active or not _built:
		return
	_time += delta
	if _water_material != null:
		_water_material.set_shader_parameter("simulation_time", _time)
	_update_models(delta)


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "PreviewWorld"
	_viewport.own_world_3d = true
	_viewport.size = _viewport_initial_size
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.gui_disable_input = true
	_viewport.handle_input_locally = false
	add_child(_viewport)

	_stage = Node3D.new()
	_stage.name = "Stage"
	_viewport.add_child(_stage)


func _build_environment() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = WlPalette.NAVY_DEEP
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.52, 0.68, 0.80)
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "PreviewEnvironment"
	world.environment = environment
	_stage.add_child(world)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	_stage.add_child(sun)

	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.rotation_degrees = Vector3(-18.0, 144.0, 0.0)
	fill.light_color = Color(0.70, 0.85, 1.0)
	fill.light_energy = 0.42
	fill.shadow_enabled = false
	_stage.add_child(fill)


func _build_water() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(42.0, 36.0)
	plane.subdivide_width = _water_segments.x
	plane.subdivide_depth = _water_segments.y

	_water_material = ShaderMaterial.new()
	_water_material.shader = PREVIEW_WATER_SHADER
	_water_material.set_shader_parameter("wave_direction_amplitude", WAVE_DIRECTION_AMPLITUDE)
	_water_material.set_shader_parameter("wave_shape", WAVE_SHAPE)
	_water_material.set_shader_parameter("simulation_time", 0.0)

	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "WaterSurface"
	water.mesh = plane
	water.material_override = _water_material
	water.position = Vector3(0.0, 0.0, -2.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(water)


func _build_models() -> void:
	var models_root: Node3D = Node3D.new()
	models_root.name = "RiderModels"
	_stage.add_child(models_root)

	var ring_scale: float = _model_size / MODEL_SIZE
	for index: int in range(WATERCRAFT_COUNT):
		var x_position: float = (float(index) - 1.0) * _model_spacing
		_positions.append(Vector3(x_position, 0.0, 0.0))

		var holder: Node3D = Node3D.new()
		holder.name = "Rider%d" % index
		holder.position = _positions[index]
		holder.rotation.y = MODEL_YAW[index]
		models_root.add_child(holder)
		_holders.append(holder)

		var model_file: String = JetSki.WATERCRAFT_MODEL_FILES[index]
		var model: Node3D = ModelLoader.attach(
			holder, model_file, _model_size, _model_base_y
		)
		if model != null:
			model.name = "RiderModel"
		else:
			var fallback: MeshInstance3D = _build_fallback_model(index)
			holder.add_child(fallback)

		var contact_ring: MeshInstance3D = _build_ring(
			0.96 * ring_scale,
			0.86 * ring_scale,
			WlPalette.alpha(WlPalette.CYAN_SOFT, 0.22),
			"WaterRing"
		)
		contact_ring.position = Vector3(0.0, 0.025, 0.0)
		holder.add_child(contact_ring)

		var highlight: MeshInstance3D = _build_ring(
			1.18 * ring_scale,
			1.04 * ring_scale,
			WlPalette.alpha(WlPalette.CYAN, 0.85),
			"HighlightRing"
		)
		highlight.position = Vector3(0.0, 0.045, 0.0)
		holder.add_child(highlight)
		_highlight_rings.append(highlight)
		_highlight_materials.append(highlight.material_override as StandardMaterial3D)

		var label: Label3D = Label3D.new()
		label.name = "RiderLabel"
		label.text = WlI18n.t(WATERCRAFT_KEYS[index])
		label.font = WlType.font_mono()
		label.font_size = 64
		label.pixel_size = 0.0045
		label.position = Vector3(0.0, _label_height, 0.0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.outline_size = 16
		label.outline_modulate = WlPalette.SHADOW
		label.modulate = WlPalette.TEXT
		holder.add_child(label)
		_labels.append(label)


func _build_fallback_model(index: int) -> MeshInstance3D:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = 0.36
	mesh.height = 1.8
	var material: StandardMaterial3D = StandardMaterial3D.new()
	match index:
		JetSki.Watercraft.DOLPHIN:
			material.albedo_color = WlPalette.CYAN
		JetSki.Watercraft.JETSKI:
			material.albedo_color = WlPalette.ORANGE
		_:
			material.albedo_color = WlPalette.TEXT_MUTED
	mesh.material = material
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.name = "FallbackRider"
	visual.mesh = mesh
	visual.position = Vector3(0.0, 0.72, 0.0)
	return visual


func _build_ring(
	outer_radius: float,
	inner_radius: float,
	color: Color,
	ring_name: String
) -> MeshInstance3D:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = inner_radius
	torus.outer_radius = outer_radius
	torus.rings = 40
	torus.ring_segments = 8
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.name = ring_name
	ring.mesh = torus
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "PreviewCamera"
	_camera.fov = _camera_fov
	_camera.near = 0.1
	_camera.far = 80.0
	_camera.position = _camera_position
	_stage.add_child(_camera)
	_camera.look_at_from_position(
		_camera_position,
		_camera_target,
		Vector3.UP
	)
	_camera.make_current()


func _refresh_selection_visuals() -> void:
	for index: int in range(_holders.size()):
		var selected: bool = _selected[index]
		var ring: MeshInstance3D = _highlight_rings[index]
		ring.visible = selected
		var material: StandardMaterial3D = _highlight_materials[index]
		material.albedo_color = WlPalette.alpha(WlPalette.CYAN, 0.85)
		var label: Label3D = _labels[index]
		label.modulate = WlPalette.CYAN_SOFT if selected else WlPalette.TEXT_MUTED


func _update_models(delta: float) -> void:
	for index: int in range(_holders.size()):
		var holder: Node3D = _holders[index]
		var origin: Vector3 = _positions[index]
		var wave_height: float = _sample_wave_height(origin.x, origin.z, _time)
		var height_right: float = _sample_wave_height(origin.x + 0.4, origin.z, _time)
		var height_front: float = _sample_wave_height(origin.x, origin.z + 0.4, _time)
		var target_blend: float = 1.0 if _selected[index] else 0.0
		var blend: float = move_toward(
			_selection_blend[index], target_blend, delta * 6.0
		)
		_selection_blend[index] = blend
		var idle_bob: float = sin(_time * 1.15 + _phases[index]) * 0.025
		holder.position = Vector3(
			origin.x,
			wave_height + idle_bob + blend * 0.04,
			origin.z
		)
		var target_pitch: float = atan2(height_front - wave_height, 0.4)
		var target_roll: float = atan2(height_right - wave_height, 0.4)
		holder.rotation.x = lerpf(holder.rotation.x, target_pitch, clampf(delta * 4.0, 0.0, 1.0))
		holder.rotation.z = lerpf(holder.rotation.z, target_roll, clampf(delta * 4.0, 0.0, 1.0))
		holder.rotation.y = MODEL_YAW[index] + sin(_time * 0.45 + _phases[index]) * 0.04
		var scale_factor: float = lerpf(0.96, 1.08, blend)
		holder.scale = Vector3.ONE * scale_factor

		var ring: MeshInstance3D = _highlight_rings[index]
		ring.visible = _selected[index] or blend > 0.01
		if ring.visible:
			var pulse: float = 1.0 + sin(_time * 2.6 + _phases[index]) * 0.035
			ring.scale = Vector3(pulse, 1.0, pulse)
			var material: StandardMaterial3D = _highlight_materials[index]
			material.albedo_color = WlPalette.alpha(WlPalette.CYAN, 0.55 + 0.3 * blend)


func _sample_wave_height(x: float, z: float, time_sec: float) -> float:
	var height: float = 0.0
	for index: int in range(WAVE_DIRECTION_AMPLITUDE.size()):
		var direction_amplitude: Vector4 = WAVE_DIRECTION_AMPLITUDE[index]
		var shape: Vector4 = WAVE_SHAPE[index]
		var direction: Vector2 = Vector2(direction_amplitude.x, direction_amplitude.y).normalized()
		var wave_number: float = TAU / maxf(direction_amplitude.w, 0.05)
		var angular_frequency: float = sqrt(9.81 * wave_number) * shape.y
		var phase: float = (
			wave_number * (direction.x * x + direction.y * z)
			- angular_frequency * time_sec
			+ shape.z
		)
		height += direction_amplitude.z * sin(phase)
	return height
