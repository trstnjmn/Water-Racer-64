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
	await _test_radar_settings()
	await _test_options_tabs()
	await _test_main_menu_start_flow()
	await _test_match_rules_and_stats()
	await _test_countdown()
	_test_ui()
	await _test_live_localization()
	await _test_whale_collider()
	await _test_ducks()
	await _test_audio()
	await _test_cover()
	await _test_water_perf()
	await _test_transition()
	await _test_coast_decor()
	await _test_animations()
	await _test_watercraft_models()
	await _test_training_ui()
	await _test_goal_celebration()
	await _test_camera_flip()
	await _test_countdown_ui()
	await _test_multiplayer_menu()
	await _test_watercraft_select()
	await _test_watercraft_split_select()
	await _test_wave_ship_model()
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
	a.set_watercraft_slot(2, 2)
	a.save_to_user()
	var b: MatchSettings = MatchSettings.new()
	b.load_from_user()
	_check(b.goal_limit == 7, "settings: goal limit roundtrip")
	_check(b.mercy_goal_diff == 3, "settings: mercy roundtrip")
	_check(is_equal_approx(b.font_scale, 1.25), "settings: font scale roundtrip")
	_check(b.language == 1, "settings: language roundtrip")
	_check(b.get_binding("jump") == 32, "settings: input binding roundtrip")
	_check(b.get_watercraft_slot(2) == 2, "settings: watercraft slot roundtrip")


## Felduebersicht: kein PADS-Text, abschaltbar, Persistenz.
func _test_radar_settings() -> void:
	var radar: HudRadar = HudRadar.new()
	root.add_child(radar)
	await process_frame
	_check(radar.get("_pad_label") == null, "hud radar: no pad-count caption state")
	var text_labels: Array[Node] = radar.find_children("*", "Label", true, false)
	_check(text_labels.is_empty(), "hud radar: no text labels")

	# Pad-Marker unterscheiden aktive und abklingende Pads weiterhin.
	var pad_a: BoostPad = BoostPad.new()
	var pad_b: BoostPad = BoostPad.new()
	root.add_child(pad_a)
	root.add_child(pad_b)
	await process_frame
	pad_b.set("_cooldown_remaining", 2.0)
	var radar_pads: Array[Node3D] = radar.get("_pads") as Array[Node3D]
	radar_pads.append(pad_a)
	radar_pads.append(pad_b)
	radar.update_positions()
	var pad_active: PackedByteArray = radar.get("_pad_active") as PackedByteArray
	_check(
		pad_active.size() == 2 and pad_active[0] == 1 and pad_active[1] == 0,
		"hud radar: active and cooling pads stay distinguishable"
	)

	var settings: MatchSettings = MatchSettings.new()
	var hud: MatchHUD = MatchHUD.new()
	root.add_child(hud)
	await process_frame
	hud.call("set_radar_visible", false)
	var hud_radar: HudRadar = hud.get("_radar") as HudRadar
	_check(hud_radar != null and not hud_radar.visible, "hud radar: toggle hides only the radar")
	var gauge: Control = hud.get("_gauge") as Control
	var scoreboard: Control = hud.get("_scoreboard") as Control
	var weather_icon: Control = hud.get("_weather_icon") as Control
	_check(
		gauge != null and gauge.visible and scoreboard != null and scoreboard.visible
		and weather_icon != null and weather_icon.visible,
		"hud radar: other HUD elements stay visible"
	)
	var before: int = hud_radar.get_update_count()
	hud.call("_process", 0.016)
	_check(
		hud_radar.get_update_count() == before,
		"hud radar: no position updates while hidden"
	)
	hud.call("set_radar_visible", true)
	_check(
		hud_radar.visible and hud_radar.get_update_count() > before,
		"hud radar: updates resume on re-enable"
	)

	var panel: OptionsPanel = OptionsPanel.new()
	root.add_child(panel)
	await process_frame
	panel.setup(settings)
	var check: CheckButton = panel.get("_radar_visible") as CheckButton
	_check(
		check != null and check.text == WlI18n.t("options.radar_visible"),
		"options: radar toggle localized"
	)
	if check != null:
		check.set_pressed(false)
	_check(not settings.radar_visible, "options: radar toggle updates settings")

	settings.save_to_user()
	var loaded: MatchSettings = MatchSettings.new()
	loaded.load_from_user()
	_check(not loaded.radar_visible, "settings: radar visibility roundtrip")
	var sparse: ConfigFile = ConfigFile.new()
	sparse.set_value("audio", "master", 0.8)
	sparse.save(SettingsStore.CONFIG_PATH)
	var missing: MatchSettings = MatchSettings.new()
	missing.load_from_user()
	_check(missing.radar_visible, "settings: radar visibility defaults to visible")
	for node: Node in [radar, pad_a, pad_b, hud, panel]:
		node.queue_free()
	await process_frame


## Optionen: Tabs, B-Back, Fokus-Hygiene.
func _test_options_tabs() -> void:
	WlI18n.set_language(WlI18n.Language.DE)
	var settings: MatchSettings = MatchSettings.new()
	var screen: OptionsScreen = OptionsScreen.new()
	root.add_child(screen)
	await process_frame
	screen.setup(settings)
	var back_count: Array[int] = [0]
	screen.back_requested.connect(func() -> void: back_count[0] += 1)
	screen.call("show_options")
	await process_frame
	var panel: OptionsPanel = screen.get("_options") as OptionsPanel
	var tabs: TabContainer = panel.get("_tabs") as TabContainer
	var groups: Array = panel.get("_groups") as Array
	_check(tabs != null and tabs.get_tab_count() == 5, "options tabs: five tabbed groups")
	_check(groups.size() == 5, "options tabs: one control group per tab")
	if tabs != null and groups.size() == 5:
		var keys: Array[String] = [
			"options.tab.audio", "options.tab.game", "options.tab.graphics",
			"options.tab.controls", "options.tab.system"
		]
		var german_ok: bool = true
		for index: int in range(keys.size()):
			if tabs.get_tab_title(index) != WlI18n.t(keys[index]):
				german_ok = false
		_check(german_ok, "options tabs: localized German tab labels")
		# Nur die aktive Gruppe ist sichtbar/interaktiv.
		tabs.current_tab = 2
		await process_frame
		var exclusive: bool = true
		for index: int in range(groups.size()):
			var group: Control = groups[index] as Control
			if group.visible != (index == 2):
				exclusive = false
		_check(exclusive, "options tabs: only selected group visible")
		# Fokus in einer verborgenen Gruppe wird freigegeben.
		var first: Control = groups[0] as Control
		var focus_target: Control = first.find_children("*", "CheckButton", true, false)[0] as Control
		focus_target.grab_focus()
		tabs.current_tab = 3
		await process_frame
		var owner: Control = root.gui_get_focus_owner()
		_check(
			owner == null or not first.is_ancestor_of(owner),
			"options tabs: hidden group keeps no focus"
		)
		WlI18n.set_language(WlI18n.Language.EN)
		screen.call("refresh_localization")
		_check(tabs.get_tab_title(0) == "AUDIO", "options tabs: live language refresh")
		WlI18n.set_language(WlI18n.Language.DE)
		screen.call("refresh_localization")
		var selected_style: StyleBoxFlat = tabs.get_theme_stylebox("tab_selected") as StyleBoxFlat
		_check(
			selected_style != null and selected_style.border_color == WlPalette.CYAN,
			"options tabs: headers use Blueprint palette instead of engine default"
		)
		_check(
			tabs.get_theme_color("font_selected_color") == WlPalette.CYAN,
			"options tabs: selected font color from palette"
		)
		# LB/RB wechseln Tabs klassisch per Controller, mit Wrap-around.
		tabs.current_tab = 0
		var pad_rb: InputEventJoypadButton = InputEventJoypadButton.new()
		pad_rb.device = 0
		pad_rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
		pad_rb.pressed = true
		screen.call("_input", pad_rb)
		_check(tabs.current_tab == 1, "options tabs: RB switches to next tab")
		var pad_lb: InputEventJoypadButton = InputEventJoypadButton.new()
		pad_lb.device = 0
		pad_lb.button_index = JOY_BUTTON_LEFT_SHOULDER
		pad_lb.pressed = true
		screen.call("_input", pad_lb)
		_check(tabs.current_tab == 0, "options tabs: LB switches to previous tab")
		screen.call("_input", pad_lb)
		_check(tabs.current_tab == 4, "options tabs: LB wraps around at first tab")
		var shown: Control = groups[4] as Control
		var controller_focus: Control = root.gui_get_focus_owner()
		_check(
			controller_focus != null and shown.is_ancestor_of(controller_focus),
			"options tabs: controller focus moves into shown group"
		)
		_check(
			InputMap.has_action("ui_accept") and InputMap.has_action("ui_cancel"),
			"controller: classic accept and back actions available"
		)
	# B schliesst die Optionen ueber den bestehenden back_requested-Pfad.
	var pad_b: InputEventJoypadButton = InputEventJoypadButton.new()
	pad_b.device = 0
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	screen.call("_input", pad_b)
	await process_frame
	_check(back_count[0] == 1 and not bool(screen.visible), "options tabs: B closes options")
	screen.queue_free()
	await process_frame


