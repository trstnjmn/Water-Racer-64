extends RigidBody3D
## Procedural floating test body for the water sandbox.
##
## A simple box hull with six buoyancy probes (bow, stern and flank points) so
## buoyancy, bobbing and tipping on the wave field can be observed directly.

const BUOYANCY_PROBE_SCRIPT: GDScript = preload("res://src/water/buoyancy_probe.gd")
const HULL_SIZE: Vector3 = Vector3(4.0, 0.8, 2.0)
const HULL_MASS: float = 240.0
const PROBE_FORCE: float = 650.0
const PROBE_MAX_DEPTH: float = 0.6
const PROBE_LINEAR_DRAG: float = 55.0
const PROBE_ANGULAR_DRAG: float = 45.0

var _probes: Array[Node3D] = []


func _ready() -> void:
	mass = HULL_MASS
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.25, 0.0)
	linear_damp = 0.05
	angular_damp = 0.05
	can_sleep = false
	collision_layer = 1
	collision_mask = 0

	_build_collision_shape()
	_build_visuals()
	_build_probes()


## Keeps every probe on the same simulation clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	for probe: Node3D in _probes:
		probe.call("set_simulation_time", time_sec)


func _build_collision_shape() -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = HULL_SIZE
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "HullCollision"
	collision.shape = shape
	add_child(collision)


func _build_visuals() -> void:
	var hull: MeshInstance3D = MeshInstance3D.new()
	hull.name = "Hull"
	var hull_mesh: BoxMesh = BoxMesh.new()
	hull_mesh.size = HULL_SIZE
	hull.mesh = hull_mesh
	hull.material_override = _make_material(Color(0.86, 0.25, 0.12), 0.45)
	add_child(hull)

	var mast: MeshInstance3D = MeshInstance3D.new()
	mast.name = "Mast"
	var mast_mesh: BoxMesh = BoxMesh.new()
	mast_mesh.size = Vector3(0.12, 2.2, 0.12)
	mast.mesh = mast_mesh
	mast.position = Vector3(0.0, 1.5, 0.0)
	mast.material_override = _make_material(Color(0.92, 0.92, 0.88), 0.6)
	add_child(mast)

	var marker: MeshInstance3D = MeshInstance3D.new()
	marker.name = "MastMarker"
	var marker_mesh: BoxMesh = BoxMesh.new()
	marker_mesh.size = Vector3(0.6, 0.35, 0.08)
	marker.mesh = marker_mesh
	marker.position = Vector3(0.36, 2.55, 0.0)
	marker.material_override = _make_material(Color(0.95, 0.82, 0.18), 0.5)
	add_child(marker)


func _build_probes() -> void:
	var probe_positions: Array[Vector3] = [
		Vector3(-0.85, -0.36, -1.45),
		Vector3(0.85, -0.36, -1.45),
		Vector3(-0.85, -0.36, 1.45),
		Vector3(0.85, -0.36, 1.45),
		Vector3(-0.95, -0.36, 0.0),
		Vector3(0.95, -0.36, 0.0),
	]

	for probe_position: Vector3 in probe_positions:
		var probe: BUOYANCY_PROBE_SCRIPT = BUOYANCY_PROBE_SCRIPT.new()
		probe.name = "BuoyancyProbe"
		probe.position = probe_position
		probe.buoyancy_force = PROBE_FORCE
		probe.max_submersion_depth = PROBE_MAX_DEPTH
		probe.linear_drag = PROBE_LINEAR_DRAG
		probe.angular_drag = PROBE_ANGULAR_DRAG
		add_child(probe)
		_probes.append(probe)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
