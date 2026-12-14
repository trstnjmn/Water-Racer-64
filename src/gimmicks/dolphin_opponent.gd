class_name DolphinOpponent
extends GimmickBase
## Agile dolphin challenger for 1v1 / sandbox play.
##
## Chases the ball with a weaving orbit, injects small wake impulses and is
## clamped to the inside of the glass box instead of colliding with it, so the
## authored arena colliders stay untouched.

@export var swim_speed: float = 11.0
@export var agility: float = 2.6
@export var orbit_gain: float = 5.0
@export var wall_margin: float = 5.0
@export var wake_amplitude: float = 0.16
@export var wake_radius: float = 20.0
@export var wake_lifetime_sec: float = 2.0
@export var wake_interval_sec: float = 0.6

var _velocity: Vector3 = Vector3.ZERO
var _wake_timer: float = 0.0


func _ready() -> void:
	if not attach_model("dolphin.glb", 5.0, -0.7):
		build_dolphin(visual_root(), material(Color(0.18, 0.42, 0.62)))
	visible = false


func activate() -> void:
	active = true
	_velocity = Vector3.ZERO
	_wake_timer = 0.0
	visible = true
	global_position = Vector3(0.0, water_height(Vector3.ZERO) + 0.45, 12.0)


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	activate()


func reset() -> void:
	_velocity = Vector3.ZERO
	_wake_timer = 0.0
	visible = false


func tick(delta: float) -> void:
	if not active:
		return
	var target: Vector3 = Vector3.ZERO
	if ball != null and is_instance_valid(ball):
		target = ball.global_position
	var flat: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var desired: Vector3 = Vector3.ZERO
	if flat.length_squared() > 0.01:
		desired = flat.normalized() * swim_speed
		var orbit: Vector3 = Vector3(-flat.z, 0.0, flat.x).normalized()
		desired += orbit * sin(clock * 0.9) * orbit_gain
	_velocity = _velocity.lerp(desired, clampf(delta * agility, 0.0, 1.0))

	var limit_x: float = WaveArena.HALF_WIDTH - wall_margin
	var limit_z: float = WaveArena.HALF_LENGTH - wall_margin
	var next_x: float = clampf(global_position.x + _velocity.x * delta, -limit_x, limit_x)
	var next_z: float = clampf(global_position.z + _velocity.z * delta, -limit_z, limit_z)
	global_position = Vector3(
		next_x,
		water_height(Vector3(next_x, 0.0, next_z)) + 0.45,
		next_z
	)
	if _velocity.length_squared() > 0.01:
		global_rotation.y = atan2(-_velocity.x, -_velocity.z)

	_wake_timer -= delta
	if _wake_timer <= 0.0:
		_wake_timer = wake_interval_sec
		emit_wave(global_position, wake_amplitude, wake_radius, wake_lifetime_sec)
