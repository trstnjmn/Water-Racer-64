class_name JetSki
extends RigidBody3D
## Playable jet-ski prototype with water and air dynamics.
##
## A rigid hull with four buoyancy probes, thrust/reverse, speed-sensitive
## steering with roll lean, lateral water grip, jumps, air jumps, 3D air
## attitude control, boost flight, landing submerge/rebound and self-righting
## when capsized in the water. The hull collides with the ball and the arena.
##
## Controls: W/Up or RT throttle, S/Down or LT brake/reverse, A/D, arrows or
## left stick steer, Space or A jump / air jump / flip, Shift or RB boost, Y
## camera. LB (or Ctrl) is the free-roll / handbrake action: in the air it rolls
## with the left stick, on water it reduces grip and tightens the turn. X/B (or
## Q/E) roll left/right, Z/V (or D-pad left/right) yaw left/right. Left stick Y
## leans the hull forward/back. Bindings live in project.godot.
##
## Set [member is_player_controlled] to false to let an AI controller write into
## [member controls] directly. The hull then skips the input map but otherwise
## runs the exact same physics.

signal boost_changed(percent: float)

const BUOYANCY_PROBE_SCRIPT: GDScript = preload("res://src/water/buoyancy_probe.gd")
const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")
const HULL_SIZE: Vector3 = Vector3(0.95, 0.5, 2.5)
## Visual hull sections from bow (negative z) to stern: x = z position,
## y = half width, z = deck height, w = keel height.
const HULL_SECTIONS: Array[Vector4] = [
	Vector4(-1.32, 0.09, 0.08, -0.04),
	Vector4(-1.16, 0.30, 0.18, -0.17),
	Vector4(-0.88, 0.44, 0.26, -0.27),
	Vector4(-0.44, 0.51, 0.30, -0.31),
	Vector4(0.10, 0.52, 0.31, -0.32),
	Vector4(0.62, 0.50, 0.29, -0.29),
	Vector4(1.08, 0.44, 0.25, -0.22),
	Vector4(1.34, 0.36, 0.19, -0.15),
]
const HULL_HALF_HEIGHT: float = 0.25
const AIR_ROLL_LEFT_ACTION: StringName = &"air_roll_left"
const AIR_ROLL_RIGHT_ACTION: StringName = &"air_roll_right"
const AIR_PITCH_DOWN_ACTION: StringName = &"air_pitch_down"
const AIR_PITCH_UP_ACTION: StringName = &"air_pitch_up"
const POWERSLIDE_ACTION: StringName = &"roll_air"
const YAW_LEFT_ACTION: StringName = &"yaw_left"
const YAW_RIGHT_ACTION: StringName = &"yaw_right"
const GAMEPAD_AXIS_DEADZONE: float = 0.15

@export var hull_mass: float = 180.0
@export var hull_color: Color = Color(0.92, 0.32, 0.08)
@export var is_player_controlled: bool = true
@export var thrust_force: float = 3600.0
@export var reverse_thrust_force: float = 1500.0
@export var boost_force: float = 3400.0
@export var water_drag: float = 120.0
@export var lateral_grip: float = 1100.0
@export var max_yaw_rate: float = 1.7
@export var yaw_stiffness: float = 260.0
@export var max_yaw_torque: float = 1100.0
## While the hull actually moves astern, left/right steering is inverted so it
## behaves like a vehicle in reverse. Speeds below this threshold keep normal
## steering to avoid a sudden flip around zero.
@export var reverse_steer_speed_threshold: float = 0.5
@export var max_roll_angle: float = 0.4
@export var roll_stiffness: float = 480.0
@export var roll_damping: float = 120.0
@export var max_roll_torque: float = 900.0
@export var powerslide_grip_scale: float = 0.35
@export var powerslide_yaw_boost: float = 1.35
## Wave Race style weight shift: leaning forward/back pitches the hull.
@export var water_pitch_rate: float = 1.1
@export var water_pitch_stiffness: float = 220.0
@export var max_water_pitch_torque: float = 420.0
@export var jump_speed: float = 6.5
@export var jump_cooldown_sec: float = 0.6
@export var boost_capacity_sec: float = 3.0
## Tank level restored by a kickoff reset (Rocket League style partial start).
@export_range(0.0, 100.0, 1.0) var kickoff_boost_percent: float = 33.0

@export_group("Wake")
## Whether the moving hull leaves a wake on the shared wave field.
@export var wake_enabled: bool = true
## Minimum speed before a wake impulse is spawned.
@export var wake_min_speed: float = 4.0
## Base height of a wake crest.
@export var wake_amplitude: float = 0.15
## Radius the wake ring can travel within.
@export var wake_radius: float = 9.0
## Wavelength of the wake crests.
@export var wake_wavelength: float = 4.6
## Expansion speed of the wake ring.
@export var wake_speed: float = 4.2
## How long a wake crest lives before it fades out.
@export var wake_lifetime_sec: float = 1.7
## How long the white foam trail behind the hull stays visible.
@export var wake_trail_sec: float = 1.5
## World width of the foam trail right behind the hull.
@export var wake_trail_width: float = 0.55

@export_group("Air")
@export var air_jump_impulse: float = 5.8
@export var air_jump_forward_impulse: float = 1.2
@export var air_jump_max_charges: int = 2
@export var air_jump_recharge_sec: float = 0.5
@export var air_jump_cooldown_sec: float = 0.15
@export var crest_height_threshold: float = 0.12
@export var air_pitch_torque: float = 380.0
@export var air_yaw_torque: float = 320.0
## Roll is much faster than pitch/yaw, like Rocket League (≈5.5 rad/s cap).
@export var air_roll_torque: float = 825.0
@export var air_angular_damping: float = 150.0
@export var boost_air_lift_factor: float = 0.8

@export_group("Flip")
@export var flip_window: float = 1.3
@export var flip_duration: float = 0.72
@export var flip_input_threshold: float = 0.25
@export var flip_impulse: float = 3.5
@export var flip_up_fraction: float = 0.35
@export var flip_stiffness: float = 1200.0
@export var flip_max_torque: float = 5000.0
@export var flip_angle_gain: float = 6.0
@export var flip_completion_ratio: float = 1.0
@export var flip_level_stiffness: float = 2500.0
@export var flip_level_damping: float = 500.0
@export var flip_level_threshold: float = 0.05
@export var flip_level_rate_threshold: float = 0.6

@export_group("Landing")
@export var hard_landing_speed: float = 5.0
@export var landing_min_airborne_sec: float = 0.15
@export var landing_submerge_factor: float = 0.25
@export var landing_rebound_factor: float = 0.35
@export var landing_rebound_delay: float = 0.18
@export var landing_vertical_damping: float = 400.0
@export var landing_spin_damp: float = 0.75

@export_group("Self-Righting")
@export var self_right_threshold: float = 0.35
@export var self_right_delay: float = 0.18
@export var self_right_stiffness: float = 340.0
@export var self_right_damping: float = 160.0
@export var self_right_max_torque: float = 700.0
@export var self_right_min_water_contact: float = 0.08
@export var capsized_up_threshold: float = -0.2
@export var self_right_kick_impulse: float = 40.0

## Simulation time used for water sampling. Sandbox/game code can drive it via
## [method set_simulation_time]; otherwise the ski advances its own clock.
var simulation_time: float = 0.0

## Commands consumed by [method _physics_process]. The player path fills this
## from the input map; AI controllers write into it directly.
var controls: JetSkiControls = JetSkiControls.new()

