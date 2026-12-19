class_name MatchHUD
extends CanvasLayer
## Sporty Wave League match HUD.
##
## A television-style scoreboard at the top (team-coloured wings around the
## score, timer plate above) and a circular boost gauge at the bottom right.
## Everything is drawn procedurally with polygons and arcs so the scene file
## stays minimal and the HUD keeps a crisp arcade silhouette at any size.

## Blueprint-Stil (D03): alle Farben kommen aus WlPalette, alle Fonts aus WlType.
const TEAM_BLUE: Color = WlPalette.TEAM_A
const TEAM_CYAN: Color = WlPalette.CYAN_SOFT
const TEAM_ORANGE: Color = WlPalette.TEAM_B
const TEAM_RED: Color = WlPalette.ORANGE
const PANEL_NAVY: Color = WlPalette.NAVY_PANEL_SOLID
const WHITE: Color = WlPalette.TEXT
const SHADOW: Color = WlPalette.SHADOW

const SCOREBOARD_WIDTH: float = 520.0
const SCOREBOARD_HEIGHT: float = 104.0
const GAUGE_SIZE: float = 134.0

var _match: MatchManager
var _jet_ski: JetSki
var _ball: Node3D
var _camera: Camera3D
var _scoreboard: Scoreboard
var _gauge: BoostGauge
var _ball_pointer: BallPointer
var _radar: HudRadar
var _markers: HudTeamMarkers
var _arena: Node3D
var _environment: Node
var _participants: Array[JetSki] = []
var _weather_icon: WlIcon
var _rules_label: Label
var _last_weather_key: int = -999
var _last_rules_key: int = -999


func _ready() -> void:
	_build_ui()


func setup(
	match_manager: MatchManager,
	jet_ski: JetSki,
	ball: Node3D = null,
	camera: Camera3D = null,
	participants: Array[JetSki] = [],
	arena: Node3D = null,
	environment: Node = null,
	local_player: JetSki = null
) -> void:
	_match = match_manager
	_jet_ski = jet_ski
	_ball = ball
	_camera = camera
	_arena = arena
	_participants = participants
	if environment != null:
		_environment = environment
	if _radar != null:
		_radar.setup(_participants, _ball, _arena)
	if _markers != null:
		_markers.setup(_camera, _participants, local_player)
	_refresh()


## Environment wird im Sandbox erst nach dem HUD erzeugt.
func set_environment(environment: Node) -> void:
	_environment = environment


## Schaltet nur die Felduebersicht, alle anderen HUD-Elemente bleiben sichtbar.
func set_radar_visible(enabled: bool) -> void:
	if _radar == null:
		return
	_radar.visible = enabled
	if enabled:
		_radar.update_positions()


func _process(_delta: float) -> void:
	# Im Splitscreen ist das HUD ausgeblendet: Radar, Marker und Ball-Pointer
	# brauchen dann keine Unprojection pro Frame.
	if not visible:
		return
	_refresh()


func _build_ui() -> void:
	var root: Control = Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	_ball_pointer = BallPointer.new()
	_ball_pointer.name = "BallPointer"
	_ball_pointer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ball_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_ball_pointer)

	_scoreboard = Scoreboard.new()
	_scoreboard.name = "Scoreboard"
	_scoreboard.anchor_left = 0.5
	_scoreboard.anchor_right = 0.5
	_scoreboard.offset_left = -SCOREBOARD_WIDTH * 0.5
	_scoreboard.offset_right = SCOREBOARD_WIDTH * 0.5
	_scoreboard.offset_top = 10.0
	_scoreboard.offset_bottom = 10.0 + SCOREBOARD_HEIGHT
	root.add_child(_scoreboard)

	_rules_label = Label.new()
	_rules_label.name = "RulesCaption"
	_rules_label.anchor_left = 0.5
	_rules_label.anchor_right = 0.5
	_rules_label.offset_left = -SCOREBOARD_WIDTH * 0.5
	_rules_label.offset_right = SCOREBOARD_WIDTH * 0.5
	_rules_label.offset_top = 116.0
	_rules_label.offset_bottom = 138.0
	_rules_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules_label.add_theme_font_override("font", WlType.font_mono())
	_rules_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_rules_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	_rules_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_rules_label)

	_gauge = BoostGauge.new()
	_gauge.name = "BoostGauge"
	_gauge.anchor_left = 1.0
	_gauge.anchor_top = 1.0
	_gauge.anchor_right = 1.0
	_gauge.anchor_bottom = 1.0
	_gauge.offset_left = -GAUGE_SIZE - 22.0
	_gauge.offset_top = -GAUGE_SIZE - 22.0
	_gauge.offset_right = -22.0
	_gauge.offset_bottom = -22.0
	root.add_child(_gauge)

	_radar = HudRadar.new()
	_radar.name = "Radar"
	_radar.anchor_left = 0.0
	_radar.anchor_top = 1.0
	_radar.anchor_right = 0.0
	_radar.anchor_bottom = 1.0
	_radar.offset_left = 20.0
	_radar.offset_top = -_radar.custom_minimum_size.y - 20.0
	_radar.offset_right = 20.0 + _radar.custom_minimum_size.x
	_radar.offset_bottom = -20.0
	root.add_child(_radar)

	_weather_icon = WlIcon.new()
	_weather_icon.name = "WeatherIcon"
	_weather_icon.icon = WlIcons.Icon.SUN
	_weather_icon.side = 26.0
	_weather_icon.anchor_left = 0.0
	_weather_icon.anchor_top = 1.0
	_weather_icon.offset_left = 22.0
	_weather_icon.offset_top = -_radar.custom_minimum_size.y - 52.0
	_weather_icon.offset_right = 48.0
	_weather_icon.offset_bottom = -_radar.custom_minimum_size.y - 26.0
	root.add_child(_weather_icon)

	_markers = HudTeamMarkers.new()
	_markers.name = "TeamMarkers"
	_markers.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_markers)


