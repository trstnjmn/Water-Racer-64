class_name WatercraftSelect
extends CanvasLayer
## Pre-match watercraft selection for every mode, including split-screen.
##
## One row per human slot lets each player pick one of the three authored
## rider models. Bots keep their stored slot choice. The screen is code-first
## like the rest of the UI and owns no gameplay state beyond [MatchSettings].

signal confirmed
signal cancelled

const WATERCRAFT_COUNT: int = 3
const WATERCRAFT_KEYS: Array[String] = [
	"watercraft.dolphin", "watercraft.jetski", "watercraft.shark"
]
const WATERCRAFT_HINT_KEYS: Array[String] = [
	"watercraft.hint.dolphin", "watercraft.hint.jetski", "watercraft.hint.shark"
]

var _settings: MatchSettings
var _slots: Array[int] = []
var _title_label: Label
var _subtitle_label: Label
var _rows_box: VBoxContainer
var _confirm_button: WlButton
var _back_button: WlButton
var _row_labels: Array[Label] = []
var _cards: Array[WlButton] = []
var _card_slots: Array[int] = []
var _card_variants: Array[int] = []


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func setup(settings: MatchSettings) -> void:
	_settings = settings
	if not is_node_ready():
		await ready
	refresh_localization()


func show_select(slots: Array[int]) -> void:
	_slots.clear()
	for slot: int in slots:
		if not _slots.has(slot):
			_slots.append(clampi(slot, 0, MatchSettings.WATERCRAFT_SLOT_COUNT - 1))
	if _slots.is_empty():
		_slots.append(0)
	_rebuild_rows()
	refresh_localization()
	visible = true
	_focus_first_card()


func hide_select() -> void:
	if not visible:
		return
	visible = false
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()


func is_open() -> bool:
	return visible


func _build_ui() -> void:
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

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel: WlPanel = WlPanel.new()
	panel.name = "WatercraftPanel"
	panel.custom_minimum_size = Vector2(760.0, 0.0)
	panel.accent = WlPalette.CYAN
	panel.padding = 24.0
	panel.bevel = 10.0
	panel.crosshairs = true
	center.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	_title_label = Label.new()
	_title_label.text = WlI18n.t("watercraft.title")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", WlType.SIZE_HEADING)
	_title_label.add_theme_color_override("font_color", WlPalette.TEXT)
	column.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = WlI18n.t("watercraft.subtitle")
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_override("font", WlType.font_mono())
	_subtitle_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
	_subtitle_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	column.add_child(_subtitle_label)

	_rows_box = VBoxContainer.new()
	_rows_box.name = "SlotRows"
	_rows_box.add_theme_constant_override("separation", 10)
	column.add_child(_rows_box)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)

	_confirm_button = WlButton.new()
	_confirm_button.name = "ConfirmButton"
	_confirm_button.text = WlI18n.t("watercraft.confirm")
	_confirm_button.custom_minimum_size = Vector2(220.0, 44.0)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	buttons.add_child(_confirm_button)

	_back_button = WlButton.new()
	_back_button.name = "BackButton"
	_back_button.text = WlI18n.t("watercraft.back")
	_back_button.custom_minimum_size = Vector2(160.0, 44.0)
	_back_button.pressed.connect(_on_back_pressed)
	buttons.add_child(_back_button)


func _rebuild_rows() -> void:
	for child: Node in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.free()
	_row_labels.clear()
	_cards.clear()
	_card_slots.clear()
	_card_variants.clear()

	for slot: int in _slots:
		var row: HBoxContainer = HBoxContainer.new()
		row.name = "Slot%dRow" % (slot + 1)
		row.add_theme_constant_override("separation", 8)
		_rows_box.add_child(row)

		var label: Label = Label.new()
		label.text = WlI18n.t("watercraft.slot") % (slot + 1)
		label.custom_minimum_size = Vector2(120.0, 0.0)
		label.add_theme_font_override("font", WlType.font_mono())
		label.add_theme_font_size_override("font_size", WlType.SIZE_LABEL)
		label.add_theme_color_override("font_color", WlPalette.TEXT)
		row.add_child(label)
		_row_labels.append(label)

		for variant: int in range(WATERCRAFT_COUNT):
			var card: WlButton = WlButton.new()
			card.name = "Slot%dWatercraft%d" % [slot + 1, variant]
			card.text = WlI18n.t(WATERCRAFT_KEYS[variant])
			card.tooltip_text = WlI18n.t(WATERCRAFT_HINT_KEYS[variant])
			card.custom_minimum_size = Vector2(180.0, 46.0)
			card.pressed.connect(_on_card_pressed.bind(slot, variant))
			row.add_child(card)
			_cards.append(card)
			_card_slots.append(slot)
			_card_variants.append(variant)
	_refresh_cards()


func _refresh_cards() -> void:
	if _settings == null:
		return
	for index: int in range(_cards.size()):
		var slot: int = _card_slots[index]
		var variant: int = _card_variants[index]
		var selected: bool = _settings.get_watercraft_slot(slot) == variant
		_cards[index].accent = WlPalette.CYAN if selected else WlPalette.TEXT_MUTED
		_cards[index].selected = selected


func _focus_first_card() -> void:
	if not visible or _cards.is_empty():
		return
	_cards[0].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _on_card_pressed(slot: int, variant: int) -> void:
	if _settings == null:
		return
	_settings.set_watercraft_slot(slot, variant)
	_refresh_cards()


func _on_confirm_pressed() -> void:
	hide_select()
	confirmed.emit()


func _on_back_pressed() -> void:
	hide_select()
	cancelled.emit()


func refresh_localization() -> void:
	if not is_node_ready():
		return
	if _title_label != null:
		_title_label.text = WlI18n.t("watercraft.title")
	if _subtitle_label != null:
		_subtitle_label.text = WlI18n.t("watercraft.subtitle")
	if _confirm_button != null:
		_confirm_button.text = WlI18n.t("watercraft.confirm")
	if _back_button != null:
		_back_button.text = WlI18n.t("watercraft.back")
	for index: int in range(_row_labels.size()):
		_row_labels[index].text = WlI18n.t("watercraft.slot") % (_slots[index] + 1)
	for index: int in range(_cards.size()):
		var variant: int = _card_variants[index]
		_cards[index].text = WlI18n.t(WATERCRAFT_KEYS[variant])
		_cards[index].tooltip_text = WlI18n.t(WATERCRAFT_HINT_KEYS[variant])
	_refresh_cards()
