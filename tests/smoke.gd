extends SceneTree
## Headless-Smoke-Test (WL-019).
##Aufruf: godot --headless --path . --script res://tests/smoke.gd

var _failures: int = 0


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS  ", label)
	else:
		_failures += 1
		printerr("FAIL  ", label)


func _wait_phase(mgr: Node, target: int, max_frames: int = 400) -> bool:
	for i: int in max_frames:
		if int(mgr.call("get_phase")) == target:
			return true
		await physics_frame
	return false


func _init() -> void:
	await _test_settings()
	await _test_match_rules_and_stats()
	_test_ui()
	_test_files()
	if _failures > 0:
		printerr("SMOKE FAILED: %d checks" % _failures)
		quit(1)
		return
	print("SMOKE OK")
	quit(0)


func _test_settings() -> void:
	var a: MatchSettings = MatchSettings.new()
	a.goal_limit = 7
	a.mercy_goal_diff = 3
	a.font_scale = 1.25
	a.language = 1
	a.set_binding("jump", 32)
	a.save_to_user()
	var b: MatchSettings = MatchSettings.new()
	b.load_from_user()
	_check(b.goal_limit == 7, "settings: goal limit roundtrip")
	_check(b.mercy_goal_diff == 3, "settings: mercy roundtrip")
	_check(is_equal_approx(b.font_scale, 1.25), "settings: font scale roundtrip")
	_check(b.language == 1, "settings: language roundtrip")
	_check(b.get_binding("jump") == 32, "settings: input binding roundtrip")


func _test_match_rules_and_stats() -> void:
	var arena: Node3D = Node3D.new()
	arena.set_script(load("res://src/arena/arena.gd") as GDScript)
	root.add_child(arena)
	var ball: Node = (load("res://src/ball/game_ball.gd") as GDScript).new()
	root.add_child(ball)
	var ski: RigidBody3D = RigidBody3D.new()
	ski.set_script(load("res://src/jetski/jet_ski.gd") as GDScript)
	root.add_child(ski)
	await physics_frame
	var mgr: Node = (load("res://src/match/match_manager.gd") as GDScript).new()
	root.add_child(mgr)
	mgr.set("initial_countdown_sec", 0.02)
	mgr.set("kickoff_countdown_sec", 0.02)
	mgr.set("goal_pause_sec", 0.02)
	mgr.call("set_rules", 3, 0)
	mgr.call("setup", arena, ball, [ski], [])
	mgr.call("set_match_running", true)
	for goal_index: int in 3:
		if not await _wait_phase(mgr, 1):
			_check(false, "match: reached PLAYING")
			return
		if goal_index == 0:
			ball.emit_signal("ball_touched", ski, Vector3(0, 0, -12), Vector3(0, 1, -5))
			await physics_frame
		mgr.call("trigger_goal", 0)
		for i: int in 20:
			await physics_frame
	_check(int(mgr.call("get_score_a")) == 3, "match: goal limit score")
	_check(int(mgr.call("get_winner")) == 0, "match: goal limit winner")
	var stats: Array = mgr.call("get_stats")
	var first: Object = stats[0] if not stats.is_empty() else null
	_check(first != null and int(first.get("goals")) == 3, "stats: goal attribution")
	_check(first != null and int(first.get("shots")) >= 1, "stats: shot counted")


func _test_ui() -> void:
	for path: String in [
		"res://src/ui/main_menu.gd",
		"res://src/ui/pause_menu.gd",
		"res://src/ui/match_results.gd",
		"res://src/ui/match_hud.gd",
		"res://src/ui/options_screen.gd",
		"res://src/ui/training_overlay.gd",
		"res://src/ui/goal_celebration.gd",
	]:
		var script: GDScript = load(path) as GDScript
		var node: Node = script.new()
		root.add_child(node)
		_check(node != null, "ui: " + path.get_file())


func _test_files() -> void:
	_check(FileAccess.file_exists("res://export_presets.cfg"), "build: export presets")
	_check(FileAccess.file_exists("res://src/game/main.tscn"), "build: production scene")
