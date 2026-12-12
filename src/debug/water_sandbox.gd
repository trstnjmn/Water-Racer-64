extends Node3D
## Minimal water rendering sandbox.
##
## Builds the environment, sun, procedural water surface and a free-fly camera
## at runtime. No UI, jet-ski physics or gimmicks are involved.
##
## Controls: WASD or arrow keys to move, Q/E down/up, click to capture the mouse
## for looking, Shift to move faster, Esc to release the mouse (press again to
## quit).

const WATER_MESH_SCRIPT: GDScript = preload("res://src/water/water_mesh.gd")
const FLOATING_BODY_SCRIPT: GDScript = preload("res://src/debug/floating_test_body.gd")

@export var move_speed: float = 20.0
@export var mouse_sensitivity: float = 0.0025

var _camera: Camera3D
var _water: MeshInstance3D
var _floating_body: RigidBody3D
var _simulation_time: float = 0.0
var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-12.0)


func _ready() -> void:
	_create_environment()
	_create_sun()
	_create_water()
	_create_floating_body()
	_create_camera()
	print("Water sandbox: WASD/arrows move, Q/E down/up, click for mouse look, Shift faster, Esc releases mouse (again to quit).")


func _process(delta: float) -> void:
	_simulation_time += delta
	if _water != null:
		_water.call("set_simulation_time", _simulation_time)
	if _floating_body != null:
		_floating_body.call("set_simulation_time", _simulation_time)

	if _camera == null:
		return

	var input_vector: Vector3 = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input_vector.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input_vector.z += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input_vector.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input_vector.x += 1.0
	if Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE):
		input_vector.y += 1.0
	if Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_CTRL):
		input_vector.y -= 1.0

	if input_vector.length_squared() <= 0.0:
		return

	input_vector = input_vector.normalized()
	var current_speed: float = move_speed
	if Input.is_physical_key_pressed(KEY_SHIFT):
		current_speed *= 3.0
	_camera.global_position += _camera.global_transform.basis * input_vector * current_speed * delta


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw -= motion.relative.x * mouse_sensitivity
		_pitch -= motion.relative.y * mouse_sensitivity
		_pitch = clampf(_pitch, deg_to_rad(-88.0), deg_to_rad(88.0))
		_apply_camera_rotation()
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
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


func _create_floating_body() -> void:
	_floating_body = RigidBody3D.new()
	_floating_body.name = "FloatingTestBody"
	_floating_body.set_script(FLOATING_BODY_SCRIPT)
	_floating_body.position = Vector3(0.0, 1.2, 4.0)
	add_child(_floating_body)


func _create_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "SandboxCamera"
	_camera.position = Vector3(0.0, 7.0, 16.0)
	_camera.fov = 65.0
	_camera.near = 0.1
	_camera.far = 400.0
	add_child(_camera)
	_camera.make_current()
	_apply_camera_rotation()


func _apply_camera_rotation() -> void:
	if _camera == null:
		return
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
