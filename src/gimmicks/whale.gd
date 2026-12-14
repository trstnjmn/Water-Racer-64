class_name Whale
extends GimmickBase
## A whale rises from below the surface, blocks part of the pitch for a fixed
## time, then dives back down.
##
## The rise/dive are real vertical animations: the body starts well below the
## waterline and only its upper part emerges, so it never floats in the air.
## The collider is a trimesh baked from the rendered model (or the procedural
## fallback), parented to the visual root: it has exactly the model's silhouette
## and follows rise, dive and wave bobbing automatically. That makes the rounded
## back usable as a ramp instead of an invisible box wall. The authored arena
## colliders are never modified. Every state has a hard timeout.

enum State {
	IDLE,
	WARNING,
	RISING,
	SURFACED,
	DIVING,
}

@export var model_size: float = 28.0
## Local Y of the model base; negative keeps part of the body submerged.
@export var model_base_y: float = -3.0
@export var model_yaw_degrees: float = 90.0
@export var dive_depth: float = 12.0
@export var surface_height: float = 1.0
@export var warning_sec: float = 1.2
@export var rise_sec: float = 2.2
## Wie lange der Wal an der Oberflaeche schwimmt, bevor er wieder abtaucht.
@export var surface_sec: float = 3.0
## Geschwindigkeit dieser Schwimmfahrt (m/s).
@export var swim_speed: float = 4.0
@export var dive_sec: float = 2.2
@export var repeat_interval_sec: float = 14.0
@export var spawn_radius: float = 18.0
## Ab welchem Auftauch-Fortschritt der Wal Koerperkollision bekommt.
@export_range(0.0, 1.0, 0.05) var collider_emergence: float = 0.55
## Niedrige Reibung, damit der Ruecken als Rampe befahrbar ist.
@export var collider_friction: float = 0.25
@export var collider_bounce: float = 0.10
@export var rise_wave_amplitude: float = 0.45
@export var rise_wave_radius: float = 46.0
@export var rise_wave_lifetime_sec: float = 4.0

var _state: int = State.IDLE
var _state_timer: float = 0.0
var _repeat_timer: float = 0.0
var _blocker: StaticBody3D = null
var _blocker_shape: CollisionShape3D = null
var _collider_enabled: bool = false
var _water_y: float = 0.0
var _swim_direction: Vector2 = Vector2.ZERO
var _rig: AnimalRig


func _ready() -> void:
	if not attach_model("whale.glb", model_size, model_base_y):
		_build_whale(visual_root())
	# whale.glb laeuft entlang lokaler Z; die Drehung legt den Koerper quer
	# zum Spielfeld. Der Collider erbt sie als Kind des Visual-Root.
	visual_root().rotation.y = deg_to_rad(model_yaw_degrees)
	_create_collider()
	var mesh: MeshInstance3D = first_visual_mesh()
	if mesh != null:
		_rig = AnimalRig.create(mesh, 2)
		_rig.swim_speed = 3.0
		_rig.swim_amplitude = 0.35
	visible = false


func activate() -> void:
	active = true
	_repeat_timer = 0.5
	visible = false


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	# Direct / dev trigger: warn and start surfacing from below immediately.
	active = true
	if _state == State.RISING or _state == State.SURFACED:
		return
	_start_warning()
	_start_rising()


func reset() -> void:
	_remove_collider()
	_state = State.IDLE
	_state_timer = 0.0
	_repeat_timer = repeat_interval_sec
	visible = false


func tick(delta: float) -> void:
	if not active:
		return
	_state_timer += delta
	_animate(delta)
	match _state:
		State.IDLE:
			_repeat_timer -= delta
			if _repeat_timer <= 0.0:
				_start_warning()
		State.WARNING:
			if _state_timer >= warning_sec:
				_start_rising()
		State.RISING:
			var t: float = clampf(_state_timer / maxf(rise_sec, 0.01), 0.0, 1.0)
			var eased: float = smoothstep(0.0, 1.0, t)
			var surface: float = water_height(global_position)
			global_position.y = lerpf(surface - dive_depth, surface + surface_height, eased)
			_apply_wave_attitude()
			_sync_wave_pose(eased)
			if t >= 1.0:
				_surface()
		State.SURFACED:
			# Sichtbare Schwimmfahrt quer ueber das Feld, Richtung Spielfeldmitte.
			var limit_x: float = WaveArena.HALF_WIDTH - 6.0
			var limit_z: float = WaveArena.HALF_LENGTH - 6.0
			global_position.x = clampf(
				global_position.x + _swim_direction.x * swim_speed * delta, -limit_x, limit_x
			)
			global_position.z = clampf(
				global_position.z + _swim_direction.y * swim_speed * delta, -limit_z, limit_z
			)
			global_position.y = (
				water_height(global_position) + surface_height + sin(clock * 0.8) * 0.15
			)
			_apply_wave_attitude()
			_sync_wave_pose(1.0)
			if _state_timer >= surface_sec:
				_start_diving()
		State.DIVING:
			var d: float = clampf(_state_timer / maxf(dive_sec, 0.01), 0.0, 1.0)
			var dive_surface: float = water_height(global_position)
			global_position.y = lerpf(
				dive_surface + surface_height, dive_surface - dive_depth,
				smoothstep(0.0, 1.0, d)
			)
			_apply_wave_attitude()
			_sync_wave_pose(1.0 - smoothstep(0.0, 1.0, d))
			if d >= 1.0:
				reset()


## Langsamer Fluke-Schlag beim Auftauchen, ruhiger an der Oberflaeche.
func _animate(delta: float) -> void:
	if _rig == null:
		return
	var effort: float = 0.8
	if _state == State.RISING or _state == State.DIVING:
		effort = 1.0
	_rig.swim(delta, effort)


