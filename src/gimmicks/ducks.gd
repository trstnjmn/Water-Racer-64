class_name Ducks
extends GimmickBase
## Ducks land briefly on the water and flee when the jet-ski or ball approaches.
##
## Each duck keeps its own state; all visuals are procedural (or duck.glb when
## present). No colliders are added, so arena physics stay untouched.

enum DuckState {
	GONE,
	LANDED,
	FLEEING,
}

@export var duck_count: int = 4
@export var flee_distance: float = 9.0
@export var flee_speed: float = 8.0
@export var flee_rise: float = 4.0
@export var flee_sec: float = 2.2
@export var repeat_interval_sec: float = 16.0
@export var spawn_radius: float = 24.0
@export var land_height: float = 0.28

var _ducks: Array[Node3D] = []
var _states: Array[int] = []
var _timers: Array[float] = []
var _directions: Array[Vector3] = []
var _repeat_timer: float = 0.0
var _quacked: bool = false


func _ready() -> void:
	var root: Node3D = visual_root()
	var body: StandardMaterial3D = material(Color(0.94, 0.82, 0.32))
	var beak: StandardMaterial3D = material(Color(0.95, 0.48, 0.16))
	for index: int in range(duck_count):
		var duck: Node3D = Node3D.new()
		duck.name = "Duck%d" % index
		root.add_child(duck)
		if MODEL_LOADER.attach(duck, "duck.glb", 1.6, -0.3) == null:
			build_duck(duck, body, beak)
		duck.visible = false
		_ducks.append(duck)
		_states.append(DuckState.GONE)
		_timers.append(0.0)
		_directions.append(Vector3.ZERO)


func activate() -> void:
	active = true
	trigger()


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	active = true
	_quacked = false
	for index: int in range(_ducks.size()):
		var angle: float = _rng.randf() * TAU
		var radius: float = _rng.randf() * spawn_radius
		var position: Vector3 = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var duck: Node3D = _ducks[index]
		duck.global_position = Vector3(position.x, water_height(position) + land_height, position.z)
		duck.visible = true
		_states[index] = DuckState.LANDED
		_timers[index] = 0.0
	_repeat_timer = repeat_interval_sec


func reset() -> void:
	for index: int in range(_ducks.size()):
		_ducks[index].visible = false
		_states[index] = DuckState.GONE
		_timers[index] = 0.0
	_repeat_timer = repeat_interval_sec


func tick(delta: float) -> void:
	if not active:
		return
	var any_visible: bool = false
	for index: int in range(_ducks.size()):
		var state: int = _states[index]
		if state == DuckState.GONE:
			continue
		any_visible = true
		var duck: Node3D = _ducks[index]
		_timers[index] += delta
		if state == DuckState.LANDED:
			duck.global_position.y = water_height(duck.global_position) + land_height
			var threat: Vector3 = _nearest_threat(duck.global_position)
			if threat != Vector3.INF:
				var away: Vector3 = Vector3(
					duck.global_position.x - threat.x, 0.0, duck.global_position.z - threat.z
				)
				if away.length_squared() < 0.01:
					away = Vector3(1.0, 0.0, 0.0)
				_directions[index] = away.normalized()
				_states[index] = DuckState.FLEEING
				_timers[index] = 0.0
				if not _quacked:
					_quacked = true
					play_cue(AudioManager.Event.DUCK_QUACK, -8.0)
		else:
			var direction: Vector3 = _directions[index]
			duck.global_position += Vector3(
				direction.x * flee_speed * delta,
				flee_rise * delta,
				direction.z * flee_speed * delta
			)
			duck.rotation.y = atan2(-direction.x, -direction.z)
			if _timers[index] >= flee_sec:
				duck.visible = false
				_states[index] = DuckState.GONE
	if any_visible:
		return
	_repeat_timer -= delta
	if _repeat_timer <= 0.0:
		trigger()


## Returns the position of the closer threat, or Vector3.INF when both are far.
func _nearest_threat(position: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	var best_distance: float = flee_distance
	for body: Node3D in [ski as Node3D, ball as Node3D]:
		if body == null or not is_instance_valid(body):
			continue
		var distance: float = Vector2(
			position.x - body.global_position.x, position.z - body.global_position.z
		).length()
		if distance < best_distance:
			best_distance = distance
			best = body.global_position
	return best


func build_duck(parent: Node3D, body: StandardMaterial3D, beak: StandardMaterial3D) -> void:
	sphere(parent, 0.42, Vector3.ZERO, Vector3(1.0, 0.8, 1.35), body)
	sphere(parent, 0.24, Vector3(0.0, 0.42, -0.42), Vector3.ONE, body)
	box(parent, Vector3(0.22, 0.10, 0.32), Vector3(0.0, 0.36, -0.72), beak)
	box(parent, Vector3(0.12, 0.10, 0.55), Vector3(0.36, 0.05, 0.05), body)
	box(parent, Vector3(0.12, 0.10, 0.55), Vector3(-0.36, 0.05, 0.05), body)
	fin(parent, Vector3(0.4, 0.18, 0.4), Vector3(0.0, 0.16, 0.55), body)
