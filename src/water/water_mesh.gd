extends MeshInstance3D
## Procedural Gerstner water surface for the Wave League arena.
##
## The grid covers the ~100 x 65 m pitch plus a generous margin. Actual wave
## displacement and normals are evaluated in gerstner_water.gdshader; the four
## wave entries below mirror the defaults in res://src/water/wave_manager.gd.
## The mesh should stay unrotated at the world origin so shader and WaveManager
## evaluate the same world-space wave field.

const WATER_SHADER: Shader = preload("res://src/water/gerstner_water.gdshader")

@export var water_size: Vector2 = Vector2(160.0, 120.0)
@export var mesh_segments: Vector2i = Vector2i(240, 195)
@export var animate: bool = true

var _material: ShaderMaterial
var _wave_manager: Node
var _time_sec: float = 0.0


func _ready() -> void:
	_wave_manager = get_node_or_null("/root/WaveManager")
	_build_mesh()
	_build_material()
	_apply_time()


func _process(delta: float) -> void:
	if not animate:
		return
	_time_sec += delta
	_apply_time()


## Qualitaetsstufe zur Laufzeit anwenden: das Mesh wurde sonst nur in
## _ready() gebaut und der Slider in den Optionen hatte keine Wirkung.
func set_mesh_segments(segments: Vector2i) -> void:
	var target: Vector2i = Vector2i(maxi(segments.x, 1), maxi(segments.y, 1))
	if target == mesh_segments:
		return
	mesh_segments = target
	_build_mesh()


## Lets an external simulation clock drive the shader instead of _process.
func set_simulation_time(time_sec: float) -> void:
	_time_sec = time_sec
	_apply_time()


func _build_mesh() -> void:
	var segments_x: int = maxi(mesh_segments.x, 1)
	var segments_z: int = maxi(mesh_segments.y, 1)
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()

	for z_index: int in range(segments_z + 1):
		var v: float = float(z_index) / float(segments_z)
		for x_index: int in range(segments_x + 1):
			var u: float = float(x_index) / float(segments_x)
			vertices.push_back(Vector3(
				(u - 0.5) * water_size.x,
				0.0,
				(v - 0.5) * water_size.y
			))
			normals.push_back(Vector3.UP)
			uvs.push_back(Vector2(u, v))

	for z_index: int in range(segments_z):
		for x_index: int in range(segments_x):
			var top_left: int = z_index * (segments_x + 1) + x_index
			var top_right: int = top_left + 1
			var bottom_left: int = top_left + segments_x + 1
			var bottom_right: int = bottom_left + 1
			indices.push_back(top_left)
			indices.push_back(bottom_left)
			indices.push_back(top_right)
			indices.push_back(top_right)
			indices.push_back(bottom_left)
			indices.push_back(bottom_right)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var surface: ArrayMesh = ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	extra_cull_margin = 4.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_material() -> void:
	_material = ShaderMaterial.new()
	_material.shader = WATER_SHADER

	# xy = direction, z = amplitude, w = wavelength.
	var direction_amplitude: Array[Vector4] = [
		Vector4(1.0, 0.18, 0.45, 34.0),
		Vector4(0.72, 0.69, 0.28, 21.0),
		Vector4(-0.36, 0.93, 0.15, 13.0),
		Vector4(0.94, -0.34, 0.08, 7.5),
	]
	# x = steepness, y = speed scale, z = phase offset.
	var shape: Array[Vector4] = [
		Vector4(0.20, 1.00, 0.00, 0.0),
		Vector4(0.15, 1.05, 1.70, 0.0),
		Vector4(0.12, 0.95, 3.10, 0.0),
		Vector4(0.08, 1.10, 5.20, 0.0),
	]
	_material.set_shader_parameter("wave_direction_amplitude", direction_amplitude)
	_material.set_shader_parameter("wave_shape", shape)
	material_override = _material


func _apply_time() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("simulation_time", _time_sec)
	_apply_wakes()


## Mirrors the live wake impulses from the shared WaveManager into the shader so
## the rendered surface deforms exactly where the physics samples lift it.
func _apply_wakes() -> void:
	if _material == null or _wave_manager == null:
		return
	if not _wave_manager.has_method("get_wake_count"):
		return
	var count_variant: Variant = _wave_manager.call("get_wake_count")
	var count: int = int(count_variant)
	_material.set_shader_parameter("wake_count", count)
	if count <= 0:
		return
	var origins: Array = _wave_manager.call("get_wake_origins_amplitudes") as Array
	var shapes: Array = _wave_manager.call("get_wake_shapes") as Array
	var directions: Array = _wave_manager.call("get_wake_directions") as Array
	_material.set_shader_parameter("wake_origin_amplitude", origins)
	_material.set_shader_parameter("wake_shape", shapes)
	_material.set_shader_parameter("wake_direction", directions)
