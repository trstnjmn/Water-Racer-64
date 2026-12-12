class_name MatchCamera
extends Camera3D
## Reusable Wave League match camera.
##
## Follows the jet-ski by default, toggles to a ball-cam that keeps both the ball
## and the jet-ski in frame, supports free look with the right stick and glides
## back to the chase pose when the stick is released. The camera is kept above
## the wave surface so free look cannot dive underwater.

@export var chase_distance: float = 5.5
@export var chase_height: float = 3.0
@export var ball_cam_distance: float = 7.5
@export var ball_cam_height: float = 4.5
@export var camera_smoothing: float = 4.0
@export var look_deadzone: float = 0.18
@export var look_follow_speed: float = 8.0
@export var look_return_speed: float = 2.5
@export var max_look_yaw: float = 1.75
@export var max_look_pitch_up: float = 0.96
@export var max_look_pitch_down: float = 0.44
@export var min_height_above_water: float = 0.8
@export var base_fov: float = 70.0
@export var fov_speed_boost: float = 10.0
@export var ball_cam_look_delay: float = 1.5

var simulation_time: float = 0.0

var _jet_ski: Node3D
var _ball: Node3D
var _wave_manager: Node
var _look_offset: Vector2 = Vector2.ZERO
var _ball_cam_enabled: bool = false
var _ball_cam_suspended: bool = false
var _right_stick_idle_time: float = 0.0
var _snap_next_frame: bool = true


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
	_snap_next_frame = true


func is_ball_cam_enabled() -> bool:
	return _ball_cam_enabled


func is_ball_cam_active() -> bool:
	return _ball_cam_enabled and not _ball_cam_suspended


func _process(delta: float) -> void:
	if _jet_ski == null:
		return

	if Input.is_action_just_pressed("ball_cam_toggle"):
		_toggle_ball_cam()

	_update_look_offset(delta)

	var target_position: Vector3 = _get_target_position()
	if _snap_next_frame:
		global_position = target_position
		_snap_next_frame = false
	else:
		global_position = global_position.lerp(
			target_position,
			clampf(delta * camera_smoothing, 0.0, 1.0)
		)
	_clamp_above_water()

	look_at(_get_look_target(), Vector3.UP)
	_apply_look_offset()
	_update_fov(delta)


func _update_fov(delta: float) -> void:
	var speed: float = 0.0
	if _jet_ski is RigidBody3D:
		speed = (_jet_ski as RigidBody3D).linear_velocity.length()
	var target_fov: float = base_fov + clampf(speed / 30.0, 0.0, 1.0) * fov_speed_boost
	fov = lerpf(fov, target_fov, clampf(delta * camera_smoothing, 0.0, 1.0))


func _get_horizontal_forward() -> Vector3:
	var forward: Vector3 = -_jet_ski.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3.FORWARD
	return forward.normalized()


func _get_target_position() -> Vector3:
	var forward: Vector3 = _get_horizontal_forward()
	var distance: float = chase_distance
	var height: float = chase_height
	if is_ball_cam_active():
		distance = ball_cam_distance
		height = ball_cam_height
	return _jet_ski.global_position - forward * distance + Vector3.UP * height


func _get_look_target() -> Vector3:
	# Rocket League style: ball cam keeps the ball centered while the camera
	# stays behind the jet-ski; normal cam looks ahead of the hull.
	if is_ball_cam_active() and _ball != null:
		return _ball.global_position + Vector3.UP * 0.3
	var forward: Vector3 = _get_horizontal_forward()
	return _jet_ski.global_position + forward * 1.5 + Vector3.UP * 0.5


func _update_look_offset(delta: float) -> void:
	var stick: Vector2 = _get_right_stick()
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
			_snap_next_frame = true

	var pitch_scale: float = max_look_pitch_up if stick.y < 0.0 else max_look_pitch_down
	var target: Vector2 = Vector2(stick.x * max_look_yaw, -stick.y * pitch_scale)
	var speed: float = look_follow_speed if stick_active else look_return_speed
	_look_offset = _look_offset.move_toward(target, speed * delta)
	_look_offset.x = clampf(_look_offset.x, -max_look_yaw, max_look_yaw)
	_look_offset.y = clampf(_look_offset.y, -max_look_pitch_down, max_look_pitch_up)


func _get_right_stick() -> Vector2:
	var joypads: Array[int] = Input.get_connected_joypads()
	if joypads.is_empty():
		return Vector2.ZERO
	var device: int = joypads[0]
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