func _start_warning() -> void:
	_state = State.WARNING
	_state_timer = 0.0
	var angle: float = _rng.randf() * TAU
	var radius: float = _rng.randf() * spawn_radius
	var position: Vector3 = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	var to_center: Vector2 = -Vector2(position.x, position.z)
	_swim_direction = (
		to_center.normalized() if to_center.length_squared() > 0.01 else Vector2.RIGHT
	)
	_water_y = water_height(position)
	global_position = Vector3(position.x, _water_y - dive_depth, position.z)
	visible = false
	emit_wave(position, rise_wave_amplitude, rise_wave_radius, rise_wave_lifetime_sec)
	play_cue(AudioManager.Event.WHALE_RISE, -6.0)


func _start_rising() -> void:
	_state = State.RISING
	_state_timer = 0.0
	visible = true
	global_position.y = _water_y - dive_depth
	emit_wave(global_position, rise_wave_amplitude * 0.8, rise_wave_radius, rise_wave_lifetime_sec)


func _surface() -> void:
	_state = State.SURFACED
	_state_timer = 0.0
	global_position.y = water_height(global_position) + surface_height
	_sync_wave_pose(1.0)


func _start_diving() -> void:
	_state = State.DIVING
	_state_timer = 0.0
	emit_wave(global_position, rise_wave_amplitude * 0.6, rise_wave_radius, rise_wave_lifetime_sec)


## Der Wal wiegt sich mit der Wellenormale; der Collider haengt am selben
## Visual-Root und bleibt damit automatisch mit dem Modell ausgerichtet.
func _apply_wave_attitude() -> void:
	var normal: Vector3 = water_normal(global_position)
	visual_root().rotation = Vector3(
		clampf(normal.z * 0.28, -0.25, 0.25),
		deg_to_rad(model_yaw_degrees),
		clampf(-normal.x * 0.28, -0.25, 0.25)
	)


## Kollision nur, solange der Koerper tatsaechlich aus dem Wasser ragt.
## Der Collider haengt am Visual-Root und braucht deshalb keine Positions-
## Nachfuehrung: er folgt Aufstieg, Abtauchen und Wellen-Bobbing exakt.
func _sync_wave_pose(emergence: float) -> void:
	_set_collider_enabled(emergence >= collider_emergence)


func _create_collider() -> void:
	var shape: ConcavePolygonShape3D = _bake_model_trimesh()
	_blocker = StaticBody3D.new()
	_blocker.name = "WhaleCollider"
	_blocker.collision_layer = 1
	_blocker.collision_mask = 0
	var material_res: PhysicsMaterial = PhysicsMaterial.new()
	material_res.friction = collider_friction
	material_res.bounce = collider_bounce
	_blocker.physics_material_override = material_res
	_blocker_shape = CollisionShape3D.new()
	_blocker_shape.name = "ModelShape"
	_blocker_shape.shape = shape
	_blocker.add_child(_blocker_shape)
	visual_root().add_child(_blocker)
	_set_collider_enabled(false)


## Baut die Dreiecke aller MeshInstances des Visual-Roots in dessen lokalen
## Raum um. Damit entspricht der Collider pixelgenau dem dargestellten Modell
## (inkl. ModelLoader-Skalierung, Basis-Offset und Fallback-Geometrie); die
## Yaw-Drehung des Visual-Root wirkt anschliessend auf Collider und Modell gleich.
func _bake_model_trimesh() -> ConcavePolygonShape3D:
	var root_node: Node3D = visual_root()
	var to_root: Transform3D = root_node.global_transform.affine_inverse()
	var faces: PackedVector3Array = PackedVector3Array()
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		if instance == null or instance.mesh == null:
			continue
		var mesh_faces: PackedVector3Array = instance.mesh.get_faces()
		if mesh_faces.is_empty():
			continue
		var transform: Transform3D = to_root * instance.global_transform
		for point: Vector3 in mesh_faces:
			faces.append(transform * point)
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	# Duenne Flossen/Schwanz von beiden Seiten kollidieren lassen.
	shape.backface_collision = true
	if not faces.is_empty():
		shape.set_faces(faces)
	return shape


func _set_collider_enabled(enabled: bool) -> void:
	if _blocker == null or not is_instance_valid(_blocker) or _blocker_shape == null:
		return
	if (
		_collider_enabled == enabled
		and _blocker_shape.disabled == not enabled
		and _blocker.collision_layer == (1 if enabled else 0)
	):
		return
	_collider_enabled = enabled
	_blocker.collision_layer = 1 if enabled else 0
	_blocker.collision_mask = 0
	if _blocker_shape != null:
		_blocker_shape.disabled = not enabled


func _remove_collider() -> void:
	_set_collider_enabled(false)


## Fallback when whale.glb is absent, sized to match the authored model.
func _build_whale(parent: Node3D) -> void:
	var skin: StandardMaterial3D = material(Color(0.34, 0.47, 0.58))
	var belly: StandardMaterial3D = material(Color(0.80, 0.85, 0.87))
	sphere(parent, 6.0, Vector3.ZERO, Vector3(1.2, 0.95, 2.2), skin)
	sphere(parent, 5.2, Vector3(0.0, -1.8, 0.0), Vector3(1.05, 0.45, 2.15), belly)
	fin(parent, Vector3(0.9, 4.8, 5.6), Vector3(0.0, 5.8, 2.8), skin)
	fin(parent, Vector3(14.0, 0.64, 4.8), Vector3(0.0, 0.0, 14.0), skin)
	box(parent, Vector3(9.2, 0.44, 3.6), Vector3(0.0, -3.2, -6.0), skin)
