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
## Authored watercraft variants replace the procedural hull + rider visuals.
## The files live under assets/models/Riders/ and face +Z in their source.
enum Watercraft {
	DOLPHIN,
	JETSKI,
	SHARK,
}
const WATERCRAFT_MODEL_FILES: Array[String] = [
	"Riders/DolphinRider.glb",
	"Riders/JetSkiRider.glb",
	"Riders/SharkRider.glb",
]
const WATERCRAFT_MODEL_YAW: float = PI
const WATERCRAFT_MODEL_TARGET_SIZE: float = HULL_SIZE.z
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
@export_range(0, 2, 1) var watercraft_variant: int = Watercraft.JETSKI
## Keeps the procedural fallback reachable for tests and missing assets.
@export var use_authored_models: bool = true
@export var is_player_controlled: bool = true
## Local multiplayer identity: -1 = keyboard / any device, otherwise the
##joypad device index used for all action and stick queries of this hull.
@export var player_index: int = -1
@export var input_device: int = -1
@export var thrust_force: float = 7900.0
@export var reverse_thrust_force: float = 1500.0
## Rocket League: 991.7 uu/s^2 = 9.9 m/s^2, at a 180 kg car mass ~1785 N.
@export var boost_force: float = 3050.0
@export var water_drag: float = 125.0
## RL throttle alone tops out at 1410 uu/s (14.1 m/s); boosting raises the cap
## to 2300 uu/s (23 m/s). Both fade out smoothly near their limit, the way RL's
## acceleration falls off with speed instead of hard-clamping velocity.
@export var throttle_max_speed: float = 14.1
@export var throttle_fade_range: float = 3.0
@export var boost_max_speed: float = 23.0
@export var boost_fade_range: float = 3.0
## RL boost overcomes the car's coasting drag. Our hull has speed-proportional
## water drag instead, so ease it while boosting or the cap is never reachable.
@export var boost_drag_scale: float = 0.46
@export var boost_probe_drag_scale: float = 0.35
@export var lateral_grip: float = 1100.0
@export var max_yaw_rate: float = 2.4
@export var yaw_stiffness: float = 1090.0
@export var max_yaw_torque: float = 2150.0
## While the hull actually moves astern, left/right steering is inverted so it
## behaves like a vehicle in reverse. Speeds below this threshold keep normal
## steering to avoid a sudden flip around zero.
@export var reverse_steer_speed_threshold: float = 0.5
@export var max_roll_angle: float = 0.4
@export var roll_stiffness: float = 840.0
@export var roll_damping: float = 312.0
@export var max_roll_torque: float = 900.0
@export var powerslide_grip_scale: float = 0.10
## Slide cap in rad/s. The handbrake bypasses the normal speed-scaled cap so a
## tight 180 is possible from a standstill.
@export var powerslide_yaw_rate: float = 5.2
@export var powerslide_speed_bleed: float = 0.35
## Minimum turn authority at low speed; at high speed the radius widens.
@export var steer_low_speed_authority: float = 1.0
@export var steer_high_speed_authority: float = 0.55
## Wave Race style weight shift: leaning forward/back pitches the hull.
@export var water_pitch_rate: float = 1.1
@export var water_pitch_stiffness: float = 220.0
@export var max_water_pitch_torque: float = 420.0
## Passive pitch leveling on the water when no lean is requested. This is the
## main fix for the bow/stern wobble that buoyancy alone does not damp enough.
@export var water_pitch_level_stiffness: float = 260.0
@export var water_pitch_level_damping: float = 600.0
@export var max_water_pitch_level_torque: float = 475.0
@export var jump_speed: float = 5.3
## Holding jump after takeoff keeps adding lift for this long.
@export var jump_hold_sec: float = 0.21
@export var jump_hold_force: float = 22.0
@export var jump_cooldown_sec: float = 0.2
@export var boost_capacity_sec: float = 5.0
## Debug/Beta-Option: Boost verbraucht keinen Tank und kennt kein Limit.
@export var infinite_boost: bool = false
## Tank level restored by a kickoff reset (Rocket League style partial start).
@export_range(0.0, 100.0, 1.0) var kickoff_boost_percent: float = 34.0

@export_group("Bow Wave")
## Whether the bow pushes its own wave rings ahead of the hull.
@export var bow_wave_enabled: bool = true
## Speed at which the bow starts cutting a wave.
@export var bow_wave_min_speed: float = 5.0
## Strength of one bow ring.
@export var bow_wave_amplitude: float = 0.095
## Reach of the bow ring.
@export var bow_wave_radius: float = 6.5
## Distance between bow crests.
@export var bow_wave_wavelength: float = 5.0
## Expansion speed of the bow ring.
@export var bow_wave_speed: float = 5.0
## Lifetime of one bow ring.
@export var bow_wave_lifetime_sec: float = 0.7
## Interval between bow rings before speed scaling.
@export var bow_wave_interval_sec: float = 0.24
## How far ahead of the centre the bow impulse sits.
@export var bow_offset: float = 1.25

@export_group("Wake")
## Whether the moving hull pushes real wake rings into the wave field.
@export var wake_enabled: bool = true
## Speed at which the hull starts leaving a wake.
@export var wake_min_speed: float = 2.5
## Strength of one wake ring; overlapping rings build the trail.
@export var wake_amplitude: float = 0.07
## Reach of a wake ring in metres.
@export var wake_radius: float = 8.0
## Distance between wake crests.
@export var wake_wavelength: float = 8.0
## Expansion speed of the wake ring.
@export var wake_speed: float = 3.6
## Lifetime of one wake ring.
@export var wake_lifetime_sec: float = 0.85

@export_group("Air")
@export var air_jump_impulse: float = 5.8
@export var air_jump_forward_impulse: float = 1.2
@export var air_jump_max_charges: int = 3
@export var air_jump_recharge_sec: float = 0.6
@export var air_jump_cooldown_sec: float = 0.15
@export var crest_height_threshold: float = 0.12
## Rate-based air control: stick = target angular velocity, neutral = stop.
@export var air_max_pitch_rate: float = 3.0
@export var air_max_yaw_rate: float = 3.2
@export var air_max_roll_rate: float = 5.5
@export var air_rate_stiffness: float = 21.0
## Approximate hull inertia used by the rate controller.
@export var air_inertia_scale: float = 12.0