## Hauptmenue: kein Start-Button, Modus-Karten starten direkt.
func _test_main_menu_start_flow() -> void:
	WlI18n.set_language(WlI18n.Language.DE)
	var settings: MatchSettings = MatchSettings.new()
	var menu: MainMenu = MainMenu.new()
	root.add_child(menu)
	await process_frame
	menu.setup(settings)
	var starts: Array[int] = [0]
	var multiplayer: Array[int] = [0]
	menu.start_requested.connect(func() -> void: starts[0] += 1)
	menu.multiplayer_requested.connect(func() -> void: multiplayer[0] += 1)
	_check(menu.get("_start_button") == null, "main menu: no separate start button")
	var selector: ModeSelect = menu.get("_mode_select") as ModeSelect
	var cards: Array = selector.get("_buttons") as Array
	(cards[0] as WlButton).pressed.emit()
	_check(
		settings.mode == MatchManager.Mode.TRAINING and starts[0] == 1,
		"main menu: training sets mode and emits one start"
	)
	(cards[1] as WlButton).pressed.emit()
	_check(
		settings.mode == MatchManager.Mode.ONE_V_ONE and starts[0] == 2,
		"main menu: 1v1 sets mode and emits one start"
	)
	(cards[2] as WlButton).pressed.emit()
	_check(
		multiplayer[0] == 1 and starts[0] == 2,
		"main menu: multiplayer opens setup without starting"
	)
	_check(menu.get("_subtitle_label") == null, "main menu: no subtitle")
	_check(selector.get("_caption_label") == null, "main menu: no mode caption")
	var caption_icons: Array[Node] = selector.find_children("*", "WlIcon", true, false)
	_check(caption_icons.is_empty(), "main menu: no caption icon")
	var list: VBoxContainer = selector.get("_list") as VBoxContainer
	_check(list != null and list.get_child_count() == 3, "main menu: vertical mode list")
	var resume: Button = menu.get("_resume_button") as Button
	var uniform: bool = true
	for card_variant: Variant in cards:
		var card_button: WlButton = card_variant as WlButton
		if not is_equal_approx(card_button.custom_minimum_size.y, resume.custom_minimum_size.y):
			uniform = false
	_check(uniform, "main menu: mode buttons same size as menu buttons")
	menu.call("show_menu", false)
	await process_frame
	var y_positions: Array[float] = []
	for card_variant: Variant in cards:
		y_positions.append((card_variant as Control).position.y)
	_check(
		y_positions[0] < y_positions[1] and y_positions[1] < y_positions[2],
		"main menu: mode buttons stacked vertically"
	)
	var owner: Control = root.gui_get_focus_owner()
	_check(owner == cards[0], "main menu: first mode card holds focus")
	var last_card: Control = cards[2] as Control
	_check(
		last_card.get_global_rect().end.y <= resume.get_global_rect().position.y,
		"main menu: mode list does not overlap the menu buttons"
	)
	_check(
		menu.get("_resume_button") != null and menu.get("_options_button") != null
		and menu.get("_quit_button") != null,
		"main menu: resume, options and quit remain"
	)
	menu.call("hide_menu")
	await process_frame
	var ghost: Control = root.gui_get_focus_owner()
	_check(ghost == null or not menu.is_ancestor_of(ghost), "main menu: no ghost focus")
	menu.queue_free()
	await process_frame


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
	# Hauptmenue: kein Score mehr, obwohl die Phase noch PLAYING/ENDED ist.
	mgr.call("set_match_running", false)
	_check(not bool(mgr.call("is_running")), "match: is_running false in menu")
	var score_before: int = int(mgr.call("get_score_a"))
	mgr.call("trigger_goal", 0)
	_check(int(mgr.call("get_score_a")) == score_before, "match: goals ignored while menu active")
	mgr.call("set_match_running", true)


## Countdown muss 3-2-1 senden (Signal statt einmaligem Phasen-Event) und
## darf auch bei einem grossen ersten Frame-Delta nicht bei "two" starten.
func _test_countdown() -> void:
	var mgr: MatchManager = MatchManager.new()
	var ticks: Array[int] = []
	mgr.countdown_tick.connect(func(seconds: int) -> void: ticks.append(seconds))
	root.add_child(mgr)
	# Delta explizit treiben: im Headless-Modus ist die Idle-Framerate
	# unbegrenzt, _process()-Delta waere sonst praktisch 0.
	mgr.set_process(false)
	mgr.call("setup", null, null, [], [])
	for frame: int in range(240):
		mgr.call("_process", 1.0 / 60.0)
	_check(ticks.size() >= 3, "countdown: emits per second")
	_check(not ticks.is_empty() and ticks[0] == 3, "countdown: starts at three")
	_check(ticks.has(3) and ticks.has(2) and ticks.has(1), "countdown: 3-2-1 complete")
	mgr.queue_free()


## Sprachwechsel muss ohne Szenen-Neustart auf bestehenden Controls wirken.
func _test_live_localization() -> void:
	WlI18n.set_language(WlI18n.Language.DE)
	var menu: MainMenu = MainMenu.new()
	root.add_child(menu)
	await process_frame
	var selector: ModeSelect = menu.get("_mode_select") as ModeSelect
	var cards: Array = selector.get("_buttons") as Array
	_check((cards[1] as WlButton).selected, "ui: selected mode is highlighted")
	selector.select(2)
	_check(
		(cards[2] as WlButton).selected and not (cards[1] as WlButton).selected,
		"ui: highlight follows mode selection"
	)
	selector.select(1)
	var multiplayer_card: WlButton = cards[2] as WlButton
	var german: String = multiplayer_card.text
	WlI18n.set_language(WlI18n.Language.EN)
	menu.call("refresh_localization")
	_check(multiplayer_card.text == "MULTIPLAYER", "i18n: live refresh (main menu)")
	var panel: OptionsPanel = OptionsPanel.new()
	root.add_child(panel)
	await process_frame
	var labels: Array = panel.get("_text_labels") as Array
	var keys: Array = panel.get("_text_label_keys") as Array
	var graphics_index: int = keys.find("options.graphics_camera")
	_check(
		graphics_index >= 0 and graphics_index < labels.size()
		and (labels[graphics_index] as Label).text == "GRAPHICS & CAMERA",
		"i18n: live refresh (hardcoded section label)"
	)
	WlI18n.set_language(WlI18n.Language.DE)
	menu.call("refresh_localization")
	panel.call("refresh_localization")
	_check(multiplayer_card.text == german, "i18n: switch back to german")
	panel.queue_free()
	menu.queue_free()


## Der Wal-Collider muss die Modell-Geometrie sein (Rampe), kein grosser Kasten.
func _test_whale_collider() -> void:
	var whale: Whale = Whale.new()
	root.add_child(whale)
	await process_frame
	var collider: StaticBody3D = whale.get("_blocker") as StaticBody3D
	var collision: CollisionShape3D = whale.get("_blocker_shape") as CollisionShape3D
	_check(collider != null and collision != null, "whale: collider exists")
	if collider == null or collision == null:
		whale.queue_free()
		return
	_check(collider.get_parent() == whale.call("visual_root"), "whale: collider follows visual root")
	_check(collision.shape is ConcavePolygonShape3D, "whale: collider is model trimesh")
	_check(bool(collision.disabled), "whale: collider disabled while idle")
	var shape: ConcavePolygonShape3D = collision.shape as ConcavePolygonShape3D
	var faces: PackedVector3Array = shape.get_faces()
	_check(faces.size() >= 300, "whale: baked from model faces")
	var bounds: AABB = AABB()
	for point: Vector3 in faces:
		bounds = bounds.expand(point)
	_check(
		absf(bounds.get_longest_axis_size() - 28.0) < 0.5,
		"whale: collider length matches model_size"
	)
	_check(bounds.size.x < 10.0, "whale: no oversized box width")
	_check(bounds.size.y < 6.0, "whale: no oversized box height")
	whale.call("_sync_wave_pose", 1.0)
	_check(not bool(collision.disabled) and collider.collision_layer == 1, "whale: enabled when surfaced")
	whale.call("_apply_wave_attitude")
	var visual: Node3D = whale.call("visual_root") as Node3D
	_check(
		visual != null and absf(visual.rotation.y - deg_to_rad(90.0)) < 0.01,
		"anim: whale keeps model yaw while rolling with waves"
	)
	var rig: Object = whale.get("_rig")
	var skeleton: Skeleton3D = rig.get("skeleton") as Skeleton3D if rig != null else null
	_check(rig != null and skeleton != null and skeleton.get_bone_count() == 2, "anim: whale has 2-bone rig")
	if skeleton != null:
		rig.call("swim", 0.2, 1.0)
		_check(absf(skeleton.get_bone_pose_rotation(1).x) > 0.01, "anim: whale fluke beats")
	whale.call("trigger")
	var start_xz: Vector2 = Vector2(whale.global_position.x, whale.global_position.z)
	for frame: int in range(420):
		whale.call("set_simulation_time", float(frame) / 60.0)
		whale.call("tick", 1.0 / 60.0)
	var end_xz: Vector2 = Vector2(whale.global_position.x, whale.global_position.z)
	_check(start_xz.distance_to(end_xz) > 2.0, "anim: whale swims across the pitch")
	_check(int(whale.get("_state")) != 3, "anim: whale dives after surfacing")
	whale.call("reset")
	_check(bool(collision.disabled), "whale: disabled again after reset")
	whale.queue_free()


