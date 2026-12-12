class_name JetSki
extends RigidBody3D
## First playable jet-ski prototype.
##
## A rigid hull with four buoyancy probes, thrust/reverse, speed-sensitive
## steering with roll lean, lateral water grip, a basic jump impulse and a
## regenerating boost tank. No air-jump, ball or arena systems yet.

const BUOYANCY_PROBE_SCRIPT: GDScript = preload("res://src/water/buoyancy_probe.gd")
const HULL_SIZE: Vector3 = Vector3(0.95, 0.5, 2.5)
const HULL_HALF_HEIGHT: float = 0.25

@export var hull_mass: float = 180.0
@export var thrust_force: float = 3000.0
@export var reverse_thrust_force: float = 1500.0
@export var boost_force: float = 3200.0
@export var water_drag: float = 140.0
@export var lateral_grip: float = 900.0
@export var max_yaw_rate: float = 1.4
@export var yaw_stiffness: float = 260.0
@export var max_yaw_torque: float = 1100.0
@export var max_roll_angle: float = 0.35
@export var roll_stiffness: float = 200.0
@export var roll_damping: float = 60.0
@export var max_roll_torque: float = 300.0
@export var jump_speed: float = 6.5
@export var jump_cooldown_sec: float = 0.6
@export var boost_capacity_sec: float = 3.0
@export var boost_regeneration_per_sec: float = 0.45

## Simulation time used for water sampling. Sandbox/game code can drive it via
## [method set_simulation_time]; otherwise the ski advances its own clock.
var simulation_time: float = 0.0

var _boost_charge: float = 0.0
var _jump_cooldown: float = 0.0
var _external_time: bool = false
var _wave_manager: Node
var _probes: Array[Node3D] = []


func _ready() -> void:
	mass = hull_mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.12, 0.0)
	linear_damp = 0.05
	angular_damp = 0.1
	can_sleep = false
	continuous_cd = true
	collision_layer = 1
	collision_mask = 0
	_boost_charge = boost_capacity_sec
	_wave_manager = get_node_or_null("/root/WaveManager")

	_build_collision_shape()
	_build_visuals()
	_build_probes()


## Keeps the jet-ski and its probes on the same clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_sync_probe_time()


func _physics_process(delta: float) -> void:
	if _external_time:
		_sync_probe_time()
	else:
		simulation_time += delta
		_sync_probe_time()

	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)

	var local_up: Vector3 = global_transform.basis.y.normalized()
	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	var local_right: Vector3 = global_transform.basis.x.normalized()
	var forward_speed: float = linear_velocity.dot(local_forward)
	var water_contact: float = _get_water_contact()
	var throttle_input: float = Input.get_action_strength("throttle")
	var reverse_input: float = Input.get_action_strength("brake_reverse")
	var boost_active: bool = (
		Input.is_action_pressed("boost")
		and _boost_charge > 0.0
		and water_contact > 0.0
	)

	if boost_active:
		_boost_charge = maxf(_boost_charge - delta, 0.0)
	else:
		_boost_charge = minf(_boost_charge + boost_regeneration_per_sec * delta, boost_capacity_sec)

	if water_contact > 0.0:
		if throttle_input > 0.0:
			apply_central_force(local_forward * thrust_force * throttle_input * water_contact)
		if reverse_input > 0.0:
			apply_central_force(-local_forward * reverse_thrust_force * reverse_input * water_contact)
		if boost_active:
			apply_central_force(local_forward * boost_force * water_contact)

		_apply_lateral_grip(local_right, water_contact)
		apply_central_force(-linear_velocity * water_drag * water_contact)
		_apply_steering(local_up, local_forward, forward_speed, water_contact)

	if Input.is_action_just_pressed("jump") and _jump_cooldown <= 0.0 and water_contact > 0.15:
		apply_central_impulse(Vector3.UP * jump_speed * mass)
		_jump_cooldown = jump_cooldown_sec


func _apply_lateral_grip(local_right: Vector3, water_contact: float) -> void:
	var lateral_speed: float = linear_velocity.dot(local_right)
	apply_central_force(-local_right * lateral_speed * lateral_grip * water_contact)


func _apply_steering(
	local_up: Vector3,
	local_forward: Vector3,
	forward_speed: float,
	water_contact: float
) -> void:
	var steer_input: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var speed_steer_factor: float = clampf(absf(forward_speed) / 5.0, 0.0, 1.0)
	var steer_authority: float = 0.3 + 0.7 * speed_steer_factor
	var target_yaw_rate: float = -steer_input * max_yaw_rate * steer_authority
	var current_yaw_rate: float = angular_velocity.dot(local_up)
	var yaw_error: float = target_yaw_rate - current_yaw_rate
	var yaw_torque: float = clampf(yaw_error * yaw_stiffness, -max_yaw_torque, max_yaw_torque)

	apply_torque(local_up * yaw_torque * water_contact)
	_apply_roll_lean(local_up, local_forward, steer_input, steer_authority, water_contact)


