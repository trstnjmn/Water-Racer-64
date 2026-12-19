class_name MatchCamera
extends Camera3D
## Rocket League style match camera.
##
## One orbit rig: a yaw angle behind the hull determines the camera position.
## The "stiff" car cam locks that yaw to the hull heading, ball cam swivels the
## same rig toward the ball. Switching modes blends the yaw targets, distance,
## height and look target instead of snapping the camera. A stable heading is
## cached so wall rides, flips and ceiling contact cannot whip the view around.
## The camera stays above the wave surface and inside the glass enclosure.

@export var chase_distance: float = 5.5
@export var chase_height: float = 2.4
@export var ball_cam_distance: float = 6.0
@export var ball_cam_height: float = 2.8
## High stiffness = the stiff / rigid car cam of Rocket League.
@export var camera_stiffness: float = 18.0
## Separate swivel rate for ball cam.
@export var ball_cam_swivel_speed: float = 6.0
@export var transition_speed: float = 3.0
@export var look_deadzone: float = 0.18
@export var look_follow_speed: float = 8.0
@export var look_return_speed: float = 2.5
@export var max_look_yaw: float = 1.75
@export var max_look_pitch_up: float = 0.96
@export var max_look_pitch_down: float = 0.44
@export var min_height_above_water: float = 0.8
@export var base_fov: float = 105.0
@export var fov_speed_boost: float = 8.0
@export var ball_cam_look_delay: float = 1.5
@export var car_cam_look_ahead: float = 8.0
@export var car_cam_look_drop: float = 1.0
## Eigener Gamepad-Kanal dieser Kamera. -1 = Tastatur + Pad 0.
## use_input = false deaktiviert die Kamera, wenn ein anderer View den Input besitzt.
@export var input_device: int = -1
@export var use_input: bool = true

var simulation_time: float = 0.0

var _jet_ski: Node3D
var _ball: Node3D
var _wave_manager: Node
var _look_offset: Vector2 = Vector2.ZERO
var _ball_cam_enabled: bool = false
var _ball_cam_suspended: bool = false
## During kickoff countdown the ball is parked out of play; stay on car cam.
var _countdown_hold: bool = false
var _right_stick_idle_time: float = 0.0
var _snap_next_frame: bool = true
var _cam_yaw: float = 0.0
var _mode_blend: float = 0.0
var _stable_forward: Vector3 = Vector3.FORWARD


func _ready() -> void:
	fov = base_fov
	near = 0.1
	far = 400.0
	_wave_manager = get_node_or_null("/root/WaveManager")
	_ensure_ball_cam_button()
	make_current()


func _ensure_ball_cam_button() -> void:
	if not InputMap.has_action("ball_cam_toggle"):
		InputMap.add_action("ball_cam_toggle")
	for event: InputEvent in InputMap.action_get_events("ball_cam_toggle"):
		if event is InputEventJoypadButton:
			var button: InputEventJoypadButton = event as InputEventJoypadButton
			if button.button_index == JOY_BUTTON_Y:
				return
	var new_event: InputEventJoypadButton = InputEventJoypadButton.new()
	new_event.button_index = JOY_BUTTON_Y
	InputMap.action_add_event("ball_cam_toggle", new_event)


## Sets the two tracked bodies. The ball may be null before it is spawned.
func set_targets(jet_ski: Node3D, ball: Node3D) -> void:
	_jet_ski = jet_ski
	_ball = ball
	_snap_next_frame = true


func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec


func snap_to_target() -> void:
	_snap_next_frame = true


func _toggle_ball_cam() -> void:
	_ball_cam_enabled = not _ball_cam_enabled
	_ball_cam_suspended = false
	_right_stick_idle_time = 0.0


func is_ball_cam_enabled() -> bool:
	return _ball_cam_enabled


## Applies the menu's ball-cam default without treating it as a manual toggle.
func set_ball_cam_enabled(enabled: bool) -> void:
	if _ball_cam_enabled == enabled:
		return
	_ball_cam_enabled = enabled
	_ball_cam_suspended = false
	_right_stick_idle_time = 0.0


