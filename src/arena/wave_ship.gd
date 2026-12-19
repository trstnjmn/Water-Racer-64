class_name WaveShip
extends Node3D
## Passing background ship: a purely visual, collision-free dynamic wave source.
##
## Follows a fixed route outside the arena, rides the shared wave surface and
## injects strong directional cross-waves into the pitch through WaveManager's
## existing impulse API. It has no physics body or collision shape, so it cannot
## interact with the arena, jet-skis, ball or the authored coastline.
##
## All movement is driven by the shared simulation clock, so rendering, wave
## sampling and impulse start times stay deterministic.

signal pass_finished

const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")
const SHIP_MODEL_FILE: String = "Environment/Container_Ship.glb"
const HULL_LENGTH: float = 18.0
## Das Modell hat den Bug am +Z-Ende; Godot-Vorne ist -Z.
const MODEL_YAW: float = PI
## Sanftere Wellen-Neigung, damit das Heck nicht nach hinten wegkippt.
const PITCH_FACTOR: float = 0.15
const MAX_TILT: float = 0.07
const WAVE_MANAGER_PATH: String = "/root/WaveManager"

## The spawner supplies one of four side routes per pass. These defaults are
## the south route and are overwritten by start_pass().
@export var route_start: Vector3 = Vector3(-70.0, 0.0, -62.0)
@export var route_end: Vector3 = Vector3(42.0, 0.0, -62.0)
@export var speed: float = 11.0
## Hoeher gesetzt, damit das Heck bei Wellen nicht halb unter Wasser liegt.
@export var float_offset: float = 0.75

@export_group("Cross Waves")
@export var cross_wave_direction: Vector2 = Vector2(0.0, 1.0)
@export var cross_wave_amplitude: float = 1.71
@export var cross_wave_radius: float = 130.0
@export var cross_wave_wavelength: float = 12.0
@export var cross_wave_speed: float = 10.0
@export var cross_wave_lifetime_sec: float = 11.0
@export var impulse_interval_sec: float = 1.1
@export var impulse_start_progress: float = 0.15
@export var impulse_end_progress: float = 0.95

@export_group("Horn")
## Short lead before the ship reaches the pitch, plus a cooldown so it never
## honks continuously.
@export var horn_lead_progress: float = 0.0
@export var horn_cooldown_sec: float = 14.0
@export var horn_volume_db: float = -2.0

var simulation_time: float = 0.0

var _wave_manager: Node
var _active: bool = false
var _travel: float = 0.0
var _route_length: float = 1.0
var _yaw: float = 0.0
var _last_horn_time: float = -INF
var _last_impulse_time: float = -INF
var _visual_root: Node3D
var _authored_model: bool = false


func _ready() -> void:
	_wave_manager = get_node_or_null(WAVE_MANAGER_PATH)
	_configure_route()
	_build_visuals()
	visible = false


## Recomputes route length and heading for the side chosen for this pass.
func _configure_route() -> void:
	var flat_delta: Vector3 = route_end - route_start
	flat_delta.y = 0.0
	_route_length = maxf(flat_delta.length(), 0.001)
	_yaw = atan2(-flat_delta.x, -flat_delta.z)


## Shared simulation clock; also advances the ship along its route.
func set_simulation_time(clock: float) -> void:
	var delta: float = maxf(clock - simulation_time, 0.0)
	simulation_time = clock
	if _active:
		_advance(delta)


func is_active() -> bool:
	return _active


## Starts one pass on a specific side of the arena. [param wave_direction]
## points from the ship towards the pitch, so each side sends its cross-waves
## into the field from a different direction.
func start_pass(
	clock: float,
	start: Vector3,
	end: Vector3,
	wave_direction: Vector2
) -> void:
	route_start = start
	route_end = end
	cross_wave_direction = wave_direction
	_configure_route()
	_active = true
	_travel = 0.0
	_last_horn_time = -INF
	_last_impulse_time = -INF
	simulation_time = clock
	visible = true
	_update_pose(0.0)


func _advance(delta: float) -> void:
	_travel += speed * delta
	var progress: float = clampf(_travel / _route_length, 0.0, 1.0)
	_update_pose(progress)
	_update_horn(progress)
	_update_impulses(progress)
	if progress >= 1.0:
		_active = false
		visible = false
		pass_finished.emit()


func _update_pose(progress: float) -> void:
	global_position.x = lerpf(route_start.x, route_end.x, progress)
	global_position.z = lerpf(route_start.z, route_end.z, progress)
	var water_height: float = _sample_wave_height(global_position, simulation_time)
	global_position.y = water_height + float_offset
	var normal: Vector3 = _sample_wave_normal(global_position, simulation_time)
	var pitch: float = clampf(normal.z * PITCH_FACTOR, -MAX_TILT, MAX_TILT)
	var roll: float = clampf(-normal.x * PITCH_FACTOR, -MAX_TILT, MAX_TILT)
	global_rotation = Vector3(0.0, _yaw, 0.0)
	if _visual_root == null:
		return
	# Das gedrehte Modell bekommt die Neigung mit invertiertem Vorzeichen,
	# sonst kippt es entgegengesetzt zur Welle nach hinten weg.
	var sign: float = -1.0 if _authored_model else 1.0
	_visual_root.rotation = Vector3(sign * pitch, MODEL_YAW if _authored_model else 0.0, sign * roll)