var _boost_charge: float = 0.0
var _wake_timer: float = 0.0
var _wake_sample_timer: float = 0.0
var _boost_visual_time: float = 0.0
var _jump_cooldown: float = 0.0
var _air_jump_charges: int = 0
var _air_jump_cooldown: float = 0.0
var _flip_window_timer: float = 0.0
var _flip_active: bool = false
var _flip_timer: float = 0.0
var _flip_axis: Vector3 = Vector3.ZERO
var _flip_accumulated_angle: float = 0.0
var _flip_leveling: bool = false
var _flip_target_basis: Basis = Basis.IDENTITY
var _airborne_time: float = 0.0
var _water_recharge_timer: float = 0.0
var _takeoff_crest_bonus: bool = false
var _takeoff_crest_window: float = 0.0
var _self_right_timer: float = 0.0
var _was_in_water: bool = false
var _landing_rebound_timer: float = 0.0
var _landing_rebound_strength: float = 0.0
var _controls_enabled: bool = true
var _jump_was_pressed: bool = false
var _external_time: bool = false
var _wave_manager: Node
var _probes: Array[Node3D] = []
var _boost_flame: MeshInstance3D
var _boost_core: MeshInstance3D
var _boost_glow: OmniLight3D
var _trail_mesh: ImmediateMesh
var _trail_points: Array[Vector3] = []
var _trail_ages: PackedFloat32Array = PackedFloat32Array()
var _trail_strength: PackedFloat32Array = PackedFloat32Array()
var _trail_speed: PackedFloat32Array = PackedFloat32Array()
var _spray: CPUParticles3D


func _ready() -> void:
	mass = hull_mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.3, 0.0)
	linear_damp = 0.05
	angular_damp = 0.1
	can_sleep = false
	continuous_cd = true
	collision_layer = 1
	collision_mask = 1
	_boost_charge = _get_kickoff_boost_charge()
	_wave_manager = get_node_or_null("/root/WaveManager")

	_ensure_input_actions()
	_build_collision_shape()
	_build_visuals()
	_build_probes()
	_build_boost_effects()
	_build_wake_trail()
	_build_rooster_tail()


## Keeps the jet-ski and its probes on the same clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_sync_probe_time()


## Locks or unlocks player input. While locked, throttle, steering, jump, flips
## and boost are ignored, but buoyancy and self-righting stay active so the hull
## still settles on the water and the kickoff pose looks natural.
func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		linear_velocity = Vector3(0.0, linear_velocity.y, 0.0)
		angular_velocity = Vector3.ZERO


## Water contact in the 0-1 range (0 = fully airborne), for AI awareness.
func get_water_contact() -> float:
	return _get_water_contact()


## True when the hull is upside down and touching the water.
func is_capsized() -> bool:
	return _is_capsized_in_water(_get_water_contact())


