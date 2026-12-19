class_name MultiplayerSetup
extends CanvasLayer
## Untermenü für lokalen Mehrspieler: Spielerzahl, Split ja/nein und
## Mensch/Bot pro Slot. Wird vom Hauptmenü geöffnet.

signal start_requested
signal back_requested

const SLOT_COUNT: int = 4

var _settings: MatchSettings
var _count_picker: OptionButton
var _split_check: CheckButton
var _slot_checks: Array[CheckButton] = []
var _warning: Label


func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	refresh()


func show_setup() -> void:
	refresh()
	visible = true
	if _count_picker != null:
		_count_picker.grab_focus()


func hide_setup() -> void:
	if not visible:
		return
	visible = false
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func refresh() -> void:
	if _settings == null or not is_node_ready():
		return
	_count_picker.select(clampi(_settings.multiplayer_players - 2, 0, 2))
	_split_check.set_pressed_no_signal(_settings.multiplayer_split)
	for index: int in range(_slot_checks.size()):
		_slot_checks[index].set_pressed_no_signal(_settings.is_slot_human(index))
		_slot_checks[index].disabled = index >= _settings.multiplayer_players
	_update_warning()


func _update_warning() -> void:
	if _warning == null or _settings == null:
		return
	var pads: int = Input.get_connected_joypads().size()
	var needed: int = 0
	for index: int in range(1, _settings.multiplayer_players):
		if _settings.is_slot_human(index):
			needed += 1
	if needed > pads:
		_warning.text = WlI18n.t("multiplayer.pad_warning") % [needed, pads]
		_warning.add_theme_color_override("font_color", WlPalette.DANGER)
	else:
		_warning.text = WlI18n.t("multiplayer.pad_ok") % pads
		_warning.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)


func _build() -> void:
	var layer: Control = Control.new()
	layer.name = "MultiplayerRoot"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.theme = WlType.build_theme()
	add_child(layer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	var panel: WlPanel = WlPanel.new()
	panel.name = "MultiplayerPanel"
	panel.custom_minimum_size = Vector2(520.0, 0.0)
	panel.accent = WlPalette.CYAN
	panel.padding = 24.0
	panel.bevel = 10.0
	panel.crosshairs = true
	center.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var title: Label = Label.new()
	title.text = WlI18n.t("multiplayer.title")
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", WlType.SIZE_HEADING)
	title.add_theme_color_override("font_color", WlPalette.TEXT)
	column.add_child(title)

	_count_picker = OptionButton.new()
	_count_picker.name = "PlayerCount"
	for count: int in [2, 3, 4]:
		_count_picker.add_item(WlI18n.t("options.local_players_option") % count)
	_count_picker.item_selected.connect(_on_count_selected)
	column.add_child(_make_row(WlI18n.t("multiplayer.players"), _count_picker))

	_split_check = CheckButton.new()
	_split_check.name = "SplitScreen"
	_split_check.text = WlI18n.t("multiplayer.split")
	_split_check.toggled.connect(_on_split_toggled)
	column.add_child(_split_check)

	var slots_title: Label = Label.new()
	slots_title.text = WlI18n.t("multiplayer.slots")
	slots_title.add_theme_font_override("font", WlType.font_mono())
	slots_title.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	slots_title.add_theme_color_override("font_color", WlPalette.CYAN_DIM)
	column.add_child(slots_title)

	for index: int in range(SLOT_COUNT):
		var check: CheckButton = CheckButton.new()
		check.name = "Slot%dHuman" % (index + 1)
		check.text = "P%d  ·  %s" % [index + 1, WlI18n.t("multiplayer.human")]
		check.toggled.connect(_on_slot_toggled.bind(index))
		_slot_checks.append(check)
		column.add_child(check)

	_warning = Label.new()
	_warning.text = ""
	_warning.add_theme_font_override("font", WlType.font_mono())
	_warning.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_warning)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var start: WlButton = WlButton.new()
	start.text = WlI18n.t("menu.start")
	start.custom_minimum_size = Vector2(180.0, 42.0)
	start.pressed.connect(_on_start_pressed)
	buttons.add_child(start)
	var back: WlButton = WlButton.new()
	back.text = WlI18n.t("options.back")
	back.custom_minimum_size = Vector2(160.0, 42.0)
	back.pressed.connect(_on_back_pressed)
	buttons.add_child(back)


func _make_row(text: String, control: Control) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
	label.add_theme_color_override("font_color", WlPalette.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(control)
	return row


func _on_count_selected(index: int) -> void:
	if _settings != null:
		_settings.set_multiplayer_players(index + 2)
	refresh()


func _on_split_toggled(enabled: bool) -> void:
	if _settings != null:
		_settings.set_multiplayer_split(enabled)
	_update_warning()


func _on_slot_toggled(enabled: bool, index: int) -> void:
	if _settings != null:
		_settings.set_slot_human(index, enabled)
	_update_warning()


func _on_start_pressed() -> void:
	hide_setup()
	start_requested.emit()


func _on_back_pressed() -> void:
	hide_setup()
	back_requested.emit()


func refresh_localization() -> void:
	if not is_node_ready() or _settings == null:
		return
	for index: int in range(_slot_checks.size()):
		_slot_checks[index].text = "P%d  ·  %s" % [index + 1, WlI18n.t("multiplayer.human")]
	_split_check.text = WlI18n.t("multiplayer.split")
	refresh()
