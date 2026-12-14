class_name DolphinWaves
extends GimmickBase
## A dolphin crosses the water area from a randomly chosen side and leaves
## visible wave impulses behind. It sometimes leaps out with a flip and can
## head-butt the ball through a temporary hitbox.
##
## Purely kinematic + Area3D: it never modifies the authored arena colliders.

@export var crossing_speed: float = 14.0
@export var wave_amplitude: float = 0.28
@export var wave_radius: float = 34.0
@export var wave_lifetime_sec: float = 3.0
@export var wave_interval_sec: float = 0.35
@export var repeat_interval_sec: float = 14.0
@export var route_reach: float = 46.0
## Authored dolphin.glb faces +Z while Godot forward is -Z; 180 degrees
## compensate that. The node itself is rotated towards its travel direction.
@export var model_yaw_offset_degrees: float = 180.0

@export_group("Hitbox")
@export var hitbox_radius: float = 2.5
@export var hit_impulse: float = 7.0
@export var hit_cooldown_sec: float = 1.0

@export_group("Jump & Flip")
@export var jump_impulse: float = 9.0
@export var jump_gravity: float = 18.0
@export var flip_duration: float = 0.7
@export var jump_interval_sec: float = 5.0

var _crossing: bool = false
var _route_start: Vector2 = Vector2.ZERO
var _route_end: Vector2 = Vector2.ZERO
var _route_direction: Vector2 = Vector2.RIGHT
var _route_length: float = 1.0
var _travel: float = 0.0
var _wave_timer: float = 0.0
var _repeat_timer: float = 0.0
var _hit_area: Area3D = null
var _hit_timer: float = 0.0
var _jump_timer: float = 0.0
var _jump_cooldown: float = 0.0
var _vy: float = 0.0
var _flipping: bool = false
var _flip_angle: float = 0.0
var _previous_point: Vector2 = Vector2.ZERO
var _rig: AnimalRig


func _ready() -> void:
	# Basis auf Wasserhoehe: der Knoten sitzt 0.45 m ueber der Oberflaeche.
	if not attach_model("dolphin.glb", 6.0, -0.45):
		build_dolphin(visual_root(), material(Color(0.32, 0.55, 0.72)))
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
	_repeat_timer = 2.0
	visible = false
	_set_hitbox_enabled(false)


func _set_hitbox_enabled(enabled: bool) -> void:
	if _hit_area != null and is_instance_valid(_hit_area):
		_hit_area.monitoring = enabled


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	active = true
	_start_crossing()


func reset() -> void:
	_crossing = false
	_travel = 0.0
	_wave_timer = 0.0
	_repeat_timer = repeat_interval_sec
	_hit_timer = 0.0
	_jump_timer = 0.0
	_jump_cooldown = 0.0
	_vy = 0.0
	_flipping = false
	_flip_angle = 0.0
	_previous_point = Vector2.ZERO
	visual_root().rotation.x = 0.0
	visible = false
	_set_hitbox_enabled(false)


func tick(delta: float) -> void:
	if not active:
		return
	if _rig != null:
		_rig.swim(delta, 1.0 + crossing_speed / 14.0)
	if _crossing:
		_travel += crossing_speed * delta
		var progress: float = clampf(_travel / _route_length, 0.0, 1.0)
		# Leichtes Wiegen quer zur Route, damit der Delfin nicht wie auf einer
		# Schiene durch das Wellenfeld zieht. Alles aus dem geteilten Clock.
		var side: Vector2 = Vector2(-_route_direction.y, _route_direction.x)
		var sway: float = (
			sin(clock * 0.7 + _route_start.x * 0.05) * 1.8
			+ sin(clock * 1.3 + _route_start.y * 0.04) * 0.9
		)
		var point: Vector2 = _route_start.lerp(_route_end, progress) + side * sway
		var heading: Vector2 = point - _previous_point
		if heading.length_squared() < 0.0001:
			heading = _route_direction
		heading = heading.normalized()
		_previous_point = point
		var surface_y: float = water_height(Vector3(point.x, 0.0, point.y)) + 0.45
		global_position.x = point.x
		global_position.z = point.y
		_apply_wave_attitude(heading)


		_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
		if _jump_timer > 0.0:
			_vy -= jump_gravity * delta
			global_position.y = maxf(global_position.y + _vy * delta, surface_y)
			_jump_timer -= delta
			if _flipping:
				_flip_angle += TAU * delta / maxf(flip_duration, 0.01)
				visual_root().rotation.x = _flip_angle
			if _jump_timer <= 0.0 or (_vy < 0.0 and global_position.y <= surface_y + 0.01):
				_end_jump()
		else:
			global_position.y = surface_y
			if _jump_cooldown <= 0.0:
				_start_jump()

		_hit_timer = maxf(_hit_timer - delta, 0.0)
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_wave_timer = wave_interval_sec
			emit_wave(global_position, wave_amplitude, wave_radius, wave_lifetime_sec)
		if progress >= 1.0:
			_crossing = false
			visible = false
			_set_hitbox_enabled(false)
			_repeat_timer = repeat_interval_sec
		return
	_repeat_timer -= delta
	if _repeat_timer <= 0.0:
		_start_crossing()


