class_name GoalCelebration
extends CanvasLayer
## Torfeier mit Teamfarbe, Wireframe-Tor-Icon und gelbem Regelbanner.

const VISIBLE_SEC: float = 1.8

var _time_left: float = 0.0
var _panel: WlPanel
var _title: Label
var _icon: WlIcon
var _banner: WlPanel


func _ready() -> void:
	layer = 26
	_build()
	visible = false


func _build() -> void:
	var root: Control = Control.new()
	root.name = "GoalRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_panel = WlPanel.new()
	_panel.name = "GoalPanel"
	_panel.custom_minimum_size = Vector2(420.0, 0.0)
	_panel.accent = WlPalette.TEAM_A
	_panel.bevel = 14.0
	_panel.padding = 24.0
	_panel.crosshairs = true
	center.add_child(_panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)

	_icon = WlIcon.new()
	_icon.icon = WlIcons.Icon.GOAL
	_icon.tint = WlPalette.TEAM_A
	_icon.side = 72.0
	row.add_child(_icon)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	row.add_child(column)

	_title = Label.new()
	_title.name = "GoalTitle"
	_title.text = WlI18n.t("goal.title")
	_title.add_theme_font_override("font", WlType.font_display())
	_title.add_theme_font_size_override("font_size", 52)
	_title.add_theme_color_override("font_color", WlPalette.TEXT)
	_title.add_theme_color_override("font_outline_color", WlPalette.SHADOW)
	_title.add_theme_constant_override("outline_size", 8)
	column.add_child(_title)

	var sub: Label = Label.new()
	sub.text = WlI18n.t("goal.sub")
	sub.add_theme_font_override("font", WlType.font_mono())
	sub.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
	sub.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(sub)

	_banner = WlPanel.new()
	_banner.name = "RuleBanner"
	_banner.accent = WlPalette.YELLOW
	_banner.fill_color = WlPalette.alpha(WlPalette.YELLOW, 0.92)
	_banner.inner_line = false
	_banner.padding = 10.0
	_banner.bevel = 6.0
	var rule: Label = Label.new()
	rule.text = WlI18n.t("goal.rule")
	rule.add_theme_font_override("font", WlType.font_mono())
	rule.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	rule.add_theme_color_override("font_color", WlPalette.NAVY_DEEP)
	_banner.add_child(rule)
	column.add_child(_banner)


func show_goal(team: int) -> void:
	var color: Color = WlPalette.team_color(team)
	_panel.accent = color
	_icon.tint = color
	_time_left = VISIBLE_SEC
	visible = true


func hide_goal() -> void:
	_time_left = 0.0
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time_left -= delta / maxf(Engine.time_scale, 0.01)
	if _time_left <= 0.0:
		hide_goal()
