class_name GimmickBase
extends Node3D
## Shared base for the individually toggleable Spec 2.4 gimmicks.
##
## Every gimmick owns its own visuals, lifecycle and wave interaction. The
## GimmickManager only calls configure(), activate(), deactivate(), trigger(),
## tick() and reset(), so each one can be switched without touching the others.
## Gimmicks are visual/kinematic nodes: they never modify the authored arena
## colliders, coastline, water mesh or wave math.

const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")
const WAVE_MANAGER_PATH: String = "/root/WaveManager"

var arena: WaveArena = null
var ski: JetSki = null
var ball: GameBall = null
var waves: Node = null
var clock: float = 0.0
var active: bool = false

var _visual: Node3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func configure(p_arena: WaveArena, p_ski: JetSki, p_ball: GameBall) -> void:
	arena = p_arena
	ski = p_ski
	ball = p_ball
	waves = get_node_or_null(WAVE_MANAGER_PATH)
	_rng.seed = 20260415


func set_simulation_time(value: float) -> void:
	clock = value


func activate() -> void:
	active = true


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func reset() -> void:
	pass


## Shared wave injection through the existing WaveManager API.
func emit_wave(origin: Vector3, amplitude: float, radius: float, lifetime: float) -> void:
	if waves == null or not waves.has_method("register_dynamic_impulse"):
		return
	waves.call(
		"register_dynamic_impulse",
		origin,
		amplitude,
		radius,
		9.0,
		7.0,
		lifetime,
		Vector2.ZERO,
		clock
	)


func first_visual_mesh() -> MeshInstance3D:
	var meshes: Array[Node] = visual_root().find_children("*", "MeshInstance3D", true, false)
	return meshes[0] as MeshInstance3D if not meshes.is_empty() else null


func water_height(world_pos: Vector3) -> float:
	if waves == null or not waves.has_method("get_wave_height"):
		return 0.0
	var result: Variant = waves.call("get_wave_height", world_pos, clock)
	return float(result) if (typeof(result) == TYPE_FLOAT or typeof(result) == TYPE_INT) else 0.0


## Oberflaechennormale der gemeinsamen Wellenquelle. Gimmicks neigen sich damit
## entlang der Wellen, statt starr ueber das Wasser zu gleiten.
func water_normal(world_pos: Vector3) -> Vector3:
	if waves == null or not waves.has_method("get_wave_normal"):
		return Vector3.UP
	var result: Variant = waves.call("get_wave_normal", world_pos, clock)
	if result is Vector3:
		var normal: Vector3 = result as Vector3
		if normal.length_squared() > 0.0001:
			return normal.normalized()
	return Vector3.UP


func play_cue(event: AudioManager.Event, volume_db: float = -6.0) -> void:
	var audio: AudioManager = AudioManager.instance
	if audio != null and audio.has_method("play_ui"):
		audio.play_ui(event, volume_db, 1.0)


## Low-poly stand-in builder; returns true when an authored model was used.
func attach_model(file_name: String, target_size: float, base_y: float) -> bool:
	if _visual == null:
		_visual = Node3D.new()
		_visual.name = "Visual"
		add_child(_visual)
	# Always attempt the authored model; return false so the caller can build
	# its low-poly fallback when the .glb is absent.
	return MODEL_LOADER.attach(_visual, file_name, target_size, base_y) != null


func visual_root() -> Node3D:
	if _visual == null:
		_visual = Node3D.new()
		_visual.name = "Visual"
		add_child(_visual)
	return _visual


func material(color: Color, roughness: float = 0.7) -> StandardMaterial3D:
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	# Dezenter Wireframe-Glow im Blueprint-Stil, ohne die Lesbarkeit zu ändern.
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = 0.22
	return result


func box(
	parent: Node3D,
	size: Vector3,
	position: Vector3,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return add_mesh(parent, mesh, position, mat)


func sphere(
	parent: Node3D,
	radius: float,
	position: Vector3,
	scale: Vector3,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var instance: MeshInstance3D = add_mesh(parent, mesh, position, mat)
	instance.scale = scale
	return instance


func fin(
	parent: Node3D,
	size: Vector3,
	position: Vector3,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var mesh: PrismMesh = PrismMesh.new()
	mesh.size = size
	mesh.left_to_right = 0.25
	return add_mesh(parent, mesh, position, mat)


func add_mesh(
	parent: Node3D,
	mesh: Mesh,
	position: Vector3,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = position
	parent.add_child(instance)
	return instance


## Shared low-poly dolphin silhouette (body, snout, dorsal fin, tail fluke).
func build_dolphin(parent: Node3D, mat: StandardMaterial3D) -> void:
	sphere(parent, 0.9, Vector3.ZERO, Vector3(0.75, 0.8, 2.1), mat)
	box(parent, Vector3(0.5, 0.32, 1.1), Vector3(0.0, -0.06, -2.0), mat)
	fin(parent, Vector3(0.16, 1.1, 1.0), Vector3(0.0, 0.85, 0.35), mat)
	fin(parent, Vector3(1.7, 0.14, 0.9), Vector3(0.0, 0.0, 2.35), mat)
	box(parent, Vector3(1.2, 0.14, 0.6), Vector3(0.0, -0.45, -0.1), mat)


func clear_visual_children() -> void:
	var root: Node3D = visual_root()
	for child: Node in root.get_children():
		child.queue_free()