## Enten bleiben auf dem Wasser, sind kollidierbar und sehr leicht.
func _test_ducks() -> void:
	var ducks: Ducks = Ducks.new()
	root.add_child(ducks)
	await process_frame
	ducks.call("configure", null, null, null)
	var bodies: Array = ducks.get("_ducks") as Array
	_check(bodies.size() == 4, "ducks: four ducks")
	if bodies.is_empty():
		ducks.queue_free()
		return
	var first: RigidBody3D = bodies[0] as RigidBody3D
	_check(first != null and first is RigidBody3D, "ducks: rigid bodies")
	_check(first.mass < 2.0, "ducks: light compared to 180 kg jet-ski")
	var shape_node: CollisionShape3D = first.get_node_or_null("DuckCollision") as CollisionShape3D
	_check(shape_node != null and shape_node.shape is SphereShape3D, "ducks: sphere collider")
	_check(first.collision_layer == 0 and bool(first.freeze), "ducks: no collision while inactive")
	ducks.call("trigger")
	await physics_frame
	_check(first.collision_layer == 1 and not bool(first.freeze), "ducks: collidable when landed")
	var wings: Array = ducks.get("_wing_pivots") as Array
	_check(wings.size() >= 8, "anim: two wing pivots per duck")
	if wings.size() > 0:
		var wing_before: float = (wings[0] as Node3D).rotation.z
		ducks.call("tick", 0.2)
		_check(
			not is_equal_approx((wings[0] as Node3D).rotation.z, wing_before),
			"anim: duck wings flap"
		)
	_check(bool(first.visible), "ducks: visible on the water")
	# Autonomes Schwimmen: ohne aeusseren Schubs, mit Richtungswechsel.
	var swim_directions: Array = ducks.get("_swim_directions") as Array
	var direction_before: Vector2 = swim_directions[0] as Vector2
	var swim_start: Vector2 = Vector2(first.global_position.x, first.global_position.z)
	var max_swim_speed: float = 0.0
	for frame: int in range(240):
		ducks.call("tick", 1.0 / 60.0)
		await physics_frame
		var velocity: Vector3 = first.linear_velocity
		max_swim_speed = maxf(max_swim_speed, Vector2(velocity.x, velocity.z).length())
	var swim_end: Vector2 = Vector2(first.global_position.x, first.global_position.z)
	_check(swim_start.distance_to(swim_end) > 0.2, "ducks: swim autonomously without a push")
	_check(
		max_swim_speed >= 1.2,
		"ducks: swim speed is visible despite linear damping"
	)
	var distinct: Dictionary = {}
	for direction_variant: Variant in swim_directions:
		distinct["%s" % direction_variant] = true
	_check(distinct.size() >= 3, "ducks: swim in different random directions")
	_check(
		not direction_before.is_equal_approx(swim_directions[0] as Vector2),
		"ducks: swim direction changes over time"
	)
	_check(
		swim_end.length() <= float(ducks.get("swim_radius")) + 3.0,
		"ducks: stay inside arena bounds"
	)
	var flap_before: float = float(ducks.get("_flap_time"))
	await physics_frame
	_check(
		is_equal_approx(float(ducks.get("_flap_time")), flap_before),
		"ducks: animation frozen without simulation tick"
	)
	# Schubsen bleibt wirksam, danach schwimmt die Ente weiter.
	var pushed_from: Vector3 = first.global_position
	first.apply_central_impulse(Vector3(4.0, 0.0, 0.0))
	for frame: int in range(30):
		ducks.call("tick", 1.0 / 60.0)
		await physics_frame
	_check(first.global_position.distance_to(pushed_from) > 0.1, "ducks: push displaces and swim resumes")
	var dummy_ski: JetSki = JetSki.new()
	ducks.call("_on_duck_hit", dummy_ski, 0)
	_check(float(ducks.get("_quack_cooldown")) > 0.0, "ducks: authored quack fires on contact")
	var first_cooldown: float = float(ducks.get("_quack_cooldown"))
	ducks.call("_on_duck_hit", dummy_ski, 0)
	_check(
		is_equal_approx(first_cooldown, float(ducks.get("_quack_cooldown"))),
		"ducks: quack cooldown suppresses repeats"
	)
	dummy_ski.free()
	var start_y: float = first.global_position.y
	for frame: int in range(90):
		ducks.call("tick", 1.0 / 60.0)
		ducks.call("set_simulation_time", float(frame) / 60.0)
		await physics_frame
	var end_y: float = first.global_position.y
	_check(absf(end_y - start_y) < 1.5, "ducks: stay on the water (no fly-away)")
	# Auf den Kopf legen: die Ente muss sich von allein wieder aufrichten.
	first.global_rotation = Vector3(0.0, 0.0, PI)
	first.angular_velocity = Vector3.ZERO
	for frame: int in range(120):
		ducks.call("tick", 1.0 / 60.0)
		ducks.call("set_simulation_time", float(frame) / 60.0 + 2.0)
		await physics_frame
	_check(first.global_transform.basis.y.y > 0.8, "ducks: rights itself after capsizing")
	# GimmickManager.reset() bei Kickoff/Tor/Match-Ende: getoggelt = sichtbar.
	ducks.call("reset")
	await physics_frame
	_check(bool(first.visible) and first.collision_layer == 1, "ducks: stay visible after match reset")
	ducks.call("tick", 1.0 / 60.0)
	_check(bool(first.visible), "ducks: tick keeps them visible")
	ducks.call("deactivate")
	_check(first.collision_layer == 0 and not bool(first.visible), "ducks: hidden when toggled off")
	ducks.queue_free()
	# Echter Kickoff-Pfad: GameRoot -> GimmickManager.reset().
	var manager: GimmickManager = GimmickManager.new()
	root.add_child(manager)
	await process_frame
	manager.call("setup", null, null, null)
	manager.call("set_enabled", GimmickManager.Gimmick.DUCKS, true)
	var gimmicks: Array = manager.get("_gimmicks") as Array
	var ducks_gimmick: Ducks = gimmicks[GimmickManager.Gimmick.DUCKS] as Ducks
	var duck_bodies: Array = ducks_gimmick.get("_ducks") as Array
	var landed: RigidBody3D = duck_bodies[0] as RigidBody3D
	_check(bool(landed.visible), "ducks: visible when toggled on")
	manager.call("reset")
	await physics_frame
	_check(bool(landed.visible) and landed.collision_layer == 1, "ducks: visible after GimmickManager.reset")
	manager.call("set_enabled", GimmickManager.Gimmick.DUCKS, false)
	_check(not bool(landed.visible), "ducks: hidden when toggled off via manager")
	manager.queue_free()