func _apply_roll_lean(
	local_up: Vector3,
	local_forward: Vector3,
	steer_input: float,
	steer_authority: float,
	water_contact: float
) -> void:
	var heading_right: Vector3 = local_forward.cross(Vector3.UP)
	if heading_right.length_squared() < 0.0001:
		return
	heading_right = heading_right.normalized()

	var roll_signal: float = clampf(local_up.dot(heading_right), -1.0, 1.0)
	var current_roll: float = asin(roll_signal)
	var target_roll: float = steer_input * max_roll_angle * steer_authority
	var current_roll_rate: float = angular_velocity.dot(local_forward)
	var roll_torque: float = (target_roll - current_roll) * roll_stiffness - current_roll_rate * roll_damping
	roll_torque = clampf(roll_torque, -max_roll_torque, max_roll_torque)
	apply_torque(local_forward * roll_torque * water_contact)


func _get_water_contact() -> float:
	var water_height: float = _sample_water_height(global_position, simulation_time)
	var hull_bottom: float = global_position.y - HULL_HALF_HEIGHT
	return clampf((water_height - hull_bottom) / HULL_SIZE.y, 0.0, 1.0)


func _sample_water_height(world_pos: Vector3, time_sec: float) -> float:
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", world_pos, time_sec)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			return result as float
		if type_id == TYPE_INT:
			return float(result)
	return 0.0


func _sync_probe_time() -> void:
	for probe: Node3D in _probes:
		probe.call("set_simulation_time", simulation_time)


func _build_collision_shape() -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = HULL_SIZE
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "HullCollision"
	collision.shape = shape
	add_child(collision)


func _build_visuals() -> void:
	var hull: MeshInstance3D = MeshInstance3D.new()
	hull.name = "Hull"
	var hull_mesh: BoxMesh = BoxMesh.new()
	hull_mesh.size = Vector3(0.9, 0.42, 2.4)
	hull.mesh = hull_mesh
	hull.material_override = _make_material(Color(0.92, 0.32, 0.08), 0.4)
	add_child(hull)

	var hood: MeshInstance3D = MeshInstance3D.new()
	hood.name = "Hood"
	var hood_mesh: BoxMesh = BoxMesh.new()
	hood_mesh.size = Vector3(0.55, 0.16, 0.65)
	hood.mesh = hood_mesh
	hood.position = Vector3(0.0, 0.27, -0.75)
	hood.material_override = _make_material(Color(0.96, 0.95, 0.9), 0.35)
	add_child(hood)

	var seat: MeshInstance3D = MeshInstance3D.new()
	seat.name = "Seat"
	var seat_mesh: BoxMesh = BoxMesh.new()
	seat_mesh.size = Vector3(0.5, 0.16, 0.95)
	seat.mesh = seat_mesh
	seat.position = Vector3(0.0, 0.27, 0.4)
	seat.material_override = _make_material(Color(0.08, 0.09, 0.11), 0.7)
	add_child(seat)

	var stem: MeshInstance3D = MeshInstance3D.new()
	stem.name = "HandlebarStem"
	var stem_mesh: BoxMesh = BoxMesh.new()
	stem_mesh.size = Vector3(0.06, 0.38, 0.06)
	stem.mesh = stem_mesh
	stem.position = Vector3(0.0, 0.5, -0.55)
	stem.material_override = _make_material(Color(0.12, 0.12, 0.14), 0.5)
	add_child(stem)

	var handlebar: MeshInstance3D = MeshInstance3D.new()
	handlebar.name = "Handlebar"
	var handlebar_mesh: BoxMesh = BoxMesh.new()
	handlebar_mesh.size = Vector3(0.78, 0.06, 0.06)
	handlebar.mesh = handlebar_mesh
	handlebar.position = Vector3(0.0, 0.7, -0.55)
	handlebar.material_override = _make_material(Color(0.12, 0.12, 0.14), 0.5)
	add_child(handlebar)


func _build_probes() -> void:
	var probe_positions: Array[Vector3] = [
		Vector3(-0.32, -0.26, -0.95),
		Vector3(0.32, -0.26, -0.95),
		Vector3(-0.32, -0.26, 0.95),
		Vector3(0.32, -0.26, 0.95),
	]

	for probe_position: Vector3 in probe_positions:
		var probe: BUOYANCY_PROBE_SCRIPT = BUOYANCY_PROBE_SCRIPT.new()
		probe.name = "BuoyancyProbe"
		probe.position = probe_position
		probe.buoyancy_force = 1500.0
		probe.max_submersion_depth = 0.8
		probe.linear_drag = 25.0
		probe.angular_drag = 35.0
		probe.normal_influence = 0.2
		add_child(probe)
		_probes.append(probe)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