func refresh_localization() -> void:
	if not is_node_ready():
		return
	if _scoreboard != null:
		_scoreboard.refresh_texts()
	if _gauge != null:
		_gauge.refresh_texts()
	_last_rules_key = -999
	_last_weather_key = -999
	_update_rules_caption()
	_update_weather_icon()


func _refresh() -> void:
	if _match == null or _scoreboard == null:
		return

	_scoreboard.set_values(
		_match.get_score_a(),
		_match.get_score_b(),
		_get_phase_text(),
		_match.get_phase() == MatchManager.Phase.OVERTIME
	)

	if _jet_ski != null:
		var boost: float = _jet_ski.get_boost_percent()
		_gauge.set_boost(boost, _get_boost_color(boost))
	else:
		_gauge.set_boost(0.0, TEAM_CYAN)

	if _ball_pointer != null:
		_ball_pointer.update_pointer(_ball, _camera)
	if _radar != null:
		_radar.update_positions()
	if _markers != null:
		_markers.update_markers()
	_update_weather_icon()
	_update_rules_caption()


func _update_rules_caption() -> void:
	if _rules_label == null or _match == null:
		return
	var limit: int = _match.get_goal_limit()
	var mercy: int = _match.get_mercy_goal_diff()
	var key: int = limit * 100 + mercy
	if key == _last_rules_key:
		return
	_last_rules_key = key
	var parts: Array[String] = []
	if limit > 0:
		parts.append(WlI18n.t("hud.rules.first_to") % limit)
	if mercy > 0:
		parts.append(WlI18n.t("hud.rules.mercy") % mercy)
	_rules_label.text = "  ·  ".join(parts)


func _update_weather_icon() -> void:
	if _environment == null or _weather_icon == null:
		return
	var time_of_day: int = int(_environment.call("get_time_of_day"))
	var weather: int = int(_environment.call("get_weather"))
	var key: int = time_of_day * 10 + weather
	if key == _last_weather_key:
		return
	_last_weather_key = key
	var icon: int = WlIcons.Icon.SUN
	var tint: Color = WlPalette.CYAN
	if weather == EnvironmentManager.Weather.STORM:
		icon = WlIcons.Icon.STORM
		tint = WlPalette.ORANGE
	elif weather == EnvironmentManager.Weather.RAIN:
		icon = WlIcons.Icon.RAIN
	elif time_of_day == EnvironmentManager.TimeOfDay.SUNSET_EVENING:
		icon = WlIcons.Icon.MOON
		tint = WlPalette.ORANGE_SOFT
	_weather_icon.icon = icon
	_weather_icon.tint = tint


func _get_phase_text() -> String:
	match _match.get_phase():
		MatchManager.Phase.COUNTDOWN:
			var seconds: int = maxi(ceili(_match.get_phase_time_left()), 0)
			return WlI18n.t("hud.phase.kickoff") % seconds
		MatchManager.Phase.PLAYING:
			if _match.is_unlimited():
				return WlI18n.t("hud.phase.unlimited")
			return _format_time(_match.get_time_remaining(), true)
		MatchManager.Phase.GOAL_SCORED:
			return WlI18n.t("hud.phase.goal")
		MatchManager.Phase.OVERTIME:
			return WlI18n.t("hud.phase.overtime") % _format_time(_match.get_overtime_elapsed(), false)
		MatchManager.Phase.ENDED:
			return _get_end_text()
	return _format_time(_match.get_time_remaining(), true)


