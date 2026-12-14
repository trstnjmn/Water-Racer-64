extends Node
## Central wave field for Wave League.
##
## Evaluates superimposed Gerstner waves deterministically for rendering and
## physics, and keeps a small list of transient radial impulses (ship waves,
## wakes, future gimmick waves) that fade out over time.
##
## All queries are stateless with respect to [param time_sec]: callers must pass
## the same simulation time to rendering and physics probes.

const GRAVITY: float = 9.81
const TAU_FULL: float = TAU
const INVERSE_ITERATIONS: int = 4
const NORMAL_SAMPLE_STEP: float = 0.25
## Hard cap on live wake impulses so the per-sample loop stays cheap.
const MAX_WAKE_IMPULSES: int = 32


class GerstnerWave:
	extends RefCounted

	var direction: Vector2
	var amplitude: float
	var wavelength: float
	var steepness: float
	var speed_scale: float
	var phase_offset: float

	func _init(
		p_direction: Vector2,
		p_amplitude: float,
		p_wavelength: float,
		p_steepness: float,
		p_speed_scale: float,
		p_phase_offset: float
	) -> void:
		direction = p_direction.normalized()
		amplitude = maxf(p_amplitude, 0.0)
		wavelength = maxf(p_wavelength, 0.1)
		steepness = clampf(p_steepness, 0.0, 1.0)
		speed_scale = maxf(p_speed_scale, 0.0)
		phase_offset = p_phase_offset


class WaveImpulse:
	extends RefCounted

	var id: int
	var origin_xz: Vector2
	var amplitude: float
	var radius: float
	var wavelength: float
	var speed: float
	var lifetime: float
	var direction: Vector2
	var start_time: float

	func _init(
		p_id: int,
		p_origin: Vector3,
		p_amplitude: float,
		p_radius: float,
		p_wavelength: float,
		p_speed: float,
		p_lifetime: float,
		p_direction: Vector2,
		p_start_time: float
	) -> void:
		id = p_id
		origin_xz = Vector2(p_origin.x, p_origin.z)
		amplitude = p_amplitude
		radius = p_radius
		wavelength = p_wavelength
		speed = p_speed
		lifetime = p_lifetime
		direction = p_direction.normalized()
		start_time = p_start_time


var _waves: Array[GerstnerWave] = []
var _impulses: Array[WaveImpulse] = []
var _next_impulse_id: int = 1
## Simulation time of the most recent height/normal query. Wake registrations
## that do not pass an explicit start time use this as "now".
var _last_query_time: float = 0.0


func _init() -> void:
	_build_default_waves()


## Returns the water surface height at [param pos] for [param time_sec].
func get_wave_height(pos: Vector3, time_sec: float) -> float:
	var world_xz: Vector2 = Vector2(pos.x, pos.z)
	var base_xz: Vector2 = _find_base_xz(world_xz, time_sec)
	var height: float = 0.0
	for wave: GerstnerWave in _waves:
		var angular_frequency: float = _angular_frequency(wave)
		var wave_number: float = TAU_FULL / wave.wavelength
		var phase: float = wave_number * wave.direction.dot(base_xz) - angular_frequency * time_sec + wave.phase_offset
		height += wave.amplitude * sin(phase)

	_last_query_time = maxf(_last_query_time, time_sec)
	_prune_expired(time_sec)
	height += _get_impulse_height(world_xz, time_sec)
	return height


## Returns the normalized surface normal at [param pos] for [param time_sec].
func get_wave_normal(pos: Vector3, time_sec: float) -> Vector3:
	var world_xz: Vector2 = Vector2(pos.x, pos.z)
	var base_xz: Vector2 = _find_base_xz(world_xz, time_sec)
	var tangent_x: Vector3 = Vector3(1.0, 0.0, 0.0)
	var tangent_z: Vector3 = Vector3(0.0, 0.0, 1.0)

	for wave: GerstnerWave in _waves:
		var wave_number: float = TAU_FULL / wave.wavelength
		var angular_frequency: float = _angular_frequency(wave)
		var phase: float = wave_number * wave.direction.dot(base_xz) - angular_frequency * time_sec + wave.phase_offset
		var sin_phase: float = sin(phase)
		var cos_phase: float = cos(phase)
		var dir_x: float = wave.direction.x
		var dir_z: float = wave.direction.y

		# Horizontal Gerstner displacement is Q * A * D * cos(phase) with
		# Q * A = steepness / k, so dP/dx0 and dP/dz0 follow analytically.
		var qa: float = wave.steepness / wave_number
		tangent_x.x -= qa * dir_x * dir_x * wave_number * sin_phase
		tangent_x.z -= qa * dir_x * dir_z * wave_number * sin_phase
		tangent_x.y += wave.amplitude * dir_x * wave_number * cos_phase

		tangent_z.x -= qa * dir_z * dir_x * wave_number * sin_phase
		tangent_z.z -= qa * dir_z * dir_z * wave_number * sin_phase
		tangent_z.y += wave.amplitude * dir_z * wave_number * cos_phase

	var normal: Vector3 = tangent_z.cross(tangent_x).normalized()

	_last_query_time = maxf(_last_query_time, time_sec)
	_prune_expired(time_sec)
	if not _impulses.is_empty():
		# Impulses are height-only ripples, so convert the base normal into a
		# slope and fold in the impulse gradient sampled at the world position.
		var impulse_gradient: Vector2 = _get_impulse_gradient(world_xz, time_sec)
		var base_slope_x: float = -normal.x / normal.y
		var base_slope_z: float = -normal.z / normal.y
		normal = Vector3(
			-(base_slope_x + impulse_gradient.x),
			1.0,
			-(base_slope_z + impulse_gradient.y)
		).normalized()
	return normal


