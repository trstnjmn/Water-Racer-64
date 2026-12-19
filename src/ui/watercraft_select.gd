class_name WatercraftSelect
extends CanvasLayer
## Pre-match direct 3D watercraft selection for every mode, including split-screen.
##
## Every human slot gets its own 3D selection area with the three authored
## rider models. The player moves the highlight with stick, keyboard or mouse
## and starts the race with A or a click. In multiplayer every human player
## confirms readiness separately; the match starts only once all are ready.
## The screen is code-first like the rest of the UI and owns no gameplay state
## beyond [MatchSettings].

signal confirmed
signal cancelled

const WATERCRAFT_COUNT: int = 3
const WATERCRAFT_PREVIEW_SCRIPT: GDScript = preload("res://src/ui/watercraft_preview.gd")
const STICK_SELECT_THRESHOLD: float = 0.55

var _settings: MatchSettings
var _slots: Array[int] = []
var _split_mode: bool = false
var _ready_slots: Dictionary = {}
var _content_root: Control
var _title_label: Label
var _subtitle_label: Label
var _panel_grid: GridContainer
var _preview: WatercraftPreview
var _back_button: WlButton
var _row_labels: Array[Label] = []
var _previews: Dictionary = {}
var _all_previews: Array[WatercraftPreview] = []
var _panel_frames: Dictionary = {}
var _panel_status_labels: Dictionary = {}
var _stick_latch: Dictionary = {}
var _completion_emitted: bool = false


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_shell()
	visible = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	refresh_localization()


func show_select(slots: Array[int], split_mode: bool = false) -> void:
	_slots.clear()
	for slot: int in slots:
		var clamped: int = clampi(slot, 0, MatchSettings.WATERCRAFT_SLOT_COUNT - 1)
		if not _slots.has(clamped):
			_slots.append(clamped)
	if _slots.is_empty():
		_slots.append(0)
	_split_mode = split_mode and _slots.size() >= 2
	_rebuild_content()
	visible = true
	for preview: WatercraftPreview in _all_previews:
		if is_instance_valid(preview):
			preview.set_active(true)
	_focus_back_button()


func hide_select() -> void:
	if not visible:
		return
	visible = false
	for preview: WatercraftPreview in _all_previews:
		if is_instance_valid(preview):
			preview.set_active(false)
	_stick_latch.clear()
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func is_open() -> bool:
	return visible


func is_split_layout() -> bool:
	return _split_mode


func get_player_panel(slot: int) -> Control:
	return _panel_frames.get(slot) as Control


func get_player_preview(slot: int) -> WatercraftPreview:
	return _previews.get(slot) as WatercraftPreview


func is_slot_ready(slot: int) -> bool:
	return bool(_ready_slots.get(slot, false))


func _build_shell() -> void:
	var root: Control = Control.new()
	root.name = "WatercraftRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = WlType.build_theme()
	add_child(root)

	var backdrop: BlueprintBackdrop = BlueprintBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	_content_root = Control.new()
	_content_root.name = "Content"
	_content_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_content_root)


func _clear_content() -> void:
	for preview: WatercraftPreview in _all_previews:
		if is_instance_valid(preview):
			preview.set_active(false)
	for child: Node in _content_root.get_children():
		_content_root.remove_child(child)
		child.free()
	_title_label = null
	_subtitle_label = null
	_panel_grid = null
	_preview = null
	_back_button = null
	_row_labels.clear()
	_previews.clear()
	_all_previews.clear()
	_panel_frames.clear()
	_panel_status_labels.clear()


func _rebuild_content() -> void:
	_clear_content()
	_ready_slots.clear()
	_stick_latch.clear()
	_completion_emitted = false
	for slot: int in _slots:
		_ready_slots[slot] = false
	if _split_mode:
		_build_split_ui()
	else:
		_build_shared_ui()
	refresh_localization()


