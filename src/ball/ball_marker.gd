class_name BallMarker
extends Node3D
## Circular ball indicator that rides the water surface under the ball.
##
## A thin, glowing ring on the wave surface marks where the ball is, even when
## it is far behind the player or hidden by a wave crest. It only follows the
## ball's horizontal position and samples the shared Gerstner height, so it never
## inherits the ball's height or spin.

@export var ring_radius: float = 2.5
@export var ring_width: float = 0.20
@export var ring_color: Color = Color(0.62, 0.95, 1.0)
@export var float_offset: float = 0.09

var simulation_time: float = 0.0

var _target: Node3D
var _wave_manager: Node
var _ring: MeshInstance3D
var _external_time: bool = false


func _ready() -> void:
	_wave_manager = get_node_or_null("/root/WaveManager")
	_build_ring()
	_update_pose(0.0)


## Registers the body the ring should track (normally the match ball).
func setup(target: Node3D) -> void:
	_target = target
	_update_pose(0.0)


## Keeps the ring on the same clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_update_pose(0.0)


func _process(delta: float) -> void:
	if not _external_time:
		simulation_time += delta
	_update_pose(delta)


func _update_pose(delta: float) -> void:
	if _target == null:
		visible = false
		return
	visible = true
	var point: Vector3 = _target.global_position
	var water_height: float = _sample_water_height(Vector3(point.x, 0.0, point.z))
	global_position = Vector3(point.x, water_height + float_offset, point.z)
	var pulse: float = 1.0 + 0.05 * sin(simulation_time * 3.2)
	scale = Vector3(pulse, 1.0, pulse)
	if _ring != null:
		_ring.rotate_y(delta * 0.4)


func _build_ring() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = ring_color
	material.emission_energy_multiplier = 1.4

	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = maxf(ring_radius - ring_width, 0.05)
	mesh.outer_radius = ring_radius
	mesh.rings = 64
	mesh.ring_segments = 10
	_ring.mesh = mesh
	_ring.material_override = material
	_ring.rotation.x = -PI * 0.5
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	var core_material: StandardMaterial3D = StandardMaterial3D.new()
	core_material.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.12)
	core_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var core: MeshInstance3D = MeshInstance3D.new()
	core.name = "Core"
	var core_mesh: CylinderMesh = CylinderMesh.new()
	core_mesh.top_radius = mesh.inner_radius
	core_mesh.bottom_radius = mesh.inner_radius
	core_mesh.height = 0.02
	core_mesh.radial_segments = 40
	core.mesh = core_mesh
	core.material_override = core_material
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)


func _sample_water_height(world_pos: Vector3) -> float:
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", world_pos, simulation_time)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			return result as float
		if type_id == TYPE_INT:
			return float(result)
	return 0.0
