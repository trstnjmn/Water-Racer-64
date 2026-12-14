class_name BallMarker
extends Node3D
## Soft blob shadow plus a bright position ring on the water under the ball.
##
## The marker follows only the ball's horizontal position and samples the shared
## Gerstner height, so it stays glued to the wave surface instead of inheriting
## the ball's altitude or spin. Rocket League's ground circle encodes height in
## its size (it swells as the ball drops); this shadow does the same and also
## darkens as the ball gets lower, so a low ball reads as a strong shadow and a
## high ball as a faint one. On top of the shadow sits a crisp white ring that
## marks the position and grows the higher the ball floats.

## Shadow radius on the water, a little wider than the ball itself.
@export var shadow_radius: float = 1.95
## Base radius of the bright position ring while the ball sits low.
@export var ring_base_radius: float = 0.95
## Extra ring radius per metre of ball altitude - the higher the ball, the
## bigger the white circle gets.
@export var ring_growth_per_meter: float = 0.13
## Altitude at which the ring stops growing.
@export var ring_max_height: float = 12.0
## Colour of the position ring.
@export var ring_color: Color = Color(0.96, 0.99, 1.0)
## Opacity while the ball sits low on the water.
@export var low_alpha: float = 0.62
## Opacity at [member far_height] and above.
@export var high_alpha: float = 0.10
## Shadow scale while the ball is low, relative to [member shadow_radius].
@export var low_scale: float = 1.0
## Shadow scale at [member far_height] and above (Rocket League style: the
## circle shrinks as the ball rises).
@export var high_scale: float = 0.52
## Ball height above the surface up to which the shadow is at its strongest.
@export var near_height: float = 1.2
## Ball height at which the shadow has fully faded and shrunk.
@export var far_height: float = 7.5
## Lift above the sampled surface to avoid z-fighting with the water.
@export var float_offset: float = 0.07

const RING_SEGMENTS: int = 64

var simulation_time: float = 0.0

var _target: Node3D
var _wave_manager: Node
var _shadow: MeshInstance3D
var _shadow_material: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mesh: ImmediateMesh
var _ring_material: StandardMaterial3D
var _external_time: bool = false
## Nur fuer Dev-Szenen ohne externen Takt; im Spiel treibt GameRoot die Pose.
var _pose_updates: int = 0


func _ready() -> void:
	_wave_manager = get_node_or_null("/root/WaveManager")
	_build_shadow()
	_update_pose()


## Registers the body the shadow should track (normally the match ball).
func setup(target: Node3D) -> void:
	_target = target
	_update_pose()


## Keeps the shadow on the same clock as the rendered water.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_update_pose()


func _process(delta: float) -> void:
	# GameRoot setzt den Takt jeden Frame und ruft set_simulation_time() bereits
	# auf: sonst wuerde der 64-Segment-Ring zweimal pro Frame neu gebaut.
	if _external_time:
		return
	simulation_time += delta
	_update_pose()


func _update_pose() -> void:
	_pose_updates += 1
	# Hide the ground circle while the ball is parked out of play during the
	# kickoff countdown, otherwise a lone ring sits in the centre of the pitch.
	if _target == null or not _target.visible:
		visible = false
		return
	visible = true
	var point: Vector3 = _target.global_position
	var water_height: float = _sample_water_height(Vector3(point.x, 0.0, point.z))
	global_position = Vector3(point.x, water_height + float_offset, point.z)

	# Rocket League encodes ball height in the ground circle: the closer the ball
	# gets, the bigger and stronger the circle becomes. The user-facing shadow
	# maps that same closeness to opacity, so a low ball casts a dark shadow and a
	# high ball only a faint one.
	var altitude: float = maxf(point.y - water_height, 0.0)
	var height_t: float = clampf(
		(altitude - near_height) / maxf(far_height - near_height, 0.001),
		0.0,
		1.0
	)
	height_t = height_t * height_t * (3.0 - 2.0 * height_t)
	var closeness: float = 1.0 - height_t
	_shadow_material.albedo_color = Color(1.0, 1.0, 1.0, lerpf(high_alpha, low_alpha, closeness))
	var size: float = lerpf(high_scale, low_scale, closeness)
	_shadow.scale = Vector3(size, 1.0, size)

	# Bright position ring: crisp white circle that grows with the ball's
	# altitude, so a high ball still has an unmistakable target on the water.
	var ring_height: float = clampf(altitude - near_height, 0.0, ring_max_height)
	var ring_radius: float = ring_base_radius + ring_height * ring_growth_per_meter
	_update_ring_geometry(ring_radius)


