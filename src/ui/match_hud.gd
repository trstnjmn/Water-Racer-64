class_name MatchHUD
extends CanvasLayer
## Minimal Wave League match HUD.
##
## Shows the score and remaining time at the top of the screen, plus the current
## jet-ski boost level at the bottom right. All nodes are built procedurally so
## the scene file stays minimal.

const BLUE: Color = Color(0.30, 0.55, 1.0)
const ORANGE: Color = Color(1.0, 0.55, 0.20)
const WHITE: Color = Color(0.96, 0.98, 1.0)
const OUTLINE: Color = Color(0.02, 0.04, 0.07, 0.92)

var _match: MatchManager
var _jet_ski: JetSki
var _score_a_label: Label
var _score_label: Label
var _score_b_label: Label
var _time_label: Label
var _boost_label: Label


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

	var score_row: HBoxContainer = HBoxContainer.new()
	score_row.name = "ScoreRow"
	score_row.anchor_left = 0.5
	score_row.anchor_right = 0.5
	score_row.offset_left = -300.0
	score_row.offset_right = 300.0
	score_row.offset_top = 12.0
	score_row.offset_bottom = 52.0
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 18)
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(score_row)

	_score_a_label = _make_label("BLUE", 26, BLUE)
	score_row.add_child(_score_a_label)
	_score_label = _make_label("0 : 0", 30, WHITE)
	score_row.add_child(_score_label)
	_score_b_label = _make_label("ORANGE", 26, ORANGE)
	score_row.add_child(_score_b_label)

	_time_label = _make_label("3:00", 30, WHITE)
	_time_label.name = "TimeLabel"
	_time_label.anchor_left = 0.5
	_time_label.anchor_right = 0.5
	_time_label.offset_left = -220.0
	_time_label.offset_right = 220.0
	_time_label.offset_top = 54.0
	_time_label.offset_bottom = 96.0
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_time_label)

	_boost_label = _make_label("BOOST  33%", 28, Color(0.25, 0.9, 1.0))
	_boost_label.name = "BoostLabel"
	_boost_label.anchor_left = 1.0
	_boost_label.anchor_top = 1.0
	_boost_label.anchor_right = 1.0
	_boost_label.anchor_bottom = 1.0
	_boost_label.offset_left = -260.0
	_boost_label.offset_top = -62.0
	_boost_label.offset_right = -24.0
	_boost_label.offset_bottom = -22.0
	_boost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_boost_label)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 7)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _refresh() -> void:
	if _match == null or _score_a_label == null:
		return

	_score_a_label.text = "BLUE"
	_score_b_label.text = "ORANGE"
	_score_label.text = "%d : %d" % [_match.get_score_a(), _match.get_score_b()]
	_time_label.text = _get_phase_text()

	if _jet_ski != null:
		var boost: float = _jet_ski.get_boost_percent()
		_boost_label.text = "BOOST  %d%%" % int(round(boost))
		_boost_label.add_theme_color_override("font_color", _get_boost_color(boost))
	else:
		_boost_label.text = "BOOST  --"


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
	return Color(0.25, 0.9, 1.0)


func _format_time(seconds: float, round_up: bool) -> String:
	var total: int = maxi(int(ceil(seconds)) if round_up else int(floor(seconds)), 0)
	return "%d:%02d" % [total / 60, total % 60]
