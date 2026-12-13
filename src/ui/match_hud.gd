class_name MatchHUD
extends CanvasLayer
## Sporty Wave League match HUD.
##
## A television-style scoreboard at the top (team-coloured wings around the
## score, timer plate above) and a circular boost gauge at the bottom right.
## Everything is drawn procedurally with polygons and arcs so the scene file
## stays minimal and the HUD keeps a crisp arcade silhouette at any size.

const TEAM_BLUE: Color = Color(0.10, 0.55, 1.0)
const TEAM_CYAN: Color = Color(0.35, 0.95, 1.0)
const TEAM_ORANGE: Color = Color(1.0, 0.40, 0.08)
const TEAM_RED: Color = Color(1.0, 0.22, 0.16)
const PANEL_NAVY: Color = Color(0.045, 0.075, 0.135)
const WHITE: Color = Color(0.98, 0.99, 1.0)
const SHADOW: Color = Color(0.01, 0.02, 0.04, 0.45)

const SCOREBOARD_WIDTH: float = 520.0
const SCOREBOARD_HEIGHT: float = 104.0
const GAUGE_SIZE: float = 134.0

var _match: MatchManager
var _jet_ski: JetSki
var _scoreboard: Scoreboard
var _gauge: BoostGauge


func _ready() -> void:
	_build_ui()


func setup(match_manager: MatchManager, jet_ski: JetSki) -> void:
	_match = match_manager
	_jet_ski = jet_ski
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


func _build_ui() -> void:
	var root: Control = Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_scoreboard = Scoreboard.new()
	_scoreboard.name = "Scoreboard"
	_scoreboard.anchor_left = 0.5
	_scoreboard.anchor_right = 0.5
	_scoreboard.offset_left = -SCOREBOARD_WIDTH * 0.5
	_scoreboard.offset_right = SCOREBOARD_WIDTH * 0.5
	_scoreboard.offset_top = 10.0
	_scoreboard.offset_bottom = 10.0 + SCOREBOARD_HEIGHT
	root.add_child(_scoreboard)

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


func _get_phase_text() -> String:
	match _match.get_phase():
		MatchManager.Phase.COUNTDOWN:
			var seconds: int = maxi(ceili(_match.get_phase_time_left()), 0)
			return "KICKOFF  %d" % seconds
		MatchManager.Phase.PLAYING:
			return _format_time(_match.get_time_remaining(), true)
		MatchManager.Phase.GOAL_SCORED:
			return "GOAL!"
		MatchManager.Phase.OVERTIME:
			return "OVERTIME  %s" % _format_time(_match.get_overtime_elapsed(), false)
		MatchManager.Phase.ENDED:
			return _get_end_text()
	return _format_time(_match.get_time_remaining(), true)


func _get_end_text() -> String:
	match _match.get_winner():
		MatchManager.TEAM_A:
			return "BLUE WINS"
		MatchManager.TEAM_B:
			return "ORANGE WINS"
	return "MATCH ENDED"


func _get_boost_color(boost: float) -> Color:
	if boost < 33.0:
		return Color(1.0, 0.36, 0.30)
	if boost < 66.0:
		return Color(1.0, 0.85, 0.30)
	return Color(0.35, 0.95, 1.0)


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

		_name_a_label.text = "BLU"
		_name_b_label.text = "ORG"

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

		# Drop shadows keep the plate readable against bright sky and water.
		_draw_polygon(left_wing, MatchHUD.SHADOW, 3.0)
		_draw_polygon(right_wing, MatchHUD.SHADOW, 3.0)
		_draw_polygon(center_plate, MatchHUD.SHADOW, 3.0)
		_draw_polygon(timer_plate, MatchHUD.SHADOW, 3.0)

		_draw_polygon(left_wing, MatchHUD.TEAM_BLUE, 0.0)
		_draw_polygon(right_wing, MatchHUD.TEAM_ORANGE, 0.0)
		_draw_polygon(center_plate, MatchHUD.PANEL_NAVY, 0.0)
		_draw_polygon(timer_plate, MatchHUD.PANEL_NAVY, 0.0)

		# Bright rims: cyan for blue, red for orange, white for the clock.
		_draw_outline(left_wing, MatchHUD.TEAM_CYAN, 2.5)
		_draw_outline(right_wing, MatchHUD.TEAM_RED, 2.5)
		_draw_outline(timer_plate, MatchHUD.WHITE, 2.0)

		# Top-edge highlights give the wings their glossy sports look.
		draw_line(Vector2(24.0, 44.0), Vector2(210.0, 44.0), Color(1.0, 1.0, 1.0, 0.20), 4.0)
		draw_line(Vector2(310.0, 44.0), Vector2(496.0, 44.0), Color(1.0, 1.0, 1.0, 0.22), 4.0)
		draw_line(Vector2(200.0, 94.0), Vector2(320.0, 94.0), Color(0.35, 0.95, 1.0, 0.35), 3.0)

		if overtime:
			var pulse: float = 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.006)
			_draw_outline(timer_plate, Color(1.0, 0.82, 0.25, pulse), 3.0)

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

	func _make_label(font_size: int, alignment: HorizontalAlignment) -> Label:
		var label: Label = Label.new()
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment = alignment
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", MatchHUD.WHITE)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
		label.add_theme_constant_override("outline_size", 8)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return label


## Circular boost gauge in the bottom-right corner.
class BoostGauge extends Control:
	var boost: float = 0.0
	var display_color: Color = Color(0.35, 0.95, 1.0)

	var _value_label: Label
	var _caption_label: Label

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		_caption_label = Label.new()
		_caption_label.text = "BOOST"
		_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_caption_label.add_theme_font_size_override("font_size", 13)
		_caption_label.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
		_caption_label.add_theme_constant_override("outline_size", 5)
		_caption_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.9))
		_caption_label.position = Vector2(0.0, 62.0)
		_caption_label.size = Vector2(MatchHUD.GAUGE_SIZE, 18.0)
		add_child(_caption_label)

		_value_label = Label.new()
		_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_value_label.add_theme_font_size_override("font_size", 27)
		_value_label.add_theme_constant_override("outline_size", 7)
		_value_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
		_value_label.position = Vector2(0.0, 78.0)
		_value_label.size = Vector2(MatchHUD.GAUGE_SIZE, 34.0)
		add_child(_value_label)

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

		draw_circle(center + Vector2(0.0, 2.0), radius + 9.0, Color(0.01, 0.02, 0.04, 0.35))
		draw_circle(center, radius + 9.0, Color(MatchHUD.PANEL_NAVY.r, MatchHUD.PANEL_NAVY.g, MatchHUD.PANEL_NAVY.b, 0.92))
		draw_arc(center, radius + 9.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.22), 2.0, true)
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.16, 0.22, 0.31), 9.0, true)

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
				Color(display_color.r, display_color.g, display_color.b, 0.25),
				4.0,
				true
			)
