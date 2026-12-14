class_name AnimalRig
extends RefCounted
## Prozedurales Zwei-Knochen-Rig fuer die statischen Tier-Meshes.
## Die .glb-Dateien bleiben unberuehrt: Bone-Indizes und -Gewichte werden aus
## der vorhandenen Geometrie entlang der Koerperachse berechnet, danach wird
## ein ArrayMesh mit Skinning-Daten und ein Skeleton3D erzeugt.
## See-Saeuger (Wal/Delfin) schlagen die Fluke vertikal -> Rotation um X.

const BODY_BONE: int = 0
const TAIL_BONE: int = 1

var skeleton: Skeleton3D
var mesh_instance: MeshInstance3D
var axis: int = 2
var swim_speed: float = 5.0
var swim_amplitude: float = 0.30
var _phase: float = 0.0


static func create(target: MeshInstance3D, body_axis: int = 2) -> AnimalRig:
	var rig: AnimalRig = AnimalRig.new()
	rig.axis = clampi(body_axis, 0, 2)
	rig.mesh_instance = target
	if target == null or target.mesh == null:
		return rig
	var source: Mesh = target.mesh
	var arrays: Array = []
	if source is ArrayMesh:
		arrays = (source as ArrayMesh).surface_get_arrays(0).duplicate(true)
	else:
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = source.get_faces()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	if vertices.is_empty():
		return rig

	var minimum: float = INF
	var maximum: float = -INF
	for point: Vector3 in vertices:
		var value: float = point[ rig.axis ]
		minimum = minf(minimum, value)
		maximum = maxf(maximum, value)
	var span: float = maxf(maximum - minimum, 0.001)
	var pivot: float = minimum + span * 0.45

	# Zwei Gewichte pro Vertex: vorne Body, hinten Tail (weich geblendet).
	var bones: PackedInt32Array = PackedInt32Array()
	var weights: PackedFloat32Array = PackedFloat32Array()
	for point: Vector3 in vertices:
		var t: float = clampf((point[ rig.axis ] - minimum) / span, 0.0, 1.0)
		var tail_weight: float = smoothstep(0.2, 0.9, t)
		bones.append(BODY_BONE)
		weights.append(1.0 - tail_weight)
		bones.append(TAIL_BONE)
		weights.append(tail_weight)
		bones.append(BODY_BONE)
		weights.append(0.0)
		bones.append(BODY_BONE)
		weights.append(0.0)
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights

	var skinned: ArrayMesh = ArrayMesh.new()
	skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if source is ArrayMesh:
		var material: Material = (source as ArrayMesh).surface_get_material(0)
		if material != null:
			skinned.surface_set_material(0, material)
	target.mesh = skinned

	var parent: Node = target.get_parent()
	if parent == null:
		return rig
	var skeleton: Skeleton3D = Skeleton3D.new()
	skeleton.name = "AnimalSkeleton"
	parent.add_child(skeleton)
	skeleton.add_bone("Body")
	skeleton.set_bone_rest(BODY_BONE, Transform3D.IDENTITY)
	skeleton.add_bone("Tail")
	var rest_position: Vector3 = Vector3.ZERO
	rest_position[ rig.axis ] = pivot
	skeleton.set_bone_rest(TAIL_BONE, Transform3D(Basis.IDENTITY, rest_position))
	skeleton.set_bone_parent(TAIL_BONE, BODY_BONE)
	target.skeleton = target.get_path_to(skeleton)
	rig.skeleton = skeleton
	return rig


## Vertikaler Fluke-Schlag, leichtes Gegenpendeln des Rumpfes.
func swim(delta: float, speed_scale: float = 1.0) -> void:
	if skeleton == null:
		return
	_phase += delta * swim_speed * maxf(speed_scale, 0.0)
	var angle: float = sin(_phase) * swim_amplitude
	skeleton.set_bone_pose_rotation(TAIL_BONE, Quaternion(Vector3.RIGHT, angle))
	skeleton.set_bone_pose_rotation(BODY_BONE, Quaternion(Vector3.RIGHT, -angle * 0.12))