@export_group("Flip")
@export var flip_window: float = 0.5
@export var flip_duration: float = 0.72
@export var flip_input_threshold: float = 0.25
@export var flip_impulse: float = 3.5
## Extra forward push for nose-down flips, so a front flip actually carries the
## hull toward the ball instead of only spinning in place.
@export var flip_forward_boost: float = 3.0
@export var flip_up_fraction: float = 0.35
@export var flip_stiffness: float = 1200.0
@export var flip_max_torque: float = 5000.0
@export var flip_angle_gain: float = 6.25
@export var flip_completion_ratio: float = 1.0
## Counter-stick cancels the flip rotation but keeps the linear impulse.
@export var flip_cancel_threshold: float = 0.55
@export var flip_level_stiffness: float = 2500.0
@export var flip_level_damping: float = 500.0
@export var flip_level_threshold: float = 0.05
@export var flip_level_rate_threshold: float = 0.75

@export_group("Surface Adhesion")
## Wave Race 64's "Dampen The Waves": pull vertical velocity onto the moving
## water surface instead of letting the hull oscillate behind the wave.
@export var adhesion_damping: float = 5.5
@export var adhesion_max_accel: float = 30.0
@export var adhesion_min_water_contact: float = 0.05
@export var wave_velocity_step: float = 0.02

@export_group("Surface Contact")
## A contact counts as "belly planted" when its normal aligns with hull-up.
@export var surface_contact_threshold: float = 0.65
@export var surface_jump_speed: float = 6.5
## Grace period so a jump still works for a frame or two after leaving a wall.
@export var surface_contact_grace_sec: float = 0.12

@export_group("Landing")
@export var hard_landing_speed: float = 5.25
@export var landing_min_airborne_sec: float = 0.17
## Wave Race landings settle into the surface instead of springing back up.
@export var landing_submerge_factor: float = 0.025
@export var landing_rebound_factor: float = 0.1
@export var landing_rebound_delay: float = 0.11
@export var landing_vertical_damping: float = 2000.0
@export var landing_spin_damp: float = 0.8

@export_group("Underwater Recovery")
## Deep submersion is temporary: after this delay the hull gets an upward
## corrective force so Wave Race landings never trap it under the surface.
@export var submerge_recovery_depth: float = 0.35
@export var submerge_recovery_delay: float = 0.25
@export var submerge_recovery_accel: float = 7.0

@export_group("Self-Righting")
@export var self_right_threshold: float = 0.40
@export var self_right_delay: float = 0.15
@export var self_right_stiffness: float = 552.0
@export var self_right_damping: float = 228.0
@export var self_right_max_torque: float = 820.0
@export var self_right_min_water_contact: float = 0.1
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
var _bow_wave_timer: float = 0.0
var _boost_visual_time: float = 0.0
var _jump_cooldown: float = 0.0
var _jump_hold_timer: float = 0.0
var _jump_hold_direction: Vector3 = Vector3.UP
var _surface_normal: Vector3 = Vector3.ZERO
var _surface_timer: float = 0.0
var _air_jump_charges: int = 0
var _air_jump_cooldown: float = 0.0
var _flip_window_timer: float = 0.0
var _flip_active: bool = false
var _flip_timer: float = 0.0
var _flip_axis: Vector3 = Vector3.ZERO
var _flip_direction: Vector2 = Vector2.ZERO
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
var _submerge_timer: float = 0.0
var _controls_enabled: bool = true
var _jump_was_pressed: bool = false
var _external_time: bool = false
var _wave_manager: Node
var _probes: Array[Node3D] = []
var _boost_flame: MeshInstance3D
var _boost_core: MeshInstance3D
var _boost_glow: OmniLight3D
var _spray: CPUParticles3D
var _engine_player: AudioStreamPlayer3D
var _boost_player: AudioStreamPlayer3D
var _carve_player: AudioStreamPlayer3D
var _muffle_timer: float = 0.0
var _audio_muffled: bool = false
## Alle Rumpf-/Fahrer-Visuals haengen hierunter, damit ein Fahrzeugwechsel
## sie sauber ersetzen kann, ohne Kollision, Proben oder Effekte anzufassen.
var _visual_root: Node3D
## Fahrer wird als eigener Pivot aufgebaut, damit Lean/Lenken/Landung
## animiert werden koennen, ohne die Physik des Rumpfes zu beeinflussen.
var _rider_pivot: Node3D
var _rider_head_pivot: Node3D
var _parked: bool = false
var _parked_was_player_controlled: bool = true


func _ready() -> void:
	mass = hull_mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.40, 0.0)
	linear_damp = 0.05
	angular_damp = 0.24
	can_sleep = false
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 8
	collision_layer = 1
	collision_mask = 1
	_boost_charge = _get_kickoff_boost_charge()
	_wave_manager = get_node_or_null("/root/WaveManager")

	_ensure_input_actions()
	_build_collision_shape()
	_build_visuals()
	_build_probes()
	_build_boost_effects()
	_build_water_jet()
	_setup_audio()


func _exit_tree() -> void:
	for player: AudioStreamPlayer3D in [_engine_player, _boost_player, _carve_player]:
		if player != null:
			player.stop()
			player.stream = null


## Keeps the jet-ski and its probes on the same clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_sync_probe_time()


## Parks a hull completely for spectator / bot-vs-bot mode: no physics, no
## input, no motor/boost/carve loops, no spray or boost flame and no probe
## forces. Saves the original player-control flag so unparking restores it.
func set_parked(parked: bool) -> void:
	if _parked == parked:
		return
	if parked:
		_parked_was_player_controlled = is_player_controlled
	_parked = parked
	freeze = parked
	visible = not parked
	collision_layer = 0 if parked else 1
	collision_mask = 0 if parked else 1
	is_player_controlled = false if parked else _parked_was_player_controlled
	set_physics_process(not parked)
	if parked:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		controls.reset()
		if _spray != null:
			_spray.emitting = false
		_set_boost_visuals(false)
	_set_audio_playing(not parked)
	for probe: Node3D in _probes:
		probe.set_physics_process(not parked)


func _set_audio_playing(playing: bool) -> void:
	if _carve_player != null:
		if playing:
			_carve_player.play()
		else:
			_carve_player.stop()
	for player: AudioStreamPlayer3D in [_engine_player, _boost_player]:
		if player == null:
			continue
		if playing and _uses_engine_audio():
			player.play()
		else:
			player.stop()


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


