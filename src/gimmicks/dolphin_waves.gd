class_name DolphinWaves
extends GimmickBase
## A dolphin crosses the water area and leaves visible wave impulses behind.
##
## Purely visual/kinematic: it injects waves through WaveManager and never adds
## a collider or modifies the arena. When enabled it repeats on a fixed
## interval; trigger() starts a crossing immediately.

@export var crossing_speed: float = 14.0
@export var wave_amplitude: float = 0.28
@export var wave_radius: float = 34.0
@export var wave_lifetime_sec: float = 3.0
@export var wave_interval_sec: float = 0.35
@export var repeat_interval_sec: float = 14.0
@export var lane_z: float = 0.0
@export var lane_start_x: float = -46.0
@export var lane_end_x: float = 46.0

var _crossing: bool = false
var _position_x: float = 0.0
var _wave_timer: float = 0.0
var _repeat_timer: float = 0.0


func _ready() -> void:
	if not attach_model("dolphin.glb", 6.0, -0.8):
		build_dolphin(visual_root(), material(Color(0.32, 0.55, 0.72)))
	visible = false


func activate() -> void:
	active = true
	_repeat_timer = 2.0
	visible = false


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	active = true
	_start_crossing()


func reset() -> void:
	_crossing = false
	_wave_timer = 0.0
	_repeat_timer = repeat_interval_sec
	visible = false


func tick(delta: float) -> void:
	if not active:
		return
	if _crossing:
		_position_x += crossing_speed * delta
		global_position = Vector3(
			_position_x,
			water_height(Vector3(_position_x, 0.0, lane_z)) + 0.45,
			lane_z
		)
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_wave_timer = wave_interval_sec
			emit_wave(global_position, wave_amplitude, wave_radius, wave_lifetime_sec)
		if _position_x >= lane_end_x:
			_crossing = false
			visible = false
			_repeat_timer = repeat_interval_sec
		return
	_repeat_timer -= delta
	if _repeat_timer <= 0.0:
		_start_crossing()


func _start_crossing() -> void:
	_crossing = true
	_position_x = lane_start_x
	_wave_timer = 0.0
	visible = true
	global_position = Vector3(lane_start_x, water_height(Vector3(lane_start_x, 0.0, lane_z)) + 0.45, lane_z)
	emit_wave(global_position, wave_amplitude * 1.3, wave_radius, wave_lifetime_sec)
