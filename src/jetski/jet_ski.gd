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

	var accent: Color = hull_color.lerp(Color.WHITE, 0.45)
	var hull_material: StandardMaterial3D = _make_material(hull_color, 0.32)
	hull_material.metallic = 0.15
	var accent_material: StandardMaterial3D = _make_material(accent, 0.3)
	var hull: MeshInstance3D = MeshInstance3D.new()
	hull.name = "Hull"
	var hull_mesh: BoxMesh = BoxMesh.new()
	hull_mesh.size = Vector3(0.9, 0.42, 2.4)
	hull.mesh = hull_mesh
	hull.material_override = hull_material
	add_child(hull)

	# Faceted bow wedge in front of the box hull.
	var bow: MeshInstance3D = MeshInstance3D.new()
	bow.name = "Bow"
	var bow_mesh: PrismMesh = PrismMesh.new()
	bow_mesh.size = Vector3(0.9, 0.55, 0.42)
	bow_mesh.left_to_right = 0.5
	bow.mesh = bow_mesh
	bow.material_override = hull_material
	bow.position = Vector3(0.0, -0.02, -1.42)
	bow.rotation.x = -PI * 0.5
	add_child(bow)

	for side: int in [-1, 1]:
		var stripe: MeshInstance3D = MeshInstance3D.new()
		stripe.name = "TeamStripe"
		var stripe_mesh: BoxMesh = BoxMesh.new()
		stripe_mesh.size = Vector3(0.04, 0.10, 2.1)
		stripe.mesh = stripe_mesh
		stripe.material_override = accent_material
		stripe.position = Vector3(float(side) * 0.46, 0.04, -0.05)
		add_child(stripe)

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

	_build_rider(accent)


## Simple low-poly rider with a team-coloured life vest so the two hulls read as
## distinct players from any camera angle.
func _build_rider(accent: Color) -> void:
	var wetsuit: StandardMaterial3D = _make_material(Color(0.10, 0.14, 0.22), 0.6)
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "RiderBody"
	var body_mesh: CylinderMesh = CylinderMesh.new()
	body_mesh.top_radius = 0.15
	body_mesh.bottom_radius = 0.21
	body_mesh.height = 0.55
	body_mesh.radial_segments = 7
	body_mesh.rings = 1
	body.mesh = body_mesh
	body.material_override = wetsuit
	body.position = Vector3(0.0, 0.68, 0.16)
	body.rotation.x = -0.22
	add_child(body)

	var vest: MeshInstance3D = MeshInstance3D.new()
	vest.name = "RiderVest"
	var vest_mesh: BoxMesh = BoxMesh.new()
	vest_mesh.size = Vector3(0.36, 0.30, 0.30)
	vest.mesh = vest_mesh
	vest.material_override = _make_material(accent, 0.5)
	vest.position = Vector3(0.0, 0.73, 0.13)
	vest.rotation.x = -0.22
	add_child(vest)

	var head: MeshInstance3D = MeshInstance3D.new()
	head.name = "RiderHead"
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.34
	head_mesh.radial_segments = 8
	head_mesh.rings = 5
	head.mesh = head_mesh
	head.material_override = _make_material(Color(0.86, 0.67, 0.52), 0.6)
	head.position = Vector3(0.0, 1.03, 0.06)
	add_child(head)

	for side: int in [-1, 1]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		arm.name = "RiderArm"
		var arm_mesh: BoxMesh = BoxMesh.new()
		arm_mesh.size = Vector3(0.09, 0.09, 0.52)
		arm.mesh = arm_mesh
		arm.material_override = wetsuit
		arm.position = Vector3(float(side) * 0.19, 0.80, -0.18)
		arm.rotation.x = 0.28
		add_child(arm)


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


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
