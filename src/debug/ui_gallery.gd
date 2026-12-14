class_name UiGallery
extends Control
## Dev-Showcase für das Blueprint-UI-Kit. Nur in Debug-Builds sichtbar.


func _ready() -> void:
	DevTools.detect()
	if not DevTools.enabled:
		visible = false
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.name = "Content"
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	var title: Label = Label.new()
	title.name = "Title"
	title.text = "WAVE LEAGUE // UI KIT"
	WlType.apply_variation(title, WlType.Variation.TITLE)
	root.add_child(title)

	var caption: Label = Label.new()
	caption.name = "Caption"
	caption.text = "Blueprint-Panel · Button-Fokus · Boost-Gauge · 18 Wireframe-Icons"
	WlType.apply_variation(caption, WlType.Variation.CAPTION)
	caption.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	root.add_child(caption)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.name = "Columns"
	columns.add_theme_constant_override("separation", 18)
	root.add_child(columns)

	columns.add_child(_build_control_panel())
	columns.add_child(_build_gauge_panel())
	columns.add_child(_build_icon_panel())
	root.add_child(_build_rule_banner())


func _build_control_panel() -> WlPanel:
	var panel: WlPanel = WlPanel.new()
	panel.name = "Controls"
	panel.custom_minimum_size = Vector2(260.0, 0.0)
	panel.accent = WlPalette.CYAN
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var start: WlButton = WlButton.new()
	start.text = "MATCH STARTEN"
	box.add_child(start)

	var options: WlButton = WlButton.new()
	options.text = "OPTIONEN"
	options.accent = WlPalette.ORANGE
	box.add_child(options)

	var progress: WlBar = WlBar.new()
	progress.name = "BoostBar"
	progress.value = 0.72
	progress.accent = WlPalette.ORANGE
	progress.custom_minimum_size = Vector2(0.0, 18.0)
	box.add_child(progress)

	var label: Label = Label.new()
	label.text = "BOOST 72%"
	WlType.apply_variation(label, WlType.Variation.CAPTION)
	label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	box.add_child(label)
	return panel


func _build_gauge_panel() -> WlPanel:
	var panel: WlPanel = WlPanel.new()
	panel.name = "Gauges"
	panel.custom_minimum_size = Vector2(260.0, 0.0)
	panel.accent = WlPalette.ORANGE
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	var gauge: WlRadialGauge = WlRadialGauge.new()
	gauge.value = 0.84
	gauge.custom_minimum_size = Vector2(140.0, 140.0)
	box.add_child(gauge)

	var mini: WlIcon = WlIcon.new()
	mini.icon = WlIcons.Icon.JETSKI
	mini.tint = WlPalette.CYAN
	mini.side = 84.0
	box.add_child(mini)
	return panel


func _build_icon_panel() -> WlPanel:
	var panel: WlPanel = WlPanel.new()
	panel.name = "Icons"
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	panel.accent = WlPalette.CYAN
	panel.crosshairs = true
	var grid: GridContainer = GridContainer.new()
	grid.name = "IconGrid"
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	panel.add_child(grid)

	for i: int in WlIcons.Icon.size():
		var icon: WlIcon = WlIcon.new()
		icon.icon = i
		icon.tint = WlPalette.CYAN if i < 9 else WlPalette.ORANGE
		icon.side = 40.0
		icon.tooltip_text = WlIcons.icon_name(i)
		grid.add_child(icon)
	return panel


func _build_rule_banner() -> WlPanel:
	var panel: WlPanel = WlPanel.new()
	panel.name = "RuleBanner"
	panel.accent = WlPalette.YELLOW
	panel.fill_color = WlPalette.alpha(WlPalette.YELLOW, 0.92)
	panel.inner_line = false
	panel.crosshairs = false
	var label: Label = Label.new()
	label.text = "MERKE: Cyan = System · Orange = Action · Gelb = Regel"
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
	label.add_theme_color_override("font_color", WlPalette.NAVY_DEEP)
	panel.add_child(label)
	return panel
