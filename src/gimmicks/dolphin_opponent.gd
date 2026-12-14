class_name DolphinOpponent
extends GimmickBase
## Agile dolphin challenger for 1v1 / sandbox play.
##
## Chases the ball with a weaving orbit, jumps and flips to reach high balls and
## head-butts the ball through a temporary Area3D hitbox. Its movement is
## clamped to the inside of the glass box instead of colliding with the arena,
## so the authored arena colliders stay untouched.

@export var swim_speed: float = 11.0
@export var agility: float = 2.6
@export var orbit_gain: float = 5.0
## Orbit fades out near the ball so the dolphin cannot circle underneath it.
@export var orbit_min_distance: float = 7.0
@export var stuck_distance: float = 4.0
@export var stuck_time_sec: float = 1.2
@export var retreat_sec: float = 0.9
@export var retreat_speed: float = 13.0
@export var wall_margin: float = 5.0
## Authored dolphin.glb faces +Z while Godot forward is -Z.
@export var model_yaw_offset_degrees: float = 180.0
@export var wake_amplitude: float = 0.16
@export var wake_radius: float = 20.0
@export var wake_lifetime_sec: float = 2.0
@export var wake_interval_sec: float = 0.6

@export_group("Hitbox")
@export var hitbox_radius: float = 2.2
@export var hit_impulse: float = 12.0
@export var hit_cooldown_sec: float = 1.0

@export_group("Jump & Flip")
@export var jump_ball_distance: float = 14.0
@export var jump_ball_height: float = 1.2
@export var jump_impulse: float = 9.0
@export var jump_gravity: float = 18.0
@export var flip_duration: float = 0.7
@export var jump_cooldown_sec: float = 3.5
## Periodically launch the ball upward with a flip, even if it is not floating.
@export var flip_interval_sec: float = 6.0
@export var flip_ball_distance: float = 10.0
@export var flip_lift_impulse: float = 18.0

var _velocity: Vector3 = Vector3.ZERO
var _wake_timer: float = 0.0
var _hit_area: Area3D = null
var _hit_timer: float = 0.0
var _jump_timer: float = 0.0
var _jump_cooldown: float = 0.0
var _vy: float = 0.0
var _flipping: bool = false
var _stuck_timer: float = 0.0
var _retreat_timer: float = 0.0
var _retreat_dir: Vector3 = Vector3.ZERO
var _flip_timer: float = 0.0
var _flip_angle: float = 0.0
var _rig: AnimalRig


func _ready() -> void:
	# Basis auf Wasserhoehe: der Knoten sitzt 0.45 m ueber der Oberflaeche.
	if not attach_model("dolphin.glb", 5.0, -0.45):
		build_dolphin(visual_root(), material(Color(0.18, 0.42, 0.62)))
	visual_root().rotation.y = deg_to_rad(model_yaw_offset_degrees)
	var mesh: MeshInstance3D = first_visual_mesh()
	if mesh != null:
		_rig = AnimalRig.create(mesh, 2)
		_rig.swim_speed = 7.0
		_rig.swim_amplitude = 0.28
	_build_hitbox()
	visible = false


func _build_hitbox() -> void:
	_hit_area = Area3D.new()
	_hit_area.name = "DolphinHitbox"
	_hit_area.collision_layer = 0
	_hit_area.collision_mask = 2
	_hit_area.monitoring = true
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = hitbox_radius
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	_hit_area.add_child(collision)
	add_child(_hit_area)
	_hit_area.body_entered.connect(_on_hit_entered)


func activate() -> void:
	active = true
	_velocity = Vector3.ZERO
	_wake_timer = 0.0
	_hit_timer = 0.0
	_jump_timer = 0.0
	_jump_cooldown = 0.0
	_vy = 0.0
	_flipping = false
	_stuck_timer = 0.0
	_retreat_timer = 0.0
	_retreat_dir = Vector3.ZERO
	_flip_timer = flip_interval_sec
	_flip_angle = 0.0
	visual_root().rotation = Vector3(0.0, deg_to_rad(model_yaw_offset_degrees), 0.0)
	visible = true
	global_position = Vector3(0.0, water_height(Vector3.ZERO) + 0.45, 12.0)
	_set_hitbox_enabled(true)


