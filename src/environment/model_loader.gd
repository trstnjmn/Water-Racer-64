class_name ModelLoader
extends RefCounted
## Optional authored-art bridge for Wave League.
##
## Every visual in the project has a procedural low-poly stand-in, so scenes
## always render without external assets. When a matching `.glb` exists under
## `res://assets/models/`, callers can drop it in instead. Only visuals are
## swapped: collision shapes, physics settings and buoyancy probes stay in code.

const MODEL_DIRECTORY: String = "res://assets/models/"


## Instantiates [param file_name] under [param parent] and fits it so its
## longest axis measures [param target_size]. The model is centred on x/z with
## its base at [param base_y]. Returns null when the file does not exist.
static func attach(
	parent: Node3D,
	file_name: String,
	target_size: float,
	base_y: float = 0.0
) -> Node3D:
	if parent == null or file_name.is_empty():
		return null
	var path: String = MODEL_DIRECTORY + file_name
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return null
	var model: Node3D = packed.instantiate() as Node3D
	if model == null:
		return null
	parent.add_child(model)

	var bounds: AABB = _local_bounds(model)
	var longest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if longest <= 0.001 or target_size <= 0.001:
		return model

	var factor: float = target_size / longest
	model.scale = Vector3.ONE * factor
	var center: Vector3 = bounds.get_center() * factor
	model.position = Vector3(
		-center.x,
		-bounds.position.y * factor + base_y,
		-center.z
	)
	return model


## Combined mesh bounds of a subtree, expressed in the root's local space.
static func _local_bounds(root: Node3D) -> AABB:
	var bounds: AABB = AABB()
	var has_bounds: bool = false
	var to_root: Transform3D = root.global_transform.affine_inverse()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var relative: Transform3D = to_root * mesh_instance.global_transform
		var box: AABB = _transform_aabb(relative, mesh_instance.mesh.get_aabb())
		if has_bounds:
			bounds = bounds.merge(box)
		else:
			bounds = box
			has_bounds = true
	return bounds


static func _transform_aabb(transform: Transform3D, box: AABB) -> AABB:
	var min_corner: Vector3 = box.position
	var max_corner: Vector3 = box.position + box.size
	var corners: Array[Vector3] = [
		Vector3(min_corner.x, min_corner.y, min_corner.z),
		Vector3(max_corner.x, min_corner.y, min_corner.z),
		Vector3(min_corner.x, max_corner.y, min_corner.z),
		Vector3(max_corner.x, max_corner.y, min_corner.z),
		Vector3(min_corner.x, min_corner.y, max_corner.z),
		Vector3(max_corner.x, min_corner.y, max_corner.z),
		Vector3(min_corner.x, max_corner.y, max_corner.z),
		Vector3(max_corner.x, max_corner.y, max_corner.z),
	]
	var result: AABB = AABB(transform * corners[0], Vector3.ZERO)
	for index: int in range(1, corners.size()):
		result = result.expand(transform * corners[index])
	return result