## Audio: Loops, Playlist-Rotation, Voice-Daempfung, Ducking, Crowd-Stop.
func _test_audio() -> void:
	var audio: AudioManager = AudioManager.new()
	root.add_child(audio)
	await process_frame
	var parent: Node3D = Node3D.new()
	root.add_child(parent)
	var engine: AudioStreamPlayer3D = audio.call("play_loop", AudioManager.Event.ENGINE, parent, -30.0) as AudioStreamPlayer3D
	var engine_stream: AudioStreamOggVorbis = engine.stream as AudioStreamOggVorbis
	_check(engine_stream != null and engine_stream.loop, "audio: engine stream loops (no 10.7s stop)")
	var streams: Dictionary = audio.get("_streams") as Dictionary
	var startup: AudioStream = streams.get(AudioManager.Event.VOICE_STARTUP) as AudioStream
	_check(startup is AudioStreamMP3 and startup.get_length() > 0.5, "audio: startup voice loaded")
	var whale: AudioStream = streams.get(AudioManager.Event.WHALE_RISE) as AudioStream
	_check(whale is AudioStreamMP3 and whale.get_length() > 3.0, "audio: authored whale sound loaded")
	var quack: AudioStream = streams.get(AudioManager.Event.DUCK_QUACK) as AudioStream
	_check(quack is AudioStreamMP3 and quack.get_length() > 0.1, "audio: authored duck quack loaded")
	var select_voice: AudioStream = streams.get(AudioManager.Event.VOICE_WATERCRAFT_SELECT) as AudioStream
	_check(
		select_voice is AudioStreamMP3 and select_voice.get_length() > 1.0,
		"audio: watercraft select voice loaded"
	)
	var prerace_ok: bool = true
	for event_id: int in [
		int(AudioManager.Event.VOICE_ARE_YOU_READY),
		int(AudioManager.Event.VOICE_START_ENGINE),
		int(AudioManager.Event.VOICE_GET_READY),
	]:
		var start_voice: AudioStream = streams.get(event_id) as AudioStream
		if not (start_voice is AudioStreamMP3) or start_voice.get_length() < 0.5:
			prerace_ok = false
	_check(prerace_ok, "audio: three pre-race announcer lines loaded")
	audio.call("play_watercraft_select_voice")
	_check(
		int(audio.call("get_last_ui_event")) == int(AudioManager.Event.VOICE_WATERCRAFT_SELECT),
		"audio: select voice cue fires"
	)
	var prerace_picks_ok: bool = true
	for pick: int in range(8):
		var picked: int = int(audio.call("play_random_prerace_voice"))
		if not AudioManager.PRERACE_VOICE_EVENTS.has(picked):
			prerace_picks_ok = false
	_check(prerace_picks_ok, "audio: random pre-race announcer picks one of three")
	var prerace_player: AudioStreamPlayer = audio.get("_prerace_player") as AudioStreamPlayer
	_check(
		prerace_player != null and prerace_player.stream == streams.get(
			audio.call("get_last_prerace_event")
		),
		"audio: pre-race line uses dedicated announcer player"
	)
	audio.call("play_music_track", AudioManager.MusicTrack.WATERCRAFT_SELECT, 0.0)
	_check(
		(audio.get("_music_playlist") as Array) == [AudioManager.MusicTrack.WATERCRAFT_SELECT]
		and ResourceLoader.exists("res://assets/audio/music/watercraft_select.ogg"),
		"audio: watercraft select music track"
	)
	audio.call("play_random_match_track", 0.0)
	var match_playlist: Array = audio.get("_music_playlist") as Array
	_check(
		match_playlist.size() == 3
		and match_playlist.has(AudioManager.MusicTrack.TRAINING)
		and match_playlist.has(AudioManager.MusicTrack.MATCH_SUNNY)
		and match_playlist.has(AudioManager.MusicTrack.MATCH_SUNSET),
		"audio: three match songs shuffled"
	)
	var current_match: int = int(audio.call("current_music_track"))
	_check(
		ResourceLoader.exists(audio.call("_track_path", current_match) as String),
		"audio: match folder track resolves"
	)

	audio.call("play_ui", AudioManager.Event.GOAL, -4.0, 1.0)
	var ui: AudioStreamPlayer = audio.get("_ui_player") as AudioStreamPlayer
	var sfx_db: float = ui.volume_db
	audio.call("play_ui", AudioManager.Event.VOICE_COUNT_1, -4.0, 1.0)
	_check(
		ui.volume_db < sfx_db - 2.5 and ui.volume_db > sfx_db - 4.0,
		"audio: voices ~30% quieter than SFX cues"
	)

	audio.call("play_music_track", AudioManager.MusicTrack.TITLE, 0.0)
	_check((audio.get("_music_playlist") as Array) == [AudioManager.MusicTrack.TITLE], "audio: intro keeps title track")
	audio.call("play_music_track", AudioManager.MusicTrack.OPTIONS, 0.0)
	_check((audio.get("_music_playlist") as Array) == [AudioManager.MusicTrack.OPTIONS], "audio: options stays options")
	audio.call("_on_music_finished")
	_check(int(audio.call("current_music_track")) == AudioManager.MusicTrack.OPTIONS, "audio: options replays on finish")
	audio.call("play_music_track", AudioManager.MusicTrack.MATCH_SUNNY, 0.0)
	_check((audio.get("_music_playlist") as Array) == [AudioManager.MusicTrack.MATCH_SUNNY], "audio: match track keeps its song")

	var bus: int = AudioServer.get_bus_index(String(AudioManager.MUSIC_BUS_NAME))
	var base: float = AudioServer.get_bus_volume_db(bus)
	for i: int in range(4):
		audio.call("duck_music", -8.0, 0.9)
	var duck: Tween = audio.get("_music_duck_tween") as Tween
	if duck != null and duck.is_valid():
		duck.custom_step(3.0)
	_check(
		absf(AudioServer.get_bus_volume_db(bus) - base) < 0.5,
		"audio: repeated ducking does not dim the music bus"
	)

	audio.call("play_crowd", 0.3)
	var crowd_timer: Timer = audio.get("_crowd_timer") as Timer
	_check(
		crowd_timer != null and crowd_timer.process_mode == Node.PROCESS_MODE_ALWAYS
		and crowd_timer.ignore_time_scale,
		"audio: crowd stop timer survives pause/time_scale"
	)
	audio.call("_on_crowd_timeout")
	var crowd: AudioStreamPlayer = audio.get("_crowd_player") as AudioStreamPlayer
	_check(not crowd.playing, "audio: crowd loop stops")
	audio.queue_free()
	parent.queue_free()
	await process_frame


## Start-Cover zeigt Cover.png, fordert Start/A und schliesst sich bei A.
func _test_cover() -> void:
	var cover_script: GDScript = load("res://src/ui/cover_splash.gd") as GDScript
	var cover: CanvasLayer = cover_script.new() as CanvasLayer
	root.add_child(cover)
	await process_frame
	_check(bool(cover.visible), "cover: visible at startup")
	var images: Array[Node] = cover.find_children("*", "TextureRect", true, false)
	_check(
		images.size() == 1 and (images[0] as TextureRect).texture != null,
		"cover: Cover.png rendered"
	)
	var hint: Label = cover.get("_hint") as Label
	_check(hint.text == WlI18n.t("cover.press_start"), "cover: start/A hint")
	var dismissed: Array[bool] = [false]
	cover.dismissed.connect(func() -> void: dismissed[0] = true)
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	cover.call("_input", button)
	_check(not bool(cover.visible) and dismissed[0], "cover: gamepad A dismisses it")
	cover.queue_free()
	await process_frame


