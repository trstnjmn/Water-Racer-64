class_name MatchResults
extends CanvasLayer
## End-of-match results overlay.
##
## Without this screen the match used to dead-end: the HUD only printed the
## winner into the scoreboard and the pause menu refused to open once the phase
## reached ENDED. The overlay offers a rematch and a way back to the main menu,
## is built entirely in code (project convention) and stays operable while the
## tree is paused. The sandbox owns the actual scene transitions.

signal rematch_requested
signal menu_requested

const TITLE_TEXT: String = "SPIELENDE"
const MODE_LABELS: Array[String] = ["TRAINING", "1V1", "BOT VS. BOT"]
const PANEL_WIDTH: float = 470.0
const TEAM_BLUE: Color = Color(0.35, 0.78, 1.0)
const TEAM_ORANGE: Color = Color(1.0, 0.62, 0.22)
const TEXT_WHITE: Color = Color(0.96, 0.98, 1.0)

var _match: MatchManager
var _panel: PanelContainer
var _winner_label: Label
var _score_label: Label
var _info_label: Label
var _rematch_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Above the HUD, below the pause menu (30) so pause can still cover it.
	layer = 25
	_build_ui()
	visible = false


func setup(manager: MatchManager) -> void:
	_match = manager
	if not is_node_ready():
		await ready


func is_open() -> bool:
	return visible


## Fills the panel from the match state and shows it. Safe to call repeatedly.
func show_results() -> void:
	if _match == null:
		return
	_refresh()
	visible = true
	_rematch_button.grab_focus()


func hide_results() -> void:
	if not visible:
		return
	visible = false
	_release_focus()


## A hidden CanvasLayer must not keep a focused button: it would swallow
## ui_accept / jump input during the next match.
func _release_focus() -> void:
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func _refresh() -> void:
	var score_a: int = _match.get_score_a()
	var score_b: int = _match.get_score_b()
	var winner: int = _match.get_winner()

	_score_label.text = "%d  :  %d" % [score_a, score_b]
	match winner:
		MatchManager.TEAM_A:
			_winner_label.text = "BLAU GEWINNT"
			_winner_label.add_theme_color_override("font_color", TEAM_BLUE)
		MatchManager.TEAM_B:
			_winner_label.text = "ORANGE GEWINNT"
			_winner_label.add_theme_color_override("font_color", TEAM_ORANGE)
		_:
			_winner_label.text = "UNENTSCHIEDEN"
			_winner_label.add_theme_color_override("font_color", TEXT_WHITE)

	_info_label.text = "%s   ·   %s" % [_mode_label(), _duration_label()]


func _mode_label() -> String:
	var mode: int = _match.get_mode()
	if mode >= 0 and mode < MODE_LABELS.size():
		return MODE_LABELS[mode]
	return "MATCH"


func _duration_label() -> String:
	if _match.is_unlimited():
		return "UNBEGRENZT"
	var minutes: int = int(round(_match.match_duration_sec / 60.0))
	return "%d MIN." % maxi(minutes, 1)


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.02, 0.04, 0.09, 0.62)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "ResultsPanel"
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.075, 0.135, 0.98)
	style.set_corner_radius_all(10)
	style.border_color = Color(0.35, 0.78, 1.0, 0.55)
	style.set_border_width_all(2)
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.name = "ResultsContent"
	content.add_theme_constant_override("separation", 12)
	_panel.add_child(content)

	var title: Label = _make_label(TITLE_TEXT, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)

	_winner_label = _make_label("", 22)
	_winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_winner_label)

	_score_label = _make_label("0  :  0", 56)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_score_label)

	_info_label = _make_label("", 14)
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
	content.add_child(_info_label)

	content.add_child(HSeparator.new())

	_rematch_button = _make_button("Nochmal spielen", &"RematchButton")
	_rematch_button.pressed.connect(_on_rematch_pressed)
	content.add_child(_rematch_button)

	var menu_button: Button = _make_button("Zum Hauptmenü", &"MainMenuButton")
	menu_button.pressed.connect(_on_menu_pressed)
	content.add_child(menu_button)


func _make_button(text: String, button_name: StringName) -> Button:
	var button: Button = Button.new()
	button.name = String(button_name)
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.focus_mode = Control.FOCUS_ALL
	return button


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _on_rematch_pressed() -> void:
	hide_results()
	rematch_requested.emit()


func _on_menu_pressed() -> void:
	hide_results()
	menu_requested.emit()
