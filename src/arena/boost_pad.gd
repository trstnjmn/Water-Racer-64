class_name BoostPad
extends Node3D
## Floating Wave League boost buoy.
##
## Small pads restore part of the jet-ski tank on a short cooldown, large pads
## restore the whole tank on a longer cooldown. The pad rides the shared wave
## surface through [WaveManager] and uses a generous [Area3D] so driving over it
## feels forgiving. Pickup state is shown with a bright active visual and a dimmed
## cooldown visual.

signal collected(boost_percent: float)

const SMALL_RADIUS: float = 1.5
const LARGE_RADIUS: float = 2.4
const FLOAT_HEIGHT: float = 0.35
const TRIGGER_RADIUS_SCALE: float = 1.45
const TRIGGER_HEIGHT: float = 4.0
const SMALL_ACTIVE_COLOR: Color = WlPalette.CYAN
const LARGE_ACTIVE_COLOR: Color = WlPalette.YELLOW
const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")

@export var large_pad: bool = false
@export var small_boost_percent: float = 12.0
@export var large_boost_percent: float = 100.0
@export var small_cooldown_sec: float = 4.0
@export var large_cooldown_sec: float = 10.0

var simulation_time: float = 0.0

var _wave_manager: Node
var _area: Area3D
var _active_root: Node3D
var _cooldown_root: Node3D
var _radius: float = SMALL_RADIUS
var _cooldown_total: float = 1.0
var _cooldown_remaining: float = 0.0
var _external_time: bool = false


func _ready() -> void:
	_radius = LARGE_RADIUS if large_pad else SMALL_RADIUS
	_cooldown_total = large_cooldown_sec if large_pad else small_cooldown_sec
	_wave_manager = get_node_or_null("/root/WaveManager")
	_build_trigger()
	_build_visuals()
	_set_active(true)
	_update_height()


func _process(delta: float) -> void:
	if not _external_time:
		simulation_time += delta

	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
		if _cooldown_remaining <= 0.0:
			_set_active(true)

	_update_height()
	if _active_root.visible:
		_active_root.rotate_y(delta * 0.8)


## Drives wave sampling from the arena's central simulation clock.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true


## Beta-Option „Unendlich Boost": Pad unsichtbar und ohne Pickup-Kollision.
func set_enabled(enabled: bool) -> void:
	visible = enabled
	if is_instance_valid(_area):
		_area.monitoring = enabled


func is_on_cooldown() -> bool:
	return _cooldown_remaining > 0.0


func get_cooldown_remaining() -> float:
	return _cooldown_remaining


func get_boost_percent() -> float:
	return large_boost_percent if large_pad else small_boost_percent


func _build_trigger() -> void:
	_area = Area3D.new()
	_area.name = "PickupArea"
	_area.collision_layer = 0
	_area.collision_mask = 1
	_area.monitoring = true
	_area.monitorable = false

	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = _radius * TRIGGER_RADIUS_SCALE
	shape.height = TRIGGER_HEIGHT

	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	_area.add_child(collider)
	add_child(_area)

	_area.body_entered.connect(_on_body_entered)


func _build_visuals() -> void:
	_active_root = Node3D.new()
	_active_root.name = "Active"
	add_child(_active_root)

	_cooldown_root = Node3D.new()
	_cooldown_root.name = "Cooldown"
	add_child(_cooldown_root)

	var active_color: Color = LARGE_ACTIVE_COLOR if large_pad else SMALL_ACTIVE_COLOR
	var active_material: StandardMaterial3D = _make_emissive_material(active_color, 2.6)
	var core_material: StandardMaterial3D = _make_emissive_material(
		active_color.lerp(Color.WHITE, 0.55), 3.4
	)

	if MODEL_LOADER.attach(_active_root, "boost_buoy.glb", _radius * 2.0, -0.25) == null:
		_active_root.add_child(_make_disc(active_material, _radius, 0.16))
		var active_ring: MeshInstance3D = _make_ring(active_material, _radius * 0.72, _radius)
		active_ring.position.y = 0.08
		_active_root.add_child(active_ring)
		var core: MeshInstance3D = _make_disc(core_material, _radius * 0.34, 0.26)
		core.position.y = 0.10
		_active_root.add_child(core)

	var beam: MeshInstance3D = _make_beam(active_material)
	_active_root.add_child(beam)

	var dim_material: StandardMaterial3D = _make_dim_material()
	_cooldown_root.add_child(_make_disc(dim_material, _radius, 0.12))
	var dim_ring: MeshInstance3D = _make_ring(dim_material, _radius * 0.72, _radius)
	dim_ring.position.y = 0.07
	_cooldown_root.add_child(dim_ring)


func _make_disc(material: StandardMaterial3D, radius: float, height: float) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


func _make_ring(material: StandardMaterial3D, inner_radius: float, outer_radius: float) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 24
	mesh.ring_segments = 8
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


## Soft vertical column so buoys stay visible across the pitch and from the air.
func _make_beam(source: StandardMaterial3D) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(source.albedo_color.r, source.albedo_color.g, source.albedo_color.b, 0.28)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = source.albedo_color
	material.emission_energy_multiplier = 1.2

	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.10
	mesh.bottom_radius = 0.24
	mesh.height = 5.5
	mesh.radial_segments = 7
	mesh.rings = 1
	visual.mesh = mesh
	visual.material_override = material
	visual.position.y = 2.8
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


func _make_emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = 0.3
	return material


func _make_dim_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = WlPalette.alpha(WlPalette.TEXT_MUTED, 0.35)
	material.roughness = 0.75
	return material


func _set_active(active: bool) -> void:
	_active_root.visible = active
	_cooldown_root.visible = not active


func _update_height() -> void:
	var water_height: float = 0.0
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", global_position, simulation_time)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			water_height = result as float
		elif type_id == TYPE_INT:
			water_height = float(result)
	global_position.y = water_height + FLOAT_HEIGHT


func _on_body_entered(body: Node3D) -> void:
	if _cooldown_remaining > 0.0:
		return
	if not (body is JetSki):
		return

	var ski: JetSki = body as JetSki
	if ski.get_boost_percent() >= 99.9:
		return

	# Only adds to the current charge, so a pad tops the tank up instead of
	# overwriting whatever boost the player already has.
	ski.add_boost_percent(get_boost_percent())
	_cooldown_remaining = _cooldown_total
	_set_active(false)
	collected.emit(get_boost_percent())

	var audio: AudioManager = AudioManager.instance
	if audio != null:
		var pitch: float = 1.15 if large_pad else 1.0
		audio.play_one_shot(AudioManager.Event.BOOST_PAD, global_position, -6.0, pitch)