func _set_hitbox_enabled(enabled: bool) -> void:
	if _hit_area != null and is_instance_valid(_hit_area):
		_hit_area.monitoring = enabled


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	activate()


func reset() -> void:
	_velocity = Vector3.ZERO
	_wake_timer = 0.0
	_hit_timer = 0.0
	_jump_timer = 0.0
	_jump_cooldown = 0.0
	_vy = 0.0
	_flipping = false
	_stuck_timer = 0.0
	_retreat_timer = 0.0
	_retreat_dir = Vector3.ZERO
	_flip_timer = flip_interval_sec
	_flip_angle = 0.0
	visual_root().rotation = Vector3(0.0, deg_to_rad(model_yaw_offset_degrees), 0.0)
	visible = false
	_set_hitbox_enabled(false)


func tick(delta: float) -> void:
	if not active:
		return
	if _rig != null:
		_rig.swim(delta, 1.0 + _velocity.length() / 11.0)
	var target: Vector3 = Vector3.ZERO
	if ball != null and is_instance_valid(ball):
		target = ball.global_position
	var flat: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var flat_distance: float = flat.length()
	_flip_timer = maxf(_flip_timer - delta, 0.0)
	var desired: Vector3 = Vector3.ZERO
	if _retreat_timer > 0.0:
		# Back away from a ball we have been circling under.
		_retreat_timer -= delta
		desired = _retreat_dir * retreat_speed
		if _retreat_timer <= 0.0:
			_stuck_timer = 0.0
	else:
		if flat.length_squared() > 0.01:
			desired = flat.normalized() * swim_speed
			# Orbit only at a distance; near the ball it would spin in place.
			var orbit_weight: float = smoothstep(
				orbit_min_distance, orbit_min_distance * 2.0, flat_distance
			)
			if orbit_weight > 0.0:
				var orbit: Vector3 = Vector3(-flat.z, 0.0, flat.x).normalized()
				desired += orbit * sin(clock * 0.9) * orbit_gain * orbit_weight
		if flat_distance < stuck_distance:
			_stuck_timer += delta
			if _stuck_timer >= stuck_time_sec:
				_start_retreat()
				desired = _retreat_dir * retreat_speed
		else:
			_stuck_timer = maxf(_stuck_timer - delta * 2.0, 0.0)
	_velocity = _velocity.lerp(desired, clampf(delta * agility, 0.0, 1.0))

	var limit_x: float = WaveArena.HALF_WIDTH - wall_margin
	var limit_z: float = WaveArena.HALF_LENGTH - wall_margin
	var next_x: float = clampf(global_position.x + _velocity.x * delta, -limit_x, limit_x)
	var next_z: float = clampf(global_position.z + _velocity.z * delta, -limit_z, limit_z)
	var surface_y: float = water_height(Vector3(next_x, 0.0, next_z)) + 0.45
	global_position.x = next_x
	global_position.z = next_z

	_update_jump(delta, target, surface_y)
	if _jump_timer > 0.0:
		_vy -= jump_gravity * delta
		global_position.y = maxf(global_position.y + _vy * delta, surface_y)
		_jump_timer -= delta
		if _flipping:
			# Set the full Euler rotation explicitly: rotate_x() on a model with
			# a 180 degree yaw offset leaves residual Z tilt after a full flip,
			# which made the dolphin keep swimming upside down.
			_flip_angle += TAU * delta / maxf(flip_duration, 0.01)
			visual_root().rotation = Vector3(
				_flip_angle, deg_to_rad(model_yaw_offset_degrees), 0.0
			)
		if _jump_timer <= 0.0 or (_vy < 0.0 and global_position.y <= surface_y + 0.01):
			_end_jump()
	else:
		global_position.y = surface_y
		_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)

	_apply_wave_attitude()

	_hit_timer = maxf(_hit_timer - delta, 0.0)
	# body_entered only fires when the ball enters the area. A ball that sits
	# inside the hitbox (e.g. after a reset) would never be touched, so also
	# check the overlap every tick; the cooldown prevents double hits.
	if _hit_timer <= 0.0 and ball != null and is_instance_valid(ball):
		var to_ball: Vector3 = ball.global_position - global_position
		if (
			Vector2(to_ball.x, to_ball.z).length() <= hitbox_radius + GameBall.BALL_RADIUS
			and absf(to_ball.y) < 5.0
		):
			_apply_hit(ball)
	_wake_timer -= delta
	if _wake_timer <= 0.0:
		_wake_timer = wake_interval_sec
		emit_wave(global_position, wake_amplitude, wake_radius, wake_lifetime_sec)