func is_ball_cam_active() -> bool:
	return _ball_cam_enabled and not _ball_cam_suspended


## Holds the stiff car cam while the kickoff countdown runs. The chosen ball-cam
## mode itself is untouched, so it engages as soon as the timer expires and the
## ball drops into the pitch.
func set_countdown_hold(enabled: bool) -> void:
	_countdown_hold = enabled


func _process(delta: float) -> void:
	if _jet_ski == null:
		return

	_update_look_offset(delta)
	_update_mode_blend(delta)
	_update_yaw(delta)

	var blend: float = _mode_blend
	var distance: float = lerpf(chase_distance, ball_cam_distance, blend)
	var height: float = lerpf(chase_height, ball_cam_height, blend)
	var forward: Vector3 = _forward_from_yaw(_cam_yaw)
	var target_position: Vector3 = (
		_jet_ski.global_position - forward * distance + Vector3.UP * height
	)
	if _snap_next_frame:
		global_position = target_position
		_snap_next_frame = false
	else:
		global_position = global_position.lerp(
			target_position, clampf(delta * camera_stiffness, 0.0, 1.0)
		)
	_clamp_above_water()
	_clamp_inside_arena()

	look_at(_get_look_target(blend), Vector3.UP)
	_apply_look_offset()
	_update_fov(delta)


func _update_mode_blend(delta: float) -> void:
	var target: float = 1.0 if (is_ball_cam_active() and not _countdown_hold) else 0.0
	_mode_blend = move_toward(_mode_blend, target, delta * transition_speed)


func _update_yaw(delta: float) -> void:
	var car_yaw: float = _get_heading_yaw()
	var ball_yaw: float = _get_ball_yaw()
	var blend: float = _mode_blend
	var desired_yaw: float = _lerp_angle(car_yaw, ball_yaw, blend)
	var stiffness: float = lerpf(camera_stiffness, ball_cam_swivel_speed, blend)
	if _snap_next_frame:
		_cam_yaw = desired_yaw
	else:
		_cam_yaw = _lerp_angle(_cam_yaw, desired_yaw, clampf(delta * stiffness, 0.0, 1.0))


func _get_heading_yaw() -> float:
	var heading: Vector3 = -_jet_ski.global_transform.basis.z
	heading.y = 0.0
	# Beim Flip/Kentern zeigt der Rumpf kurz nach hinten. Der Cache darf dann
	# NICHT aktualisiert werden, sonst schwenkt die Kamera kurz mit um 180°.
	if _attitude_unstable() or heading.length_squared() < 0.04:
		return _yaw_from_forward(_stable_forward)
	heading = heading.normalized()
	_stable_forward = heading
	return _yaw_from_forward(heading)


func _attitude_unstable() -> bool:
	var up_dot: float = _jet_ski.global_transform.basis.y.normalized().dot(Vector3.UP)
	if up_dot < 0.55:
		return true
	if _jet_ski is JetSki:
		if bool(_jet_ski.get("_flip_active")):
			return true
		if float(_jet_ski.get("_jump_hold_timer")) > 0.0:
			return true
	return false


func _get_ball_yaw() -> float:
	if _ball == null:
		return _get_heading_yaw()
	var to_ball: Vector3 = _ball.global_position - _jet_ski.global_position
	to_ball.y = 0.0
	if to_ball.length_squared() < 0.04:
		return _cam_yaw
	return _yaw_from_forward(to_ball.normalized())


func _yaw_from_forward(forward: Vector3) -> float:
	return atan2(-forward.x, -forward.z)


