class_name SplitScreen
extends Control
## Local split-screen layout for 2-4 players.
##
## Every player gets a SubViewport sharing the main 3D world but owning its own
## MatchCamera (and therefore its own ball-cam state). 2 players are split
## left/right, 3-4 use a 2x2 grid. Each view shows a minimal boost gauge instead
## of the full match HUD. The MatchManager, AudioManager and pause menu stay
## global and are untouched by this overlay.

const MATCH_CAMERA_SCRIPT: GDScript = preload("res://src/camera/match_camera.gd")

const GAUGE_WIDTH: float = 140.0
const GAUGE_HEIGHT: float = 10.0
const GAUGE_MARGIN: Vector2 = Vector2(12.0, 12.0)

var _skis: Array[JetSki] = []
var _ball: Node3D = null
var _player_count: int = 2
var _cameras: Array[MatchCamera] = []
var _boost_bars: Array[WlBar] = []
var _grid: GridContainer


func _ready() -> void:
	# Bewusst keine Full-Rect-Anchors: ein Control unter CanvasLayer/Node3D
	# bekommt in Godot keine automatische Viewport-Groesse und bleibt 0x0
	# (die SubViewports rendern dann nur 2x2 Pixel). Stattdessen setzen wir
	# size in _fit_to_viewport() selbst.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	if not get_viewport().size_changed.is_connected(_fit_to_viewport):
		get_viewport().size_changed.connect(_fit_to_viewport)
	_fit_to_viewport()


## Haelt das Overlay (und das Grid) exakt auf Viewport-Groesse.
func _fit_to_viewport() -> void:
	var target: Vector2 = get_viewport_rect().size
	if size != target:
		size = target
	if _grid != null and _grid.size != target:
		_grid.size = target


func setup(skis: Array[JetSki], ball: Node3D, player_count: int) -> void:
	_skis = skis
	_ball = ball
	_player_count = clampi(player_count, 2, 4)
	_build_layout()


func set_simulation_time(clock: float) -> void:
	for camera: MatchCamera in _cameras:
		if is_instance_valid(camera):
			camera.set_simulation_time(clock)


## Kamera-Optionen (FOV, Stiffness, Deadzone, Ball-Cam-Default) auf alle
## View-Kameras anwenden — nicht nur auf die Hauptkamera.
func apply_settings(settings: MatchSettings) -> void:
	for camera: MatchCamera in _cameras:
		if not is_instance_valid(camera):
			continue
		camera.base_fov = settings.camera_fov
		camera.camera_stiffness = settings.camera_stiffness
		camera.max_look_yaw = 1.75 * settings.look_sensitivity
		camera.look_deadzone = settings.look_deadzone
		camera.set_ball_cam_enabled(settings.ball_cam_default)


func activate() -> void:
	visible = true
	_set_update_mode(SubViewport.UPDATE_ALWAYS)
	for camera: MatchCamera in _cameras:
		if is_instance_valid(camera):
			camera.make_current()
			camera.snap_to_target()


func deactivate() -> void:
	visible = false
	# UPDATE_ALWAYS wuerde sonst weiterhin die komplette Welt pro View rendern,
	# auch wenn das Control unsichtbar ist (z. B. unter dem Hauptmenue).
	_set_update_mode(SubViewport.UPDATE_DISABLED)


func _set_update_mode(mode: int) -> void:
	if _grid == null:
		return
	for container: Node in _grid.get_children():
		var viewport: SubViewport = container.get_node_or_null("World") as SubViewport
		if is_instance_valid(viewport):
			viewport.render_target_update_mode = mode


func is_active() -> bool:
	return visible


func _build_layout() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.free()
	_cameras.clear()
	_boost_bars.clear()

	_grid = GridContainer.new()
	_grid.name = "ViewGrid"
	_grid.columns = 2
	_grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grid)

	var player_count: int = _player_count
	var slot_count: int = 2 if player_count == 2 else 4
	for index: int in range(slot_count):
		var container: SubViewportContainer = SubViewportContainer.new()
		container.name = "View%d" % (index + 1)
		container.stretch = true
		container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(container)
		if index >= player_count:
			continue
		container.add_child(_build_view(index))
	_fit_to_viewport()


func _build_view(index: int) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.name = "World"
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# All views render the same world but keep independent cameras / ball-cam.
	viewport.world_3d = get_viewport().world_3d

	var camera: MatchCamera = MATCH_CAMERA_SCRIPT.new() as MatchCamera
	camera.name = "ViewCamera"
	viewport.add_child(camera)
	# Jeder View hoert nur auf "seinen" Gamepad-Kanal.
	camera.input_device = index
	camera.use_input = true
	camera.set_targets(_skis[index], _ball)
	_cameras.append(camera)

	viewport.add_child(_build_gauge(index))
	return viewport


func _build_gauge(index: int) -> CanvasLayer:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "PlayerGauge"
	var label: Label = Label.new()
	label.text = "P%d  BOOST" % (index + 1)
	label.position = GAUGE_MARGIN
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	label.add_theme_color_override("font_color", WlPalette.TEXT)
	label.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
	label.add_theme_constant_override("outline_size", 4)
	layer.add_child(label)

	var bar: WlBar = WlBar.new()
	bar.name = "BoostBar"
	bar.position = GAUGE_MARGIN + Vector2(0.0, 22.0)
	bar.size = Vector2(GAUGE_WIDTH, GAUGE_HEIGHT)
	bar.accent = _player_color(index)
	bar.value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bar)
	_boost_bars.append(bar)
	return layer


func _player_color(index: int) -> Color:
	match index:
		0: return WlPalette.TEAM_A
		1: return WlPalette.TEAM_B
		2: return WlPalette.CYAN_SOFT
		_: return WlPalette.ORANGE_SOFT


func _process(_delta: float) -> void:
	if not visible:
		return
	_fit_to_viewport()
	for index: int in range(_boost_bars.size()):
		if index >= _skis.size() or _skis[index] == null:
			continue
		if not is_instance_valid(_skis[index]):
			continue
		var percent: float = float(_skis[index].call("get_boost_percent"))
		var bar: WlBar = _boost_bars[index]
		bar.value = clampf(percent / 100.0, 0.0, 1.0)
