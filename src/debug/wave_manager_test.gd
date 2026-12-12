extends Node
## Minimal headless test for the WaveManager autoload.
##
## Run with:
##   godot --headless --path . res://src/debug/wave_manager_test.tscn
##
## Checks height/normal determinism, finiteness, normalization, agreement
## between the analytic normal and the height field, and impulse lifecycle.

const HEIGHT_UNIT_TOLERANCE: float = 0.001
const HEIGHT_BOUND: float = 5.0
const NORMAL_GRADIENT_STEP: float = 0.5
const NORMAL_GRADIENT_MIN_DOT: float = 0.95

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	var autoload_node: Node = get_tree().root.get_node_or_null("WaveManager")
	if autoload_node == null:
		_expect(false, "WaveManager autoload is registered")
		_finish()
		return

	_expect(autoload_node.has_method("get_wave_height"), "WaveManager exposes get_wave_height")
	_expect(autoload_node.has_method("get_wave_normal"), "WaveManager exposes get_wave_normal")
	_expect(autoload_node.has_method("register_dynamic_impulse"), "WaveManager exposes impulse registration")

	_test_height_determinism()
	_test_height_field()
	_test_normal_field()
	_test_normal_matches_height_gradient()
	_test_dynamic_impulse_lifecycle()
	_finish()


func _test_height_determinism() -> void:
	var pos: Vector3 = Vector3(12.5, 0.0, -7.25)
	var time_sec: float = 4.75
	var first_height: float = WaveManager.get_wave_height(pos, time_sec)
	var second_height: float = WaveManager.get_wave_height(pos, time_sec)
	var first_normal: Vector3 = WaveManager.get_wave_normal(pos, time_sec)
	var second_normal: Vector3 = WaveManager.get_wave_normal(pos, time_sec)

	_expect(first_height == second_height, "height is deterministic for identical inputs")
	_expect(first_normal == second_normal, "normal is deterministic for identical inputs")


func _test_height_field() -> void:
	for index: int in range(16):
		var x: float = float(index) * 9.0 - 70.0
		var z: float = float(index) * 7.0 - 55.0
		var time_sec: float = float(index) * 0.37
		var pos: Vector3 = Vector3(x, 0.0, z)
		var height: float = WaveManager.get_wave_height(pos, time_sec)
		var normal: Vector3 = WaveManager.get_wave_normal(pos, time_sec)

		_expect(is_finite(height), "height is finite at (%0.1f, %0.1f, t=%0.2f)" % [x, z, time_sec])
		_expect(absf(height) < HEIGHT_BOUND, "height stays within %0.1f m" % HEIGHT_BOUND)
		_expect(is_finite(normal.x) and is_finite(normal.y) and is_finite(normal.z), "normal components are finite")
		_expect(absf(normal.length() - 1.0) < HEIGHT_UNIT_TOLERANCE, "normal is unit length")
		_expect(normal.y > 0.0, "normal points upward")


func _test_normal_field() -> void:
	var pos: Vector3 = Vector3(-8.0, 0.0, 15.0)
	var height_a: float = WaveManager.get_wave_height(pos, 0.0)
	var height_b: float = WaveManager.get_wave_height(pos, 1.0)
	var height_c: float = WaveManager.get_wave_height(pos + Vector3(10.0, 0.0, 0.0), 0.0)
	var normal_a: Vector3 = WaveManager.get_wave_normal(pos, 0.0)
	var normal_b: Vector3 = WaveManager.get_wave_normal(pos, 1.5)

	_expect(not is_equal_approx(height_a, height_b), "height changes over time")
	_expect(not is_equal_approx(height_a, height_c), "height changes across the surface")
	_expect(normal_a.distance_to(normal_b) > 0.0001, "normal changes over time")


func _test_normal_matches_height_gradient() -> void:
	var pos: Vector3 = Vector3(3.0, 0.0, 4.0)
	var time_sec: float = 7.5
	var right: float = WaveManager.get_wave_height(pos + Vector3(NORMAL_GRADIENT_STEP, 0.0, 0.0), time_sec)
	var left: float = WaveManager.get_wave_height(pos - Vector3(NORMAL_GRADIENT_STEP, 0.0, 0.0), time_sec)
	var forward: float = WaveManager.get_wave_height(pos + Vector3(0.0, 0.0, NORMAL_GRADIENT_STEP), time_sec)
	var backward: float = WaveManager.get_wave_height(pos - Vector3(0.0, 0.0, NORMAL_GRADIENT_STEP), time_sec)
	var slope_x: float = (right - left) / (2.0 * NORMAL_GRADIENT_STEP)
	var slope_z: float = (forward - backward) / (2.0 * NORMAL_GRADIENT_STEP)
	var expected_normal: Vector3 = Vector3(-slope_x, 1.0, -slope_z).normalized()
	var actual_normal: Vector3 = WaveManager.get_wave_normal(pos, time_sec)
	var alignment: float = actual_normal.dot(expected_normal)

	_expect(
		alignment > NORMAL_GRADIENT_MIN_DOT,
		"normal matches height gradient (dot=%0.4f)" % alignment
	)


func _test_dynamic_impulse_lifecycle() -> void:
	WaveManager.clear_dynamic_impulses()
	var origin: Vector3 = Vector3.ZERO
	# At t=2.5 s with speed 4 m/s the ring front is at 10 m; sample a quarter
	# wavelength further so the impulse sine term is at its maximum.
	var sample: Vector3 = Vector3(12.25, 0.0, 0.0)
	var early_time: float = 2.5
	var late_time: float = 10.0
	var baseline: float = WaveManager.get_wave_height(sample, early_time)
	var late_baseline: float = WaveManager.get_wave_height(sample, late_time)
	var impulse_id: int = WaveManager.register_dynamic_impulse(
		origin, 1.2, 25.0, 9.0, 4.0, 4.0, Vector2.RIGHT, 0.0
	)

	_expect(impulse_id > 0, "dynamic impulse registration returns a valid id")
	_expect(WaveManager.get_active_impulse_count() == 1, "impulse is tracked")

	var displaced: float = WaveManager.get_wave_height(sample, early_time)
	var displaced_normal: Vector3 = WaveManager.get_wave_normal(sample, early_time)

	_expect(absf(displaced - baseline) > 0.05, "impulse displaces the surface")
	_expect(absf(displaced_normal.length() - 1.0) < HEIGHT_UNIT_TOLERANCE, "impulse keeps normal unit length")
	_expect(displaced_normal.y > 0.0, "impulse normal points upward")

	var expired_height: float = WaveManager.get_wave_height(sample, late_time)
	_expect(WaveManager.get_active_impulse_count() == 0, "expired impulse is pruned")
	_expect(is_equal_approx(expired_height, late_baseline), "expired impulse no longer displaces the surface")

	WaveManager.clear_dynamic_impulses()


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("  ok  ", message)
	else:
		_failures += 1
		push_error("FAIL: " + message)


func _finish() -> void:
	if _failures == 0:
		print("WaveManager tests PASSED (%d checks)." % _checks)
		get_tree().quit(0)
	else:
		print("WaveManager tests FAILED (%d/%d checks)." % [_failures, _checks])
		get_tree().quit(1)