func _forward_from_yaw(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _lerp_angle(from: float, to: float, weight: float) -> float:
	var difference: float = wrapf(to - from, -PI, PI)
	return from + difference * weight


func _get_look_target(blend: float) -> Vector3:
	var forward: Vector3 = _forward_from_yaw(_cam_yaw)
	var car_look: Vector3 = (
		_jet_ski.global_position
		+ forward * car_cam_look_ahead
		- Vector3.UP * car_cam_look_drop
	)
	if _ball == null or blend <= 0.0:
		return car_look
	var ball_look: Vector3 = _ball.global_position + Vector3.UP * 0.3
	return car_look.lerp(ball_look, blend)


func _update_fov(delta: float) -> void:
	var speed: float = 0.0
	if _jet_ski is RigidBody3D:
		speed = (_jet_ski as RigidBody3D).linear_velocity.length()
	var target_fov: float = base_fov + clampf(speed / 30.0, 0.0, 1.0) * fov_speed_boost
	fov = lerpf(fov, target_fov, clampf(delta * camera_stiffness, 0.0, 1.0))


func _update_look_offset(delta: float) -> void:
	var stick: Vector2 = _get_right_stick() if use_input else Vector2.ZERO
	var stick_active: bool = stick.length_squared() > 0.0001

	# Rocket League style: looking with the right stick temporarily suspends ball
	# cam; it re-engages shortly after the stick is released.
	if stick_active:
		_right_stick_idle_time = 0.0
		if _ball_cam_enabled:
			_ball_cam_suspended = true
	else:
		_right_stick_idle_time += delta
		if _ball_cam_suspended and _right_stick_idle_time >= ball_cam_look_delay:
			_ball_cam_suspended = false

	var pitch_scale: float = max_look_pitch_up if stick.y < 0.0 else max_look_pitch_down
	var target: Vector2 = Vector2(stick.x * max_look_yaw, -stick.y * pitch_scale)
	var speed: float = look_follow_speed if stick_active else look_return_speed
	_look_offset = _look_offset.move_toward(target, speed * delta)
	_look_offset.x = clampf(_look_offset.x, -max_look_yaw, max_look_yaw)
	_look_offset.y = clampf(_look_offset.y, -max_look_pitch_down, max_look_pitch_up)


## Nur der dieser Kamera zugewiesene Spieler darf Ball-Cam und Look bedienen.
func _unhandled_input(event: InputEvent) -> void:
	if not use_input:
		return
	if event is InputEventKey:
		if input_device > 0:
			return
		var key: InputEventKey = event as InputEventKey
		if (
			key.pressed and not key.is_echo()
			and key.physical_keycode == KEY_C
		):
			_toggle_ball_cam()
	elif event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event as InputEventJoypadButton
		if button.button_index != JOY_BUTTON_Y or not button.pressed:
			return
		var expected: int = input_device if input_device >= 0 else 0
		if button.device == expected:
			_toggle_ball_cam()


func _get_right_stick() -> Vector2:
	var device: int = input_device if input_device >= 0 else 0
	if not Input.get_connected_joypads().has(device):
		return Vector2.ZERO
	return Vector2(
		_apply_axis_deadzone(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)),
		_apply_axis_deadzone(Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y))
	)


func _apply_axis_deadzone(value: float) -> float:
	if absf(value) < look_deadzone:
		return 0.0
	var scaled: float = (absf(value) - look_deadzone) / (1.0 - look_deadzone)
	return signf(value) * scaled


func _apply_look_offset() -> void:
	if is_zero_approx(_look_offset.x) and is_zero_approx(_look_offset.y):
		return
	rotate_y(_look_offset.x)
	rotate_x(_look_offset.y)


func _clamp_above_water() -> void:
	if _wave_manager == null or not _wave_manager.has_method("get_wave_height"):
		return

	var result: Variant = _wave_manager.call("get_wave_height", global_position, simulation_time)
	var water_height: float = 0.0
	var type_id: int = typeof(result)
	if type_id == TYPE_FLOAT:
		water_height = result as float
	elif type_id == TYPE_INT:
		water_height = float(result)
	global_position.y = maxf(global_position.y, water_height + min_height_above_water)


## Keeps the chase rig inside the glass box instead of letting it clip through
## a wall or the ceiling on a wall ride.
func _clamp_inside_arena() -> void:
	var margin: float = 1.2
	global_position.x = clampf(
		global_position.x, -WaveArena.HALF_WIDTH + margin, WaveArena.HALF_WIDTH - margin
	)
	global_position.z = clampf(
		global_position.z, -WaveArena.HALF_LENGTH + margin, WaveArena.HALF_LENGTH - margin
	)
	global_position.y = minf(global_position.y, WaveArena.WALL_TOP - margin)