func _build_shadow() -> void:
	_shadow_material = StandardMaterial3D.new()
	_shadow_material.albedo_texture = _make_soft_disc()
	_shadow_material.albedo_color = Color(1.0, 1.0, 1.0, low_alpha)
	_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shadow_material.disable_receive_shadows = true

	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = Vector2(shadow_radius * 2.0, shadow_radius * 2.0)
	_shadow.mesh = mesh
	_shadow.material_override = _shadow_material
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)

	_ring_material = StandardMaterial3D.new()
	_ring_material.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.92)
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_material.emission_enabled = true
	_ring_material.emission = ring_color
	_ring_material.emission_energy_multiplier = 1.2

	_ring_mesh = ImmediateMesh.new()
	_ring = MeshInstance3D.new()
	_ring.name = "PositionRing"
	_ring.mesh = _ring_mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## Tiny radial gradient so the shadow has a soft edge instead of a hard disc.
func _make_soft_disc() -> ImageTexture:
	var resolution: int = 64
	var image: Image = Image.create(resolution, resolution, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.02, 0.03, 0.0))
	for y: int in range(resolution):
		for x: int in range(resolution):
			var u: float = (float(x) + 0.5) / float(resolution) * 2.0 - 1.0
			var v: float = (float(y) + 0.5) / float(resolution) * 2.0 - 1.0
			var distance: float = sqrt(u * u + v * v)
			var alpha: float = clampf(1.0 - distance, 0.0, 1.0)
			alpha = alpha * alpha
			image.set_pixel(x, y, Color(0.0, 0.02, 0.03, alpha))
	return ImageTexture.create_from_image(image)


## Rebuilds the ring as a ribbon that follows the wave surface, so the circle
## never sinks into a crest or floats above a trough.
func _update_ring_geometry(radius: float) -> void:
	var width: float = maxf(radius * 0.085, 0.12)
	var inner_radius: float = maxf(radius - width, 0.1)
	var base_y: float = global_position.y
	_ring_mesh.clear_surfaces()
	_ring_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ring_material)
	for index: int in range(RING_SEGMENTS):
		var angle_a: float = TAU * float(index) / float(RING_SEGMENTS)
		var angle_b: float = TAU * float(index + 1) / float(RING_SEGMENTS)
		var dir_a: Vector3 = Vector3(cos(angle_a), 0.0, sin(angle_a))
		var dir_b: Vector3 = Vector3(cos(angle_b), 0.0, sin(angle_b))
		var inner_a: Vector3 = _ring_point(dir_a * inner_radius, base_y)
		var outer_a: Vector3 = _ring_point(dir_a * radius, base_y)
		var inner_b: Vector3 = _ring_point(dir_b * inner_radius, base_y)
		var outer_b: Vector3 = _ring_point(dir_b * radius, base_y)
		_ring_mesh.surface_add_vertex(inner_a)
		_ring_mesh.surface_add_vertex(outer_a)
		_ring_mesh.surface_add_vertex(outer_b)
		_ring_mesh.surface_add_vertex(inner_a)
		_ring_mesh.surface_add_vertex(outer_b)
		_ring_mesh.surface_add_vertex(inner_b)
	_ring_mesh.surface_end()


func _ring_point(offset: Vector3, base_y: float) -> Vector3:
	var world_x: float = global_position.x + offset.x
	var world_z: float = global_position.z + offset.z
	var water_height: float = _sample_water_height(Vector3(world_x, 0.0, world_z))
	return Vector3(offset.x, water_height - base_y + 0.02, offset.z)


func _sample_water_height(world_pos: Vector3) -> float:
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", world_pos, simulation_time)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			return result as float
		if type_id == TYPE_INT:
			return float(result)
	return 0.0
