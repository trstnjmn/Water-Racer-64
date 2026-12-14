extends SceneTree
## Headless-Smoke-Test für Splitscreen/2v2 ohne Gamepads (WL-015/WL-016).
## Aufruf: godot --headless --path . --script res://tests/split_screen_smoke.gd
##
## Prüft Viewport-/Kamera-Layout für 2/3/4 Spieler, das Teilnehmer-Roster
## (inkl. fill_bots), Bot-Verdrahtung, Gamepad-Zuordnung und Persistenz des
## 2v2-Modus. Läuft komplett ohne Eingabegeräte.

var _failures: int = 0


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS  ", label)
	else:
		_failures += 1
		printerr("FAIL  ", label)


func _init() -> void:
	await _test_layout()
	await _test_roster_and_wiring()
	# AudioServer braucht beim Headless-Shutdown ein paar Frames, um die
	# Playbacks der Musik-/Loop-Player freizugeben.
	for frame: int in range(3):
		await process_frame
	if _failures > 0:
		printerr("SPLIT SMOKE FAILED: %d checks" % _failures)
		quit(1)
		return
	print("SPLIT SMOKE OK")
	quit(0)


## SplitScreen baut pro Spieler genau eine Kamera und einen Boost-Gauge.
func _test_layout() -> void:
	var skis: Array[JetSki] = []
	for index: int in range(4):
		var ski: JetSki = (load("res://src/jetski/jet_ski.gd") as GDScript).new() as JetSki
		root.add_child(ski)
		skis.append(ski)
	var ball: GameBall = (load("res://src/ball/game_ball.gd") as GDScript).new() as GameBall
	root.add_child(ball)
	var split: SplitScreen = SplitScreen.new()
	root.add_child(split)
	await process_frame

	for count: int in [2, 3, 4]:
		split.setup(skis, ball, count)
		var cameras: Array = split.get("_cameras") as Array
		var bars: Array = split.get("_boost_bars") as Array
		var viewports: Array[Node] = split.find_children("*", "SubViewport", true, false)
		var containers: Array[Node] = split.find_children("*", "SubViewportContainer", true, false)
		var expected_slots: int = 2 if count == 2 else 4
		_check(cameras.size() == count, "layout %d: one camera per player" % count)
		_check(bars.size() == count, "layout %d: one boost gauge per player" % count)
		_check(viewports.size() == count, "layout %d: one SubViewport per player" % count)
		_check(containers.size() == expected_slots, "layout %d: grid slots" % count)
		for cam: Variant in cameras:
			var camera: MatchCamera = cam as MatchCamera
			_check(camera != null and camera.get("_jet_ski") != null, "layout %d: camera target" % count)

	split.queue_free()
	ball.queue_free()
	for ski: JetSki in skis:
		ski.queue_free()
	await process_frame


## Echte GameRoot-Verdrahtung: Roster, Viewports, Bots, Input-Devices, Pause.
func _test_roster_and_wiring() -> void:
	var packed: PackedScene = load("res://src/game/main.tscn") as PackedScene
	if packed == null:
		_check(false, "wiring: main.tscn loadable")
		return
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame

	var settings: MatchSettings = game.get("_settings") as MatchSettings
	var split: SplitScreen = game.get("_split_screen") as SplitScreen
	var skis: Array = game.get("_all_skis") as Array
	var manager: MatchManager = game.get("_match_manager") as MatchManager
	_check(settings != null and split != null and skis != null, "wiring: systems present")
	if settings == null or split == null or skis == null:
		game.queue_free()
		return
	_check(skis.size() == 4, "wiring: four hull slots")

	settings.set_mode(MatchManager.Mode.LOCAL_SPLIT)
	settings.set_local_players(2)
	settings.set_fill_bots(true)
	game.call("_apply_mode", MatchManager.Mode.LOCAL_SPLIT)
	await process_frame

	var teams: Dictionary = game.call("_build_teams", MatchManager.Mode.LOCAL_SPLIT) as Dictionary
	var team_a: Array = teams["a"] as Array
	var team_b: Array = teams["b"] as Array
	_check(team_a.size() + team_b.size() == 4, "roster: 2 players + fill_bots covers all 4 hulls")
	_check(team_a.size() == 2 and team_b.size() == 2, "roster: even/odd slot parity")
	_check(bool(split.call("is_active")), "roster: split layout active")
	var cameras: Array = split.get("_cameras") as Array
	_check(cameras.size() == 2, "roster: 2 views for 2 local players")
	_check(not paused, "roster: tree unpaused")

	for index: int in range(skis.size()):
		var ski: JetSki = skis[index] as JetSki
		var expected_device: int = -1 if index == 0 else index
		_check(ski.input_device == expected_device, "input: slot %d device" % (index + 1))
		_check(not bool(ski.get("_parked")), "input: slot %d unparked" % (index + 1))

	game.call("_start_match")
	await process_frame
	var stats: Array = manager.call("get_stats") as Array
	_check(stats.size() == 4, "match: stats for all four participants")
	var viewports: Array[Node] = split.find_children("*", "SubViewport", true, false)
	_check(viewports.size() == 2, "match: 2 live viewports")

	for count: int in [3, 4]:
		settings.set_local_players(count)
		game.call("_apply_split_players")
		var count_teams: Dictionary = game.call("_build_teams", MatchManager.Mode.LOCAL_SPLIT) as Dictionary
		var count_a: Array = count_teams["a"] as Array
		var count_b: Array = count_teams["b"] as Array
		_check(count_a.size() + count_b.size() == 4, "roster: %d players + fill_bots" % count)

	settings.set_fill_bots(false)
	settings.set_local_players(2)
	game.call("_apply_split_players")
	var no_bots: Dictionary = game.call("_build_teams", MatchManager.Mode.LOCAL_SPLIT) as Dictionary
	var no_bots_a: Array = no_bots["a"] as Array
	var no_bots_b: Array = no_bots["b"] as Array
	_check(no_bots_a.size() + no_bots_b.size() == 2, "roster: fill_bots off parks P3/P4")

	# 2v2-Modus (Index 4) muss die Persistenz überleben.
	settings.set_mode(MatchManager.Mode.TWO_V_TWO)
	settings.save_to_user()
	var loaded: MatchSettings = MatchSettings.new()
	loaded.load_from_user()
	_check(loaded.mode == MatchManager.Mode.TWO_V_TWO, "settings: 2v2 mode roundtrip")

	game.queue_free()
	await process_frame
