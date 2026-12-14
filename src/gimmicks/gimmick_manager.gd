class_name GimmickManager
extends Node3D
## Modular, individually toggleable Spec 2.4 gimmicks.
##
## Owns exactly one instance per gimmick and forwards lifecycle, clock and tick
## calls. Switching one gimmick never touches the others. Everything is built in
## code; the arena, coastline, water mesh and wave math are left untouched.

enum Gimmick {
	DOLPHIN_WAVES,
	DOLPHIN_OPPONENT,
	DUCKS,
	WHALE,
}

const COUNT: int = 4
const LABELS: Array[String] = ["Delfin-Wellen", "Delfin-Gegner", "Enten", "Wal"]

const DOLPHIN_WAVES_SCRIPT: GDScript = preload("res://src/gimmicks/dolphin_waves.gd")
const DOLPHIN_OPPONENT_SCRIPT: GDScript = preload("res://src/gimmicks/dolphin_opponent.gd")
const DUCKS_SCRIPT: GDScript = preload("res://src/gimmicks/ducks.gd")
const WHALE_SCRIPT: GDScript = preload("res://src/gimmicks/whale.gd")

var _gimmicks: Array[GimmickBase] = []
var _enabled: Array[bool] = [false, false, false, false]
var _arena: WaveArena = null
var _ski: JetSki = null
var _ball: GameBall = null


func _ready() -> void:
	_spawn("DolphinWaves", DOLPHIN_WAVES_SCRIPT)
	_spawn("DolphinOpponent", DOLPHIN_OPPONENT_SCRIPT)
	_spawn("Ducks", DUCKS_SCRIPT)
	_spawn("Whale", WHALE_SCRIPT)
	for gimmick: GimmickBase in _gimmicks:
		gimmick.configure(_arena, _ski, _ball)


func setup(arena: WaveArena, ski: JetSki, ball: GameBall) -> void:
	_arena = arena
	_ski = ski
	_ball = ball
	for gimmick: GimmickBase in _gimmicks:
		gimmick.configure(_arena, _ski, _ball)


func _spawn(node_name: String, script: GDScript) -> void:
	var gimmick: GimmickBase = script.new() as GimmickBase
	gimmick.name = node_name
	add_child(gimmick)
	_gimmicks.append(gimmick)


func is_enabled(index: int) -> bool:
	if index < 0 or index >= COUNT:
		return false
	return _enabled[index]


func set_enabled(index: int, enabled: bool) -> void:
	if index < 0 or index >= COUNT or index >= _gimmicks.size():
		return
	if _enabled[index] == enabled:
		return
	_enabled[index] = enabled
	if enabled:
		_gimmicks[index].activate()
	else:
		_gimmicks[index].deactivate()


func apply_state() -> void:
	for index: int in range(_gimmicks.size()):
		if _enabled[index]:
			_gimmicks[index].activate()
		else:
			_gimmicks[index].deactivate()


## Hauptmenue: alle Gimmicks anhalten, ohne die getoggleten Flags zu aendern.
## apply_state() aktiviert sie beim Matchstart wieder.
func deactivate_all() -> void:
	for gimmick: GimmickBase in _gimmicks:
		gimmick.deactivate()


## Starts one gimmick's event immediately (dev panel / direct trigger).
func trigger(index: int) -> void:
	if index < 0 or index >= COUNT or index >= _gimmicks.size():
		return
	_gimmicks[index].trigger()


## Cleanup on kickoff, match end or deactivation. Deactivated gimmicks are
## fully stopped so a one-off trigger cannot linger into the next round.
func reset() -> void:
	for index: int in range(_gimmicks.size()):
		_gimmicks[index].reset()
		if not _enabled[index]:
			_gimmicks[index].deactivate()


func set_simulation_time(clock: float) -> void:
	for gimmick: GimmickBase in _gimmicks:
		gimmick.set_simulation_time(clock)


func _physics_process(delta: float) -> void:
	for gimmick: GimmickBase in _gimmicks:
		if gimmick.active:
			gimmick.tick(delta)
