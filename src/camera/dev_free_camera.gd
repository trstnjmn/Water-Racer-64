class_name DevFreeCamera
extends Camera3D
## Toggleable developer free camera with an angled bird's-eye overview.
##
## F8 (or a dev-panel button) switches to it: it immediately takes a high,
## diagonal view over the whole pitch. Movement uses raw key events with an own
## held-state (WASD / Q-E / arrow keys), so it does not depend on runtime
## InputMap action matching or on GUI focus. Looking works with the right mouse
## button, a gamepad's right stick or the arrow keys; left stick also moves.
## Deactivating hands current back to the MatchCamera; neither camera calls
## make_current() while the other owns the viewport.

const TOGGLE_ACTION: StringName = &"dev_free_cam_toggle"

const OVERVIEW_POSITION: Vector3 = Vector3(0.0, 70.0, 95.0)
const OVERVIEW_TARGET: Vector3 = Vector3(0.0, 0.0, 0.0)

@export var move_speed: float = 40.0
@export var fast_multiplier: float = 2.5
@export var look_speed: float = 1.8
@export var mouse_sensitivity: float = 0.0035
@export var stick_deadzone: float = 0.18
@export var overview_fov: float = 75.0

var _match_camera: MatchCamera = null
var _active: bool = false
var _dragging: bool = false
var _yaw: float = 0.0
var _pitch: float = 0.0
## Keycode -> pressed, maintained from _input() so the camera always reacts.
var _held: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	near = 0.1
	far = 800.0
	fov = overview_fov
	if not InputMap.has_action(TOGGLE_ACTION):
		InputMap.add_action(TOGGLE_ACTION)
	var toggle_key: InputEventKey = InputEventKey.new()
	toggle_key.physical_keycode = KEY_F8
	if InputMap.action_get_events(TOGGLE_ACTION).is_empty():
		InputMap.action_add_event(TOGGLE_ACTION, toggle_key)


func setup(match_camera: MatchCamera) -> void:
	_match_camera = match_camera


func is_active() -> bool:
	return _active


func set_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	_held.clear()
	if active:
		global_position = OVERVIEW_POSITION
		look_at(OVERVIEW_TARGET, Vector3.UP)
		_yaw = global_rotation.y
		_pitch = clampf(global_rotation.x, -1.4, 1.4)
		make_current()
	else:
		_dragging = false
		if _match_camera != null and is_instance_valid(_match_camera):
			_match_camera.make_current()


func toggle() -> void:
	set_active(not _active)


func _axis(value: float) -> float:
	if absf(value) < stick_deadzone:
		return 0.0
	return signf(value) * (absf(value) - stick_deadzone) / (1.0 - stick_deadzone)


func _held_key(code: Key) -> bool:
	return bool(_held.get(code, false))


## Raw key handling: no InputMap action needed, no GUI-focus dependency.
func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		var code: Key = key.physical_keycode
		if code == 0:
			code = key.keycode
		if _is_move_key(code):
			_held[code] = key.pressed
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = button.pressed
	elif event is InputEventMouseMotion and _dragging:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw -= motion.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - motion.relative.y * mouse_sensitivity, -1.4, 1.4)


func _is_move_key(code: Key) -> bool:
	match code:
		KEY_W, KEY_S, KEY_A, KEY_D, KEY_Q, KEY_E, KEY_I, KEY_K, KEY_J, KEY_L, \
		KEY_U, KEY_O, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT, KEY_SPACE, KEY_CTRL:
			return true
	return false


func _process(delta: float) -> void:
	if not _active:
		return
	var move: Vector3 = Vector3.ZERO
	# WASD / IJKL and arrow keys: forward / back / strafe.
	if _held_key(KEY_W) or _held_key(KEY_I) or _held_key(KEY_UP):
		move.z -= 1.0
	if _held_key(KEY_S) or _held_key(KEY_K) or _held_key(KEY_DOWN):
		move.z += 1.0
	if _held_key(KEY_A) or _held_key(KEY_J) or _held_key(KEY_LEFT):
		move.x -= 1.0
	if _held_key(KEY_D) or _held_key(KEY_L) or _held_key(KEY_RIGHT):
		move.x += 1.0
	# Q/E or U/O or Ctrl/Space: down / up.
	if _held_key(KEY_E) or _held_key(KEY_U) or _held_key(KEY_SPACE):
		move.y += 1.0
	if _held_key(KEY_Q) or _held_key(KEY_O) or _held_key(KEY_CTRL):
		move.y -= 1.0

	var joypads: Array[int] = Input.get_connected_joypads()
	if not joypads.is_empty():
		var device: int = joypads[0]
		move.x += _axis(Input.get_joy_axis(device, JOY_AXIS_LEFT_X))
		move.z += _axis(Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		_yaw -= _axis(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)) * look_speed * delta
		_pitch = clampf(
			_pitch - _axis(Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)) * look_speed * delta,
			-1.4, 1.4
		)

	global_rotation = Vector3(_pitch, _yaw, 0.0)
	var forward: Vector3 = -global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var speed: float = move_speed
	if _held_key(KEY_SHIFT) or Input.is_key_pressed(KEY_SHIFT):
		speed *= fast_multiplier
	global_position += (
		right * move.x + forward * -move.z + Vector3.UP * move.y
	) * speed * delta