## Registers a transient radial wave impulse (ship bow wave, wake, gimmick).
##
## [param start_time_sec] must use the same clock that is passed to
## [method get_wave_height] and [method get_wave_normal]. Returns the impulse id,
## or -1 when the parameters cannot produce a wave.
func register_dynamic_impulse(
	origin: Vector3,
	amplitude: float,
	radius: float,
	wavelength: float,
	speed: float,
	lifetime_sec: float,
	direction: Vector2 = Vector2.ZERO,
	start_time_sec: float = 0.0
) -> int:
	if amplitude <= 0.0 or lifetime_sec <= 0.0:
		return -1

	var impulse: WaveImpulse = WaveImpulse.new(
		_next_impulse_id,
		origin,
		amplitude,
		maxf(radius, 0.5),
		maxf(wavelength, 0.5),
		maxf(speed, 0.0),
		lifetime_sec,
		direction,
		start_time_sec
	)
	_next_impulse_id += 1
	_impulses.append(impulse)
	while _impulses.size() > MAX_WAKE_IMPULSES:
		# Nicht einfach das aelteste entfernen: bei vier Skis wuerde sonst eine
		# starke Schiffswelle durch kleine Heckwellen verdraengt. Es bleibt der
		# Impuls mit der geringsten Restwirkung (Amplitude * Restzeit).
		_impulses.remove_at(_weakest_impulse_index(start_time_sec))
	return impulse.id


func _weakest_impulse_index(at_time: float) -> int:
	var weakest: int = 0
	var weakest_score: float = INF
	for index: int in range(_impulses.size()):
		var impulse: WaveImpulse = _impulses[index]
		var remaining: float = clampf(
			1.0 - (at_time - impulse.start_time) / maxf(impulse.lifetime, 0.001), 0.0, 1.0
		)
		var score: float = impulse.amplitude * remaining
		if score < weakest_score:
			weakest_score = score
			weakest = index
	return weakest


## Registers a radial wake ring from a moving body (hull wake, ball impact).
##
## Position only uses X/Z; the ring expands from there and fades out over
## [param lifetime_sec]. Omit [param start_time_sec] to use the most recent
## queried simulation time. Returns the impulse id, or -1 if it could not spawn.
func register_wake_impulse(
	world_pos: Vector3,
	strength: float,
	radius: float,
	speed: float = 3.8,
	wavelength: float = 7.0,
	lifetime_sec: float = 1.1,
	start_time_sec: float = -1.0,
	direction: Vector2 = Vector2.ZERO
) -> int:
	if strength <= 0.0 or lifetime_sec <= 0.0:
		return -1
	var start: float = start_time_sec
	if start < 0.0:
		start = _last_query_time
	return register_dynamic_impulse(
		world_pos,
		strength,
		maxf(radius, 0.5),
		maxf(wavelength, 0.5),
		maxf(speed, 0.0),
		lifetime_sec,
		direction,
		start
	)


## Number of live wake impulses (for the water shader and debug probes).
func get_wake_count() -> int:
	return mini(_impulses.size(), MAX_WAKE_IMPULSES)


## xy = origin xz, z = amplitude, w = reach. Padded to [constant MAX_WAKE_IMPULSES].
func get_wake_origins_amplitudes() -> Array[Vector4]:
	var result: Array[Vector4] = []
	result.resize(MAX_WAKE_IMPULSES)
	for index: int in range(MAX_WAKE_IMPULSES):
		if index < _impulses.size():
			var impulse: WaveImpulse = _impulses[index]
			result[index] = Vector4(
				impulse.origin_xz.x,
				impulse.origin_xz.y,
				impulse.amplitude,
				impulse.radius
			)
		else:
			result[index] = Vector4.ZERO
	return result


## x = wavelength, y = expansion speed, z = lifetime, w = start time.
func get_wake_shapes() -> Array[Vector4]:
	var result: Array[Vector4] = []
	result.resize(MAX_WAKE_IMPULSES)
	for index: int in range(MAX_WAKE_IMPULSES):
		if index < _impulses.size():
			var impulse: WaveImpulse = _impulses[index]
			result[index] = Vector4(
				impulse.wavelength,
				impulse.speed,
				impulse.lifetime,
				impulse.start_time
			)
		else:
			result[index] = Vector4.ZERO
	return result


