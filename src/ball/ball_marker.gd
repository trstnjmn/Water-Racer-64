class_name BallMarker
extends Node3D
## Soft blob shadow that marks the ball's position on the water.
##
## The marker follows only the ball's horizontal position and samples the shared
## Gerstner height, so it stays glued to the wave surface instead of inheriting
## the ball's altitude or spin. Rocket League's ground circle encodes height in
## its size (it swells as the ball drops); this shadow does the same and also
## darkens as the ball gets lower, so a low ball reads as a strong shadow and a
## high ball as a faint one.

## Shadow radius on the water, a little wider than the ball itself.
@export var shadow_radius: float = 1.95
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

var simulation_time: float = 0.0

var _target: Node3D
var _wave_manager: Node
var _shadow: MeshInstance3D
var _shadow_material: StandardMaterial3D
var _external_time: bool = false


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
	if not _external_time:
		simulation_time += delta
	_update_pose()


func _update_pose() -> void:
	if _target == null:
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
	scale = Vector3(size, 1.0, size)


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


func _sample_water_height(world_pos: Vector3) -> float:
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", world_pos, simulation_time)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			return result as float
		if type_id == TYPE_INT:
			return float(result)
	return 0.0