## Wasser: Schaum am Weltpunkt, faire Impuls-Eviction, kein Doppel-Update,
## Qualitaetsstufe baut das Mesh neu.
func _test_water_perf() -> void:
	var shader_source: String = FileAccess.get_file_as_string(
		"res://src/water/gerstner_water.gdshader"
	)
	_check(
		shader_source.contains("VERTEX.xz + displacement.xz"),
		"water: wake sampled at displaced world XZ"
	)

	var waves: Node = root.get_node_or_null("WaveManager")
	if waves == null:
		_check(false, "water: WaveManager autoload present")
		return
	waves.call("clear_dynamic_impulses")
	var strong: int = int(waves.call(
		"register_dynamic_impulse",
		Vector3(4.0, 0.0, 4.0), 2.0, 30.0, 9.0, 7.0, 10.0, Vector2.ZERO, 0.0
	))
	for i: int in range(40):
		waves.call(
			"register_dynamic_impulse",
			Vector3(float(i), 0.0, 0.0), 0.01, 10.0, 9.0, 7.0, 0.5, Vector2.ZERO, 0.0
		)
	_check(int(waves.call("get_active_impulse_count")) <= 32, "water: impulse cap respected")
	var amplitudes: Array[Vector4] = waves.call("get_wake_origins_amplitudes") as Array[Vector4]
	var strong_kept: bool = false
	for value: Vector4 in amplitudes:
		if value.z > 1.5:
			strong_kept = true
	_check(strong_kept and strong > 0, "water: strong ship wave survives eviction")
	waves.call("clear_dynamic_impulses")

	var marker: BallMarker = BallMarker.new()
	root.add_child(marker)
	await process_frame
	var target: Node3D = Node3D.new()
	root.add_child(target)
	marker.call("setup", target)
	marker.call("set_simulation_time", 1.0)
	var before: int = int(marker.get("_pose_updates"))
	marker.call("_process", 0.016)
	_check(int(marker.get("_pose_updates")) == before, "water: ball marker updates once per frame")
	marker.queue_free()
	target.queue_free()

	var water: MeshInstance3D = MeshInstance3D.new()
	water.set_script(load("res://src/water/water_mesh.gd") as GDScript)
	root.add_child(water)
	await process_frame
	var before_vertices: int = 0
	var arrays: Array = (water.mesh as ArrayMesh).surface_get_arrays(0)
	before_vertices = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	water.call("set_mesh_segments", Vector2i(120, 96))
	var after_arrays: Array = (water.mesh as ArrayMesh).surface_get_arrays(0)
	var after_vertices: int = (after_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_check(
		water.get("mesh_segments") == Vector2i(120, 96) and after_vertices < before_vertices,
		"water: quality setting rebuilds the mesh"
	)
	water.queue_free()
	await process_frame


## Szenenwechsel-Wipe darf nie bei halber Breite starten und nicht in
## Zeitlupe haengen bleiben.
func _test_transition() -> void:
	var script: GDScript = load("res://src/ui/transition_overlay.gd") as GDScript
	var overlay: CanvasLayer = script.new() as CanvasLayer
	root.add_child(overlay)
	await process_frame
	overlay.call("wipe")
	_check(bool(overlay.visible), "transition: wipe visible")
	overlay.set("_state", 1)  # COVER
	overlay.set("_progress", 0.0)
	_check(is_zero_approx(float(overlay.call("_reach_for", 1000.0))), "transition: cover starts at 0 width")
	overlay.set("_progress", 1.0)
	_check(
		is_equal_approx(float(overlay.call("_reach_for", 1000.0)), 1000.0),
		"transition: cover ends full"
	)
	overlay.set("_state", 2)  # UNCOVER
	overlay.set("_progress", 0.0)
	_check(
		is_equal_approx(float(overlay.call("_reach_for", 1000.0)), 1000.0),
		"transition: uncover starts full"
	)
	overlay.set("_progress", 1.0)
	_check(is_zero_approx(float(overlay.call("_reach_for", 1000.0))), "transition: uncover ends at 0")
	Engine.time_scale = 0.35
	overlay.call("wipe")
	overlay.call("_process", 0.18 * 0.35)
	_check(int(overlay.get("_state")) == 2, "transition: duration uses real time")
	Engine.time_scale = 1.0
	overlay.queue_free()
	await process_frame


## Kuestenkulisse ist gruppiert, wirft keine Schatten und kann ohne
## Beleuchtung ausgeblendet werden.
func _test_coast_decor() -> void:
	var coast: Node3D = Node3D.new()
	coast.set_script(load("res://src/environment/coastal_environment.gd") as GDScript)
	root.add_child(coast)
	await process_frame
	var decor: Node3D = coast.get("_decor") as Node3D
	_check(decor != null, "coast: decor group exists")
	if decor == null:
		coast.queue_free()
		return
	var meshes: Array[Node] = decor.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() > 100, "coast: decor meshes grouped")
	var no_shadows: bool = true
	for mesh: Node in meshes:
		if (mesh as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			no_shadows = false
	_check(no_shadows, "coast: decor casts no shadows")
	var world: Node = coast.get_node_or_null("WorldEnvironment")
	var sun: Node = coast.get_node_or_null("Sun")
	_check(
		world != null and sun != null and world.get_parent() == coast and sun.get_parent() == coast,
		"coast: lighting outside decor group"
	)
	coast.call("set_decor_visible", false)
	_check(not decor.visible and world != null, "coast: decor hidden, lighting stays")
	coast.call("set_decor_visible", true)

	var weather_manager: Node = Node.new()
	weather_manager.set_script(load("res://src/environment/environment_manager.gd") as GDScript)
	root.add_child(weather_manager)
	await process_frame
	weather_manager.call("setup", coast, null, null, null)
	var world_env: WorldEnvironment = coast.get_node_or_null("WorldEnvironment") as WorldEnvironment
	weather_manager.call("set_weather", 1)
	var rain_brightness: float = world_env.environment.adjustment_brightness
	weather_manager.call("set_weather", 2)
	var storm_brightness: float = world_env.environment.adjustment_brightness
	_check(
		absf(rain_brightness - storm_brightness) < 0.1,
		"weather: storm water stays close to rain brightness"
	)
	weather_manager.queue_free()
	coast.queue_free()
	await process_frame


## Prozedurales Pivot-Rig des Fahrers: Lenken und Lean verformen nur das Visual.
func _test_animations() -> void:
	var title: Control = (load("res://src/ui/title_screen.gd") as GDScript).new() as Control
	root.add_child(title)
	await process_frame
	var logo: TextureRect = title.get("_logo") as TextureRect
	_check(logo != null and logo.texture != null, "anim: game logo used in main menu")
	title.queue_free()
	await process_frame

	var viewer_scene: PackedScene = load("res://src/debug/model_viewer.tscn") as PackedScene
	_check(viewer_scene != null, "viewer: debug scene loadable")
	var ski: JetSki = JetSki.new()
	ski.use_authored_models = false
	root.add_child(ski)
	await process_frame
	var pivot: Node3D = ski.get("_rider_pivot") as Node3D
	_check(pivot != null, "anim: rider pivot exists")
	if pivot != null:
		_check(pivot.get_child_count() >= 10, "anim: rider parts under pivot")
		var controls: JetSkiControls = ski.controls
		controls.steer = 1.0
		for i: int in range(30):
			ski.call("_update_rider_pose", 1.0 / 60.0)
		_check(pivot.rotation.z < -0.05, "anim: rider leans into the turn")
		controls.steer = 0.0
		controls.lean = 1.0
		for i: int in range(30):
			ski.call("_update_rider_pose", 1.0 / 60.0)
		_check(pivot.rotation.x > 0.05, "anim: rider leans forward")
		var head: Node3D = ski.get("_rider_head_pivot") as Node3D
		_check(head != null and head.get_child_count() >= 4, "anim: head pivot holds helmet parts")
	ski.queue_free()
	await process_frame

	var dolphin_script: GDScript = load("res://src/gimmicks/dolphin_waves.gd") as GDScript
	var dolphin: Node = dolphin_script.new()
	root.add_child(dolphin)
	await process_frame
	dolphin.call("configure", null, null, null)
	var rig: Object = dolphin.get("_rig")
	var skeleton: Skeleton3D = rig.get("skeleton") as Skeleton3D if rig != null else null
	_check(rig != null and skeleton != null and skeleton.get_bone_count() == 2, "anim: dolphin has 2-bone rig")
	if skeleton != null:
		rig.call("swim", 0.2, 1.0)
		_check(absf(skeleton.get_bone_pose_rotation(1).x) > 0.01, "anim: dolphin fluke beats")
	dolphin.queue_free()
	await process_frame


## Drei authornen Rider-Modelle ersetzen die prozedurale Jetski-Optik.
func _test_watercraft_models() -> void:
	_check(JetSki.WATERCRAFT_MODEL_FILES.size() == 3, "watercraft: three rider models registered")
	for variant: int in range(JetSki.WATERCRAFT_MODEL_FILES.size()):
		var path: String = JetSki.watercraft_model_path(variant)
		_check(ResourceLoader.exists(path), "watercraft: model %d exists" % variant)
		var packed: PackedScene = load(path) as PackedScene
		_check(packed != null, "watercraft: model %d loads" % variant)

	var audio: AudioManager = AudioManager.new()
	root.add_child(audio)
	await process_frame
	var ski: JetSki = JetSki.new()
	root.add_child(ski)
	await process_frame
	var visual_root: Node3D = ski.get("_visual_root") as Node3D
	_check(
		ski.get_watercraft_variant() == JetSki.Watercraft.JETSKI and visual_root != null,
		"watercraft: default variant is JetskiRider"
	)
	_check(
		ski.get("_engine_player") != null and ski.get("_boost_player") != null
		and ski.get("_carve_player") != null,
		"watercraft: jet ski has engine, boost and carve loops"
	)
	var model: Node3D = (
		visual_root.get_node_or_null("WatercraftModel") as Node3D
		if visual_root != null else null
	)
	_check(model != null, "watercraft: authored model attached by default")
	if model != null:
		_check(
			absf(model.rotation.y - PI) < 0.01,
			"watercraft: model yaw aligned to Godot forward"
		)
		var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
		if meshes.is_empty() and model is MeshInstance3D:
			meshes.append(model)
		_check(meshes.size() >= 1, "watercraft: model contains mesh geometry")
		if meshes.size() >= 1:
			var mesh_instance: MeshInstance3D = meshes[0] as MeshInstance3D
			_check(
				mesh_instance.mesh != null
				and mesh_instance.mesh.get_surface_count() > 0
				and mesh_instance.get_active_material(0) != null,
				"watercraft: model mesh and material present"
			)
	for variant: int in [JetSki.Watercraft.DOLPHIN, JetSki.Watercraft.SHARK]:
		ski.set_watercraft_variant(variant)
		await process_frame
		var current_root: Node3D = ski.get("_visual_root") as Node3D
		var current_model: Node3D = (
			current_root.get_node_or_null("WatercraftModel") as Node3D
			if current_root != null else null
		)
		_check(
			ski.get_watercraft_variant() == variant
			and current_root != visual_root
			and current_model != null,
			"watercraft: variant %d swaps visual" % variant
		)
		_check(
			ski.get("_engine_player") == null and ski.get("_boost_player") == null
			and ski.get("_carve_player") != null,
			"watercraft: variant %d has no motor loop" % variant
		)
		visual_root = current_root
	_check(
		ski.get("_rider_pivot") == null,
		"watercraft: authored model replaces procedural rider pivot"
	)
	ski.call("set_parked", true)
	ski.set_watercraft_variant(JetSki.Watercraft.JETSKI)
	var parked_engine: AudioStreamPlayer3D = ski.get("_engine_player") as AudioStreamPlayer3D
	_check(
		parked_engine != null and not parked_engine.playing,
		"watercraft: parked jet ski keeps motor silent"
	)
	ski.call("set_parked", false)
	_check(
		parked_engine != null and parked_engine.playing
		and ski.get("_boost_player") != null and ski.get("_carve_player") != null,
		"watercraft: jet ski regains motor after variant switch"
	)
	ski.queue_free()
	audio.queue_free()
	await process_frame


## Trainingslegende: Controller-Belegung und Ausblenden per H/Button.
func _test_training_ui() -> void:
	TrainingOverlay.help_visible = true
	var script: GDScript = load("res://src/ui/training_overlay.gd") as GDScript
	var overlay: CanvasLayer = script.new() as CanvasLayer
	root.add_child(overlay)
	await process_frame
	overlay.call("set_training_visible", true)
	_check(bool(overlay.visible), "training: legend visible by default")
	var labels: Array[Node] = overlay.find_children("*", "Label", true, false)
	var has_pad_legend: bool = false
	for label: Node in labels:
		if (label as Label).text == "RT / LT":
			has_pad_legend = true
	_check(has_pad_legend, "training: controller legend shown")
	overlay.call("toggle_help")
	_check(not bool(overlay.visible), "training: legend hideable")
	overlay.call("set_training_visible", true)
	_check(not bool(overlay.visible), "training: stays hidden until toggled back")
	overlay.call("toggle_help")
	_check(bool(overlay.visible), "training: toggles back on")
	TrainingOverlay.help_visible = true
	overlay.queue_free()
	await process_frame


## Torfeier zeigt nur GOAL! und das getroffene Team.
## Car-Cam darf beim Flip nicht kurz nach hinten schwenken.
func _test_camera_flip() -> void:
	var ski: JetSki = JetSki.new()
	root.add_child(ski)
	var camera_script: GDScript = load("res://src/camera/match_camera.gd") as GDScript
	var camera: Camera3D = camera_script.new() as Camera3D
	root.add_child(camera)
	await process_frame
	camera.call("set_targets", ski, null)
	ski.global_rotation = Vector3.ZERO
	for frame: int in range(10):
		camera.call("_update_yaw", 1.0 / 60.0)
	var yaw_before: float = float(camera.get("_cam_yaw"))
	ski.set("_flip_active", true)
	ski.global_rotation = Vector3(0.0, PI, 0.0)
	for frame: int in range(30):
		camera.call("_update_yaw", 1.0 / 60.0)
	var yaw_after: float = float(camera.get("_cam_yaw"))
	_check(absf(yaw_after - yaw_before) < 0.3, "camera: flip does not spin the view")
	camera.queue_free()
	ski.queue_free()
	await process_frame


func _test_goal_celebration() -> void:
	WlI18n.set_language(WlI18n.Language.DE)
	var script: GDScript = load("res://src/ui/goal_celebration.gd") as GDScript
	var overlay: CanvasLayer = script.new() as CanvasLayer
	root.add_child(overlay)
	await process_frame
	var before_visible: bool = bool(overlay.visible)
	overlay.call("show_goal", MatchManager.TEAM_A)
	var title: Label = overlay.get("_title") as Label
	var team: Label = overlay.get("_team_label") as Label
	_check(title.text == "GOAL!", "goal: only GOAL headline")
	_check(team.text == WlI18n.t("results.team_blue"), "goal: scoring team shown")
	var labels: Array[Node] = overlay.find_children("*", "Label", true, false)
	var extra_text: bool = false
	for label: Node in labels:
		var text: String = (label as Label).text
		if text == WlI18n.t("goal.sub") or text == WlI18n.t("goal.rule"):
			extra_text = true
	_check(not extra_text, "goal: no extra text or rule banner")
	_check(overlay.find_children("*", "WlIcon", true, false).is_empty(), "goal: no icon")
	_check(bool(overlay.visible) and not before_visible, "goal: celebration visible")
	overlay.call("hide_goal")
	_check(not bool(overlay.visible), "goal: hides again")
	overlay.queue_free()
	await process_frame


## Countdown zeigt nur die Zahl, kein "KICKOFF" darunter.
func _test_countdown_ui() -> void:
	var script: GDScript = load("res://src/ui/countdown_overlay.gd") as GDScript
	var overlay: CanvasLayer = script.new() as CanvasLayer
	root.add_child(overlay)
	await process_frame
	overlay.call("set_remaining", 3)
	var labels: Array[Node] = overlay.find_children("*", "Label", true, false)
	var has_kickoff: bool = false
	for label: Node in labels:
		if (label as Label).text.to_upper().contains("KICKOFF"):
			has_kickoff = true
	_check(not has_kickoff and labels.size() == 1, "countdown: number only, no KICKOFF text")
	overlay.call("set_remaining", 0)
	_check(not bool(overlay.visible), "countdown: hides at zero")
	overlay.queue_free()
	await process_frame


## Mehrspieler-Untermenü: Spielerzahl, Split und Mensch/Bot pro Slot.
func _test_multiplayer_menu() -> void:
	var selector_script: GDScript = load("res://src/ui/mode_select.gd") as GDScript
	var selector: Control = selector_script.new() as Control
	root.add_child(selector)
	await process_frame
	var cards: Array = selector.get("_buttons") as Array
	_check(cards.size() == 3, "multiplayer: three top-level modes")
	var settings: MatchSettings = MatchSettings.new()
	var setup: CanvasLayer = (load("res://src/ui/multiplayer_setup.gd") as GDScript).new() as CanvasLayer
	root.add_child(setup)
	await process_frame
	setup.call("setup", settings)
	setup.call("show_setup")
	_check(bool(setup.visible), "multiplayer: setup opens")
	setup.call("_on_count_selected", 2)
	_check(settings.multiplayer_players == 4, "multiplayer: player count")
	setup.call("_on_split_toggled", false)
	_check(not settings.multiplayer_split, "multiplayer: split toggle")
	setup.call("_on_slot_toggled", true, 2)
	_check(settings.is_slot_human(2), "multiplayer: slot human/bot")
	setup.call("hide_setup")
	_check(not bool(setup.visible), "multiplayer: setup closes")
	setup.queue_free()
	selector.queue_free()
	await process_frame


## Fahrzeugauswahl: direkte 3D-Auswahl, ein Bereich pro menschlichem Slot.
func _test_watercraft_select() -> void:
	WlI18n.set_language(WlI18n.Language.DE)
	var settings: MatchSettings = MatchSettings.new()
	var screen: WatercraftSelect = WatercraftSelect.new()
	root.add_child(screen)
	await process_frame
	screen.setup(settings)
	var confirmed: Array[bool] = [false]
	var cancelled: Array[bool] = [false]
	screen.confirmed.connect(func() -> void: confirmed[0] = true)
	screen.cancelled.connect(func() -> void: cancelled[0] = true)
	var slots: Array[int] = [0, 1]
	screen.show_select(slots)
	screen.set_process(false)  # Stick-Polling darf die deterministischen Checks nicht stoeren.
	await process_frame
	_check(screen.visible and screen.is_open(), "watercraft: selection screen opens")
	var areas: Dictionary = screen.get("_previews") as Dictionary
	_check(areas.size() == 2, "watercraft: one 3D selection area per human slot")
	_check(
		screen.get("_cards") == null and screen.get("_confirm_button") == null,
		"watercraft: no text cards or confirm button"
	)
	var preview: WatercraftPreview = screen.get("_preview") as WatercraftPreview
	_check(preview != null, "watercraft: 3D preview embedded")
	if preview != null:
		var holders: Array = preview.get("_holders") as Array
		_check(holders.size() == 3, "watercraft: preview shows three rider models")
		var models_ok: bool = true
		for holder_variant: Variant in holders:
			var holder: Node3D = holder_variant as Node3D
			var rider_model: Node3D = holder.get_node_or_null("RiderModel") as Node3D
			if rider_model == null:
				models_ok = false
				continue
			var meshes: Array[Node] = rider_model.find_children("*", "MeshInstance3D", true, false)
			if meshes.is_empty() and rider_model is MeshInstance3D:
				meshes.append(rider_model)
			if meshes.is_empty():
				models_ok = false
		_check(models_ok, "watercraft: preview slots hold authored 3D meshes")
		var water: MeshInstance3D = preview.find_child(
			"WaterSurface", true, false
		) as MeshInstance3D
		_check(
			water != null and water.material_override is ShaderMaterial,
			"watercraft: preview has animated water surface"
		)
		var viewport: SubViewport = preview.get("_viewport") as SubViewport
		_check(
			viewport != null and viewport.own_world_3d
			and viewport.world_3d != root.world_3d,
			"watercraft: preview renders in its own 3D world"
		)
		_check(
			viewport != null
			and viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS,
			"watercraft: preview renders while selection is open"
		)
		# Explizit setzen, damit der Check nicht von einem frueheren Frame abhaengt.
		screen.call("_on_card_pressed", 0, 1)
		_check(
			preview.is_variant_selected(1) and not preview.is_variant_selected(2),
			"watercraft: preview highlights own stored slot selection"
		)
		if water != null and holders.size() == 3:
			var water_material: ShaderMaterial = water.material_override as ShaderMaterial
			var time_before: float = float(water_material.get_shader_parameter("simulation_time"))
			var holder0: Node3D = holders[0] as Node3D
			var y_before: float = holder0.position.y
			preview.call("_process", 0.5)
			var time_after: float = float(water_material.get_shader_parameter("simulation_time"))
			_check(time_after > time_before, "watercraft: preview water animates")
			_check(
				absf(holder0.position.y) < 0.35 and holder0.position.y != y_before,
				"watercraft: preview riders bob on the water surface"
			)
		var labels: Array = preview.get("_labels") as Array
		_check(
			labels.size() == 3 and (labels[0] as Label3D).text == WlI18n.t("watercraft.dolphin"),
			"watercraft: German preview labels"
		)
		# Direkte Auswahl: Mausposition loest auf das richtige Modell auf.
		var picks_ok: bool = true
		for variant: int in range(JetSki.WATERCRAFT_MODEL_FILES.size()):
			var position: Vector2 = preview.get_variant_screen_position(variant)
			if position.x < 0.0 or int(preview.call("pick_variant_at", position)) != variant:
				picks_ok = false
		_check(picks_ok, "watercraft: mouse picking resolves each model index")
		_check(
			int(preview.call("pick_variant_at", Vector2(-1000.0, 10.0))) == -1,
			"watercraft: picking outside the models returns no index"
		)
	screen.call("_on_preview_hovered", 0, 0)
	screen.call("_on_card_pressed", 1, 1)
	_check(
		settings.get_watercraft_slot(0) == 0 and settings.get_watercraft_slot(1) == 1,
		"watercraft: per-slot choices stored"
	)
	if preview != null:
		_check(
			preview.is_variant_selected(0) and not preview.is_variant_selected(1),
			"watercraft: preview highlight follows current choice"
		)
	var second_preview: WatercraftPreview = screen.get_player_preview(1)
	if second_preview != null:
		_check(
			second_preview.is_variant_selected(1)
			and not second_preview.is_variant_selected(0),
			"watercraft: highlight follows stored choice per area"
		)
	WlI18n.set_language(WlI18n.Language.EN)
	screen.call("refresh_localization")
	if preview != null:
		var labels_en: Array = preview.get("_labels") as Array
		_check(
			labels_en.size() == 3 and (labels_en[0] as Label3D).text == "DOLPHIN",
			"watercraft: localization refresh"
		)
	WlI18n.set_language(WlI18n.Language.DE)
	screen.call("refresh_localization")
	# Ein Klick waehlt und bestaetigt gleichzeitig; bei zwei Spielern wartet das Match.
	screen.call("_on_preview_clicked", 2, 0)
	_check(
		not confirmed[0] and bool(screen.visible) and screen.is_slot_ready(0)
		and not screen.is_slot_ready(1) and settings.get_watercraft_slot(0) == 2,
		"watercraft: click confirms choice, match keeps waiting"
	)
	# Ein bereits bestaetigter Spieler darf bis zum Start noch umwaehlen.
	screen.call("_on_card_pressed", 0, 1)
	_check(
		settings.get_watercraft_slot(0) == 1 and screen.is_slot_ready(0)
		and not confirmed[0],
		"watercraft: confirmed player can change choice before start"
	)
	screen.call("_on_player_confirm_pressed", 1)
	_check(confirmed[0] and not bool(screen.visible), "watercraft: all players ready emits and closes")
	if preview != null:
		var closed_viewport: SubViewport = preview.get("_viewport") as SubViewport
		_check(
			closed_viewport != null
			and closed_viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"watercraft: preview stops rendering when closed"
		)
	# B macht die Bereitschaft rueckgaengig, erst danach verlaesst es die Auswahl.
	screen.show_select(slots)
	screen.call("_on_player_confirm_pressed", 0)
	screen.call("_on_player_back_pressed", 0)
	_check(
		bool(screen.visible) and not screen.is_slot_ready(0) and not cancelled[0],
		"watercraft: back cancels own readiness first"
	)
	screen.call("_on_player_back_pressed", 0)
	_check(cancelled[0] and not bool(screen.visible), "watercraft: back emits and closes")
	# Ein Spieler: ein Klick oder A startet das Rennen sofort.
	var single: Array[int] = [0]
	screen.show_select(single)
	_check(screen.get("_subtitle_label") == null, "watercraft: no subtitle")
	var big_preview: WatercraftPreview = screen.get("_preview") as WatercraftPreview
	var big_viewport: SubViewport = big_preview.get("_viewport") as SubViewport
	var configured_size: Vector2i = big_preview.get("_viewport_initial_size") as Vector2i
	_check(
		big_viewport != null and configured_size.x >= 900 and configured_size.y >= 430,
		"watercraft: enlarged preview viewport"
	)
	var big_frame: Control = screen.get_player_panel(0)
	_check(
		big_frame != null and big_frame.custom_minimum_size.x >= 900,
		"watercraft: enlarged 3D frame"
	)
	var column: VBoxContainer = screen.find_child("SelectionColumn", true, false) as VBoxContainer
	var areas_node: VBoxContainer = screen.find_child("SelectionAreas", true, false) as VBoxContainer
	var buttons_node: HBoxContainer = screen.find_child("SelectionButtons", true, false) as HBoxContainer
	var title_label: Label = screen.get("_title_label") as Label
	if column != null:
		var children: Array[Node] = column.get_children()
		_check(
			children.find(title_label) >= 0
			and children.find(title_label) < children.find(areas_node)
			and children.find(areas_node) < children.find(buttons_node),
			"watercraft: title, selection and buttons stacked vertically"
		)
	confirmed[0] = false
	screen.call("_on_preview_clicked", 0, 0)
	_check(
		confirmed[0] and not bool(screen.visible) and settings.get_watercraft_slot(0) == 0,
		"watercraft: single-player click starts the match"
	)
	screen.show_select(single)
	confirmed[0] = false
	var pad_a: InputEventJoypadButton = InputEventJoypadButton.new()
	pad_a.device = 0
	pad_a.button_index = JOY_BUTTON_A
	pad_a.pressed = true
	screen.call("_input", pad_a)
	_check(confirmed[0] and not bool(screen.visible), "watercraft: single-player A starts the match")
	screen.queue_free()
	await process_frame


## Splitscreen-Auswahl: eigener 3D-Bereich und Bestaetigung pro Spieler/Device.
func _test_watercraft_split_select() -> void:
	WlI18n.set_language(WlI18n.Language.DE)
	var settings: MatchSettings = MatchSettings.new()
	settings.set_watercraft_slot(0, 1)
	settings.set_watercraft_slot(1, 2)
	settings.set_watercraft_slot(2, 0)
	settings.set_watercraft_slot(3, 1)
	var screen: WatercraftSelect = WatercraftSelect.new()
	root.add_child(screen)
	await process_frame
	screen.setup(settings)
	var confirmed: Array[int] = [0]
	var cancelled: Array[int] = [0]
	screen.confirmed.connect(func() -> void: confirmed[0] += 1)
	screen.cancelled.connect(func() -> void: cancelled[0] += 1)

	var all_slots: Array[int] = [0, 1, 2, 3]
	screen.show_select(all_slots, true)
	screen.set_process(false)  # Stick-Polling darf die deterministischen Checks nicht stoeren.
	await process_frame
	_check(screen.is_split_layout(), "watercraft split: split layout active for 4 players")
	var panels: Dictionary = screen.get("_panel_frames") as Dictionary
	var previews: Dictionary = screen.get("_previews") as Dictionary
	var panel_grid: GridContainer = screen.get("_panel_grid") as GridContainer
	_check(panels.size() == 4, "watercraft split: four player areas")
	_check(previews.size() == 4, "watercraft split: each player area has a 3D preview")
	_check(
		panel_grid != null and panel_grid.columns == 2,
		"watercraft split: 4 areas in a 2x2 grid"
	)
	_check(
		screen.get("_cards") == null and screen.get("_confirm_button") == null,
		"watercraft split: no text cards or confirm buttons"
	)
	for slot: int in all_slots:
		var panel: Control = screen.get_player_panel(slot)
		_check(panel != null and panel.is_inside_tree(), "watercraft split: panel %d visible" % (slot + 1))
		var preview: WatercraftPreview = screen.get_player_preview(slot)
		_check(preview != null, "watercraft split: preview %d exists" % (slot + 1))
		if preview != null:
			_check(bool(preview.get("_compact")), "watercraft split: preview %d uses compact framing" % (slot + 1))
			var holders: Array = preview.get("_holders") as Array
			_check(holders.size() == 3, "watercraft split: preview %d has three models" % (slot + 1))
			var expected: int = settings.get_watercraft_slot(slot)
			var only_own: bool = preview.is_variant_selected(expected)
			for variant: int in range(JetSki.WATERCRAFT_MODEL_FILES.size()):
				if variant != expected and preview.is_variant_selected(variant):
					only_own = false
			_check(only_own, "watercraft split: preview %d highlights own rider" % (slot + 1))
			var position: Vector2 = preview.get_variant_screen_position(2)
			_check(
				int(preview.call("pick_variant_at", position)) == 2,
				"watercraft split: preview %d picks own model" % (slot + 1)
			)

	# Eigene Eingabegeraete: P1 Tastatur, P2-P4 je eigenes Joypad.
	var key_right: InputEventKey = InputEventKey.new()
	key_right.physical_keycode = KEY_RIGHT
	key_right.pressed = true
	screen.call("_input", key_right)
	_check(settings.get_watercraft_slot(0) == 2, "watercraft split: P1 keyboard changes rider")
	var pad2_left: InputEventJoypadButton = InputEventJoypadButton.new()
	pad2_left.device = 1
	pad2_left.button_index = JOY_BUTTON_DPAD_LEFT
	pad2_left.pressed = true
	screen.call("_input", pad2_left)
	_check(settings.get_watercraft_slot(1) == 1, "watercraft split: P2 joypad changes own rider")
	var pad3_right: InputEventJoypadButton = InputEventJoypadButton.new()
	pad3_right.device = 2
	pad3_right.button_index = JOY_BUTTON_DPAD_RIGHT
	pad3_right.pressed = true
	screen.call("_input", pad3_right)
	_check(settings.get_watercraft_slot(2) == 1, "watercraft split: P3 joypad changes own rider")
	var pad4_right: InputEventJoypadButton = InputEventJoypadButton.new()
	pad4_right.device = 3
	pad4_right.button_index = JOY_BUTTON_DPAD_RIGHT
	pad4_right.pressed = true
	screen.call("_input", pad4_right)
	_check(settings.get_watercraft_slot(3) == 2, "watercraft split: P4 joypad changes own rider")
	_check(
		settings.get_watercraft_slot(0) == 2 and settings.get_watercraft_slot(1) == 1
		and settings.get_watercraft_slot(2) == 1 and settings.get_watercraft_slot(3) == 2,
		"watercraft split: devices do not cross-select"
	)
	var preview0: WatercraftPreview = screen.get_player_preview(0)
	var preview1: WatercraftPreview = screen.get_player_preview(1)
	_check(
		preview0 != null and preview0.is_variant_selected(2)
		and not preview0.is_variant_selected(1),
		"watercraft split: P1 preview follows own selection"
	)
	_check(
		preview1 != null and preview1.is_variant_selected(1)
		and not preview1.is_variant_selected(2),
		"watercraft split: P2 preview follows own selection"
	)

	# Jeder bestaetigt einzeln; erst wenn alle fertig sind startet das Match.
	var key_enter: InputEventKey = InputEventKey.new()
	key_enter.physical_keycode = KEY_ENTER
	key_enter.pressed = true
	screen.call("_input", key_enter)
	_check(
		screen.visible and screen.is_slot_ready(0) and not screen.is_slot_ready(1)
		and confirmed[0] == 0,
		"watercraft split: P1 confirms, match waits for others"
	)
	screen.call("_on_card_pressed", 0, 0)
	_check(
		settings.get_watercraft_slot(0) == 0 and screen.is_slot_ready(0),
		"watercraft split: confirmed player can still change rider"
	)
	var pad2_a: InputEventJoypadButton = InputEventJoypadButton.new()
	pad2_a.device = 1
	pad2_a.button_index = JOY_BUTTON_A
	pad2_a.pressed = true
	screen.call("_input", pad2_a)
	_check(
		screen.visible and screen.is_slot_ready(1) and confirmed[0] == 0,
		"watercraft split: P2 confirms independently"
	)
	var pad3_a: InputEventJoypadButton = InputEventJoypadButton.new()
	pad3_a.device = 2
	pad3_a.button_index = JOY_BUTTON_A
	pad3_a.pressed = true
	screen.call("_input", pad3_a)
	_check(
		screen.visible and screen.is_slot_ready(2) and confirmed[0] == 0,
		"watercraft split: P3 confirms independently"
	)
	var pad4_a: InputEventJoypadButton = InputEventJoypadButton.new()
	pad4_a.device = 3
	pad4_a.button_index = JOY_BUTTON_A
	pad4_a.pressed = true
	screen.call("_input", pad4_a)
	_check(
		confirmed[0] == 1 and not screen.visible,
		"watercraft split: last confirmation starts match"
	)
	for slot: int in all_slots:
		var closed_preview: WatercraftPreview = screen.get_player_preview(slot)
		if closed_preview != null:
			var viewport: SubViewport = closed_preview.get("_viewport") as SubViewport
			_check(
				viewport != null
				and viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,
				"watercraft split: preview %d stops rendering when closed" % (slot + 1)
			)

	# Zwei Spieler => zwei Bereiche; B macht eine Bestaetigung rueckgaengig.
	var duo_slots: Array[int] = [0, 1]
	screen.show_select(duo_slots, true)
	await process_frame
	var duo_panels: Dictionary = screen.get("_panel_frames") as Dictionary
	var duo_previews: Dictionary = screen.get("_previews") as Dictionary
	_check(
		screen.is_split_layout() and duo_panels.size() == 2 and duo_previews.size() == 2,
		"watercraft split: two players get two areas"
	)
	screen.call("_on_player_confirm_pressed", 0)
	_check(screen.is_slot_ready(0) and confirmed[0] == 1, "watercraft split: P1 ready in duo")
	screen.call("_on_player_back_pressed", 0)
	_check(not screen.is_slot_ready(0) and screen.visible, "watercraft split: back unlocks own ready")
	screen.call("_on_back_pressed")
	_check(cancelled[0] == 1 and not screen.visible, "watercraft split: back cancels selection")
	screen.queue_free()
	await process_frame


## Vorbeifahrendes Schiff: authored Modell, Ausrichtung, Schatten, Gating.
func _test_wave_ship_model() -> void:
	var ship: WaveShip = WaveShip.new()
	root.add_child(ship)
	await process_frame
	var visual: Node3D = ship.get("_visual_root") as Node3D
	_check(visual != null, "wave ship: visual root exists")
	var model: Node3D = (
		visual.get_node_or_null("ContainerShipModel") as Node3D
	) if visual != null else null
	_check(model != null, "wave ship: authored container ship model attached")
	if model != null:
		var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
		_check(not meshes.is_empty(), "wave ship: authored model has mesh geometry")
		var shadow_free: bool = true
		for mesh_node: Node in meshes:
			var mesh: MeshInstance3D = mesh_node as MeshInstance3D
			if mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow_free = false
		_check(shadow_free, "wave ship: no shadow casting on model meshes")
	if visual != null:
		_check(
			is_equal_approx(visual.rotation.y, PI),
			"wave ship: model bow aligned with travel direction"
		)
	_check(
		ship.float_offset >= 0.7,
		"wave ship: raised waterline keeps stern above water"
	)
	_check(
		WaveShip.PITCH_FACTOR <= 0.15 and WaveShip.MAX_TILT <= 0.07,
		"wave ship: gentle tilt clamp"
	)
	_check(bool(ship.get("_authored_model")), "wave ship: tilt compensated for authored yaw")
	# Visuals koennen ausgeblendet werden, ohne die Wellenquelle zu stoppen.
	var waves: Node = root.get_node_or_null("/root/WaveManager")
	var before: int = int(waves.call("get_active_impulse_count")) if waves != null else 0
	ship.set_visual_visible(false)
	if visual != null:
		_check(not visual.visible, "wave ship: visuals hide independently")
	ship.start_pass(0.0, Vector3(-70.0, 0.0, -62.0), Vector3(42.0, 0.0, -62.0), Vector2(0.0, 1.0))
	ship.trigger_cross_wave()
	var after: int = int(waves.call("get_active_impulse_count")) if waves != null else 0
	_check(after > before, "wave ship: wave injection continues while hidden")
	var finished: Array[int] = [0]
	ship.pass_finished.connect(func() -> void: finished[0] += 1)
	ship.set_simulation_time(30.0)
	_check(finished[0] == 1 and not ship.is_active(), "wave ship: pass lifecycle preserved")
	if visual != null:
		_check(
			absf(visual.rotation.x) <= WaveShip.MAX_TILT + 0.001
			and absf(visual.rotation.z) <= WaveShip.MAX_TILT + 0.001,
			"wave ship: wave attitude stays within tilt clamp"
		)
	ship.queue_free()
	await process_frame


func _test_ui() -> void:
	for path: String in [
		"res://src/ui/main_menu.gd",
		"res://src/ui/pause_menu.gd",
		"res://src/ui/match_results.gd",
		"res://src/ui/match_hud.gd",
		"res://src/ui/options_screen.gd",
		"res://src/ui/training_overlay.gd",
		"res://src/ui/goal_celebration.gd",
		"res://src/ui/watercraft_select.gd",
	]:
		var script: GDScript = load(path) as GDScript
		var node: Node = script.new()
		root.add_child(node)
		_check(node != null, "ui: " + path.get_file())


func _test_files() -> void:
	_check(FileAccess.file_exists("res://export_presets.cfg"), "build: export presets")
	_check(FileAccess.file_exists("res://src/game/main.tscn"), "build: production scene")
	var presets: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_check(not presets.contains("assets/audio/voices/*.mp3"), "build: startup voice not export-excluded")
	_check(
		FileAccess.file_exists(
			"res://assets/audio/voices/wave-race-64-announcer-16000hz-01-wave-race.mp3"
		),
		"build: startup voice asset present"
	)
	_check(
		FileAccess.file_exists(
			"res://assets/audio/voices/wave-race-64-instructor-05-select-your-watercraft-please.mp3"
		),
		"build: watercraft select voice asset present"
	)
	_check(
		FileAccess.file_exists("res://assets/models/Environment/Container_Ship.glb"),
		"build: container ship asset present"
	)
	_check(
		not presets.contains("assets/models/Environment/"),
		"build: environment models not export-excluded"
	)
	for rider: String in ["DolphinRider", "JetSkiRider", "SharkRider"]:
		_check(
			FileAccess.file_exists("res://assets/models/Riders/%s.glb" % rider),
			"build: %s model asset present" % rider
		)