func _build_shared_ui() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(center)

	var panel: WlPanel = WlPanel.new()
	panel.name = "WatercraftPanel"
	panel.custom_minimum_size = Vector2(1180.0, 0.0)
	panel.accent = WlPalette.CYAN
	panel.padding = 22.0
	panel.bevel = 10.0
	panel.crosshairs = true
	center.add_child(panel)

	var layout: HBoxContainer = HBoxContainer.new()
	layout.name = "SelectionLayout"
	layout.add_theme_constant_override("separation", 18)
	panel.add_child(layout)

	var areas: VBoxContainer = VBoxContainer.new()
	areas.name = "SelectionAreas"
	areas.add_theme_constant_override("separation", 8)
	layout.add_child(areas)

	var shared_multi: bool = _slots.size() > 1
	for slot: int in _slots:
		_build_shared_area(areas, slot, shared_multi)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "SelectionControls"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	layout.add_child(column)

	_title_label = Label.new()
	_title_label.text = WlI18n.t("watercraft.title")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", WlType.SIZE_HEADING)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	column.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_override("font", WlType.font_mono())
	_subtitle_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_subtitle_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(_subtitle_label)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	_add_back_button(column)


func _build_shared_area(parent: VBoxContainer, slot: int, shared_multi: bool) -> void:
	var frame: WlPanel = WlPanel.new()
	frame.name = "Player%dPanel" % (slot + 1)
	frame.custom_minimum_size = Vector2(470.0, 200.0 if shared_multi else 430.0)
	frame.accent = WlPalette.CYAN_DIM
	frame.fill_color = WlPalette.NAVY_DEEP
	frame.padding = 2.0
	frame.bevel = 6.0
	frame.inner_line = false
	parent.add_child(frame)
	_panel_frames[slot] = frame

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	frame.add_child(column)

	if shared_multi:
		var header: HBoxContainer = HBoxContainer.new()
		header.add_theme_constant_override("separation", 8)
		column.add_child(header)
		var label: Label = _make_slot_label(slot)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(label)
		header.add_child(_make_status_label(slot))

	var preview_frame: WlPanel = WlPanel.new()
	preview_frame.name = "PreviewFrame"
	preview_frame.custom_minimum_size = Vector2(0.0, 140.0 if shared_multi else 400.0)
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.accent = WlPalette.CYAN_DIM
	preview_frame.fill_color = WlPalette.NAVY_DEEP
	preview_frame.padding = 1.0
	preview_frame.bevel = 4.0
	preview_frame.inner_line = false
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(preview_frame)

	var preview: WatercraftPreview = _make_preview(preview_frame, shared_multi, slot)
	_previews[slot] = preview
	if _preview == null:
		_preview = preview


func _build_split_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "SplitSelection"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_content_root.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)

	_title_label = Label.new()
	_title_label.text = WlI18n.t("watercraft.title")
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", WlType.SIZE_NUMBER)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	header.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_override("font", WlType.font_mono())
	_subtitle_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_subtitle_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	header.add_child(_subtitle_label)

	_panel_grid = GridContainer.new()
	_panel_grid.name = "PlayerGrid"
	_panel_grid.columns = 2
	_panel_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel_grid.add_theme_constant_override("h_separation", 12)
	_panel_grid.add_theme_constant_override("v_separation", 12)
	column.add_child(_panel_grid)

	for slot: int in _slots:
		_build_split_panel(slot)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(footer)
	_add_back_button(footer)


func _build_split_panel(slot: int) -> void:
	var frame: WlPanel = WlPanel.new()
	frame.name = "Player%dPanel" % (slot + 1)
	frame.custom_minimum_size = Vector2(460.0, 190.0)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.accent = WlPalette.CYAN_DIM
	frame.padding = 10.0
	frame.bevel = 8.0
	frame.crosshairs = true
	_panel_grid.add_child(frame)
	_panel_frames[slot] = frame

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	frame.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)

	var label: Label = _make_slot_label(slot)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	header.add_child(_make_status_label(slot))

	var preview_frame: WlPanel = WlPanel.new()
	preview_frame.name = "PreviewFrame"
	preview_frame.custom_minimum_size = Vector2(0.0, 72.0)
	preview_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.accent = WlPalette.CYAN_DIM
	preview_frame.fill_color = WlPalette.NAVY_DEEP
	preview_frame.padding = 1.0
	preview_frame.bevel = 4.0
	preview_frame.inner_line = false
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(preview_frame)

	var preview: WatercraftPreview = _make_preview(preview_frame, true, slot)
	_previews[slot] = preview
	if _preview == null:
		_preview = preview


