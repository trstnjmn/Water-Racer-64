class_name WaveShipSpawner
extends Node3D
## Drives one reusable WaveShip around all four sides of the arena.
##
## Each pass picks the next side in south -> east -> north -> west order, so
## every direction of cross-wave occurs regularly. Scheduling uses the shared
## simulation clock rather than wall time, keeping ship, horn and impulses on
## the same deterministic timeline as water rendering and buoyancy probes.

const WAVE_SHIP_SCRIPT: GDScript = preload("res://src/arena/wave_ship.gd")

## One side of the outer route. [member direction] points into the pitch.
class ShipRoute:
	extends RefCounted

	var start: Vector3
	var end: Vector3
	var direction: Vector2
	var label: String

	func _init(
		p_start: Vector3,
		p_end: Vector3,
		p_direction: Vector2,
		p_label: String
	) -> void:
		start = p_start
		end = p_end
		direction = p_direction
		label = p_label


## Closer to the glass box than the original 20 m south route, while staying
## clear of the east coast terrain / piers (x >= 48), north coast (z >= 82),
## islets, boulders and the authored background boats.
const SOUTH_START: Vector3 = Vector3(-70.0, 0.0, -62.0)
const SOUTH_END: Vector3 = Vector3(42.0, 0.0, -62.0)
const EAST_START: Vector3 = Vector3(39.0, 0.0, -60.0)
const EAST_END: Vector3 = Vector3(39.0, 0.0, 60.0)
const NORTH_START: Vector3 = Vector3(42.0, 0.0, 62.0)
const NORTH_END: Vector3 = Vector3(-70.0, 0.0, 62.0)
const WEST_START: Vector3 = Vector3(-45.0, 0.0, 60.0)
const WEST_END: Vector3 = Vector3(-45.0, 0.0, -60.0)

## Hard cap: at most one pass every two minutes, measured from spawn to spawn.
@export var min_spawn_interval_sec: float = 120.0
## A due slot may be skipped, so the ship does not have to appear every interval.
@export_range(0.0, 1.0, 0.05) var spawn_chance: float = 0.65
## How often an eligible slot is reconsidered after a skipped pass.
@export var check_interval_sec: float = 15.0
@export var first_spawn_sec: float = 5.0

var _ship: WaveShip
var _routes: Array[ShipRoute] = []
var _route_index: int = 0
var _clock: float = 0.0
var _next_spawn_check: float = 0.0
var _last_spawn_time: float = -INF
var _last_route_label: String = ""
## Fixed seed keeps the skip decisions reproducible for the shared clock.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20260413
	_next_spawn_check = first_spawn_sec
	_routes.append(ShipRoute.new(SOUTH_START, SOUTH_END, Vector2(0.0, 1.0), "south"))
	_routes.append(ShipRoute.new(EAST_START, EAST_END, Vector2(-1.0, 0.0), "east"))
	_routes.append(ShipRoute.new(NORTH_START, NORTH_END, Vector2(0.0, -1.0), "north"))
	_routes.append(ShipRoute.new(WEST_START, WEST_END, Vector2(1.0, 0.0), "west"))

	_ship = WAVE_SHIP_SCRIPT.new() as WaveShip
	_ship.name = "WaveShip"
	_ship.route_start = SOUTH_START
	_ship.route_end = SOUTH_END
	add_child(_ship)
	_ship.pass_finished.connect(_on_pass_finished)


func set_simulation_time(clock: float) -> void:
	_clock = clock
	_ship.set_simulation_time(clock)
	if _ship.is_active() or clock < _next_spawn_check:
		return
	if clock - _last_spawn_time < min_spawn_interval_sec:
		_next_spawn_check = clock + check_interval_sec
		return
	# A due slot may be skipped so passes stay occasional rather than periodic.
	if _rng.randf() > spawn_chance:
		_next_spawn_check = clock + check_interval_sec
		return
	var route: ShipRoute = _routes[_route_index]
	_last_route_label = route.label
	_last_spawn_time = clock
	_ship.start_pass(clock, route.start, route.end, route.direction)
	_route_index = (_route_index + 1) % _routes.size()


func get_ship() -> WaveShip:
	return _ship


## Kulissen-Gating aus GameRoot: nur die Schiff-Visuals ein-/ausblenden.
func set_ship_visible(enabled: bool) -> void:
	if _ship != null:
		_ship.set_visual_visible(enabled)


## Dev-panel trigger: start a pass immediately on the next side, ignoring the
## two-minute schedule. Repeated calls therefore cycle through all four sides.
func trigger_pass(clock: float) -> void:
	if _ship == null or _routes.is_empty():
		return
	_clock = clock
	var route: ShipRoute = _routes[_route_index]
	_last_route_label = route.label
	_last_spawn_time = clock
	_ship.start_pass(clock, route.start, route.end, route.direction)
	_route_index = (_route_index + 1) % _routes.size()
	_next_spawn_check = clock + min_spawn_interval_sec


func get_current_route_label() -> String:
	return _last_route_label


func _on_pass_finished() -> void:
	# Count the two minutes from the previous spawn, not from the end of the pass.
	_next_spawn_check = _last_spawn_time + min_spawn_interval_sec