## Yaw folgt der tatsaechlichen Schwimmrichtung, Pitch/Roll der Wellen_normale
## (gleiche Quelle wie Physik und Shader).
func _apply_wave_attitude(heading: Vector2) -> void:
	var normal: Vector3 = water_normal(global_position)
	var yaw: float = atan2(-heading.x, -heading.y)
	global_rotation = Vector3(
		clampf(normal.z * 0.45, -0.35, 0.35),
		yaw,
		clampf(-normal.x * 0.45, -0.35, 0.35)
	)


## Selects one of four sides plus a random offset so crossings differ each time.
func _start_crossing() -> void:
	var variant: int = _rng.randi_range(0, 3)
	var offset: float = _rng.randf_range(-24.0, 24.0)
	match variant:
		0:
			_route_start = Vector2(-route_reach, offset)
			_route_end = Vector2(route_reach, offset)
		1:
			_route_start = Vector2(route_reach, offset)
			_route_end = Vector2(-route_reach, offset)
		2:
			_route_start = Vector2(offset, route_reach)
			_route_end = Vector2(offset, -route_reach)
		_:
			_route_start = Vector2(offset, -route_reach)
			_route_end = Vector2(offset, route_reach)
	var delta: Vector2 = _route_end - _route_start
	_route_length = maxf(delta.length(), 0.001)
	_route_direction = delta.normalized()
	_travel = 0.0
	_wave_timer = 0.0
	_jump_timer = 0.0
	_jump_cooldown = 0.0
	_vy = 0.0
	_flipping = false
	_flip_angle = 0.0
	visual_root().rotation.x = 0.0
	_crossing = true
	visible = true
	_previous_point = _route_start
	global_position = Vector3(
		_route_start.x, water_height(Vector3(_route_start.x, 0.0, _route_start.y)) + 0.45,
		_route_start.y
	)
	_set_hitbox_enabled(true)
	emit_wave(global_position, wave_amplitude * 1.3, wave_radius, wave_lifetime_sec)


func _start_jump() -> void:
	_jump_timer = 2.0 * jump_impulse / maxf(jump_gravity, 0.01)
	_vy = jump_impulse
	_flipping = true
	emit_wave(global_position, wave_amplitude * 1.5, wave_radius, wave_lifetime_sec)


func _end_jump() -> void:
	_jump_timer = 0.0
	_vy = 0.0
	_flipping = false
	_flip_angle = 0.0
	visual_root().rotation.x = 0.0
	_jump_cooldown = jump_interval_sec
	emit_wave(global_position, wave_amplitude, wave_radius, wave_lifetime_sec)


func _on_hit_entered(body: Node3D) -> void:
	if not active or not _crossing or _hit_timer > 0.0:
		return
	if not (body is GameBall):
		return
	var target: GameBall = body as GameBall
	if not is_instance_valid(target):
		return
	_hit_timer = hit_cooldown_sec
	var direction: Vector3 = Vector3(
		target.global_position.x - global_position.x,
		0.35,
		target.global_position.z - global_position.z
	).normalized()
	target.apply_central_impulse(direction * hit_impulse * target.mass)
	play_cue(AudioManager.Event.BALL_HIT, -10.0)