func _get_end_text() -> String:
	match _match.get_winner():
		MatchManager.TEAM_A:
			return WlI18n.t("hud.end.blue")
		MatchManager.TEAM_B:
			return WlI18n.t("hud.end.orange")
	return WlI18n.t("hud.end.draw")


func _get_boost_color(boost: float) -> Color:
	if boost < 33.0:
		return WlPalette.DANGER
	if boost < 66.0:
		return WlPalette.YELLOW
	return WlPalette.CYAN


func _format_time(seconds: float, round_up: bool) -> String:
	var total: int = maxi(int(ceil(seconds)) if round_up else int(floor(seconds)), 0)
	return "%d:%02d" % [total / 60, total % 60]


## Broadcast-style scoreboard: two angled team wings around a navy score plate,
## with the match clock in a plate above.
class Scoreboard extends Control:
	var score_a: int = 0
	var score_b: int = 0
	var timer_text: String = "0:00"
	var overtime: bool = false

	var _time_label: Label
	var _score_label: Label
	var _name_a_label: Label
	var _name_b_label: Label
	var _last_timer: String = ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false

		_time_label = _make_label(24, HORIZONTAL_ALIGNMENT_CENTER)
		_time_label.position = Vector2(183.0, 1.0)
		_time_label.size = Vector2(154.0, 40.0)
		add_child(_time_label)

		_name_a_label = _make_label(23, HORIZONTAL_ALIGNMENT_RIGHT)
		_name_a_label.position = Vector2(86.0, 47.0)
		_name_a_label.size = Vector2(120.0, 46.0)
		add_child(_name_a_label)

		_name_b_label = _make_label(23, HORIZONTAL_ALIGNMENT_LEFT)
		_name_b_label.position = Vector2(314.0, 47.0)
		_name_b_label.size = Vector2(120.0, 46.0)
		add_child(_name_b_label)

		_score_label = _make_label(36, HORIZONTAL_ALIGNMENT_CENTER)
		_score_label.position = Vector2(196.0, 43.0)
		_score_label.size = Vector2(128.0, 52.0)
		add_child(_score_label)

		_name_a_label.text = WlI18n.t("hud.team_a")
		_name_b_label.text = WlI18n.t("hud.team_b")

	func refresh_texts() -> void:
		if _name_a_label != null:
			_name_a_label.text = WlI18n.t("hud.team_a")
		if _name_b_label != null:
			_name_b_label.text = WlI18n.t("hud.team_b")
		_last_timer = ""
		queue_redraw()

	func set_values(a: int, b: int, timer: String, is_overtime: bool) -> void:
		var changed: bool = a != score_a or b != score_b or timer != _last_timer
		score_a = a
		score_b = b
		overtime = is_overtime
		_last_timer = timer
		if not changed:
			return
		if _score_label != null:
			_score_label.text = "%d - %d" % [score_a, score_b]
			_time_label.text = timer
			queue_redraw()

	func _draw() -> void:
		var left_wing: PackedVector2Array = PackedVector2Array([
			Vector2(18.0, 42.0), Vector2(215.0, 42.0),
			Vector2(195.0, 96.0), Vector2(18.0, 96.0),
		])
		var right_wing: PackedVector2Array = PackedVector2Array([
			Vector2(502.0, 42.0), Vector2(305.0, 42.0),
			Vector2(325.0, 96.0), Vector2(502.0, 96.0),
		])
		var center_plate: PackedVector2Array = PackedVector2Array([
			Vector2(215.0, 42.0), Vector2(305.0, 42.0),
			Vector2(325.0, 96.0), Vector2(195.0, 96.0),
		])
		var timer_plate: PackedVector2Array = PackedVector2Array([
			Vector2(183.0, 0.0), Vector2(337.0, 0.0),
			Vector2(321.0, 42.0), Vector2(199.0, 42.0),
		])

		# Harte Blueprint-Flächen, Glow-Kante und Innenlinie statt Glossy-Look.
		_draw_polygon(left_wing, MatchHUD.SHADOW, 3.0)
		_draw_polygon(right_wing, MatchHUD.SHADOW, 3.0)
		_draw_polygon(center_plate, MatchHUD.SHADOW, 3.0)
		_draw_polygon(timer_plate, MatchHUD.SHADOW, 3.0)

		_draw_polygon(left_wing, WlPalette.alpha(MatchHUD.TEAM_BLUE, 0.78), 0.0)
		_draw_polygon(right_wing, WlPalette.alpha(MatchHUD.TEAM_ORANGE, 0.78), 0.0)
		_draw_polygon(center_plate, MatchHUD.PANEL_NAVY, 0.0)
		_draw_polygon(timer_plate, MatchHUD.PANEL_NAVY, 0.0)

		_draw_glow_outline(left_wing, MatchHUD.TEAM_CYAN)
		_draw_glow_outline(right_wing, MatchHUD.TEAM_ORANGE)
		_draw_glow_outline(center_plate, WlPalette.CYAN_DIM)
		_draw_glow_outline(timer_plate, WlPalette.CYAN)

		draw_line(Vector2(24.0, 46.0), Vector2(210.0, 46.0), WlPalette.alpha(WlPalette.TEXT, 0.28), 1.0)
		draw_line(Vector2(310.0, 46.0), Vector2(496.0, 46.0), WlPalette.alpha(WlPalette.TEXT, 0.28), 1.0)
		draw_line(Vector2(200.0, 93.0), Vector2(320.0, 93.0), WlPalette.CYAN_DIM, 1.0)

		if overtime:
			var pulse: float = 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.006)
			_draw_outline(timer_plate, WlPalette.alpha(WlPalette.YELLOW, pulse), 3.0)

	func _draw_polygon(points: PackedVector2Array, color: Color, offset_y: float) -> void:
		var shifted: PackedVector2Array = PackedVector2Array()
		shifted.resize(points.size())
		for index: int in range(points.size()):
			shifted[index] = points[index] + Vector2(0.0, offset_y)
		draw_colored_polygon(shifted, color)

	func _draw_outline(points: PackedVector2Array, color: Color, width: float) -> void:
		var closed: PackedVector2Array = PackedVector2Array(points)
		closed.push_back(points[0])
		draw_polyline(closed, color, width, true)

	func _draw_glow_outline(points: PackedVector2Array, color: Color) -> void:
		var closed: PackedVector2Array = PackedVector2Array(points)
		closed.push_back(points[0])
		draw_polyline(closed, WlPalette.alpha(color, 0.18), 5.0, true)
		draw_polyline(closed, color, 1.5, true)

	func _make_label(font_size: int, alignment: HorizontalAlignment) -> Label:
		var label: Label = Label.new()
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment = alignment
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", MatchHUD.WHITE)
		label.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
		label.add_theme_constant_override("outline_size", 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return label


## Circular boost gauge in the bottom-right corner.
class BoostGauge extends Control:
	var boost: float = 0.0
	var display_color: Color = WlPalette.CYAN

	var _value_label: Label
	var _caption_label: Label

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		_caption_label = Label.new()
		_caption_label.text = WlI18n.t("hud.boost_caption")
		_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_caption_label.add_theme_font_override("font", WlType.font_mono())
		_caption_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		_caption_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
		_caption_label.add_theme_constant_override("outline_size", 5)
		_caption_label.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
		_caption_label.position = Vector2(0.0, 62.0)
		_caption_label.size = Vector2(MatchHUD.GAUGE_SIZE, 18.0)
		add_child(_caption_label)

		_value_label = Label.new()
		_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_value_label.add_theme_font_override("font", WlType.font_mono())
		_value_label.add_theme_font_size_override("font_size", 27)
		_value_label.add_theme_constant_override("outline_size", 7)
		_value_label.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
		_value_label.position = Vector2(0.0, 78.0)
		_value_label.size = Vector2(MatchHUD.GAUGE_SIZE, 34.0)
		add_child(_value_label)

	func refresh_texts() -> void:
		if _caption_label != null:
			_caption_label.text = WlI18n.t("hud.boost_caption")

	func set_boost(value: float, color: Color) -> void:
		var shown: int = int(roundf(value))
		if shown == int(roundf(boost)) and color == display_color:
			return
		boost = value
		display_color = color
		if _value_label != null:
			_value_label.text = "%d%%" % shown
			_value_label.add_theme_color_override("font_color", color)
		queue_redraw()

	func _draw() -> void:
		var center: Vector2 = Vector2(MatchHUD.GAUGE_SIZE * 0.5, MatchHUD.GAUGE_SIZE * 0.5)
		var radius: float = MatchHUD.GAUGE_SIZE * 0.5 - 9.0

		draw_circle(center + Vector2(0.0, 2.0), radius + 9.0, WlPalette.alpha(WlPalette.NAVY_DEEP, 0.45))
		draw_circle(center, radius + 9.0, WlPalette.alpha(WlPalette.NAVY_PANEL, 0.92))
		draw_arc(center, radius + 9.0, 0.0, TAU, 48, WlPalette.alpha(WlPalette.CYAN, 0.22), 2.0, true)
		draw_arc(center, radius, 0.0, TAU, 48, WlPalette.alpha(WlPalette.CYAN, 0.18), 9.0, true)

		var fraction: float = clampf(boost / 100.0, 0.0, 1.0)
		if fraction > 0.001:
			var start: float = -PI * 0.5
			draw_arc(
				center,
				radius,
				start,
				start + TAU * fraction,
				48,
				display_color,
				9.0,
				true
			)
			# A soft inner glow sells the charged tank.
			draw_arc(
				center,
				radius - 5.0,
				start,
				start + TAU * fraction,
				48,
				WlPalette.alpha(display_color, 0.25),
				4.0,
				true
			)


## Screen-edge arrow that points at the ball while the fixed chase camera is
## active and the ball has left the visible area. In ball cam the ball is always
## centred, so the pointer stays hidden.
class BallPointer extends Control:
	var _active: bool = false
	var _anchor: Vector2 = Vector2.ZERO
	var _heading: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func update_pointer(ball: Node3D, camera: Camera3D) -> void:
		if ball == null or camera == null:
			_disable()
			return
		var ball_cam: bool = (
			camera.has_method("is_ball_cam_active")
			and bool(camera.call("is_ball_cam_active"))
		)
		if ball_cam:
			_disable()
			return

		var view_size: Vector2 = size
		if view_size.x < 10.0 or view_size.y < 10.0:
			view_size = get_viewport_rect().size
		if view_size.x < 10.0 or view_size.y < 10.0:
			_disable()
			return

		var margin: float = minf(78.0, minf(view_size.x, view_size.y) * 0.17)
		var ball_position: Vector3 = ball.global_position
		if camera.is_position_in_frustum(ball_position):
			var projected: Vector2 = camera.unproject_position(ball_position)
			var inside: bool = (
				projected.x > margin
				and projected.x < view_size.x - margin
				and projected.y > margin
				and projected.y < view_size.y - margin
			)
			if inside:
				_disable()
				return

		# Direction in camera space, so an off-screen ball behind the camera still
		# produces an arrow on the correct side of the screen.
		var local: Vector3 = camera.global_transform.affine_inverse() * ball_position
		var direction: Vector2 = Vector2(local.x, -local.y)
		if local.z > 0.0:
			direction = -direction
		if direction.length_squared() < 0.0001:
			direction = Vector2(0.0, -1.0)
		direction = direction.normalized()

		var half: Vector2 = view_size * 0.5 - Vector2(margin, margin)
		var travel: float = 100000.0
		if absf(direction.x) > 0.0001:
			travel = minf(travel, half.x / absf(direction.x))
		if absf(direction.y) > 0.0001:
			travel = minf(travel, half.y / absf(direction.y))

		_anchor = view_size * 0.5 + direction * maxf(travel, 0.0)
		# Never park the arrow behind the scoreboard at the top of the screen.
		if _anchor.y < 142.0 and absf(_anchor.x - view_size.x * 0.5) < 300.0:
			_anchor.y = 142.0
		_heading = direction.angle()
		_active = true
		queue_redraw()

	func _disable() -> void:
		if not _active:
			return
		_active = false
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		draw_set_transform(_anchor, _heading, Vector2.ONE)
		draw_circle(Vector2.ZERO, 22.0, WlPalette.alpha(WlPalette.NAVY_DEEP, 0.38))
		var arrow: PackedVector2Array = PackedVector2Array([
			Vector2(24.0, 0.0),
			Vector2(-13.0, -15.0),
			Vector2(-6.0, 0.0),
			Vector2(-13.0, 15.0),
		])
		draw_colored_polygon(arrow, WlPalette.alpha(WlPalette.CYAN_SOFT, 0.96))
		var outline: PackedVector2Array = PackedVector2Array([
			Vector2(24.0, 0.0),
			Vector2(-13.0, -15.0),
			Vector2(-6.0, 0.0),
			Vector2(-13.0, 15.0),
			Vector2(24.0, 0.0),
		])
		draw_polyline(outline, WlPalette.alpha(WlPalette.CYAN, 0.18), 7.0, true)
		draw_polyline(outline, WlPalette.NAVY_DEEP, 2.0, true)
