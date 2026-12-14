class_name GameBall
extends RigidBody3D
## First playable Wave League ball prototype.

## Gemeldet bei jedem Jetski-Kontakt. MatchManager nutzt es als einzige
## Datenquelle für Tore, Schüsse, Paraden und Ballbesitz (WL-007).
signal ball_touched(ski: Node3D, ball_velocity: Vector3, position: Vector3)
##
## A buoyant rigid sphere that follows the shared Gerstner wave field through
## BuoyancyProbe points, with extra water drag and a speed cap so it stays a
## controllable match ball instead of drifting away like a beach ball. Collisions
## with the jet-ski are handled by normal rigid-body contact restitution.

const BUOYANCY_PROBE_SCRIPT: GDScript = preload("res://src/water/buoyancy_probe.gd")
const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")
const BALL_RADIUS: float = 1.5
const BALL_DIAMETER: float = 3.0
const PATCH_BLUE: Color = Color(0.08, 0.20, 0.45)
const PATCH_ORANGE: Color = Color(0.70, 0.24, 0.08)
const BALL_WHITE: Color = Color(0.99, 0.98, 0.93)

@export var ball_mass: float = 0.12
@export var restitution: float = 0.57
@export var friction: float = 0.7
@export var air_linear_damping: float = 0.06
@export var air_angular_damping: float = 0.1
## Low enough that momentum carries the ball across the surface for a moment;
## buoyancy damping still settles the vertical motion quickly.
@export var water_drag: float = 0.3
@export var max_speed: float = 32.0
## Stärkerer Auftrieb, damit ein Jetski den Ball nicht dauerhaft unterdrücken
## kann. Die höhere Dämpfung verhindert, dass er aus dem Wasser katapultiert.
@export var probe_buoyancy_force: float = 3.2
@export var probe_max_depth: float = 0.65
@export var probe_linear_drag: float = 0.08
@export var probe_angular_drag: float = 1.55
@export var probe_normal_influence: float = 0.11
@export var probe_vertical_damping: float = 1.4
## Ball only loosely follows the wave's vertical motion.
@export_range(0.0, 1.0, 0.05) var probe_wave_follow: float = 0.35
@export var deep_water_lift: float = 6.5
@export var upright_stiffness: float = 60.0
@export var upright_damping: float = 17.0
@export var max_upright_torque: float = 46.0

## Simulation time used for wave sampling. Sandbox/game code can drive it via
## [method set_simulation_time]; otherwise the ball advances its own clock.
var simulation_time: float = 0.0

var _external_time: bool = false
var _wave_manager: Node
var _probes: Array[Node3D] = []
var _was_in_water: bool = false
var _wake_timer: float = 0.0
var _last_vertical_speed: float = 0.0


func _ready() -> void:
	mass = ball_mass
	linear_damp = air_linear_damping
	angular_damp = air_angular_damping
	continuous_cd = true
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	collision_layer = 2
	collision_mask = 1

	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.bounce = restitution
	material.friction = friction
	physics_material_override = material

	_wave_manager = get_node_or_null("/root/WaveManager")

	_build_collision_shape()
	_build_visuals()
	_build_probes()
	body_entered.connect(_on_body_entered)


## Keeps the ball and its probes on the same clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_sync_probe_time()


## Teleports the ball to a fresh kickoff pose and clears its motion.
func reset_state(target_position: Vector3) -> void:
	global_position = target_position
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
	# A reset always yields a live, visible ball. The arena's countdown parking
	# sets freeze/visible afterwards, so that behaviour is preserved.
	freeze = false
	visible = true
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if not _external_time:
		simulation_time += delta
	_sync_probe_time()
	var immersion: float = _get_immersion()
	if immersion > 0.0:
		_apply_water_drag(immersion)
		_apply_upright_assist(immersion)
	_apply_deep_water_lift()
	_clamp_speed()
	_update_wakes(delta, immersion)


## A sphere pushed fully under water gets a predictable central lift, so it
## always resurfaces even if the probe sampling is momentarily unfavourable.
func _apply_deep_water_lift() -> void:
	var water_height: float = _sample_water_height(global_position, simulation_time)
	var depth: float = water_height - global_position.y
	if depth <= 0.0:
		return
	var lift_ratio: float = clampf(depth / BALL_RADIUS, 0.0, 1.0)
	apply_central_force(Vector3.UP * deep_water_lift * lift_ratio)


## One-shot impact sound when a jet-ski hits the ball, scaled by the relative
## speed of the two bodies.
func _on_body_entered(body: Node3D) -> void:
	if not (body is JetSki):
		return
	ball_touched.emit(body, linear_velocity, global_position)
	var audio: AudioManager = AudioManager.instance
	if audio == null:
		return
	var ski: JetSki = body as JetSki
	var relative_speed: float = (linear_velocity - ski.linear_velocity).length()
	if relative_speed < 2.0:
		return
	var strength: float = clampf(relative_speed / 20.0, 0.0, 1.0)
	audio.play_one_shot(
		AudioManager.Event.BALL_HIT,
		global_position,
		lerpf(-20.0, -2.0, strength),
		lerpf(1.25, 0.85, strength)
	)


