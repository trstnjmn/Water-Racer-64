class_name BuoyancyProbe
extends Node3D
## Samples the WaveManager wave field at one hull point and applies buoyancy and
## hydrodynamic drag to the nearest RigidBody3D ancestor.
##
## Wave Race style surface contact: buoyancy is a critically damped spring and
## the vertical drag is measured against the *moving* water surface rather than
## against world zero. That makes the hull ride the wave instead of oscillating
## behind it. The wave's vertical velocity is a feed-forward term, so a rising
## crest carries the hull up with it instead of the hull having to catch up.
##
## Attach several probes to a rigid body (bow, stern, flanks) to get depth-scaled
## lift and natural roll/pitch behaviour. The probe falls back to a flat water
## surface at [member fallback_water_level] if WaveManager is unavailable.

const WAVE_VELOCITY_STEP: float = 0.02

@export var buoyancy_force: float = 650.0
@export var max_submersion_depth: float = 0.6
## Damping against the vertical speed *relative to the water surface*.
@export var vertical_damping: float = 420.0
@export var linear_drag: float = 55.0
@export var angular_drag: float = 45.0
@export_range(0.0, 1.0, 0.05) var normal_influence: float = 0.25
## How strongly the hull's vertical velocity follows the wave's vertical motion.
@export_range(0.0, 1.0, 0.05) var wave_follow: float = 0.85
@export var fallback_water_level: float = 0.0

## Simulation time used for wave sampling. The owner can drive this through
## [method set_simulation_time]; otherwise the probe advances its own clock.
var simulation_time: float = 0.0

var _body: RigidBody3D
var _wave_manager: Node
var _external_time: bool = false
## Owner lowers this during takeoff so the damping cannot eat the jump impulse.
var damping_scale: float = 1.0
## Owner lowers the speed-proportional drag while boosting (RL boost overcomes
## coasting drag rather than fighting a velocity-proportional one).
var drag_scale: float = 1.0


func _ready() -> void:
	_body = _find_rigid_body()
	_wave_manager = get_node_or_null("/root/WaveManager")
	if _body == null:
		push_warning("BuoyancyProbe requires a RigidBody3D ancestor.")
		set_physics_process(false)


## Lets an external simulation clock drive this probe.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true


func _physics_process(delta: float) -> void:
	if _body == null:
		return
	if not _external_time:
		simulation_time += delta

	var sample_position: Vector3 = global_position
	var water_height: float = _sample_wave_height(sample_position, simulation_time)
	var submersion_depth: float = water_height - sample_position.y
	if submersion_depth <= 0.0:
		return

	var submerged_ratio: float = clampf(
		submersion_depth / maxf(max_submersion_depth, 0.01),
		0.0,
		1.0
	)
	var surface_normal: Vector3 = _sample_wave_normal(sample_position, simulation_time)
	var buoyancy_direction: Vector3 = (Vector3.UP + surface_normal * normal_influence).normalized()
	var buoyant_force: Vector3 = buoyancy_direction * buoyancy_force * submerged_ratio

	# Wave Race "dampen the waves": damp the velocity error against the surface,
	# not against a static world. A rising crest is followed, not fought.
	var wave_velocity_y: float = _sample_wave_velocity_y(sample_position, simulation_time)
	var relative_vertical_speed: float = _body.linear_velocity.y - wave_velocity_y
	var surface_drag: Vector3 = (
		Vector3.UP * -relative_vertical_speed * vertical_damping * damping_scale * submerged_ratio
	)
	var drag_force: Vector3 = -_body.linear_velocity * linear_drag * drag_scale * submerged_ratio
	var total_force: Vector3 = buoyant_force + surface_drag + drag_force
	var lever_arm: Vector3 = sample_position - _body.global_position

	_body.apply_force(total_force, lever_arm)
	_body.apply_torque(-_body.angular_velocity * angular_drag * submerged_ratio)


## Central-difference estimate of the water surface's vertical speed at a point.
func _sample_wave_velocity_y(world_pos: Vector3, time_sec: float) -> float:
	var now: float = _sample_wave_height(world_pos, time_sec)
	var before: float = _sample_wave_height(world_pos, time_sec - WAVE_VELOCITY_STEP)
	return clampf((now - before) / WAVE_VELOCITY_STEP, -12.0, 12.0) * wave_follow


func _find_rigid_body() -> RigidBody3D:
	var current: Node = get_parent()
	while current != null:
		if current is RigidBody3D:
			return current as RigidBody3D
		current = current.get_parent()
	return null


func _sample_wave_height(world_pos: Vector3, time_sec: float) -> float:
	if _wave_manager != null and _wave_manager.has_method("get_wave_height"):
		var result: Variant = _wave_manager.call("get_wave_height", world_pos, time_sec)
		var type_id: int = typeof(result)
		if type_id == TYPE_FLOAT:
			return result as float
		if type_id == TYPE_INT:
			return float(result)
	return fallback_water_level


func _sample_wave_normal(world_pos: Vector3, time_sec: float) -> Vector3:
	if _wave_manager != null and _wave_manager.has_method("get_wave_normal"):
		var result: Variant = _wave_manager.call("get_wave_normal", world_pos, time_sec)
		if result is Vector3:
			var normal: Vector3 = result as Vector3
			if normal.length_squared() > 0.0001:
				return normal.normalized()
	return Vector3.UP