## Auf dem Wasser folgt die Koerperhaltung der Wellen_normale; waehrend eines
## Sprungs bleibt nur der Yaw, die Flip-Rotation sitzt im Visual-Root.
func _apply_wave_attitude() -> void:
	var yaw: float = global_rotation.y
	if _velocity.length_squared() > 0.01:
		yaw = atan2(-_velocity.x, -_velocity.z)
	if _jump_timer > 0.0:
		global_rotation.y = yaw
		return
	var normal: Vector3 = water_normal(global_position)
	global_rotation = Vector3(
		clampf(normal.z * 0.40, -0.30, 0.30),
		yaw,
		clampf(-normal.x * 0.40, -0.30, 0.30)
	)


func _update_jump(_delta: float, target: Vector3, _surface_y: float) -> void:
	if _jump_timer > 0.0 or _jump_cooldown > 0.0 or _retreat_timer > 0.0:
		return
	if ball == null or not is_instance_valid(ball):
		return
	var flat_distance: float = Vector2(
		target.x - global_position.x, target.z - global_position.z
	).length()
	# A high ball is flipped on sight; otherwise flip periodically whenever the
	# ball is close enough, so it regularly gets launched instead of circled.
	var high_ball: bool = target.y - global_position.y >= jump_ball_height
	if not high_ball and (_flip_timer > 0.0 or flat_distance > flip_ball_distance):
		return
	_launch()
	_flip_timer = flip_interval_sec


func _launch() -> void:
	_jump_timer = 2.0 * jump_impulse / maxf(jump_gravity, 0.01)
	_vy = jump_impulse
	_flipping = true


## Breaks a circle under the ball: swim away briefly, then re-approach.
func _start_retreat() -> void:
	_stuck_timer = 0.0
	_retreat_timer = retreat_sec
	var ball_pos: Vector3 = (
		ball.global_position if ball != null and is_instance_valid(ball) else Vector3.ZERO
	)
	var away: Vector3 = Vector3(
		global_position.x - ball_pos.x, 0.0,
		global_position.z - ball_pos.z
	)
	if away.length_squared() < 0.01:
		away = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
	_retreat_dir = away.normalized().rotated(
		Vector3.UP, _rng.randf_range(-0.6, 0.6)
	)
	if _jump_timer > 0.0:
		_end_jump()


func _end_jump() -> void:
	_jump_timer = 0.0
	_vy = 0.0
	_flipping = false
	_flip_angle = 0.0
	# Land upright on every axis, then restore the model's yaw correction.
	visual_root().rotation = Vector3(0.0, deg_to_rad(model_yaw_offset_degrees), 0.0)
	_jump_cooldown = jump_cooldown_sec
	emit_wave(global_position, wake_amplitude * 1.5, wake_radius, wake_lifetime_sec)


func _on_hit_entered(body: Node3D) -> void:
	if not active or _hit_timer > 0.0:
		return
	if not (body is GameBall):
		return
	_apply_hit(body as GameBall)


func _apply_hit(target: GameBall) -> void:
	if target == null or not is_instance_valid(target) or _hit_timer > 0.0:
		return
	_hit_timer = hit_cooldown_sec
	# A flip hit launches the ball sharply upward; a normal touch stays flat.
	var lift: float = 0.35
	var impulse: float = hit_impulse
	if _flipping:
		lift = 1.1
		impulse = flip_lift_impulse
	# The ball's water drag is strong enough to cancel an impulse in one physics
	# tick; lift it clear of the surface for every hit so the impact is felt.
	target.freeze = false
	target.global_position.y = maxf(target.global_position.y, 3.0)
	var direction: Vector3 = Vector3(
		target.global_position.x - global_position.x,
		lift,
		target.global_position.z - global_position.z
	).normalized()
	target.apply_central_impulse(direction * impulse * target.mass)
	emit_wave(global_position, wake_amplitude * 2.0, wake_radius, wake_lifetime_sec)
	play_cue(AudioManager.Event.BALL_HIT, -6.0)