## True when the belly is planted on an arena surface and a surface jump is
## available. Used by AI to decide whether to jump off a wall or ceiling.
func is_belly_on_surface() -> bool:
	return _surface_timer > 0.0 and _surface_normal != Vector3.ZERO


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
	_jump_hold_timer = 0.0
	_jump_hold_direction = Vector3.UP
	_surface_normal = Vector3.ZERO
	_surface_timer = 0.0
	_air_jump_charges = 0
	_air_jump_cooldown = 0.0
	_flip_window_timer = 0.0
	_flip_active = false
	_flip_timer = 0.0
	_flip_axis = Vector3.ZERO
	_flip_direction = Vector2.ZERO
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
	_submerge_timer = 0.0
	_wake_timer = 0.0
	_bow_wave_timer = 0.0
	_boost_visual_time = 0.0
	if _spray != null:
		_spray.emitting = false
	_set_boost_visuals(false)
	reset_physics_interpolation()


## Current boost tank level as a percentage (0-100).
func get_boost_percent() -> float:
	if infinite_boost:
		return 100.0
	var capacity: float = maxf(boost_capacity_sec, 0.001)
	return clampf(_boost_charge / capacity * 100.0, 0.0, 100.0)


## Dev-panel helper: set the tank to an exact percentage (0-100).
func set_boost_percent(percent: float) -> void:
	var before: float = get_boost_percent()
	_boost_charge = boost_capacity_sec * clampf(percent, 0.0, 100.0) * 0.01
	if not is_equal_approx(get_boost_percent(), before):
		boost_changed.emit(get_boost_percent())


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
	_jump_hold_timer = maxf(_jump_hold_timer - delta, 0.0)
	_surface_timer = maxf(_surface_timer - delta, 0.0)
	_air_jump_cooldown = maxf(_air_jump_cooldown - delta, 0.0)
	_takeoff_crest_window = maxf(_takeoff_crest_window - delta, 0.0)
	_flip_window_timer = maxf(_flip_window_timer - delta, 0.0)

	var local_up: Vector3 = global_transform.basis.y.normalized()
	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	var local_right: Vector3 = global_transform.basis.x.normalized()
	var forward_speed: float = linear_velocity.dot(local_forward)
	var water_contact: float = _get_water_contact()
	var in_water: bool = water_contact > 0.02
	_update_surface_contact()
	_update_water_state(delta, in_water)

	var boost_active: bool = (
		_controls_enabled and controls.boost and (infinite_boost or _boost_charge > 0.0)
	)
	if boost_active and not infinite_boost:
		_boost_charge = maxf(_boost_charge - delta, 0.0)
	_sync_probe_scales(boost_active)

	if in_water:
		if controls.throttle > 0.0:
			var throttle_scale: float = clampf(
				(throttle_max_speed - forward_speed) / maxf(throttle_fade_range, 0.01), 0.0, 1.0
			)
			apply_central_force(
				local_forward * thrust_force * controls.throttle * water_contact * throttle_scale
			)
		if controls.brake > 0.0:
			apply_central_force(-local_forward * reverse_thrust_force * controls.brake * water_contact)

		_apply_lateral_grip(local_right, water_contact, controls.handbrake)
		var drag_scale: float = boost_drag_scale if boost_active else 1.0
		apply_central_force(-linear_velocity * water_drag * water_contact * drag_scale)
		_apply_surface_adhesion(water_contact)
		if _controls_enabled:
			_apply_steering(local_up, local_forward, forward_speed, water_contact, controls.handbrake)
			_apply_water_pitch_lean(local_right, forward_speed, water_contact)
			_apply_water_pitch_stability(local_forward, local_right, water_contact)
		_apply_self_righting(delta, local_up, local_forward, local_right, water_contact)
	else:
		_self_right_timer = 0.0
		if _flip_active:
			_update_flip(delta)
		elif _controls_enabled:
			_apply_air_control(local_up, local_forward, local_right)

	if boost_active:
		_apply_boost_force(local_forward, in_water)

	if _controls_enabled:
		_handle_jump_input(in_water, water_contact, jump_pressed)
		_apply_jump_hold()
	_update_landing_rebound(delta, in_water)
	_apply_submerge_recovery(delta)

	# Keep the hull in its kickoff spot while controls are locked: no forward,
	# sideways or spin drift, but vertical bobbing on the waves still works.
	if not _controls_enabled:
		linear_velocity = Vector3(0.0, linear_velocity.y, 0.0)
		angular_velocity = Vector3.ZERO

	_update_boost_effects(delta, boost_active)
	_update_wake(delta, local_forward, forward_speed, water_contact)
	_update_bow_wave(delta, local_forward, forward_speed, water_contact)
	_update_water_jet(forward_speed, water_contact, boost_active)
	_update_audio(delta, local_forward, forward_speed, water_contact, boost_active)
	_update_rider_pose(delta)

	_was_in_water = in_water


## Binds one local player slot. [param device] -1 means keyboard / any device,
## otherwise it is the joypad device index dedicated to this hull.
func set_player_input(index: int, device: int) -> void:
	player_index = index
	input_device = device


## Device-scoped joypad axis. Input.get_joy_axis() takes a device index, unlike
## the action queries which only see the keyboard / primary gamepad.
func _assigned_axis(axis: JoyAxis) -> float:
	if input_device <= 0:
		return 0.0
	var raw: float = Input.get_joy_axis(input_device, axis)
	if absf(raw) < GAMEPAD_AXIS_DEADZONE:
		return 0.0
	var scaled: float = (absf(raw) - GAMEPAD_AXIS_DEADZONE) / (1.0 - GAMEPAD_AXIS_DEADZONE)
	return signf(raw) * scaled


func _joy_button(button: JoyButton) -> bool:
	return Input.is_joy_button_pressed(input_device, button)


