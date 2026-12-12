extends Node3D
## Minimal playable jet-ski sandbox.
##
## Builds the water field, jet-ski prototype, environment and a chase camera at
## runtime. No arena walls, ball logic, gimmicks or UI.

const WATER_MESH_SCRIPT: GDScript = preload("res://src/water/water_mesh.gd")
const JET_SKI_SCRIPT: GDScript = preload("res://src/jetski/jet_ski.gd")

@export var camera_distance: float = 5.5
@export var camera_height: float = 3.0
@export var camera_smoothing: float = 4.0

var _camera: Camera3D
var _water: MeshInstance3D
var _jet_ski: RigidBody3D
var _simulation_time: float = 0.0


func _ready() -> void:
	_create_environment()
	_create_sun()
	_create_water()
	_create_jet_ski()
	_create_camera()
	print("Jet-ski sandbox: W/Up throttle, S/Down brake/reverse, A/D or arrows steer, Space jump, Shift boost, Esc quit.")


func _process(delta: float) -> void:
	_simulation_time += delta
	if _water != null:
		_water.call("set_simulation_time", _simulation_time)
	if _jet_ski != null:
		_jet_ski.call("set_simulation_time", _simulation_time)
	_update_camera(delta, false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
			get_tree().quit()


func _create_environment() -> void:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.19, 0.42, 0.68)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.90)
	sky_material.ground_bottom_color = Color(0.04, 0.12, 0.18)
	sky_material.ground_horizon_color = Color(0.55, 0.70, 0.78)

	var sky: Sky = Sky.new()
	sky.sky_material = sky_material

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62, 0.78, 0.88)
	environment.fog_density = 0.004

	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)


func _create_sun() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	add_child(sun)


func _create_water() -> void:
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.set_script(WATER_MESH_SCRIPT)
	_water.set("animate", false)
	add_child(_water)


func _create_jet_ski() -> void:
	_jet_ski = RigidBody3D.new()
	_jet_ski.name = "JetSki"
	_jet_ski.set_script(JET_SKI_SCRIPT)
	_jet_ski.position = Vector3(0.0, 1.2, 0.0)
	add_child(_jet_ski)


func _create_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "ChaseCamera"
	_camera.fov = 70.0
	_camera.near = 0.1
	_camera.far = 400.0
	add_child(_camera)
	_camera.make_current()
	_update_camera(0.0, true)


func _update_camera(delta: float, instant: bool) -> void:
	if _camera == null or _jet_ski == null:
		return

	var forward: Vector3 = -_jet_ski.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = Vector3.FORWARD
	forward = forward.normalized()

	var target_position: Vector3 = _jet_ski.global_position - forward * camera_distance + Vector3.UP * camera_height
	var look_target: Vector3 = _jet_ski.global_position + forward * 1.5 + Vector3.UP * 0.5

	if instant:
		_camera.global_position = target_position
	else:
		_camera.global_position = _camera.global_position.lerp(
			target_position,
			clampf(delta * camera_smoothing, 0.0, 1.0)
		)
	_camera.look_at(look_target, Vector3.UP)
