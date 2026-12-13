class_name WakeField
extends Node
## Bridges jet-ski wake impulses into both worlds.
##
## Every wake is registered with the shared [WaveManager] (so the ball and the
## hulls really ride it) and mirrored into the water shader as a dynamic ring
## (so the rendered surface is displaced by the same wave). The shader keeps the
## ten most recent rings, which covers both skis comfortably.

const WAKE_SHADER: Shader = preload("res://src/water/wake_water.gdshader")
const MAX_WAKES: int = 10

var _wave_manager: Node
var _material: ShaderMaterial
var _simulation_time: float = 0.0
var _impulses: Array[Dictionary] = []


## Takes over the water material and copies over the base wave settings.
func setup(water: MeshInstance3D, wave_manager: Node) -> void:
	_wave_manager = wave_manager
	if water == null:
		return

	_material = ShaderMaterial.new()
	_material.shader = WAKE_SHADER
	var previous: ShaderMaterial = water.material_override as ShaderMaterial
	if previous != null:
		_material.set_shader_parameter(
			"wave_direction_amplitude",
			previous.get_shader_parameter("wave_direction_amplitude")
		)
		_material.set_shader_parameter("wave_shape", previous.get_shader_parameter("wave_shape"))
		_material.set_shader_parameter("simulation_time", previous.get_shader_parameter("simulation_time"))
	water.material_override = _material
	_upload()


func set_simulation_time(time_sec: float) -> void:
	_simulation_time = time_sec
	if _material != null:
		_material.set_shader_parameter("simulation_time", time_sec)
	_upload()


## Registers a wake ring for physics and for the rendered water surface.
func spawn_impulse(
	origin: Vector3,
	amplitude: float,
	radius: float,
	wavelength: float,
	speed: float,
	lifetime_sec: float,
	direction: Vector2,
	start_time_sec: float
) -> void:
	if amplitude <= 0.0 or lifetime_sec <= 0.0:
		return
	if _wave_manager != null and _wave_manager.has_method("register_dynamic_impulse"):
		_wave_manager.call(
			"register_dynamic_impulse",
			origin,
			amplitude,
			radius,
			wavelength,
			speed,
			lifetime_sec,
			direction,
			start_time_sec
		)

	_impulses.append({
		"origin": Vector2(origin.x, origin.z),
		"amplitude": amplitude,
		"radius": radius,
		"wavelength": wavelength,
		"speed": speed,
		"lifetime": lifetime_sec,
		"direction": direction,
		"start": start_time_sec,
	})
	while _impulses.size() > MAX_WAKES:
		_impulses.pop_front()
	_upload()


func get_active_wake_count() -> int:
	return _impulses.size()


func _upload() -> void:
	if _material == null:
		return

	var kept: Array[Dictionary] = []
	for impulse: Dictionary in _impulses:
		var start: float = impulse["start"] as float
		var lifetime: float = impulse["lifetime"] as float
		if _simulation_time - start <= lifetime:
			kept.append(impulse)
	_impulses = kept

	var origins_amplitudes: Array[Vector4] = []
	var shapes: Array[Vector4] = []
	var directions: Array[Vector4] = []
	var count: int = 0
	for impulse: Dictionary in _impulses:
		if count >= MAX_WAKES:
			break
		var origin: Vector2 = impulse["origin"] as Vector2
		var direction: Vector2 = impulse["direction"] as Vector2
		origins_amplitudes.append(Vector4(
			origin.x,
			origin.y,
			impulse["amplitude"] as float,
			impulse["radius"] as float
		))
		shapes.append(Vector4(
			impulse["wavelength"] as float,
			impulse["speed"] as float,
			impulse["lifetime"] as float,
			impulse["start"] as float
		))
		directions.append(Vector4(direction.x, direction.y, 0.0, 0.0))
		count += 1

	while origins_amplitudes.size() < MAX_WAKES:
		origins_amplitudes.append(Vector4.ZERO)
		shapes.append(Vector4.ZERO)
		directions.append(Vector4.ZERO)

	_material.set_shader_parameter("wake_count", count)
	_material.set_shader_parameter("wake_origin_amplitude", origins_amplitudes)
	_material.set_shader_parameter("wake_shape", shapes)
	_material.set_shader_parameter("wake_direction", directions)