## Registers wake rings for splashdowns and for fast movement through the water.
func _update_wakes(delta: float, immersion: float) -> void:
	_wake_timer = maxf(_wake_timer - delta, 0.0)
	var in_water: bool = immersion > 0.12

	if in_water and not _was_in_water:
		var impact: float = maxf(-_last_vertical_speed, 0.0)
		if impact > 2.0:
			_register_wake(clampf(impact * 0.06, 0.12, 0.9), 7.0, 1.4)

	if in_water and _wake_timer <= 0.0:
		var planar_speed: float = Vector2(linear_velocity.x, linear_velocity.z).length()
		if planar_speed > 2.5:
			_register_wake(clampf(planar_speed * 0.012, 0.02, 0.12), 5.5, 0.8)
			_wake_timer = clampf(0.28 - planar_speed * 0.008, 0.14, 0.28)

	_was_in_water = in_water
	_last_vertical_speed = linear_velocity.y


func _register_wake(strength: float, radius: float, lifetime_sec: float) -> void:
	if _wave_manager == null or not _wave_manager.has_method("register_wake_impulse"):
		return
	_wave_manager.call(
		"register_wake_impulse",
		global_position,
		strength,
		radius,
		3.2,
		6.0,
		lifetime_sec,
		simulation_time
	)


func _get_immersion() -> float:
	var water_height: float = _sample_water_height(global_position, simulation_time)
	var ball_bottom: float = global_position.y - BALL_RADIUS
	return clampf((water_height - ball_bottom) / BALL_DIAMETER, 0.0, 1.0)


func _apply_water_drag(immersion: float) -> void:
	apply_central_force(-linear_velocity * water_drag * immersion)
	apply_torque(-angular_velocity * water_drag * 0.5 * immersion)


## Keeps the probe side of the ball pointing down when submerged, so a wave
## cannot flip it and trap it under the surface.
func _apply_upright_assist(immersion: float) -> void:
	var up: Vector3 = global_transform.basis.y
	var axis: Vector3 = up.cross(Vector3.UP)
	if axis.length() < 0.01:
		return
	axis = axis.normalized()
	var angle: float = acos(clampf(up.dot(Vector3.UP), -1.0, 1.0))
	var rate: float = angular_velocity.dot(axis)
	var torque: float = clampf(
		angle * upright_stiffness - rate * upright_damping,
		-max_upright_torque,
		max_upright_torque
	)
	apply_torque(axis * torque * immersion)


func _clamp_speed() -> void:
	var speed: float = linear_velocity.length()
	if speed > max_speed:
		linear_velocity = linear_velocity / speed * max_speed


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
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = BALL_RADIUS
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "BallCollision"
	collision.shape = shape
	add_child(collision)


func _build_visuals() -> void:
	if MODEL_LOADER.attach(self, "water_ball.glb", BALL_DIAMETER, -BALL_RADIUS) != null:
		return

	var ball: MeshInstance3D = MeshInstance3D.new()
	ball.name = "BallMesh"
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_DIAMETER
	sphere.radial_segments = 24
	sphere.rings = 12
	ball.mesh = sphere
	ball.material_override = _make_material(BALL_WHITE, 0.45)
	add_child(ball)

	var patch_directions: Array[Vector3] = [
		Vector3(1.0, 0.0, 0.0),
		Vector3(-1.0, 0.0, 0.0),
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.0, -1.0, 0.0),
		Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, 0.0, -1.0),
	]
	for index: int in range(patch_directions.size()):
		var direction: Vector3 = patch_directions[index]
		var patch_color: Color = PATCH_BLUE if index % 2 == 0 else PATCH_ORANGE
		var normal: Vector3 = direction.normalized()
		var helper: Vector3 = Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT
		var right_axis: Vector3 = helper.cross(normal).normalized()
		var up_axis: Vector3 = normal.cross(right_axis).normalized()
		var patch: MeshInstance3D = MeshInstance3D.new()
		var patch_mesh: SphereMesh = SphereMesh.new()
		patch_mesh.radius = 0.46
		patch_mesh.height = 0.92
		patch_mesh.radial_segments = 10
		patch_mesh.rings = 5
		patch.mesh = patch_mesh
		patch.basis = Basis(right_axis, up_axis, normal).scaled(Vector3(1.0, 1.0, 0.34))
		patch.position = normal * (BALL_RADIUS - 0.155)
		patch.material_override = _make_material(patch_color, 0.55)
		add_child(patch)


func _build_probes() -> void:
	# Probes sit near the lower hemisphere so a mostly-submerged large ball gets
	# a smooth, stable restore force instead of spiking out of the water.
	var radial: float = BALL_RADIUS * 0.5
	var lower_y: float = -BALL_RADIUS * 0.88
	var probe_positions: Array[Vector3] = [
		Vector3(radial, lower_y, 0.0),
		Vector3(-radial, lower_y, 0.0),
		Vector3(0.0, lower_y, radial),
		Vector3(0.0, lower_y, -radial),
		Vector3(0.0, -BALL_RADIUS * 0.9, 0.0),
	]

	for probe_position: Vector3 in probe_positions:
		var probe: BUOYANCY_PROBE_SCRIPT = BUOYANCY_PROBE_SCRIPT.new()
		probe.name = "BuoyancyProbe"
		probe.position = probe_position
		probe.buoyancy_force = probe_buoyancy_force
		probe.max_submersion_depth = probe_max_depth
		probe.linear_drag = probe_linear_drag
		probe.angular_drag = probe_angular_drag
		probe.normal_influence = probe_normal_influence
		probe.vertical_damping = probe_vertical_damping
		probe.wave_follow = probe_wave_follow
		add_child(probe)
		_probes.append(probe)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
