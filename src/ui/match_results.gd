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

const MODE_KEYS: Array[String] = [
	"results.mode.training", "results.mode.1v1", "results.mode.bot_vs_bot",
	"results.mode.local", "results.mode.2v2"
]
const PANEL_WIDTH: float = 620.0
const TEAM_BLUE: Color = WlPalette.TEAM_A
const TEAM_ORANGE: Color = WlPalette.TEAM_B
const TEXT_WHITE: Color = WlPalette.TEXT

var _match: MatchManager
var _panel: WlPanel
var _winner_label: Label
var _score_label: Label
var _info_label: Label
var _stats_label: Label
var _rematch_button: Button
var _menu_button: Button
var _title_label: Label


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

	if _panel != null:
		_panel.accent = WlPalette.team_color(winner)

	_score_label.text = "%d  :  %d" % [score_a, score_b]
	match winner:
		MatchManager.TEAM_A:
			_winner_label.text = WlI18n.t("results.win_a")
			_winner_label.add_theme_color_override("font_color", TEAM_BLUE)
		MatchManager.TEAM_B:
			_winner_label.text = WlI18n.t("results.win_b")
			_winner_label.add_theme_color_override("font_color", TEAM_ORANGE)
		_:
			_winner_label.text = WlI18n.t("results.draw")
			_winner_label.add_theme_color_override("font_color", TEXT_WHITE)

	var rules_text: String = ""
	if _match.get_goal_limit() > 0:
		rules_text = WlI18n.t("hud.rules.first_to") % _match.get_goal_limit()
	if _match.get_mercy_goal_diff() > 0:
		if not rules_text.is_empty():
			rules_text += "  ·  "
		rules_text += WlI18n.t("hud.rules.mercy") % _match.get_mercy_goal_diff()
	_info_label.text = "%s   ·   %s" % [_mode_label(), _duration_label()]
	if not rules_text.is_empty():
		_info_label.text += "\n" + rules_text
	if _stats_label != null:
		_stats_label.text = _stats_text()


func _stats_text() -> String:
	var lines: Array[String] = []
	var all_stats: Array = _match.get_stats()
	for team: int in [MatchManager.TEAM_A, MatchManager.TEAM_B]:
		var totals: Dictionary = _match.get_team_totals(team)
		var team_name: String = (
			WlI18n.t("results.team_blue") if team == MatchManager.TEAM_A
			else WlI18n.t("results.team_orange")
		)
		lines.append(WlI18n.t("results.stats_line") % [
			team_name, int(totals["goals"]), int(totals["shots"]),
			int(totals["saves"]), float(totals["possession_sec"])
		])
		for stat: MatchManager.PlayerStats in all_stats:
			if stat.team != team:
				continue
			lines.append(WlI18n.t("results.player_line") % [
				stat.label, stat.goals, stat.shots, stat.saves,
				stat.top_speed, stat.boost_used_sec
			])
		lines.append("")
	var mvp: MatchManager.PlayerStats = null
	var best_score: int = -1
	for stat: MatchManager.PlayerStats in all_stats:
		var score: int = stat.goals * 3 + stat.shots + stat.saves
		if score > best_score:
			best_score = score
			mvp = stat
	if mvp != null and best_score > 0:
		lines.append(WlI18n.t("results.mvp") % [mvp.label, best_score])
	return "\n".join(lines)


func _mode_label() -> String:
	var mode: int = _match.get_mode()
	if mode >= 0 and mode < MODE_KEYS.size():
		return WlI18n.t(MODE_KEYS[mode])
	return WlI18n.t("results.mode.other")


func _duration_label() -> String:
	if _match.is_unlimited():
		return WlI18n.t("results.unlimited")
	var minutes: int = int(round(_match.match_duration_sec / 60.0))
	return WlI18n.t("results.minutes") % maxi(minutes, 1)


func _build_ui() -> void:
	var root: Control = Control.new()
	root.name = "ResultsRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.animate = false
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_panel = WlPanel.new()
	_panel.name = "ResultsPanel"
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	_panel.accent = WlPalette.TEAM_A
	_panel.padding = 30.0
	_panel.crosshairs = true
	center.add_child(_panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.name = "ResultsContent"
	content.add_theme_constant_override("separation", 12)
	_panel.add_child(content)

	_title_label = _make_label(WlI18n.t("results.title"), 30)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_title_label)

	_winner_label = _make_label("", 22)
	_winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_winner_label)

	_score_label = _make_label("0  :  0", 56)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_score_label)

	_info_label = _make_label("", 14)
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	content.add_child(_info_label)

	_stats_label = _make_label("", 13)
	_stats_label.name = "Stats"
	_stats_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	_stats_label.custom_minimum_size = Vector2(0.0, 120.0)
	_stats_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	content.add_child(_stats_label)

	content.add_child(HSeparator.new())

	_rematch_button = _make_button(WlI18n.t("results.rematch"), &"RematchButton")
	_rematch_button.pressed.connect(_on_rematch_pressed)
	content.add_child(_rematch_button)

	_menu_button = _make_button(WlI18n.t("results.menu"), &"MainMenuButton")
	_menu_button.pressed.connect(_on_menu_pressed)
	content.add_child(_menu_button)


## Wird von GameRoot nach einem Sprachwechsel aufgerufen.
func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("results.title")
	_rematch_button.text = WlI18n.t("results.rematch")
	_menu_button.text = WlI18n.t("results.menu")
	if visible:
		_refresh()


func _make_button(text: String, button_name: StringName) -> Button:
	var button: WlButton = WlButton.new()
	button.name = String(button_name)
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.focus_mode = Control.FOCUS_ALL
	return button


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override(
		"font", WlType.font_display() if font_size >= 22 else WlType.font_mono()
	)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", WlPalette.TEXT)
	label.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
	return label


func _on_rematch_pressed() -> void:
	hide_results()
	rematch_requested.emit()


func _on_menu_pressed() -> void:
	hide_results()
	menu_requested.emit()
