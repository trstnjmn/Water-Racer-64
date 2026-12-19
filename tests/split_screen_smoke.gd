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


func screen_still_open(game: Node) -> bool:
	var screen: WatercraftSelect = game.get("_watercraft_select") as WatercraftSelect
	return (
		screen != null and bool(screen.visible)
		and bool(game.get("_watercraft_selection_open"))
		and paused
	)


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
	var timer: Timer = game.get("_startup_voice_timer") as Timer
	_check(
		timer != null and is_equal_approx(timer.wait_time, 3.0) and not timer.is_stopped(),
		"startup: voice delayed by 3s"
	)
	_check(
		timer != null and timer.process_mode == Node.PROCESS_MODE_ALWAYS and timer.ignore_time_scale,
		"startup: timer ignores pause and time_scale"
	)
	var audio: AudioManager = AudioManager.instance
	_check(
		audio != null and audio.current_music_track() == AudioManager.MusicTrack.TITLE,
		"startup: title music plays under cover"
	)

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
	var decor: Node3D = (game.get("_coast") as Node3D).get("_decor") as Node3D
	_check(decor != null and decor.visible, "roster: coastal decor stays with 2 split players")
	var cameras: Array = split.get("_cameras") as Array
	_check(cameras.size() == 2, "roster: 2 views for 2 local players")
	_check(not bool(game.get("_camera").get("use_input")), "input: main camera released in split")
	for index: int in range(cameras.size()):
		var view_camera: MatchCamera = cameras[index] as MatchCamera
		_check(view_camera.input_device == index, "input: view %d has its own pad channel" % index)
		_check(view_camera.use_input, "input: view %d listens" % index)
	settings.set_camera_fov(80.0)
	game.call("_on_settings_changed")
	_check(
		(cameras[0] as MatchCamera).base_fov == 80.0,
		"input: camera settings reach split views"
	)
	var throttle_events: Array[InputEvent] = InputMap.action_get_events(&"throttle")
	var scoped: bool = true
	for event: InputEvent in throttle_events:
		if event is InputEventJoypadMotion and (event as InputEventJoypadMotion).device != 0:
			scoped = false
	_check(scoped, "input: joypad actions scoped to pad 0")
	_check(not paused, "roster: tree unpaused")

	for index: int in range(skis.size()):
		var ski: JetSki = skis[index] as JetSki
		var expected_device: int = -1 if index == 0 else index
		_check(ski.input_device == expected_device, "input: slot %d device" % (index + 1))
		_check(not bool(ski.get("_parked")), "input: slot %d unparked" % (index + 1))

	game.call("_start_match")
	await process_frame
	var select_screen: WatercraftSelect = game.get("_watercraft_select") as WatercraftSelect
	_check(
		select_screen != null and bool(select_screen.visible),
		"selection: screen opens before split match"
	)
	_check(paused, "selection: world pauses while choosing")
	_check(
		int(audio.call("current_music_track")) == AudioManager.MusicTrack.WATERCRAFT_SELECT,
		"selection: watercraft_select.ogg plays"
	)
	_check(
		int(audio.call("get_last_ui_event")) == int(AudioManager.Event.VOICE_WATERCRAFT_SELECT),
		"selection: instructor voice plays on open"
	)
	if select_screen != null:
		_check(
			select_screen.get("_cards") == null
			and select_screen.get("_confirm_button") == null,
			"selection: no text cards or confirm button"
		)
		_check(
			(select_screen.get("_previews") as Dictionary).size() == 2,
			"selection: one 3D selection area per human slot"
		)
		_check(select_screen.is_split_layout(), "selection: split layout active for 2 views")
		_check(
			(select_screen.get("_panel_frames") as Dictionary).size() == 2
			and (select_screen.get("_previews") as Dictionary).size() == 2,
			"selection: two player areas with own previews"
		)
		select_screen.call("_on_card_pressed", 0, JetSki.Watercraft.DOLPHIN)
		select_screen.call("_on_card_pressed", 1, JetSki.Watercraft.SHARK)
		select_screen.call("_on_player_confirm_pressed", 0)
		_check(
			paused and bool(select_screen.visible) and not bool(game.get("_simulation_running")),
			"selection: first ready player does not start match"
		)
		select_screen.call("_on_player_confirm_pressed", 1)
	await process_frame
	_check(not paused, "selection: all ready players start match")
	_check(
		int(audio.call("get_last_prerace_event")) >= 0
		and AudioManager.PRERACE_VOICE_EVENTS.has(int(audio.call("get_last_prerace_event"))),
		"selection: random pre-race announcer line on match start"
	)
	_check(
		(skis[0] as JetSki).get_watercraft_variant() == JetSki.Watercraft.DOLPHIN
		and (skis[1] as JetSki).get_watercraft_variant() == JetSki.Watercraft.SHARK,
		"selection: split choices reach each hull"
	)
	_check(
		(skis[0] as JetSki).get("_engine_player") == null
		and (skis[1] as JetSki).get("_engine_player") == null,
		"selection: dolphin and shark have no motor sound"
	)
	_check((game.get("_startup_voice_timer") as Timer).is_stopped(), "startup: voice cancelled on start")
	var stats: Array = manager.call("get_stats") as Array
	_check(stats.size() == 4, "match: stats for all four participants")
	await process_frame
	await process_frame
	var viewports: Array[Node] = split.find_children("*", "SubViewport", true, false)
	_check(viewports.size() == 2, "match: 2 live viewports")
	# Regression: SplitScreen lag unter Node3D bei 0x0 -> Views rendern nur 2x2.
	_check(
		split.size.x > 100.0 and split.size.y > 100.0,
		"layout: split overlay fills viewport"
	)
	var live_viewport: SubViewport = viewports[0] as SubViewport
	_check(
		live_viewport.size.x > 100 and live_viewport.size.y > 100,
		"layout: split viewport has real render size"
	)
	_check(
		split.get_parent() is CanvasLayer,
		"layout: split lives under a CanvasLayer"
	)

	# Rueckkehr ins Hauptmenue: Match und Simulation muessen wirklich stehen.
	settings.set_gimmick(GimmickManager.Gimmick.WHALE, true)
	game.call("_show_main_menu")
	await process_frame
	_check(not bool(game.get("_simulation_running")), "menu: simulation clock stopped")
	_check(not paused, "menu: tree unpaused")
	_check(not bool(manager.call("is_running")), "menu: match manager stopped")
	_check(not bool(game.get("_match_started")), "menu: resume disabled")
	_check(not bool(split.call("is_active")), "menu: split views deactivated")
	var menu_viewports: Array[Node] = split.find_children("*", "SubViewport", true, false)
	_check(
		not menu_viewports.is_empty()
		and (menu_viewports[0] as SubViewport).render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"menu: viewports stop rendering"
	)
	for ski: JetSki in skis:
		_check(bool(ski.get("_parked")), "menu: hull parked")
	_check(not (game.get("_bot_a") as Node).is_physics_processing(), "menu: bots stopped")
	var environment: Node = game.get("_environment_manager") as Node
	_check(not bool(environment.get("_simulation_enabled")), "menu: weather wind stopped")
	var gimmicks: Array = (game.get("_gimmick_manager") as Node).get("_gimmicks") as Array
	_check(
		not (gimmicks[GimmickManager.Gimmick.WHALE] as GimmickBase).active,
		"menu: gimmicks stopped"
	)
	_check((game.get("_ball") as RigidBody3D).freeze, "menu: ball frozen")

	# Neustart muss alles wieder herstellen.
	game.call("_start_match")
	await process_frame
	_check(
		select_screen != null and bool(select_screen.visible),
		"selection: restart opens watercraft screen again"
	)
	if select_screen != null:
		select_screen.call("_on_card_pressed", 0, JetSki.Watercraft.SHARK)
		select_screen.call("_on_player_confirm_pressed", 0)
		select_screen.call("_on_player_confirm_pressed", 1)
	await process_frame
	_check((skis[0] as JetSki).get_watercraft_variant() == JetSki.Watercraft.SHARK, "selection: restart applies new choice")
	_check(bool(game.get("_simulation_running")), "menu: restart resumes clock")
	_check(bool(manager.call("is_running")), "menu: restart resumes match")
	var match_tracks: Array[int] = [
		AudioManager.MusicTrack.TRAINING, AudioManager.MusicTrack.MATCH_SUNNY,
		AudioManager.MusicTrack.MATCH_SUNSET
	]
	_check(
		match_tracks.has(int(audio.call("current_music_track"))),
		"music: random match song during play"
	)
	game.call("_show_options")
	_check(
		int(audio.call("current_music_track")) == AudioManager.MusicTrack.OPTIONS,
		"music: options.ogg in options"
	)
	game.call("_hide_options")
	_check(match_tracks.has(int(audio.call("current_music_track"))), "music: match song restored")
	# Optionen aus der Pause: Zurueck aendert den Pause-Zustand nicht.
	paused = true
	game.call("_show_options")
	game.call("_hide_options")
	_check(paused, "options: back preserves pause state")
	paused = false
	_check(
		(menu_viewports[0] as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS,
		"menu: restart resumes viewport rendering"
	)
	_check((gimmicks[GimmickManager.Gimmick.WHALE] as GimmickBase).active, "menu: restart reactivates gimmicks")
	_check(bool(environment.get("_simulation_enabled")), "menu: restart reactivates weather")

	for count: int in [3, 4]:
		settings.set_local_players(count)
		game.call("_apply_split_players")
		var count_teams: Dictionary = game.call("_build_teams", MatchManager.Mode.LOCAL_SPLIT) as Dictionary
		var count_a: Array = count_teams["a"] as Array
		var count_b: Array = count_teams["b"] as Array
		_check(count_a.size() + count_b.size() == 4, "roster: %d players + fill_bots" % count)
		_check(
			not (game.get("_coast") as Node3D).get("_decor").visible,
			"roster: coastal decor hidden with %d split views" % count
		)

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

	game.call("_apply_mode", MatchManager.Mode.ONE_V_ONE)
	_check((game.get("_coast") as Node3D).get("_decor").visible, "roster: coastal decor back outside split")
	_check(bool(game.get("_camera").get("use_input")), "input: main camera listens outside split")
	# Felduebersicht laesst sich auch im Splitscreen-Modus live abschalten.
	var hud: CanvasLayer = game.get("_hud") as CanvasLayer
	var radar: HudRadar = hud.get("_radar") as HudRadar
	settings.set_radar_visible(false)
	_check(radar != null and not radar.visible, "hud radar: hidden in split mode")
	settings.set_radar_visible(true)
	_check(radar != null and radar.visible, "hud radar: restored in split mode")
	manager.call("trigger_end_match", MatchManager.TEAM_A)
	await process_frame
	_check(
		int(audio.call("current_music_track")) == AudioManager.MusicTrack.SPLIT_RESULTS,
		"music: vs_finish on results"
	)
	game.call("_on_pause_restart_requested")
	await process_frame
	_check(
		select_screen != null and bool(select_screen.visible),
		"selection: rematch opens watercraft screen"
	)
	if select_screen != null:
		select_screen.call("_on_back_pressed")
	await process_frame
	_check(
		select_screen != null and not bool(select_screen.visible)
		and not bool(game.get("_simulation_running")) and not paused,
		"selection: back returns to main menu"
	)

	# Neuer LOCAL-Modus: 3 Slots, P3 Bot, kein Split.
	settings.set_mode(MatchManager.Mode.LOCAL)
	settings.set_multiplayer_players(3)
	settings.set_multiplayer_split(false)
	settings.set_slot_human(0, true)
	settings.set_slot_human(1, true)
	settings.set_slot_human(2, false)
	game.set("_match_active", true)
	game.call("_apply_mode", MatchManager.Mode.LOCAL)
	await process_frame
	var active_hulls: int = 0
	for ski: JetSki in skis:
		if not bool(ski.get("_parked")):
			active_hulls += 1
	_check(active_hulls == 3, "local: three active hulls")
	_check(not bool(split.call("is_active")), "local: shared screen without split")
	_check(bool(game.get("_camera").get("use_input")), "local: main camera active")
	var bot_slot2: Node = game.call("_bot_for_slot", 2)
	_check(
		bot_slot2 != null and bot_slot2.is_physics_processing(),
		"local: bot drives non-human slot"
	)

	# Echter Menuepfad: Mehrspieler-Start mit Split muss Views aktivieren.
	settings.set_multiplayer_split(true)
	settings.set_multiplayer_players(2)
	game.call("_on_multiplayer_start")
	await process_frame
	_check(
		select_screen != null and bool(select_screen.visible),
		"selection: opens before multiplayer split match"
	)
	if select_screen != null:
		_check(
			select_screen.get("_cards") == null
			and (select_screen.get("_previews") as Dictionary).size() == 2,
			"selection: two human 3D areas without text rows"
		)
		_check(select_screen.is_split_layout(), "selection: multiplayer split uses split areas")
		_check(
			(select_screen.get("_panel_frames") as Dictionary).size() == 2,
			"selection: multiplayer split shows two areas"
		)
		select_screen.call("_on_card_pressed", 0, JetSki.Watercraft.SHARK)
		select_screen.call("_on_card_pressed", 1, JetSki.Watercraft.DOLPHIN)
		select_screen.call("_on_player_confirm_pressed", 0)
		_check(
			screen_still_open(game),
			"selection: multiplayer waits for second player"
		)
		select_screen.call("_on_player_confirm_pressed", 1)
	await process_frame
	_check(
		(skis[0] as JetSki).get_watercraft_variant() == JetSki.Watercraft.SHARK
		and (skis[1] as JetSki).get_watercraft_variant() == JetSki.Watercraft.DOLPHIN,
		"selection: multiplayer split choices per slot"
	)
	_check(bool(split.call("is_active")), "split: menu start activates views")
	_check((split.get("_cameras") as Array).size() >= 2, "split: menu start builds cameras")
	_check(not bool(game.get("_camera").get("current")), "split: main camera released")
	await process_frame
	await process_frame
	var menu_viewports_live: Array[Node] = split.find_children("*", "SubViewport", true, false)
	_check(
		not menu_viewports_live.is_empty()
		and (menu_viewports_live[0] as SubViewport).size.x > 100,
		"split: menu start renders viewports at real size"
	)

	# 3 aktive Slots mit Split: auch Botslots bekommen eine Ansicht.
	settings.set_multiplayer_players(3)
	settings.set_multiplayer_split(true)
	game.call("_on_multiplayer_start")
	await process_frame
	_check(
		select_screen != null and bool(select_screen.visible),
		"selection: opens before three-slot split match"
	)
	if select_screen != null:
		select_screen.call("_on_player_confirm_pressed", 0)
		select_screen.call("_on_player_confirm_pressed", 1)
	await process_frame
	await process_frame
	_check(
		(split.get("_cameras") as Array).size() == 3,
		"split: views for every active slot"
	)
	_check(
		bool(game.get("_camera").get("use_input")) == false,
		"split: main camera stays released with 3 slots"
	)

	# 4 menschliche Spieler mit Split: 4 Auswahlbereiche, 4 Bestaetigungen.
	settings.set_multiplayer_players(4)
	settings.set_multiplayer_split(true)
	for slot_index: int in range(4):
		settings.set_slot_human(slot_index, true)
	game.call("_on_multiplayer_start")
	await process_frame
	_check(
		select_screen != null and bool(select_screen.visible),
		"selection: opens before four-player split match"
	)
	if select_screen != null:
		_check(select_screen.is_split_layout(), "selection: four-player split layout active")
		_check(
			(select_screen.get("_panel_frames") as Dictionary).size() == 4
			and (select_screen.get("_previews") as Dictionary).size() == 4,
			"selection: four-player split shows four areas"
		)
		_check(
			select_screen.get("_cards") == null
			and select_screen.get("_confirm_button") == null,
			"selection: four-player split has no text cards"
		)
		select_screen.call("_on_card_pressed", 0, JetSki.Watercraft.DOLPHIN)
		select_screen.call("_on_card_pressed", 1, JetSki.Watercraft.JETSKI)
		select_screen.call("_on_card_pressed", 2, JetSki.Watercraft.SHARK)
		select_screen.call("_on_card_pressed", 3, JetSki.Watercraft.DOLPHIN)
		screen_still_open(game)
		select_screen.call("_on_player_confirm_pressed", 0)
		_check(screen_still_open(game), "selection: four-player waits after P1 ready")
		select_screen.call("_on_player_confirm_pressed", 1)
		_check(screen_still_open(game), "selection: four-player waits after P2 ready")
		select_screen.call("_on_player_confirm_pressed", 2)
		_check(screen_still_open(game), "selection: four-player waits after P3 ready")
		select_screen.call("_on_player_confirm_pressed", 3)
	await process_frame
	await process_frame
	_check(
		select_screen != null and not bool(select_screen.visible),
		"selection: four-player starts after P4 ready"
	)
	_check(
		(split.get("_cameras") as Array).size() == 4,
		"split: four views for four active slots"
	)
	_check(
		(skis[0] as JetSki).get_watercraft_variant() == JetSki.Watercraft.DOLPHIN
		and (skis[1] as JetSki).get_watercraft_variant() == JetSki.Watercraft.JETSKI
		and (skis[2] as JetSki).get_watercraft_variant() == JetSki.Watercraft.SHARK
		and (skis[3] as JetSki).get_watercraft_variant() == JetSki.Watercraft.DOLPHIN,
		"selection: four-player choices reach all four hulls"
	)

	# Hauptmenue: Modus-Karten fuehren direkt in die Auswahl, Mehrspieler
	# behaelt sein Setup vor der Auswahl.
	game.call("_show_main_menu")
	await process_frame
	var main_menu: MainMenu = game.get("_main_menu") as MainMenu
	var mode_select: ModeSelect = main_menu.get("_mode_select") as ModeSelect
	var mode_cards: Array = mode_select.get("_buttons") as Array
	(mode_cards[0] as WlButton).pressed.emit()
	await process_frame
	_check(
		select_screen != null and bool(select_screen.visible)
		and settings.mode == MatchManager.Mode.TRAINING,
		"main menu: training card opens watercraft selection directly"
	)
	game.call("_on_watercraft_cancelled")
	await process_frame
	(mode_cards[2] as WlButton).pressed.emit()
	await process_frame
	var multi_setup: MultiplayerSetup = game.get("_multiplayer_setup") as MultiplayerSetup
	_check(
		multi_setup != null and bool(multi_setup.visible)
		and select_screen != null and not bool(select_screen.visible),
		"main menu: multiplayer setup precedes selection"
	)
	game.call("_on_multiplayer_back")

	game.queue_free()
	await process_frame