func _update_horn(progress: float) -> void:
	if progress < horn_lead_progress:
		return
	if simulation_time - _last_horn_time < horn_cooldown_sec:
		return
	trigger_horn()


func _update_impulses(progress: float) -> void:
	if progress < impulse_start_progress or progress > impulse_end_progress:
		return
	if simulation_time - _last_impulse_time < impulse_interval_sec:
		return
	trigger_cross_wave()


## Public dev-panel trigger: play the warning horn immediately.
func trigger_horn() -> void:
	_last_horn_time = simulation_time
	var audio: AudioManager = AudioManager.instance
	if audio != null:
		audio.play_horn(horn_volume_db)


## Public dev-panel trigger: inject one directional cross-wave impulse now,
## using the ship's current side / direction.
func trigger_cross_wave() -> void:
	_last_impulse_time = simulation_time
	if _wave_manager == null or not _wave_manager.has_method("register_dynamic_impulse"):
		return
	_wave_manager.call(
		"register_dynamic_impulse",
		global_position,
		cross_wave_amplitude,
		cross_wave_radius,
		cross_wave_wavelength,
		cross_wave_speed,
		cross_wave_lifetime_sec,
		cross_wave_direction,
		simulation_time
	)


func _sample_wave_height(world_pos: Vector3, time_sec: float) -> float:
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", world_pos, time_sec)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			return result as float
		if type_id == TYPE_INT:
			return float(result)
	return 0.0


func _sample_wave_normal(world_pos: Vector3, time_sec: float) -> Vector3:
	if _wave_manager != null and _wave_manager.has_method("get_wave_normal"):
		var result: Variant = _wave_manager.call("get_wave_normal", world_pos, time_sec)
		if result is Vector3:
			var normal: Vector3 = result as Vector3
			if normal.length_squared() > 0.0001:
				return normal.normalized()
	return Vector3.UP


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "ShipVisual"
	add_child(_visual_root)
	var model: Node3D = MODEL_LOADER.attach(
		_visual_root, SHIP_MODEL_FILE, HULL_LENGTH, -0.4
	)
	if model != null:
		model.name = "ContainerShipModel"
		_authored_model = true
		_visual_root.rotation.y = MODEL_YAW
	else:
		_build_low_poly_ship()
	_disable_shadows()


## Nur die Visuals ausblenden — Impulse und Route laufen weiter.
func set_visual_visible(enabled: bool) -> void:
	if _visual_root != null:
		_visual_root.visible = enabled


func _disable_shadows() -> void:
	if _visual_root == null:
		return
	for node: Node in _visual_root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh != null:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Clean low-poly stand-in: dark hull, white superstructure, funnel and mast.
func _build_low_poly_ship() -> void:
	var hull_material: StandardMaterial3D = _material(Color(0.10, 0.16, 0.24), 0.65)
	var deck_material: StandardMaterial3D = _material(Color(0.94, 0.95, 0.96), 0.75)
	var trim_material: StandardMaterial3D = _material(Color(0.82, 0.24, 0.16), 0.6)
	var glass_material: StandardMaterial3D = _material(Color(0.35, 0.72, 0.88), 0.25)

	_add_box(Vector3(4.2, 1.8, 15.0), Vector3(0.0, 0.35, 1.0), hull_material)
	var bow: MeshInstance3D = _add_mesh(PrismMesh.new(), Vector3(0.0, 0.35, -8.4), hull_material)
	var bow_mesh: PrismMesh = bow.mesh as PrismMesh
	bow_mesh.size = Vector3(4.2, 1.8, 3.2)
	bow_mesh.left_to_right = 0.35

	_add_box(Vector3(3.9, 0.25, 16.5), Vector3(0.0, 1.32, 0.5), deck_material)
	_add_box(Vector3(3.2, 2.0, 5.2), Vector3(0.0, 2.35, 2.6), deck_material)
	_add_box(Vector3(2.7, 1.2, 2.6), Vector3(0.0, 3.85, 1.0), glass_material)
	_add_box(Vector3(3.0, 0.18, 3.0), Vector3(0.0, 4.55, 1.0), deck_material)

	var funnel: MeshInstance3D = _add_mesh(CylinderMesh.new(), Vector3(0.0, 4.3, 4.2), trim_material)
	var funnel_mesh: CylinderMesh = funnel.mesh as CylinderMesh
	funnel_mesh.top_radius = 0.55
	funnel_mesh.bottom_radius = 0.65
	funnel_mesh.height = 2.4
	funnel_mesh.radial_segments = 8

	var mast: MeshInstance3D = _add_mesh(CylinderMesh.new(), Vector3(0.0, 5.0, -2.0), deck_material)
	var mast_mesh: CylinderMesh = mast.mesh as CylinderMesh
	mast_mesh.top_radius = 0.06
	mast_mesh.bottom_radius = 0.09
	mast_mesh.height = 4.0
	mast_mesh.radial_segments = 6

	_add_box(Vector3(0.5, 0.5, 0.5), Vector3(0.0, 6.8, -2.0), trim_material)


func _add_box(size: Vector3, position: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return _add_mesh(box, position, material)


func _add_mesh(
	mesh: Mesh,
	position: Vector3,
	material: StandardMaterial3D
) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	_visual_root.add_child(instance)
	return instance


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