## Returns the hull to a clean kickoff pose and clears every transient state.
func reset_state(target_position: Vector3, yaw_radians: float = 0.0) -> void:
	global_position = target_position
	global_rotation = Vector3(0.0, yaw_radians, 0.0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
	controls.reset()
	_jump_was_pressed = false

	_boost_charge = _get_kickoff_boost_charge()
	_jump_cooldown = 0.0
	_air_jump_charges = 0
	_air_jump_cooldown = 0.0
	_flip_window_timer = 0.0
	_flip_active = false
	_flip_timer = 0.0
	_flip_axis = Vector3.ZERO
	_flip_accumulated_angle = 0.0
	_flip_leveling = false
	_flip_target_basis = Basis.IDENTITY
	_airborne_time = 0.0
	_water_recharge_timer = 0.0
	_takeoff_crest_bonus = false
	_takeoff_crest_window = 0.0
	_self_right_timer = 0.0
	_was_in_water = false
	_landing_rebound_timer = 0.0
	_landing_rebound_strength = 0.0
	_wake_timer = 0.0
	_wake_sample_timer = 0.0
	_boost_visual_time = 0.0
	_trail_points.clear()
	_trail_ages.clear()
	_trail_strength.clear()
	_trail_speed.clear()
	_rebuild_wake_trail()
	if _spray != null:
		_spray.emitting = false
	_set_boost_visuals(false)
	reset_physics_interpolation()


## Current boost tank level as a percentage (0-100).
func get_boost_percent() -> float:
	var capacity: float = maxf(boost_capacity_sec, 0.001)
	return clampf(_boost_charge / capacity * 100.0, 0.0, 100.0)


## Adds boost in percent of a full tank on top of the current charge and clamps
## to 100. Pads therefore top the tank up instead of replacing its value.
func add_boost_percent(amount: float) -> void:
	if amount <= 0.0:
		return
	var before: float = get_boost_percent()
	_boost_charge = minf(
		_boost_charge + boost_capacity_sec * amount * 0.01,
		boost_capacity_sec
	)
	if not is_equal_approx(get_boost_percent(), before):
		boost_changed.emit(get_boost_percent())


func _get_kickoff_boost_charge() -> float:
	return boost_capacity_sec * clampf(kickoff_boost_percent, 0.0, 100.0) * 0.01


func _physics_process(delta: float) -> void:
	if _external_time:
		_sync_probe_time()
	else:
		simulation_time += delta
		_sync_probe_time()

	if is_player_controlled:
		_gather_player_controls()
	var jump_pressed: bool = controls.jump and not _jump_was_pressed
	_jump_was_pressed = controls.jump

	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	_air_jump_cooldown = maxf(_air_jump_cooldown - delta, 0.0)
	_takeoff_crest_window = maxf(_takeoff_crest_window - delta, 0.0)
	_flip_window_timer = maxf(_flip_window_timer - delta, 0.0)

	var local_up: Vector3 = global_transform.basis.y.normalized()
	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	var local_right: Vector3 = global_transform.basis.x.normalized()
	var forward_speed: float = linear_velocity.dot(local_forward)
	var water_contact: float = _get_water_contact()
	var in_water: bool = water_contact > 0.02
	_update_water_state(delta, in_water)

	var boost_active: bool = _controls_enabled and controls.boost and _boost_charge > 0.0
	if boost_active:
		_boost_charge = maxf(_boost_charge - delta, 0.0)

	if in_water:
		if controls.throttle > 0.0:
			apply_central_force(local_forward * thrust_force * controls.throttle * water_contact)
		if controls.brake > 0.0:
			apply_central_force(-local_forward * reverse_thrust_force * controls.brake * water_contact)

		_apply_lateral_grip(local_right, water_contact, controls.handbrake)
		apply_central_force(-linear_velocity * water_drag * water_contact)
		if _controls_enabled:
			_apply_steering(local_up, local_forward, forward_speed, water_contact, controls.handbrake)
			_apply_water_pitch_lean(local_right, forward_speed, water_contact)
		_apply_self_righting(delta, local_up, local_forward, local_right, water_contact)
	else:
		_self_right_timer = 0.0
		if _flip_active:
			_update_flip(delta)
		elif _controls_enabled:
			_apply_air_control(local_up, local_forward, local_right)

	if boost_active:
		_apply_boost_force(local_forward, water_contact, in_water)

	if _controls_enabled:
		_handle_jump_input(in_water, water_contact, jump_pressed)
	_update_landing_rebound(delta, in_water)

	# Keep the hull in its kickoff spot while controls are locked: no forward,
	# sideways or spin drift, but vertical bobbing on the waves still works.
	if not _controls_enabled:
		linear_velocity = Vector3(0.0, linear_velocity.y, 0.0)
		angular_velocity = Vector3.ZERO

	_update_boost_effects(delta, boost_active)
	_update_wake(delta, local_forward, forward_speed, water_contact)
	_update_rooster_tail(forward_speed, water_contact, boost_active)

	_was_in_water = in_water


## Fills [member controls] from the input map. Only called while this ski is
## player-controlled; AI controllers bypass this and write the fields directly.
func _gather_player_controls() -> void:
	controls.throttle = Input.get_action_strength("throttle")
	controls.brake = Input.get_action_strength("brake_reverse")
	controls.steer = clampf(
		Input.get_action_strength("steer_right")
		- Input.get_action_strength("steer_left"),
		-1.0,
		1.0
	)
	controls.yaw = clampf(
		Input.get_action_strength(YAW_RIGHT_ACTION)
		- Input.get_action_strength(YAW_LEFT_ACTION),
		-1.0,
		1.0
	)
	controls.lean = clampf(
		Input.get_action_strength(AIR_PITCH_DOWN_ACTION)
		- Input.get_action_strength(AIR_PITCH_UP_ACTION)
		- _get_gamepad_axis(JOY_AXIS_LEFT_Y),
		-1.0,
		1.0
	)
	controls.boost = Input.is_action_pressed("boost")
	controls.jump = Input.is_action_pressed("jump")
	controls.handbrake = Input.get_action_strength(POWERSLIDE_ACTION)

	var air_steer: float = clampf(controls.steer + controls.yaw, -1.0, 1.0)
	var roll_buttons: float = (
		Input.get_action_strength(AIR_ROLL_RIGHT_ACTION)
		- Input.get_action_strength(AIR_ROLL_LEFT_ACTION)
	)
	controls.air_roll = clampf(
		roll_buttons + air_steer * controls.handbrake,
		-1.0,
		1.0
	)
	controls.air_yaw = air_steer * (1.0 - controls.handbrake)


func _update_water_state(delta: float, in_water: bool) -> void:
	if _was_in_water and not in_water:
		_airborne_time = 0.0
		_flip_window_timer = flip_window
		var crest: bool = (
			_takeoff_crest_bonus and _takeoff_crest_window > 0.0
		) or _is_on_wave_crest()
		_air_jump_charges = mini(1 + (1 if crest else 0), air_jump_max_charges)
		_takeoff_crest_bonus = false
		_takeoff_crest_window = 0.0
	elif not _was_in_water and in_water:
		_handle_hard_landing()
		_airborne_time = 0.0
		_flip_active = false
		_flip_timer = 0.0
		_flip_axis = Vector3.ZERO
		_flip_accumulated_angle = 0.0
		_flip_leveling = false
		_flip_window_timer = 0.0
		_takeoff_crest_bonus = false
		_takeoff_crest_window = 0.0
	elif not in_water:
		_airborne_time += delta

	if in_water:
		_water_recharge_timer += delta
		if _water_recharge_timer >= air_jump_recharge_sec:
			_air_jump_charges = maxi(_air_jump_charges, 1)
	else:
		_water_recharge_timer = 0.0


func _handle_jump_input(in_water: bool, water_contact: float, jump_pressed: bool) -> void:
	if not jump_pressed:
		return
	if _flip_active:
		return

	# Gamepad A is bound to the jump action. Keyboard A stays on steer_left and
	# must never be treated as jump input. When capsized in the water, jump
	# starts the self-righting instead of launching the hull.
	if _is_capsized_in_water(water_contact):
		_trigger_self_righting()
		return

	if in_water:
		if _jump_cooldown > 0.0 or water_contact <= 0.15:
			return
		apply_central_impulse(Vector3.UP * jump_speed * mass)
		_jump_cooldown = jump_cooldown_sec
		_takeoff_crest_bonus = _is_on_wave_crest()
		_takeoff_crest_window = 0.4
		return

	# Rocket-League style flip: a second jump within the window plus a directional
	# stick/steer input flips the hull. Neutral input falls through to the air jump.
	if _flip_window_timer > 0.0:
		var flip_direction: Vector2 = _get_flip_direction()
		if flip_direction.length() >= flip_input_threshold:
			_start_flip(flip_direction)
			return

	if _air_jump_charges <= 0 or _air_jump_cooldown > 0.0:
		return

	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	apply_central_impulse(Vector3.UP * air_jump_impulse * mass)
	apply_central_impulse(local_forward * air_jump_forward_impulse * mass)
	_air_jump_charges -= 1
	_air_jump_cooldown = air_jump_cooldown_sec


func _get_flip_direction() -> Vector2:
	var forward_input: float = clampf(controls.lean, -1.0, 1.0)
	var lateral_input: float = clampf(controls.steer, -1.0, 1.0)
	return Vector2(lateral_input, forward_input)


func _start_flip(direction: Vector2) -> void:
	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	var local_right: Vector3 = global_transform.basis.x.normalized()
	var forward: float = direction.y
	var lateral: float = direction.x

	# Forward flips rotate around -right, back flips around +right, side flips
	# around the hull's longitudinal axis. Diagonals combine both axes.
	_flip_axis = (-local_right * forward + local_forward * lateral).normalized()
	var impulse_direction: Vector3 = (
		local_forward * forward
		+ local_right * lateral
		+ Vector3.UP * flip_up_fraction
	).normalized()
	apply_central_impulse(impulse_direction * flip_impulse * mass)

	# Landing attitude: same heading as at takeoff, but level (up = world up and
	# the nose horizontal), so the hull does not end the flip nose-down.
	var level_forward: Vector3 = -global_transform.basis.z
	level_forward.y = 0.0
	if level_forward.length_squared() < 0.0001:
		level_forward = Vector3.FORWARD
	level_forward = level_forward.normalized()
	var level_right: Vector3 = level_forward.cross(Vector3.UP).normalized()
	_flip_target_basis = Basis(level_right, Vector3.UP, -level_forward)

	_flip_active = true
	_flip_timer = 0.0
	_flip_accumulated_angle = 0.0
	_flip_leveling = false
	_flip_window_timer = 0.0
	_air_jump_charges = maxi(_air_jump_charges - 1, 0)
	_air_jump_cooldown = air_jump_cooldown_sec


func _update_flip(delta: float) -> void:
	_flip_timer += delta
	if _flip_timer > flip_duration + 1.0:
		_flip_active = false
		_flip_axis = Vector3.ZERO
		return

	if _flip_leveling:
		var target_quat: Quaternion = Quaternion(_flip_target_basis)
		var current_quat: Quaternion = Quaternion(global_transform.basis)
		var error_quat: Quaternion = target_quat * current_quat.inverse()
		var angle: float = error_quat.get_angle()
		var error_axis: Vector3 = error_quat.get_axis()
		if angle > PI:
			angle = TAU - angle
			error_axis = -error_axis
		if angle < flip_level_threshold and angular_velocity.length() < flip_level_rate_threshold:
			_flip_active = false
			_flip_axis = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			return

		var level_torque: Vector3 = (
			error_axis * (angle * flip_level_stiffness)
			- angular_velocity * flip_level_damping
		)
		apply_torque(level_torque)
		return

	var current_rate: float = angular_velocity.dot(_flip_axis)
	var angle_error: float = TAU - _flip_accumulated_angle
	var max_rate: float = TAU / maxf(flip_duration, 0.05)
	var desired_rate: float = clampf(angle_error * flip_angle_gain, -max_rate, max_rate)
	var torque: float = clampf(
		(desired_rate - current_rate) * flip_stiffness,
		-flip_max_torque,
		flip_max_torque
	)
	apply_torque(_flip_axis * torque)
	var off_axis_rate: Vector3 = angular_velocity - _flip_axis * current_rate
	apply_torque(-off_axis_rate * flip_level_damping)
	_flip_accumulated_angle += current_rate * delta

	if _flip_accumulated_angle >= TAU * flip_completion_ratio:
		_flip_leveling = true


func _is_capsized_in_water(water_contact: float) -> bool:
	if water_contact < self_right_min_water_contact:
		return false
	return global_transform.basis.y.y < capsized_up_threshold


func _trigger_self_righting() -> void:
	_self_right_timer = maxf(_self_right_timer, self_right_delay)
	var local_up: Vector3 = global_transform.basis.y.normalized()
	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	var local_right: Vector3 = global_transform.basis.x.normalized()
	var rotation_axis: Vector3 = _get_self_right_axis(local_up, local_forward, local_right)
	if rotation_axis != Vector3.ZERO:
		apply_torque_impulse(rotation_axis * self_right_kick_impulse)


## Wave Race style weight shift on water only: a soft pitch target that keeps
## the hull free to slide and follow the waves.
func _apply_water_pitch_lean(local_right: Vector3, forward_speed: float, water_contact: float) -> void:
	var lean_input: float = clampf(controls.lean, -1.0, 1.0)
	if is_zero_approx(lean_input) or water_contact <= 0.0:
		return

	var speed_authority: float = 0.35 + 0.65 * clampf(absf(forward_speed) / 5.0, 0.0, 1.0)
	var target_rate: float = -lean_input * water_pitch_rate * speed_authority
	var current_rate: float = angular_velocity.dot(local_right)
	var error: float = target_rate - current_rate
	var torque: float = clampf(
		error * water_pitch_stiffness,
		-max_water_pitch_torque,
		max_water_pitch_torque
	)
	apply_torque(local_right * torque * water_contact)


func _apply_air_control(local_up: Vector3, local_forward: Vector3, local_right: Vector3) -> void:
	var pitch_input: float = clampf(controls.lean, -1.0, 1.0)
	var yaw_input: float = clampf(controls.air_yaw, -1.0, 1.0)
	var roll_input: float = clampf(controls.air_roll, -1.0, 1.0)

	apply_torque(local_right * -pitch_input * air_pitch_torque)
	apply_torque(local_up * -yaw_input * air_yaw_torque)
	apply_torque(local_forward * roll_input * air_roll_torque)
	apply_torque(-angular_velocity * air_angular_damping)


func _apply_boost_force(local_forward: Vector3, water_contact: float, in_water: bool) -> void:
	var thrust_scale: float = 1.0
	if in_water:
		thrust_scale = clampf(0.4 + 0.6 * water_contact, 0.0, 1.0)

	apply_central_force(local_forward * boost_force * thrust_scale)

	var upward: float = maxf(local_forward.y, 0.0)
	if upward > 0.0:
		apply_central_force(Vector3.UP * boost_force * boost_air_lift_factor * upward * thrust_scale)


func _handle_hard_landing() -> void:
	if _airborne_time < landing_min_airborne_sec:
		return

	var impact: float = maxf(-linear_velocity.y, 0.0)
	if impact < hard_landing_speed:
		return

	apply_central_impulse(Vector3.DOWN * impact * landing_submerge_factor * mass)
	angular_velocity *= landing_spin_damp
	_landing_rebound_timer = landing_rebound_delay
	_landing_rebound_strength = impact * landing_rebound_factor


func _update_landing_rebound(delta: float, in_water: bool) -> void:
	if _landing_rebound_timer <= 0.0:
		return

	if in_water:
		apply_central_force(Vector3.UP * maxf(-linear_velocity.y, 0.0) * landing_vertical_damping)

	_landing_rebound_timer = maxf(_landing_rebound_timer - delta, 0.0)
	if _landing_rebound_timer <= 0.0:
		apply_central_impulse(Vector3.UP * _landing_rebound_strength * mass)
		_landing_rebound_strength = 0.0


func _apply_self_righting(
	delta: float,
	local_up: Vector3,
	local_forward: Vector3,
	local_right: Vector3,
	water_contact: float
) -> void:
	var up_dot: float = local_up.dot(Vector3.UP)
	if water_contact < self_right_min_water_contact or up_dot >= self_right_threshold:
		_self_right_timer = 0.0
		return

	_self_right_timer += delta
	if _self_right_timer < self_right_delay:
		return

	var rotation_axis: Vector3 = _get_self_right_axis(local_up, local_forward, local_right)
	if rotation_axis == Vector3.ZERO:
		return

	var angle: float = acos(clampf(up_dot, -1.0, 1.0))
	var current_rate: float = angular_velocity.dot(rotation_axis)
	var torque: float = angle * self_right_stiffness - current_rate * self_right_damping
	torque = clampf(torque, -self_right_max_torque, self_right_max_torque)
	apply_torque(rotation_axis * torque)


func _get_self_right_axis(local_up: Vector3, local_forward: Vector3, local_right: Vector3) -> Vector3:
	var rotation_axis: Vector3 = local_up.cross(Vector3.UP)
	if rotation_axis.length() > 0.05:
		return rotation_axis.normalized()

	# Almost exactly upside down: any horizontal axis works. Prefer rolling
	# around the hull's longitudinal axis, then fall back to its lateral axis.
	rotation_axis = local_forward - Vector3.UP * local_forward.dot(Vector3.UP)
	if rotation_axis.length_squared() < 0.01:
		rotation_axis = local_right - Vector3.UP * local_right.dot(Vector3.UP)
	if rotation_axis.length_squared() < 0.01:
		return Vector3.ZERO
	return rotation_axis.normalized()


func _is_on_wave_crest() -> bool:
	var origin: Vector3 = global_position
	var center_height: float = _sample_water_height(origin, simulation_time)
	var sample_radius: float = 2.0
	var offsets: Array[Vector3] = [
		Vector3(sample_radius, 0.0, 0.0),
		Vector3(-sample_radius, 0.0, 0.0),
		Vector3(0.0, 0.0, sample_radius),
		Vector3(0.0, 0.0, -sample_radius),
	]
	var surrounding_height: float = 0.0
	for offset: Vector3 in offsets:
		surrounding_height += _sample_water_height(origin + offset, simulation_time)
	surrounding_height /= float(offsets.size())
	return center_height - surrounding_height > crest_height_threshold


func _ensure_gamepad_button_fallback(action: StringName, fallback_button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			return

	var new_event: InputEventJoypadButton = InputEventJoypadButton.new()
	new_event.button_index = fallback_button
	InputMap.action_add_event(action, new_event)


func _get_gamepad_axis(axis: JoyAxis) -> float:
	var joypads: Array[int] = Input.get_connected_joypads()
	if joypads.is_empty():
		return 0.0

	var raw: float = Input.get_joy_axis(joypads[0], axis)
	if absf(raw) < GAMEPAD_AXIS_DEADZONE:
		return 0.0

	var scaled: float = (absf(raw) - GAMEPAD_AXIS_DEADZONE) / (1.0 - GAMEPAD_AXIS_DEADZONE)
	return signf(raw) * scaled


func _ensure_input_actions() -> void:
	_ensure_key_action(AIR_ROLL_LEFT_ACTION, KEY_Q)
	_ensure_key_action(AIR_ROLL_RIGHT_ACTION, KEY_E)
	_ensure_key_action(AIR_PITCH_DOWN_ACTION, KEY_W)
	_ensure_key_action(AIR_PITCH_UP_ACTION, KEY_S)
	_ensure_key_action(POWERSLIDE_ACTION, KEY_CTRL)
	_ensure_key_action(YAW_LEFT_ACTION, KEY_Z)
	_ensure_key_action(YAW_RIGHT_ACTION, KEY_V)
	_ensure_gamepad_button_fallback("jump", JOY_BUTTON_A)
	_ensure_gamepad_button_fallback("boost", JOY_BUTTON_B)
	_ensure_joypad_button(AIR_ROLL_LEFT_ACTION, JOY_BUTTON_X)
	_ensure_joypad_button(AIR_ROLL_RIGHT_ACTION, JOY_BUTTON_B)
	_ensure_joypad_button(POWERSLIDE_ACTION, JOY_BUTTON_LEFT_SHOULDER)
	_ensure_joypad_button(YAW_LEFT_ACTION, JOY_BUTTON_DPAD_LEFT)
	_ensure_joypad_button(YAW_RIGHT_ACTION, JOY_BUTTON_DPAD_RIGHT)
	_ensure_joypad_axis("throttle", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_ensure_joypad_axis("brake_reverse", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_ensure_joypad_axis("steer_left", JOY_AXIS_LEFT_X, -1.0)
	_ensure_joypad_axis("steer_right", JOY_AXIS_LEFT_X, 1.0)


func _ensure_joypad_button(action: StringName, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			var joy_button: InputEventJoypadButton = event as InputEventJoypadButton
			if joy_button.button_index == button:
				return

	var new_event: InputEventJoypadButton = InputEventJoypadButton.new()
	new_event.button_index = button
	InputMap.action_add_event(action, new_event)


func _ensure_joypad_axis(action: StringName, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion:
			var joy_motion: InputEventJoypadMotion = event as InputEventJoypadMotion
			if joy_motion.axis == axis and is_equal_approx(joy_motion.axis_value, axis_value):
				return

	var new_event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	new_event.axis = axis
	new_event.axis_value = axis_value
	InputMap.action_add_event(action, new_event)


func _ensure_key_action(action: StringName, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)


func _apply_lateral_grip(local_right: Vector3, water_contact: float, powerslide_input: float) -> void:
	var lateral_speed: float = linear_velocity.dot(local_right)
	var grip: float = lateral_grip * lerpf(1.0, powerslide_grip_scale, powerslide_input)
	apply_central_force(-local_right * lateral_speed * grip * water_contact)


func _apply_steering(
	local_up: Vector3,
	local_forward: Vector3,
	forward_speed: float,
	water_contact: float,
	powerslide_input: float
) -> void:
	var steer_input: float = clampf(controls.steer + controls.yaw, -1.0, 1.0)
	if forward_speed < -reverse_steer_speed_threshold:
		steer_input = -steer_input
	var speed_steer_factor: float = clampf(absf(forward_speed) / 5.0, 0.0, 1.0)
	var steer_authority: float = (0.45 + 0.55 * speed_steer_factor) * lerpf(1.0, powerslide_yaw_boost, powerslide_input)
	var lean_authority: float = minf(steer_authority, 1.0)
	var target_yaw_rate: float = -steer_input * max_yaw_rate * steer_authority
	var current_yaw_rate: float = angular_velocity.dot(local_up)
	var yaw_error: float = target_yaw_rate - current_yaw_rate
	var yaw_torque: float = clampf(yaw_error * yaw_stiffness, -max_yaw_torque, max_yaw_torque)

	apply_torque(local_up * yaw_torque * water_contact)
	_apply_roll_lean(local_up, local_forward, steer_input, lean_authority, water_contact)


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
	if MODEL_LOADER.attach(self, "jetski.glb", HULL_SIZE.z + 0.4, -HULL_HALF_HEIGHT) != null:
		return
	_build_hull()
	_build_deck_details()
	_build_rider()


## Chunky toy-like PWC body: a smooth lofter over rounded superellipse sections.
## The paint job follows the JetSki League look - white deck, team-coloured
## flanks with a white pin stripe, darker keel.
func _build_hull() -> void:
	const RING_SEGMENTS: int = 12
	var section_count: int = HULL_SECTIONS.size()
	var sections: Array[PackedVector3Array] = []
	var mids: PackedFloat32Array = PackedFloat32Array()
	for section: Vector4 in HULL_SECTIONS:
		sections.append(_hull_ring(section, RING_SEGMENTS))
		mids.append((section.z + section.w) * 0.5)

	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(section_count * RING_SEGMENTS)
	normals.fill(Vector3.ZERO)

	for s_index: int in range(section_count - 1):
		for edge: int in range(RING_SEGMENTS):
			var next_edge: int = (edge + 1) % RING_SEGMENTS
			var a: Vector3 = sections[s_index][edge]
			var b: Vector3 = sections[s_index][next_edge]
			var c: Vector3 = sections[s_index + 1][next_edge]
			var d: Vector3 = sections[s_index + 1][edge]
			var center: Vector3 = (a + b + c + d) * 0.25
			var quad_normal: Vector3 = (b - a).cross(d - a)
			if quad_normal.dot(center - Vector3(0.0, mids[s_index], center.z)) < 0.0:
				quad_normal = -quad_normal
			normals[s_index * RING_SEGMENTS + edge] += quad_normal
			normals[s_index * RING_SEGMENTS + next_edge] += quad_normal
			normals[(s_index + 1) * RING_SEGMENTS + next_edge] += quad_normal
			normals[(s_index + 1) * RING_SEGMENTS + edge] += quad_normal

	for index: int in range(normals.size()):
		var normal: Vector3 = normals[index]
		normals[index] = normal.normalized() if normal.length_squared() > 0.000001 else Vector3.UP

	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s_index: int in range(section_count - 1):
		for edge: int in range(RING_SEGMENTS):
			var next_edge: int = (edge + 1) % RING_SEGMENTS
			var a: Vector3 = sections[s_index][edge]
			var b: Vector3 = sections[s_index][next_edge]
			var c: Vector3 = sections[s_index + 1][next_edge]
			var d: Vector3 = sections[s_index + 1][edge]
			var color: Color = _hull_band_color(
				(a.y + b.y + c.y + d.y) * 0.25,
				HULL_SECTIONS[s_index],
				HULL_SECTIONS[s_index + 1]
			)
			var n_a: Vector3 = normals[s_index * RING_SEGMENTS + edge]
			var n_b: Vector3 = normals[s_index * RING_SEGMENTS + next_edge]
			var n_c: Vector3 = normals[(s_index + 1) * RING_SEGMENTS + next_edge]
			var n_d: Vector3 = normals[(s_index + 1) * RING_SEGMENTS + edge]
			_add_smooth_triangle(surface, a, b, c, n_a, n_b, n_c, color)
			_add_smooth_triangle(surface, a, c, d, n_a, n_c, n_d, color)

	var last: int = section_count - 1
	_add_hull_fan(
		surface,
		sections[last],
		Vector3.BACK,
		hull_color.darkened(0.35)
	)
	_add_hull_fan(surface, sections[0], Vector3.FORWARD, hull_color)

	var hull: MeshInstance3D = MeshInstance3D.new()
	hull.name = "Hull"
	hull.mesh = surface.commit()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.28
	material.metallic = 0.20
	hull.material_override = material
	add_child(hull)


## One rounded cross-section: a superellipse (exponent < 1) gives the toy-like
## boxy-but-round hull instead of a sharp low-poly prism.
func _hull_ring(section: Vector4, segments: int) -> PackedVector3Array:
	var half_width: float = section.y
	var top: float = section.z
	var bottom: float = section.w
	var mid: float = (top + bottom) * 0.5
	var half_height: float = (top - bottom) * 0.5
	var ring: PackedVector3Array = PackedVector3Array()
	ring.resize(segments)
	for index: int in range(segments):
		var angle: float = TAU * float(index) / float(segments)
		var cos_a: float = cos(angle)
		var sin_a: float = sin(angle)
		var x: float = half_width * signf(cos_a) * pow(absf(cos_a), 0.72)
		var y: float = mid + half_height * signf(sin_a) * pow(absf(sin_a), 0.72)
		ring[index] = Vector3(x, y, section.x)
	return ring


func _hull_band_color(y: float, front: Vector4, back: Vector4) -> Color:
	var bottom: float = (front.w + back.w) * 0.5
	var top: float = (front.z + back.z) * 0.5
	var t: float = clampf((y - bottom) / maxf(top - bottom, 0.001), 0.0, 1.0)
	if t > 0.74:
		return Color(0.88, 0.91, 0.96)
	if t > 0.60:
		return hull_color
	if t > 0.52:
		return Color(0.94, 0.96, 0.99)
	if t > 0.14:
		return hull_color
	return hull_color.darkened(0.42)


func _add_smooth_triangle(
	surface: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	n_a: Vector3,
	n_b: Vector3,
	n_c: Vector3,
	color: Color
) -> void:
	if (c - a).cross(b - a).dot(n_a + n_b + n_c) < 0.0:
		var swap_point: Vector3 = b
		b = c
		c = swap_point
		var swap_normal: Vector3 = n_b
		n_b = n_c
		n_c = swap_normal
	surface.set_color(color)
	surface.set_normal(n_a)
	surface.add_vertex(a)
	surface.set_color(color)
	surface.set_normal(n_b)
	surface.add_vertex(b)
	surface.set_color(color)
	surface.set_normal(n_c)
	surface.add_vertex(c)


func _add_hull_fan(
	surface: SurfaceTool,
	ring: PackedVector3Array,
	outward: Vector3,
	color: Color
) -> void:
	var center: Vector3 = Vector3.ZERO
	for point: Vector3 in ring:
		center += point
	center /= float(ring.size())
	for index: int in range(ring.size()):
		var next_index: int = (index + 1) % ring.size()
		var a: Vector3 = ring[index]
		var b: Vector3 = ring[next_index]
		var normal: Vector3 = outward
		if (b - center).cross(a - center).dot(outward) < 0.0:
			var swap: Vector3 = a
			a = b
			b = swap
		for point: Vector3 in [center, a, b]:
			surface.set_color(color)
			surface.set_normal(normal)
			surface.add_vertex(point)


## Rounded cockpit: white cowl, black saddle, yellow accent, chunky bars.
func _build_deck_details() -> void:
	var deck: StandardMaterial3D = _make_material(Color(0.86, 0.89, 0.94), 0.35)
	var dark: StandardMaterial3D = _make_material(Color(0.06, 0.07, 0.10), 0.55)
	var accent: StandardMaterial3D = _make_material(Color(1.0, 0.83, 0.05), 0.35)
	var metal: StandardMaterial3D = _make_material(Color(0.52, 0.57, 0.64), 0.30)

	_add_sphere("Cowl", Vector3(0.0, 0.28, -0.42), 1.0, deck, 12, 8, Vector3(0.40, 0.15, 0.56))
	_add_sphere("Seat", Vector3(0.0, 0.34, 0.48), 1.0, dark, 12, 8, Vector3(0.33, 0.15, 0.62))
	_add_sphere("SeatBack", Vector3(0.0, 0.35, 0.98), 1.0, dark, 10, 6, Vector3(0.27, 0.18, 0.16))
	_add_sphere("Accent", Vector3(0.0, 0.31, -0.04), 1.0, accent, 8, 5, Vector3(0.16, 0.05, 0.16))
	_add_sphere("RearStep", Vector3(0.0, 0.22, 1.18), 1.0, deck, 8, 5, Vector3(0.28, 0.05, 0.20))
	_add_limb("Column", Vector3(0.0, 0.24, -0.60), Vector3(0.0, 0.55, -0.62), 0.075, 0.055, metal)
	_add_limb("Handlebar", Vector3(-0.34, 0.57, -0.63), Vector3(0.34, 0.57, -0.63), 0.035, 0.035, dark)
	for side: int in [-1, 1]:
		_add_sphere(
			"Grip",
			Vector3(float(side) * 0.32, 0.57, -0.63),
			0.058,
			dark,
			7,
			5
		)

	var nozzle: MeshInstance3D = MeshInstance3D.new()
	nozzle.name = "JetNozzle"
	var nozzle_mesh: CylinderMesh = CylinderMesh.new()
	nozzle_mesh.top_radius = 0.08
	nozzle_mesh.bottom_radius = 0.10
	nozzle_mesh.height = 0.22
	nozzle_mesh.radial_segments = 10
	nozzle.mesh = nozzle_mesh
	nozzle.material_override = metal
	nozzle.position = Vector3(0.0, 0.04, 1.36)
	nozzle.rotation.x = PI * 0.5
	add_child(nozzle)


## Big-headed cartoon rider: red helmet with a brown visor and googly eyes,
## white jersey with team-coloured sleeves, black gloves and shorts, yellow zip.
func _build_rider() -> void:
	var jersey: StandardMaterial3D = _make_material(Color(0.95, 0.96, 0.99), 0.55)
	var shorts: StandardMaterial3D = _make_material(Color(0.09, 0.10, 0.13), 0.60)
	var team: StandardMaterial3D = _make_material(hull_color, 0.40)
	var team_dark: StandardMaterial3D = _make_material(hull_color.darkened(0.22), 0.45)
	var skin: StandardMaterial3D = _make_material(Color(0.94, 0.73, 0.57), 0.60)
	var glove: StandardMaterial3D = _make_material(Color(0.06, 0.07, 0.09), 0.50)
	var visor: StandardMaterial3D = _make_material(Color(0.27, 0.16, 0.10), 0.35)
	var eye: StandardMaterial3D = _make_material(Color(0.04, 0.04, 0.05), 0.40)
	var accent: StandardMaterial3D = _make_material(Color(1.0, 0.83, 0.05), 0.35)

	var hips: Vector3 = Vector3(0.0, 0.48, 0.42)
	var shoulders: Vector3 = Vector3(0.0, 0.92, 0.14)
	_add_limb("RiderTorso", hips, shoulders, 0.215, 0.18, jersey)
	_add_sphere("RiderHips", hips, 1.0, shorts, 10, 6, Vector3(0.24, 0.16, 0.24))
	_add_sphere("RiderZip", Vector3(0.0, 0.72, 0.015), 1.0, accent, 6, 4, Vector3(0.045, 0.10, 0.03))

	var head: Vector3 = Vector3(0.0, 1.13, 0.09)
	_add_sphere("RiderHelmet", head, 0.235, team, 14, 9)
	_add_sphere(
		"RiderHelmetRidge",
		head + Vector3(0.0, 0.15, 0.03),
		1.0,
		team_dark,
		9,
		5,
		Vector3(0.17, 0.06, 0.21)
	)
	_add_sphere(
		"RiderFace",
		head + Vector3(0.0, -0.02, -0.185),
		1.0,
		visor,
		9,
		6,
		Vector3(0.175, 0.125, 0.10)
	)
	for side: int in [-1, 1]:
		_add_sphere(
			"RiderEye",
			head + Vector3(float(side) * 0.075, -0.005, -0.285),
			1.0,
			eye,
			6,
			4,
			Vector3(0.032, 0.047, 0.024)
		)

	for side: int in [-1, 1]:
		var shoulder: Vector3 = shoulders + Vector3(float(side) * 0.18, 0.02, 0.0)
		var elbow: Vector3 = Vector3(float(side) * 0.30, 0.76, -0.16)
		var hand: Vector3 = Vector3(float(side) * 0.32, 0.60, -0.55)
		_add_sphere("RiderShoulder", shoulder, 0.115, team, 8, 6)
		_add_limb("RiderUpperArm", shoulder, elbow, 0.085, 0.07, team)
		_add_limb("RiderForearm", elbow, hand, 0.07, 0.058, skin)
		_add_sphere("RiderGlove", hand, 0.078, glove, 7, 5)

		var hip: Vector3 = hips + Vector3(float(side) * 0.13, -0.02, 0.0)
		var knee: Vector3 = Vector3(float(side) * 0.23, 0.38, 0.10)
		var foot: Vector3 = Vector3(float(side) * 0.22, 0.26, -0.14)
		_add_limb("RiderThigh", hip, knee, 0.11, 0.09, shorts)
		_add_limb("RiderShin", knee, foot, 0.09, 0.075, shorts)


func _add_limb(
	limb_name: String,
	from: Vector3,
	to: Vector3,
	radius_top: float,
	radius_bottom: float,
	material: StandardMaterial3D
) -> MeshInstance3D:
	var direction: Vector3 = to - from
	var length: float = direction.length()
	if length < 0.001:
		return null
	var dir: Vector3 = direction / length
	var helper: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	var right: Vector3 = dir.cross(helper).normalized()
	var forward: Vector3 = right.cross(dir).normalized()

	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.name = limb_name
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	visual.mesh = mesh
	visual.material_override = material
	visual.position = (from + to) * 0.5
	visual.basis = Basis(right, dir, forward)
	add_child(visual)
	return visual


func _add_sphere(
	sphere_name: String,
	position: Vector3,
	radius: float,
	material: StandardMaterial3D,
	segments: int,
	rings: int,
	scale: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.name = sphere_name
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	visual.scale = scale
	add_child(visual)
	return visual


func _build_probes() -> void:
	var probe_positions: Array[Vector3] = [
		Vector3(-0.45, -0.26, -1.0),
		Vector3(0.45, -0.26, -1.0),
		Vector3(-0.45, -0.26, 1.0),
		Vector3(0.45, -0.26, 1.0),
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


## Twin boost flames plus a light at the jet nozzle. Hidden until the tank is
## actually firing, then flickered in length and strength every physics frame.
func _build_boost_effects() -> void:
	var flame_material: StandardMaterial3D = StandardMaterial3D.new()
	flame_material.albedo_color = Color(0.35, 0.85, 1.0, 0.72)
	flame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	flame_material.emission_enabled = true
	flame_material.emission = Color(0.30, 0.78, 1.0)
	flame_material.emission_energy_multiplier = 2.6

	_boost_flame = MeshInstance3D.new()
	_boost_flame.name = "BoostFlame"
	var flame_mesh: CylinderMesh = CylinderMesh.new()
	flame_mesh.top_radius = 0.004
	flame_mesh.bottom_radius = 0.17
	flame_mesh.height = 0.95
	flame_mesh.radial_segments = 10
	flame_mesh.rings = 1
	_boost_flame.mesh = flame_mesh
	_boost_flame.material_override = flame_material
	_boost_flame.position = Vector3(0.0, 0.05, 1.86)
	_boost_flame.rotation.x = PI * 0.5
	_boost_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boost_flame)

	var core_material: StandardMaterial3D = StandardMaterial3D.new()
	core_material.albedo_color = Color(0.95, 0.99, 1.0, 0.85)
	core_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_material.emission_enabled = true
	core_material.emission = Color(0.85, 0.97, 1.0)
	core_material.emission_energy_multiplier = 3.2

	_boost_core = MeshInstance3D.new()
	_boost_core.name = "BoostCore"
	var core_mesh: CylinderMesh = CylinderMesh.new()
	core_mesh.top_radius = 0.004
	core_mesh.bottom_radius = 0.075
	core_mesh.height = 0.58
	core_mesh.radial_segments = 8
	core_mesh.rings = 1
	_boost_core.mesh = core_mesh
	_boost_core.material_override = core_material
	_boost_core.position = Vector3(0.0, 0.05, 1.67)
	_boost_core.rotation.x = PI * 0.5
	_boost_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boost_core)

	_boost_glow = OmniLight3D.new()
	_boost_glow.name = "BoostGlow"
	_boost_glow.position = Vector3(0.0, 0.18, 1.7)
	_boost_glow.light_color = Color(0.40, 0.85, 1.0)
	_boost_glow.light_energy = 0.0
	_boost_glow.omni_range = 5.5
	_boost_glow.shadow_enabled = false
	add_child(_boost_glow)

	_set_boost_visuals(false)


func _set_boost_visuals(active: bool) -> void:
	if _boost_flame != null:
		_boost_flame.visible = active
	if _boost_core != null:
		_boost_core.visible = active
	if _boost_glow != null:
		_boost_glow.visible = active
		_boost_glow.light_energy = 1.7 if active else 0.0


func _update_boost_effects(delta: float, active: bool) -> void:
	_set_boost_visuals(active)
	if not active:
		return
	_boost_visual_time += delta
	var flicker: float = 0.82 + 0.18 * sin(_boost_visual_time * 47.0)
	flicker += 0.06 * sin(_boost_visual_time * 91.0)
	var width: float = 0.92 + 0.14 * sin(_boost_visual_time * 33.0)
	_boost_flame.scale = Vector3(width, flicker, width)
	_boost_core.scale = Vector3(1.0, 0.85 + 0.25 * sin(_boost_visual_time * 61.0), 1.0)
	_boost_glow.light_energy = 1.9 * maxf(flicker, 0.4)


## Leaves a short-lived wake crest in the wave field and draws a white foam
## trail on the water while the hull planes fast enough.
func _update_wake(
	delta: float,
	forward: Vector3,
	forward_speed: float,
	water_contact: float
) -> void:
	var speed: float = absf(forward_speed)
	var planing: bool = water_contact > 0.15 and speed >= wake_min_speed
	_wake_sample_timer = maxf(_wake_sample_timer - delta, 0.0)

	if planing and _wake_sample_timer <= 0.0:
		_wake_sample_timer = 0.055
		var origin: Vector3 = global_position - forward * 1.15
		_trail_points.append(Vector3(origin.x, 0.0, origin.z))
		_trail_ages.append(0.0)
		_trail_strength.append(clampf((speed - wake_min_speed) / 10.0, 0.35, 1.0))
		_trail_speed.append(speed)
		while _trail_points.size() > 28:
			_trail_points.remove_at(0)
			_trail_ages.remove_at(0)
			_trail_strength.remove_at(0)
			_trail_speed.remove_at(0)

	for index: int in range(_trail_ages.size()):
		_trail_ages[index] += delta
	while _trail_ages.size() > 0 and _trail_ages[0] > wake_trail_sec:
		_trail_points.remove_at(0)
		_trail_ages.remove_at(0)
		_trail_strength.remove_at(0)
		_trail_speed.remove_at(0)
	_rebuild_wake_trail()

	if not wake_enabled or _wave_manager == null:
		return
	if not _wave_manager.has_method("register_dynamic_impulse"):
		return
	if not planing or _wake_timer > 0.0:
		return

	var intensity: float = clampf((speed - wake_min_speed) / 12.0, 0.0, 1.0)
	_wake_timer = clampf(0.40 - intensity * 0.18, 0.16, 0.40)
	_wave_manager.call(
		"register_dynamic_impulse",
		global_position - forward * 1.1,
		wake_amplitude * (0.55 + 0.45 * intensity),
		wake_radius,
		wake_wavelength,
		wake_speed,
		wake_lifetime_sec,
		Vector2(-forward.x, -forward.z),
		simulation_time
	)


func _build_wake_trail() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	_trail_mesh = ImmediateMesh.new()
	var trail: MeshInstance3D = MeshInstance3D.new()
	trail.name = "WakeTrail"
	trail.mesh = _trail_mesh
	trail.material_override = material
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)


## Rebuilds the wake as a centre wash plus two diverging Kelvin-style arms, all
## glued to the wave surface and faded with age.
func _rebuild_wake_trail() -> void:
	if _trail_mesh == null:
		return
	_trail_mesh.clear_surfaces()
	if _trail_points.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(_trail_points.size() - 1):
		var point_a: Vector3 = _trail_points[index]
		var point_b: Vector3 = _trail_points[index + 1]
		var heading: Vector3 = point_b - point_a
		heading.y = 0.0
		if heading.length_squared() < 0.0001:
			continue
		heading = heading.normalized()
		var side: Vector3 = Vector3(-heading.z, 0.0, heading.x)
		var age_a: float = _trail_ages[index]
		var age_b: float = _trail_ages[index + 1]
		var fade_a: float = clampf(1.0 - age_a / maxf(wake_trail_sec, 0.01), 0.0, 1.0)
		var fade_b: float = clampf(1.0 - age_b / maxf(wake_trail_sec, 0.01), 0.0, 1.0)
		var strength_a: float = _trail_strength[index]
		var strength_b: float = _trail_strength[index + 1]
		var speed_a: float = _trail_speed[index]
		var speed_b: float = _trail_speed[index + 1]

		# Turbulent prop wash straight behind the pump.
		var wash_a: float = 0.34 + age_a * 0.55
		var wash_b: float = 0.34 + age_b * 0.55
		_add_wake_band(
			point_a, point_b, side,
			-wash_a, wash_a, -wash_b, wash_b,
			fade_a * 0.55 * strength_a, fade_b * 0.55 * strength_b
		)

		# Kelvin arms: roughly 19.5 degrees away from the track, so the V opens at
		# about 0.35 m sideways per metre travelled.
		var arm_a: float = minf(0.35 * speed_a * age_a, 12.0)
		var arm_b: float = minf(0.35 * speed_b * age_b, 12.0)
		var edge_a: float = 0.22 + age_a * 0.28
		var edge_b: float = 0.22 + age_b * 0.28
		_add_wake_band(
			point_a, point_b, side,
			arm_a - edge_a, arm_a + edge_a,
			arm_b - edge_b, arm_b + edge_b,
			fade_a * 0.42 * strength_a, fade_b * 0.42 * strength_b
		)
		_add_wake_band(
			point_a, point_b, side,
			-(arm_a + edge_a), -(arm_a - edge_a),
			-(arm_b + edge_b), -(arm_b - edge_b),
			fade_a * 0.42 * strength_a, fade_b * 0.42 * strength_b
		)
	_trail_mesh.surface_end()


func _add_wake_band(
	point_a: Vector3,
	point_b: Vector3,
	side: Vector3,
	inner_a: float,
	outer_a: float,
	inner_b: float,
	outer_b: float,
	alpha_a: float,
	alpha_b: float
) -> void:
	var ia: Vector3 = _trail_surface_point(point_a + side * inner_a)
	var oa: Vector3 = _trail_surface_point(point_a + side * outer_a)
	var ib: Vector3 = _trail_surface_point(point_b + side * inner_b)
	var ob: Vector3 = _trail_surface_point(point_b + side * outer_b)
	_add_trail_vertex(ia, alpha_a)
	_add_trail_vertex(oa, alpha_a)
	_add_trail_vertex(ob, alpha_b)
	_add_trail_vertex(ia, alpha_a)
	_add_trail_vertex(ob, alpha_b)
	_add_trail_vertex(ib, alpha_b)


func _trail_surface_point(point: Vector3) -> Vector3:
	var water_height: float = _sample_water_height(point, simulation_time)
	return Vector3(point.x, water_height + 0.06, point.z)


func _add_trail_vertex(point: Vector3, alpha: float) -> void:
	_trail_mesh.surface_set_color(Color(0.88, 0.97, 1.0, alpha))
	_trail_mesh.surface_add_vertex(point)


## Pressurised water jet out of the pump nozzle. Visible whenever the hull is
## under power on the water, and noticeably longer and wider while boosting.
func _build_rooster_tail() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = _make_spray_texture()
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	quad.material = material

	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		Color(0.96, 0.99, 1.0, 0.95),
		Color(0.90, 0.97, 1.0, 0.55),
		Color(0.88, 0.96, 1.0, 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])

	_spray = CPUParticles3D.new()
	_spray.name = "RoosterTail"
	_spray.amount = 56
	_spray.lifetime = 0.62
	_spray.local_coords = false
	_spray.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spray.emission_sphere_radius = 0.10
	_spray.direction = Vector3(0.0, 0.30, 1.0)
	_spray.spread = 12.0
	_spray.initial_velocity_min = 5.0
	_spray.initial_velocity_max = 8.0
	_spray.gravity = Vector3(0.0, -9.8, 0.0)
	_spray.scale_amount_min = 0.16
	_spray.scale_amount_max = 0.28
	_spray.color = Color(1.0, 1.0, 1.0, 1.0)
	_spray.color_ramp = ramp
	_spray.mesh = quad
	_spray.position = Vector3(0.0, 0.12, 1.40)
	_spray.emitting = false
	add_child(_spray)


func _update_rooster_tail(
	forward_speed: float,
	water_contact: float,
	boosting: bool
) -> void:
	if _spray == null:
		return
	var speed: float = absf(forward_speed)
	var under_power: bool = controls.throttle > 0.05 or boosting or speed > 1.5
	var active: bool = water_contact > 0.12 and under_power
	_spray.emitting = active
	if not active:
		return
	var intensity: float = clampf(speed / 16.0, 0.0, 1.0)
	if boosting:
		intensity = clampf(intensity + 0.65, 0.0, 1.55)
	_spray.initial_velocity_min = 5.0 + intensity * 6.5
	_spray.initial_velocity_max = 8.0 + intensity * 9.5
	_spray.scale_amount_max = 0.28 + intensity * 0.22
	_spray.spread = 11.0 + intensity * 9.0
	_spray.direction = Vector3(0.0, 0.28 + intensity * 0.22, 1.0)


## Soft round sprite for the spray particles.
func _make_spray_texture() -> ImageTexture:
	var resolution: int = 32
	var image: Image = Image.create(resolution, resolution, false, Image.FORMAT_RGBA8)
	for y: int in range(resolution):
		for x: int in range(resolution):
			var u: float = (float(x) + 0.5) / float(resolution) * 2.0 - 1.0
			var v: float = (float(y) + 0.5) / float(resolution) * 2.0 - 1.0
			var distance: float = sqrt(u * u + v * v)
			var alpha: float = clampf(1.0 - distance, 0.0, 1.0)
			alpha = alpha * alpha
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