func _add_back_button(parent: Control) -> void:
	_back_button = WlButton.new()
	_back_button.name = "BackButton"
	_back_button.text = WlI18n.t("watercraft.back")
	_back_button.custom_minimum_size = Vector2(180.0, 40.0)
	_back_button.padding = 8.0
	_back_button.pressed.connect(_on_back_pressed)
	parent.add_child(_back_button)


func _make_slot_label(slot: int) -> Label:
	var label: Label = Label.new()
	label.text = WlI18n.t("watercraft.slot") % (slot + 1)
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
	label.add_theme_color_override("font_color", WlPalette.CYAN_SOFT)
	_row_labels.append(label)
	return label


func _make_status_label(slot: int) -> Label:
	var status: Label = Label.new()
	status.text = WlI18n.t("watercraft.status_choosing")
	status.add_theme_font_override("font", WlType.font_mono())
	status.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	status.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	_panel_status_labels[slot] = status
	return status


func _make_preview(parent: Control, compact: bool, slot: int) -> WatercraftPreview:
	var preview: WatercraftPreview = WATERCRAFT_PREVIEW_SCRIPT.new() as WatercraftPreview
	preview.name = "WatercraftPreview"
	preview.configure_compact(compact)
	preview.variant_hovered.connect(_on_preview_hovered.bind(slot))
	preview.variant_clicked.connect(_on_preview_clicked.bind(slot))
	parent.add_child(preview)
	preview.setup(compact)
	_all_previews.append(preview)
	return preview


func _refresh_selection() -> void:
	if _settings == null:
		return
	_refresh_previews()
	_refresh_ready_visuals()


func _refresh_previews() -> void:
	if _settings == null:
		return
	if _previews.size() > 1:
		for slot: int in _slots:
			var preview: WatercraftPreview = _previews.get(slot) as WatercraftPreview
			if preview == null:
				continue
			preview.set_selected_variants(_selection_mask(slot))
		return
	if _preview == null:
		return
	var selected: Array[bool] = _empty_selection_mask()
	for slot: int in _slots:
		var variant: int = _settings.get_watercraft_slot(slot)
		if variant >= 0 and variant < WATERCRAFT_COUNT:
			selected[variant] = true
	_preview.set_selected_variants(selected)


func _selection_mask(slot: int) -> Array[bool]:
	var selected: Array[bool] = _empty_selection_mask()
	var variant: int = _settings.get_watercraft_slot(slot)
	if variant >= 0 and variant < WATERCRAFT_COUNT:
		selected[variant] = true
	return selected


func _empty_selection_mask() -> Array[bool]:
	var selected: Array[bool] = []
	selected.resize(WATERCRAFT_COUNT)
	selected.fill(false)
	return selected


func _refresh_ready_visuals() -> void:
	for slot: int in _slots:
		var ready: bool = is_slot_ready(slot)
		var status: Label = _panel_status_labels.get(slot) as Label
		if status != null:
			status.text = WlI18n.t(
				"watercraft.status_ready" if ready else "watercraft.status_choosing"
			)
			status.add_theme_color_override(
				"font_color", WlPalette.CYAN if ready else WlPalette.TEXT_MUTED
			)
		var frame: WlPanel = _panel_frames.get(slot) as WlPanel
		if frame != null:
			frame.accent = WlPalette.CYAN if ready else WlPalette.CYAN_DIM


func _focus_back_button() -> void:
	if visible and _back_button != null:
		_back_button.grab_focus()


func _process(_delta: float) -> void:
	if not visible:
		return
	for slot: int in _slots:
		var direction: int = _poll_stick_direction(slot)
		var previous: int = int(_stick_latch.get(slot, 0))
		_stick_latch[slot] = direction
		if direction != 0 and direction != previous:
			_cycle_variant(slot, direction)


func _poll_stick_direction(slot: int) -> int:
	var device: int = 0 if slot == 0 else slot
	if not Input.get_connected_joypads().has(device):
		return 0
	var axis: float = Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
	if axis > STICK_SELECT_THRESHOLD:
		return 1
	if axis < -STICK_SELECT_THRESHOLD:
		return -1
	return 0


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if not key.pressed or key.echo:
			return
		var code: int = key.physical_keycode if key.physical_keycode != 0 else key.keycode
		if _handle_keyboard_key(code):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var button_event: InputEventJoypadButton = event as InputEventJoypadButton
		if not button_event.pressed:
			return
		if _handle_joypad_button(button_event.device, button_event.button_index):
			get_viewport().set_input_as_handled()