## xy = direction bias of the ring (zero means an even radial wake).
func get_wake_directions() -> Array[Vector4]:
	var result: Array[Vector4] = []
	result.resize(MAX_WAKE_IMPULSES)
	for index: int in range(MAX_WAKE_IMPULSES):
		if index < _impulses.size():
			var impulse: WaveImpulse = _impulses[index]
			result[index] = Vector4(impulse.direction.x, impulse.direction.y, 0.0, 0.0)
		else:
			result[index] = Vector4.ZERO
	return result


## Removes every registered impulse.
func clear_dynamic_impulses() -> void:
	_impulses.clear()


## Number of impulses that have not expired at the last queried simulation time.
func get_active_impulse_count() -> int:
	return _impulses.size()


func _build_default_waves() -> void:
	_waves.clear()
	# Sum of steepness stays below 1.0 so the Gerstner surface cannot fold.
	_waves.append(GerstnerWave.new(Vector2(1.0, 0.18), 0.45, 34.0, 0.20, 1.00, 0.00))
	_waves.append(GerstnerWave.new(Vector2(0.72, 0.69), 0.28, 21.0, 0.15, 1.05, 1.70))
	_waves.append(GerstnerWave.new(Vector2(-0.36, 0.93), 0.15, 13.0, 0.12, 0.95, 3.10))
	_waves.append(GerstnerWave.new(Vector2(0.94, -0.34), 0.08, 7.5, 0.08, 1.10, 5.20))


func _angular_frequency(wave: GerstnerWave) -> float:
	var wave_number: float = TAU_FULL / wave.wavelength
	return sqrt(GRAVITY * wave_number) * wave.speed_scale


func _find_base_xz(world_xz: Vector2, time_sec: float) -> Vector2:
	# Gerstner waves displace horizontally, so the queried world position is not
	# the parameter position. Fixed-point iteration inverts that displacement.
	var base_xz: Vector2 = world_xz
	for _iteration: int in range(INVERSE_ITERATIONS):
		var offset: Vector2 = Vector2.ZERO
		for wave: GerstnerWave in _waves:
			var wave_number: float = TAU_FULL / wave.wavelength
			var angular_frequency: float = _angular_frequency(wave)
			var phase: float = wave_number * wave.direction.dot(base_xz) - angular_frequency * time_sec + wave.phase_offset
			offset += wave.direction * (wave.steepness / wave_number) * cos(phase)
		base_xz = world_xz - offset
	return base_xz


func _get_impulse_height(world_xz: Vector2, time_sec: float) -> float:
	var total: float = 0.0
	for impulse: WaveImpulse in _impulses:
		var age: float = time_sec - impulse.start_time
		if age < 0.0 or age > impulse.lifetime:
			continue

		var delta: Vector2 = world_xz - impulse.origin_xz
		var distance: float = delta.length()
		if distance > impulse.radius:
			continue

		var wave_number: float = TAU_FULL / impulse.wavelength
		var ring_radius: float = impulse.speed * age
		var ring_width: float = maxf(impulse.wavelength * 0.55, 1.0)
		var ring_offset: float = (distance - ring_radius) / ring_width
		var envelope: float = exp(-ring_offset * ring_offset)
		var decay: float = 1.0 - age / impulse.lifetime
		var edge_falloff: float = 1.0 - smoothstep(impulse.radius * 0.6, impulse.radius, distance)
		var gain: float = envelope * decay * edge_falloff
		if gain <= 0.0001:
			continue

		if impulse.direction.length_squared() > 0.0 and distance > 0.0001:
			var alignment: float = delta.dot(impulse.direction) / distance
			gain *= 0.5 + 0.5 * clampf(alignment, 0.0, 1.0)

		var phase: float = wave_number * (ring_radius - distance)
		total += impulse.amplitude * gain * sin(phase)
	return total


func _get_impulse_gradient(world_xz: Vector2, time_sec: float) -> Vector2:
	var right: float = _get_impulse_height(world_xz + Vector2(NORMAL_SAMPLE_STEP, 0.0), time_sec)
	var left: float = _get_impulse_height(world_xz - Vector2(NORMAL_SAMPLE_STEP, 0.0), time_sec)
	var forward: float = _get_impulse_height(world_xz + Vector2(0.0, NORMAL_SAMPLE_STEP), time_sec)
	var backward: float = _get_impulse_height(world_xz - Vector2(0.0, NORMAL_SAMPLE_STEP), time_sec)
	return Vector2(
		(right - left) / (2.0 * NORMAL_SAMPLE_STEP),
		(forward - backward) / (2.0 * NORMAL_SAMPLE_STEP)
	)


## In-place statt jedes Mal ein neues Array zu allokieren: diese Funktion
## laeuft bei jeder einzelnen Hoehen-/Normalenabfrage (mehrere hundert Male
## pro Frame).
func _prune_expired(time_sec: float) -> void:
	var index: int = _impulses.size() - 1
	while index >= 0:
		var impulse: WaveImpulse = _impulses[index]
		if time_sec - impulse.start_time > impulse.lifetime:
			_impulses.remove_at(index)
		index -= 1