## Fills [member controls] from this hull's input source. AI controllers bypass
## this and write the fields directly.
func _gather_player_controls() -> void:
	if input_device > 0:
		_gather_assigned_gamepad_controls()
		return
	# Slot 1: keyboard (and primary gamepad 0 through the existing actions).
	controls.throttle = Input.get_action_strength(&"throttle")
	controls.brake = Input.get_action_strength(&"brake_reverse")
	controls.steer = clampf(
		Input.get_action_strength(&"steer_right") - Input.get_action_strength(&"steer_left"),
		-1.0,
		1.0
	)
	controls.yaw = clampf(
		Input.get_action_strength(YAW_RIGHT_ACTION) - Input.get_action_strength(YAW_LEFT_ACTION),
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
	controls.boost = Input.is_action_pressed(&"boost")
	controls.jump = Input.is_action_pressed(&"jump")
	controls.handbrake = Input.get_action_strength(POWERSLIDE_ACTION)
	var air_steer: float = clampf(controls.steer + controls.yaw, -1.0, 1.0)
	var roll_buttons: float = (
		Input.get_action_strength(AIR_ROLL_RIGHT_ACTION)
		- Input.get_action_strength(AIR_ROLL_LEFT_ACTION)
	)
	controls.air_roll = clampf(
		roll_buttons + air_steer * controls.handbrake, -1.0, 1.0
	)
	controls.air_yaw = air_steer * (1.0 - controls.handbrake)


## Slots 2-4 read their own joypad device directly; no shared InputMap action
## can leak another player's buttons into this hull.
func _gather_assigned_gamepad_controls() -> void:
	controls.throttle = maxf(_assigned_axis(JOY_AXIS_TRIGGER_RIGHT), 0.0)
	controls.brake = maxf(_assigned_axis(JOY_AXIS_TRIGGER_LEFT), 0.0)
	controls.steer = _assigned_axis(JOY_AXIS_LEFT_X)
	controls.lean = -_assigned_axis(JOY_AXIS_LEFT_Y)
	controls.yaw = clampf(
		float(_joy_button(JOY_BUTTON_DPAD_RIGHT)) - float(_joy_button(JOY_BUTTON_DPAD_LEFT)),
		-1.0, 1.0
	)
	controls.boost = _joy_button(JOY_BUTTON_RIGHT_SHOULDER)
	controls.jump = _joy_button(JOY_BUTTON_A)
	controls.handbrake = float(_joy_button(JOY_BUTTON_LEFT_SHOULDER))
	var air_steer: float = clampf(controls.steer + controls.yaw, -1.0, 1.0)
	var roll_buttons: float = (
		float(_joy_button(JOY_BUTTON_B)) - float(_joy_button(JOY_BUTTON_X))
	)
	controls.air_roll = clampf(
		roll_buttons + air_steer * controls.handbrake, -1.0, 1.0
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
		_spawn_landing_wake()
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


## Tracks arena contacts whose normal matches hull-up, i.e. the belly is
## planted on a wall, ceiling or goal box. get_contact_local_normal is in global
## space; the sign is normalised so the result always points away from the
## surface regardless of the physics backend's convention.
func _update_surface_contact() -> void:
	var state: PhysicsDirectBodyState3D = PhysicsServer3D.body_get_direct_state(get_rid())
	var hull_up: Vector3 = global_transform.basis.y.normalized()
	var best_alignment: float = surface_contact_threshold
	var best_normal: Vector3 = Vector3.ZERO
	if state != null:
		for index: int in range(state.get_contact_count()):
			var normal: Vector3 = state.get_contact_local_normal(index)
			if normal.length_squared() < 0.0001:
				continue
			normal = normal.normalized()
			var alignment: float = normal.dot(hull_up)
			if alignment < 0.0:
				normal = -normal
				alignment = -alignment
			if alignment > best_alignment:
				best_alignment = alignment
				best_normal = normal
	if best_normal != Vector3.ZERO:
		_surface_normal = best_normal
		_surface_timer = surface_contact_grace_sec
	elif _surface_timer <= 0.0:
		_surface_normal = Vector3.ZERO


## Holding jump after takeoff keeps adding lift along the takeoff normal.
func _apply_jump_hold() -> void:
	if _jump_hold_timer <= 0.0 or not controls.jump:
		_jump_hold_timer = 0.0
		return
	apply_central_force(_jump_hold_direction * jump_hold_force * mass)


func _start_jump(direction: Vector3, speed: float) -> void:
	apply_central_impulse(direction * speed * mass)
	_jump_cooldown = jump_cooldown_sec
	_jump_hold_timer = jump_hold_sec
	_jump_hold_direction = direction
	_flip_window_timer = flip_window
	_air_jump_charges = maxi(_air_jump_charges, 1)
	_takeoff_crest_bonus = _is_on_wave_crest()
	_takeoff_crest_window = 0.4
	_surface_normal = Vector3.ZERO
	_surface_timer = 0.0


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
	if _jump_cooldown > 0.0:
		return

	# Belly planted on the glass: jump away from the surface, never world-up.
	# This wins over water contact when the hull is pressed against a wall.
	if _surface_timer > 0.0 and _surface_normal != Vector3.ZERO:
		_start_jump(_surface_normal, surface_jump_speed)
		return

	if in_water:
		if water_contact <= 0.15:
			return
		var local_up: Vector3 = global_transform.basis.y.normalized()
		_start_jump(local_up, jump_speed)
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
	var local_up: Vector3 = global_transform.basis.y.normalized()
	apply_central_impulse(local_up * air_jump_impulse * mass)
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
	var local_up: Vector3 = global_transform.basis.y.normalized()
	var forward: float = direction.y
	var lateral: float = direction.x

	# Forward flips rotate around -right, back flips around +right, side flips
	# around the hull's longitudinal axis. Diagonals combine both axes.
	_flip_axis = (-local_right * forward + local_forward * lateral).normalized()
	var impulse_direction: Vector3 = (
		local_forward * forward
		+ local_right * lateral
		+ local_up * flip_up_fraction
	).normalized()
	apply_central_impulse(impulse_direction * flip_impulse * mass)
	if forward > 0.0:
		apply_central_impulse(local_forward * forward * flip_forward_boost * mass)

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
	_flip_direction = direction.normalized()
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

	# Rocket League dodge cancel: counter-stick kills the rotation, the impulse
	# already applied is kept.
	if _flip_timer > 0.08:
		var counter: Vector2 = _get_flip_direction()
		if (
			counter.length() >= flip_cancel_threshold
			and counter.normalized().dot(_flip_direction) < -0.6
		):
			_flip_active = false
			_flip_axis = Vector3.ZERO
			angular_velocity = Vector3.ZERO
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


## Hält die Nase auf dem Wasser etwa waagerecht, solange der Spieler nicht
## aktiv mit Lean pitcht. Springen, Flip und Landung sind ausgenommen.
func _apply_water_pitch_stability(
	local_forward: Vector3,
	local_right: Vector3,
	water_contact: float
) -> void:
	if water_contact <= 0.0 or absf(controls.lean) > 0.05:
		return
	if _jump_hold_timer > 0.0 or _flip_active or _landing_rebound_timer > 0.0:
		return
	var pitch_angle: float = asin(clampf(local_forward.y, -1.0, 1.0))
	var pitch_rate: float = angular_velocity.dot(local_right)
	var torque: float = clampf(
		-pitch_angle * water_pitch_level_stiffness - pitch_rate * water_pitch_level_damping,
		-max_water_pitch_level_torque,
		max_water_pitch_level_torque
	)
	apply_torque(local_right * torque * water_contact)


## Rate-based air control like Rocket League: stick position maps to a target
## angular velocity, neutral stick damps back to a clean stop.
func _apply_air_control(local_up: Vector3, local_forward: Vector3, local_right: Vector3) -> void:
	var pitch_input: float = clampf(controls.lean, -1.0, 1.0)
	var yaw_input: float = clampf(controls.air_yaw, -1.0, 1.0)
	var roll_input: float = clampf(controls.air_roll, -1.0, 1.0)

	var desired: Vector3 = (
		local_right * -pitch_input * air_max_pitch_rate
		+ local_up * -yaw_input * air_max_yaw_rate
		+ local_forward * roll_input * air_max_roll_rate
	)
	apply_torque((desired - angular_velocity) * air_rate_stiffness * air_inertia_scale)


## Wave Race style "dampen the waves": while the hull is on the water (and only
## then), its vertical velocity is pulled onto the vertical velocity of the wave
## beneath it. A crest therefore carries the hull up and a trough lets it down
## without the underdamped buoyancy spring overshooting. Jumps, flips, wall
## contact and landing recovery are explicitly excluded so air play is untouched.
func _apply_surface_adhesion(water_contact: float) -> void:
	if not _controls_enabled or water_contact < adhesion_min_water_contact:
		return
	if _jump_hold_timer > 0.0 or _flip_active or _landing_rebound_timer > 0.0:
		return
	if _surface_timer > 0.0:
		return

	var wave_vy: float = _sample_water_velocity_y(global_position, simulation_time)
	var velocity_error: float = wave_vy - linear_velocity.y
	var accel: float = clampf(
		velocity_error * adhesion_damping, -adhesion_max_accel, adhesion_max_accel
	)
	apply_central_force(Vector3.UP * accel * mass * water_contact)


func _sample_water_velocity_y(world_pos: Vector3, time_sec: float) -> float:
	var now: float = _sample_water_height(world_pos, time_sec)
	var before: float = _sample_water_height(world_pos, time_sec - wave_velocity_step)
	return clampf((now - before) / maxf(wave_velocity_step, 0.001), -12.0, 12.0)


func _apply_boost_force(local_forward: Vector3, in_water: bool) -> void:
	# Boost always pushes along the nose, never along world-up. That is what
	# makes a pitched-up hull fly in Rocket League. RL's air boost is slightly
	# stronger than its ground boost (1058 vs 992 uu/s^2).
	var thrust_scale: float = 1.0
	if in_water:
		thrust_scale = 0.94
	# RL hard-caps the car at 2300 uu/s; fade the force out near the cap instead
	# of clamping velocity so collisions and dodges can still exceed it briefly.
	var speed_scale: float = clampf(
		(boost_max_speed - linear_velocity.length()) / maxf(boost_fade_range, 0.01), 0.0, 1.0
	)
	apply_central_force(local_forward * boost_force * thrust_scale * speed_scale)


func _handle_hard_landing() -> void:
	if _airborne_time < landing_min_airborne_sec:
		return

	var impact: float = maxf(-linear_velocity.y, 0.0)
	if impact < hard_landing_speed:
		return

	apply_central_impulse(Vector3.DOWN * impact * landing_submerge_factor * mass)
	angular_velocity *= landing_spin_damp
	if landing_rebound_factor > 0.0:
		_landing_rebound_timer = landing_rebound_delay
		_landing_rebound_strength = impact * landing_rebound_factor


## Verhindert, dass der Rumpf nach einer harten Landung dauerhaft unter der
## Oberfläche bleibt. Kurzes Eintauchen bleibt erlaubt, tiefe Tauchphasen
## werden nach `submerge_recovery_delay` aktiv nach oben korrigiert.
func _apply_submerge_recovery(delta: float) -> void:
	if _jump_hold_timer > 0.0 or _flip_active:
		_submerge_timer = 0.0
		return
	var water_y: float = _sample_water_height(global_position, simulation_time)
	var depth: float = water_y - global_position.y
	if depth <= submerge_recovery_depth:
		_submerge_timer = 0.0
		return
	_submerge_timer += delta
	if _submerge_timer < submerge_recovery_delay:
		return
	var strength: float = clampf(
		(depth - submerge_recovery_depth) / maxf(submerge_recovery_depth, 0.01),
		0.25, 1.5
	)
	apply_central_force(Vector3.UP * submerge_recovery_accel * strength * mass)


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
	# Slot 1 nutzt Pad 0 (ueber die InputMap), alle anderen Slots ihren
	# eigenen Device-Index. Nicht einfach joypads[0]: das waere Pad 2 von P2.
	var device: int = input_device if input_device >= 0 else 0
	if not Input.get_connected_joypads().has(device):
		return 0.0
	var raw: float = Input.get_joy_axis(device, axis)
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
	var slide_input: float = clampf(powerslide_input, 0.0, 1.0)

	# Rocket League feel: tight at low speed, wider radius at high speed.
	# The handbrake bypasses that curve completely and gets its own high cap.
	var speed_factor: float = clampf(absf(forward_speed) / 18.0, 0.0, 1.0)
	var normal_authority: float = lerpf(
		steer_low_speed_authority, steer_high_speed_authority, speed_factor
	)
	var target_yaw_rate: float = -steer_input * lerpf(
		max_yaw_rate * normal_authority, powerslide_yaw_rate, slide_input
	)
	var current_yaw_rate: float = angular_velocity.dot(local_up)
	var yaw_error: float = target_yaw_rate - current_yaw_rate
	var yaw_torque: float = clampf(yaw_error * yaw_stiffness, -max_yaw_torque, max_yaw_torque)
	apply_torque(local_up * yaw_torque * water_contact)

	if slide_input > 0.0:
		apply_central_force(-linear_velocity * powerslide_speed_bleed * mass * slide_input)

	var lean_authority: float = clampf(normal_authority, 0.0, 1.0)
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


## Keeps the jump impulse intact for the first frames after takeoff and eases
## the probes' velocity drag while boosting.
func _sync_probe_scales(boost_active: bool) -> void:
	var damp: float = 0.15 if _jump_hold_timer > 0.0 else 1.0
	var drag: float = boost_probe_drag_scale if boost_active else 1.0
	for probe: Node3D in _probes:
		probe.set("damping_scale", damp)
		probe.set("drag_scale", drag)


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

	var rider_shape: CapsuleShape3D = CapsuleShape3D.new()
	rider_shape.radius = 0.28
	rider_shape.height = 1.05
	var rider_collision: CollisionShape3D = CollisionShape3D.new()
	rider_collision.name = "RiderCollision"
	rider_collision.shape = rider_shape
	rider_collision.position = Vector3(0.0, 0.88, 0.12)
	add_child(rider_collision)


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visuals"
	add_child(_visual_root)
	_populate_visuals()


func _populate_visuals() -> void:
	_rider_pivot = null
	_rider_head_pivot = null
	if _visual_root == null:
		return
	if use_authored_models:
		var variant: int = clampi(watercraft_variant, 0, WATERCRAFT_MODEL_FILES.size() - 1)
		var model: Node3D = MODEL_LOADER.attach(
			_visual_root,
			WATERCRAFT_MODEL_FILES[variant],
			WATERCRAFT_MODEL_TARGET_SIZE,
			-HULL_HALF_HEIGHT
		)
		if model != null:
			model.name = "WatercraftModel"
			model.rotation.y = WATERCRAFT_MODEL_YAW
			return
	_build_hull()
	_build_deck_details()
	_build_rider()


## Switches the visual watercraft at runtime (selection screen / rematch).
## Collision, buoyancy probes and VFX stay untouched.
func set_watercraft_variant(variant: int) -> void:
	var clamped: int = clampi(variant, 0, WATERCRAFT_MODEL_FILES.size() - 1)
	if watercraft_variant == clamped and _visual_root != null:
		return
	watercraft_variant = clamped
	if _visual_root == null:
		return
	remove_child(_visual_root)
	_visual_root.free()
	_visual_root = null
	_build_visuals()
	_sync_engine_audio()


func get_watercraft_variant() -> int:
	return clampi(watercraft_variant, 0, WATERCRAFT_MODEL_FILES.size() - 1)


static func watercraft_model_path(variant: int) -> String:
	var clamped: int = clampi(variant, 0, WATERCRAFT_MODEL_FILES.size() - 1)
	return "res://assets/models/" + WATERCRAFT_MODEL_FILES[clamped]


func _visual_parent() -> Node3D:
	return _visual_root if _visual_root != null else self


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
	_visual_parent().add_child(hull)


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
	_visual_parent().add_child(nozzle)


## Big-headed cartoon rider: red helmet with a brown visor and googly eyes,
## white jersey with team-coloured sleeves, black gloves and shorts, yellow zip.
func _build_rider() -> void:
	# Alle Fahrerteile haengen an einem Pivot; der Rumpf bleibt physikalisch
	# unveraendert, nur die Pose wird animiert.
	_rider_pivot = Node3D.new()
	_rider_pivot.name = "RiderPivot"
	_visual_parent().add_child(_rider_pivot)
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
	_add_limb("RiderTorso", hips, shoulders, 0.215, 0.18, jersey, _rider_pivot)
	_add_sphere("RiderHips", hips, 1.0, shorts, 10, 6, Vector3(0.24, 0.16, 0.24), _rider_pivot)
	_add_sphere(
		"RiderZip", Vector3(0.0, 0.72, 0.015), 1.0, accent, 6, 4,
		Vector3(0.045, 0.10, 0.03), _rider_pivot
	)

	var head: Vector3 = Vector3(0.0, 1.13, 0.09)
	_rider_head_pivot = Node3D.new()
	_rider_head_pivot.name = "RiderHeadPivot"
	_rider_head_pivot.position = head
	_rider_pivot.add_child(_rider_head_pivot)
	_add_sphere("RiderHelmet", Vector3.ZERO, 0.235, team, 14, 9, Vector3.ONE, _rider_head_pivot)
	_add_sphere(
		"RiderHelmetRidge",
		Vector3(0.0, 0.15, 0.03),
		1.0,
		team_dark,
		9,
		5,
		Vector3(0.17, 0.06, 0.21),
		_rider_head_pivot
	)
	_add_sphere(
		"RiderFace",
		Vector3(0.0, -0.02, -0.185),
		1.0,
		visor,
		9,
		6,
		Vector3(0.175, 0.125, 0.10),
		_rider_head_pivot
	)
	for side: int in [-1, 1]:
		_add_sphere(
			"RiderEye",
			Vector3(float(side) * 0.075, -0.005, -0.285),
			1.0,
			eye,
			6,
			4,
			Vector3(0.032, 0.047, 0.024),
			_rider_head_pivot
		)

	for side: int in [-1, 1]:
		var shoulder: Vector3 = shoulders + Vector3(float(side) * 0.18, 0.02, 0.0)
		var elbow: Vector3 = Vector3(float(side) * 0.30, 0.76, -0.16)
		var hand: Vector3 = Vector3(float(side) * 0.32, 0.60, -0.55)
		_add_sphere("RiderShoulder", shoulder, 0.115, team, 8, 6, Vector3.ONE, _rider_pivot)
		_add_limb("RiderUpperArm", shoulder, elbow, 0.085, 0.07, team, _rider_pivot)
		_add_limb("RiderForearm", elbow, hand, 0.07, 0.058, skin, _rider_pivot)
		_add_sphere("RiderGlove", hand, 0.078, glove, 7, 5, Vector3.ONE, _rider_pivot)

		var hip: Vector3 = hips + Vector3(float(side) * 0.13, -0.02, 0.0)
		var knee: Vector3 = Vector3(float(side) * 0.23, 0.38, 0.10)
		var foot: Vector3 = Vector3(float(side) * 0.22, 0.26, -0.14)
		_add_limb("RiderThigh", hip, knee, 0.11, 0.09, shorts, _rider_pivot)
		_add_limb("RiderShin", knee, foot, 0.09, 0.075, shorts, _rider_pivot)


## Fahrer-Pose aus Lenkung, Gewichtsverlagerung und Fahrzustand. Alles
## passiert am Visual-Pivot; RigidBody3D, Kollision und Auftrieb bleiben unberuehrt.
func _update_rider_pose(delta: float) -> void:
	if _rider_pivot == null:
		return
	var lean: float = clampf(controls.lean, -1.0, 1.0)
	var steer: float = clampf(controls.steer + controls.yaw, -1.0, 1.0)
	var speed: float = clampf(linear_velocity.length() / maxf(boost_max_speed, 1.0), 0.0, 1.0)
	var wet: bool = _get_water_contact() > 0.02
	var target_pitch: float = lean * 0.28
	var target_roll: float = -steer * (0.12 + 0.16 * speed)
	var target_y: float = -0.06 * speed
	if not wet:
		target_pitch += 0.18
		target_y -= 0.08
	if _flip_active or _jump_hold_timer > 0.0:
		target_pitch += 0.22
		target_roll += 0.18
	if _landing_rebound_timer > 0.0:
		target_pitch -= 0.25
	var weight: float = clampf(delta * 10.0, 0.0, 1.0)
	_rider_pivot.rotation.x = lerpf(_rider_pivot.rotation.x, target_pitch, weight)
	_rider_pivot.rotation.z = lerpf(_rider_pivot.rotation.z, target_roll, weight)
	_rider_pivot.position.y = lerpf(_rider_pivot.position.y, target_y, weight)
	if _rider_head_pivot != null:
		_rider_head_pivot.rotation.y = lerpf(
			_rider_head_pivot.rotation.y, -target_roll * 0.7, weight
		)


func _add_limb(
	limb_name: String,
	from: Vector3,
	to: Vector3,
	radius_top: float,
	radius_bottom: float,
	material: StandardMaterial3D,
	parent: Node3D = null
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
	var target: Node3D = parent if parent != null else _visual_parent()
	target.add_child(visual)
	return visual


func _add_sphere(
	sphere_name: String,
	position: Vector3,
	radius: float,
	material: StandardMaterial3D,
	segments: int,
	rings: int,
	scale: Vector3 = Vector3.ONE,
	parent: Node3D = null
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
	var target: Node3D = parent if parent != null else _visual_parent()
	target.add_child(visual)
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
		# Getunte Auftriebswerte aus dem Physik-Overlay als neue Defaults.
		probe.buoyancy_force = 1550.0
		probe.max_submersion_depth = 0.65
		probe.vertical_damping = 160.0
		probe.linear_drag = 40.0
		probe.angular_drag = 114.0
		probe.normal_influence = 0.13
		probe.wave_follow = 0.17
		add_child(probe)
		_probes.append(probe)


## Bow wave of a small sport boat: two crests leave the bow slightly to port and
## starboard and fan outwards while they run back along the hull, so they read as
## a V in front of the ski and stay clearly apart from the stern trail.
func _update_bow_wave(
	delta: float,
	forward: Vector3,
	forward_speed: float,
	water_contact: float
) -> void:
	_bow_wave_timer = maxf(_bow_wave_timer - delta, 0.0)
	if not bow_wave_enabled or _wave_manager == null:
		return
	if not _wave_manager.has_method("register_wake_impulse"):
		return

	var speed: float = absf(forward_speed)
	if water_contact < 0.15 or speed < bow_wave_min_speed or _bow_wave_timer > 0.0:
		return

	var intensity: float = clampf((speed - bow_wave_min_speed) / 12.0, 0.0, 1.0)
	var drift: float = _drift_ratio(forward, speed)
	var bow: Vector3 = global_position + forward * bow_offset
	var water: float = _sample_water_height(bow, simulation_time)
	var cutting: float = clampf((water - (bow.y - 0.22)) / 0.35, 0.0, 1.0)
	var strength: float = (
		bow_wave_amplitude
		* (0.5 + 0.8 * intensity)
		* (1.0 + drift * 0.9)
		* (1.0 + cutting * 0.6)
	)
	_bow_wave_timer = lerpf(bow_wave_interval_sec, bow_wave_interval_sec * 0.72, intensity)

	var right: Vector3 = global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()

	for side: int in [-1, 1]:
		var side_offset: Vector3 = right * float(side)
		var direction: Vector3 = (forward + side_offset * 0.55).normalized()
		_wave_manager.call(
			"register_wake_impulse",
			bow + side_offset * 0.32,
			strength * 0.6,
			bow_wave_radius,
			bow_wave_speed,
			bow_wave_wavelength,
			bow_wave_lifetime_sec,
			simulation_time,
			Vector2(direction.x, direction.z)
		)


func _drift_ratio(forward: Vector3, speed: float) -> float:
	var right: Vector3 = global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.0001:
		return 0.0
	right = right.normalized()
	return clampf(absf(linear_velocity.dot(right)) / maxf(speed, 0.1), 0.0, 1.0)


## Pushes real wake rings into the shared wave field while the hull planes.
## The cadence tightens with speed and the strength grows with throttle speed and
## with sideways drift, so carving throws more water than a straight run.
func _update_wake(
	delta: float,
	forward: Vector3,
	forward_speed: float,
	water_contact: float
) -> void:
	_wake_timer = maxf(_wake_timer - delta, 0.0)
	if not wake_enabled or _wave_manager == null:
		return
	if not _wave_manager.has_method("register_wake_impulse"):
		return

	var speed: float = absf(forward_speed)
	if water_contact < 0.15 or speed < wake_min_speed or _wake_timer > 0.0:
		return

	var intensity: float = clampf((speed - wake_min_speed) / 12.0, 0.0, 1.0)
	var right: Vector3 = global_transform.basis.x
	right.y = 0.0
	if right.length_squared() > 0.0001:
		right = right.normalized()
	else:
		right = Vector3.RIGHT
	var lateral_speed: float = absf(linear_velocity.dot(right))
	var drift: float = clampf(lateral_speed / maxf(speed, 0.1), 0.0, 1.0)

	_wake_timer = lerpf(0.12, 0.10, intensity)
	var strength: float = wake_amplitude * (0.5 + 0.9 * intensity) * (1.0 + drift * 0.9)
	_wave_manager.call(
		"register_wake_impulse",
		global_position - forward * 1.05,
		strength,
		wake_radius,
		wake_speed,
		wake_wavelength,
		wake_lifetime_sec,
		simulation_time
	)


## Stronger ring when the hull slams back into the water after a jump.
func _spawn_landing_wake() -> void:
	if _wave_manager == null or not _wave_manager.has_method("register_wake_impulse"):
		return
	if _airborne_time < 0.30:
		return
	var impact: float = maxf(-linear_velocity.y, 0.0)
	_play_splash_audio(impact)
	_muffle_timer = maxf(_muffle_timer, 0.4)
	var strength: float = clampf(0.35 + impact * 0.06, 0.35, 1.25)
	_wave_manager.call(
		"register_wake_impulse",
		global_position,
		strength,
		11.0,
		3.2,
		6.0,
		1.6,
		simulation_time
	)
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	_wave_manager.call(
		"register_wake_impulse",
		global_position + forward * bow_offset,
		strength * 0.6,
		8.0,
		3.4,
		5.0,
		1.3,
		simulation_time,
		Vector2(forward.x, forward.z)
	)


## Water-carving loop plus, for the classic jet ski only, the motor and boost
## loops. Dolphin and shark riders currently have no motor sound; the loops are
## simply not created for them.
func _setup_audio() -> void:
	var audio: AudioManager = AudioManager.instance
	if audio == null:
		return
	_carve_player = audio.play_loop(AudioManager.Event.CARVE, self, -40.0)
	_sync_engine_audio()


func _uses_engine_audio() -> bool:
	return get_watercraft_variant() == Watercraft.JETSKI


func _sync_engine_audio() -> void:
	if not _uses_engine_audio():
		_free_audio_player(_engine_player)
		_free_audio_player(_boost_player)
		_engine_player = null
		_boost_player = null
		_audio_muffled = false
		return
	if _engine_player != null:
		return
	var audio: AudioManager = AudioManager.instance
	if audio == null:
		return
	_engine_player = audio.play_loop(AudioManager.Event.ENGINE, self, -34.0)
	_boost_player = audio.play_loop(AudioManager.Event.BOOST, self, -60.0)
	_audio_muffled = false
	if _parked:
		_set_audio_playing(false)


func _free_audio_player(player: AudioStreamPlayer3D) -> void:
	if player == null:
		return
	player.stop()
	player.stream = null
	if player.get_parent() != null:
		player.get_parent().remove_child(player)
	player.queue_free()


func _update_audio(
	delta: float,
	forward: Vector3,
	forward_speed: float,
	water_contact: float,
	boosting: bool
) -> void:
	_muffle_timer = maxf(_muffle_timer - delta, 0.0)
	var muffled: bool = _muffle_timer > 0.0
	if muffled != _audio_muffled:
		_audio_muffled = muffled
		var bus: StringName = &"Master"
		if muffled:
			var audio: AudioManager = AudioManager.instance
			if audio != null:
				bus = audio.get_muffled_bus()
		for player: AudioStreamPlayer3D in [_engine_player, _boost_player, _carve_player]:
			if player != null:
				player.bus = bus

	var speed: float = absf(forward_speed)
	var speed_norm: float = clampf(speed / 22.0, 0.0, 1.0)
	var throttle: float = clampf(controls.throttle, 0.0, 1.0)
	var wet: bool = water_contact > 0.05

	if _engine_player != null:
		_engine_player.volume_db = lerpf(-26.0, -10.0, maxf(throttle * 0.85, speed_norm * 0.9))
		# Tiefer bleiben statt in die Höhe zu schrauben: eher Harley als Kreissäge.
		_engine_player.pitch_scale = clampf(0.72 + speed_norm * 0.38 + throttle * 0.05, 0.65, 1.25)
		if _boost_player != null:
			_boost_player.volume_db = -9.0 if boosting else -60.0
			# Kein eigener Boost-Sound mehr: exakt derselbe Motor, nur schneller.
			_boost_player.pitch_scale = clampf(_engine_player.pitch_scale * 1.45, 0.9, 1.9)

	if _carve_player != null:
		var drift: float = _drift_ratio(forward, speed)
		var carve_gain: float = 0.0
		if wet:
			carve_gain = clampf(
				drift * 0.8 + clampf(controls.handbrake, 0.0, 1.0) * 0.6,
				0.0,
				1.0
			) * clampf(speed / 12.0, 0.0, 1.0)
		_carve_player.volume_db = lerpf(-40.0, -13.0, carve_gain)
		_carve_player.pitch_scale = 0.9 + carve_gain * 0.5


func _play_splash_audio(impact: float) -> void:
	var audio: AudioManager = AudioManager.instance
	if audio == null:
		return
	var volume: float = clampf(-16.0 + impact * 0.9, -22.0, -2.0)
	var pitch: float = 0.9 + clampf(impact / 22.0, 0.0, 0.5)
	audio.play_one_shot(AudioManager.Event.SPLASH, global_position, volume, pitch)


## Procedural jet-pump spray: a gravity-arcing white stream out of the nozzle,
## scaled by throttle, speed, boost and carving. Emits only while the stern is
## wet, so it switches off cleanly in the air.
func _build_water_jet() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = _make_spray_texture()
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	quad.material = material

	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		Color(0.97, 0.99, 1.0, 0.95),
		Color(0.90, 0.97, 1.0, 0.55),
		Color(0.88, 0.96, 1.0, 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])

	_spray = CPUParticles3D.new()
	_spray.name = "JetSpray"
	_spray.amount = 52
	_spray.lifetime = 0.45
	_spray.local_coords = false
	_spray.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spray.emission_sphere_radius = 0.09
	_spray.direction = Vector3(0.0, 0.35, 1.0)
	_spray.spread = 10.0
	_spray.initial_velocity_min = 4.0
	_spray.initial_velocity_max = 7.0
	_spray.gravity = Vector3(0.0, -9.8, 0.0)
	_spray.scale_amount_min = 0.20
	_spray.scale_amount_max = 0.34
	_spray.color = Color(1.0, 1.0, 1.0, 1.0)
	_spray.color_ramp = ramp
	_spray.mesh = quad
	_spray.position = Vector3(0.0, 0.10, 1.38)
	_spray.emitting = false
	add_child(_spray)


func _update_water_jet(
	forward_speed: float,
	water_contact: float,
	boosting: bool
) -> void:
	if _spray == null:
		return

	var speed: float = absf(forward_speed)
	var throttle: float = clampf(controls.throttle, 0.0, 1.0)
	var nozzle: Vector3 = global_transform * Vector3(0.0, 0.10, 1.38)
	var water: float = _sample_water_height(nozzle, simulation_time)
	var stern_wet: bool = water_contact > 0.08 and water > nozzle.y - 0.45
	var active: bool = stern_wet and (throttle > 0.05 or speed > 1.0 or boosting)
	_spray.emitting = active
	if not active:
		return

	var forward: Vector3 = -global_transform.basis.z
	var drift: float = _drift_ratio(forward, speed)
	var power: float = throttle * 0.55 + clampf(speed / 16.0, 0.0, 1.0) * 0.45
	if boosting:
		power += 0.55
	power += drift * 0.25
	power = clampf(power, 0.0, 1.6)

	_spray.initial_velocity_min = 3.2 + power * 3.2
	_spray.initial_velocity_max = 4.8 + power * 4.8
	_spray.spread = 9.0 + power * 9.0
	_spray.scale_amount_max = 0.34 + power * 0.20
	_spray.direction = Vector3(0.0, 0.30 + power * 0.22, 1.0)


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


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