func _handle_keyboard_key(code: int) -> bool:
	var slot: int = _primary_slot()
	if slot < 0:
		return false
	match code:
		KEY_LEFT, KEY_A:
			_cycle_variant(slot, -1)
			return true
		KEY_RIGHT, KEY_D:
			_cycle_variant(slot, 1)
			return true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_on_player_confirm_pressed(slot)
			return true
		KEY_ESCAPE, KEY_BACKSPACE:
			_on_player_back_pressed(slot)
			return true
	return false


func _handle_joypad_button(device: int, button: JoyButton) -> bool:
	var slot: int = _slot_for_device(device)
	if slot < 0:
		return false
	match button:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
			_cycle_variant(slot, -1)
			return true
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
			_cycle_variant(slot, 1)
			return true
		JOY_BUTTON_A, JOY_BUTTON_START:
			_on_player_confirm_pressed(slot)
			return true
		JOY_BUTTON_B, JOY_BUTTON_BACK:
			_on_player_back_pressed(slot)
			return true
	return false


func _primary_slot() -> int:
	if _slots.is_empty():
		return -1
	if _slots.has(0):
		return 0
	return _slots[0]


func _slot_for_device(device: int) -> int:
	if _slots.is_empty():
		return -1
	if device <= 0:
		return _primary_slot()
	for slot: int in _slots:
		if slot == device:
			return slot
	return -1


func _cycle_variant(slot: int, direction: int) -> void:
	if _settings == null or not _slots.has(slot):
		return
	var current: int = _settings.get_watercraft_slot(slot)
	var next: int = posmod(current + direction, WATERCRAFT_COUNT)
	if next != current:
		_on_card_pressed(slot, next)


## Internal choice setter, also used by headless checks and stick/keyboard input.
func _on_card_pressed(slot: int, variant: int) -> void:
	if _settings == null or not _slots.has(slot):
		return
	_settings.set_watercraft_slot(slot, variant)
	_refresh_selection()


func _on_preview_hovered(index: int, slot: int) -> void:
	_on_card_pressed(slot, index)


func _on_preview_clicked(index: int, slot: int) -> void:
	_on_card_pressed(slot, index)
	_on_player_confirm_pressed(slot)


func _on_confirm_pressed() -> void:
	if not visible or _slots.is_empty():
		return
	_on_player_confirm_pressed(_slots[0])


func _on_player_confirm_pressed(slot: int) -> void:
	if not visible or _settings == null or not _slots.has(slot):
		return
	if is_slot_ready(slot):
		return
	_ready_slots[slot] = true
	_refresh_selection()
	if _all_players_ready():
		_finish_confirmed()


func _all_players_ready() -> bool:
	for slot: int in _slots:
		if not is_slot_ready(slot):
			return false
	return not _slots.is_empty()


func _finish_confirmed() -> void:
	if _completion_emitted:
		return
	_completion_emitted = true
	hide_select()
	confirmed.emit()


func _on_player_back_pressed(slot: int) -> void:
	if not visible or not _slots.has(slot):
		return
	if is_slot_ready(slot):
		_ready_slots[slot] = false
		_refresh_selection()
		return
	_on_back_pressed()


func _on_back_pressed() -> void:
	if not visible:
		return
	hide_select()
	cancelled.emit()


func refresh_localization() -> void:
	if not is_node_ready():
		return
	if _title_label != null:
		_title_label.text = WlI18n.t("watercraft.title")
	if _subtitle_label != null:
		_subtitle_label.text = WlI18n.t(_subtitle_key())
	if _back_button != null:
		_back_button.text = WlI18n.t("watercraft.back")
	for index: int in range(_row_labels.size()):
		if index < _slots.size():
			_row_labels[index].text = WlI18n.t("watercraft.slot") % (_slots[index] + 1)
	for preview: WatercraftPreview in _all_previews:
		if is_instance_valid(preview):
			preview.refresh_localization()
	_refresh_selection()


func _subtitle_key() -> String:
	if _split_mode:
		return "watercraft.split_hint"
	if _slots.size() > 1:
		return "watercraft.direct_hint"
	return "watercraft.subtitle"
