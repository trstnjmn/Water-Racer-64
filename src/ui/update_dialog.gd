class_name UpdateDialog
extends CanvasLayer
## Zeigt eine verfügbare Beta-Version und verwaltet den automatischen Download.

signal dismissed

var _checker: UpdateChecker
var _panel: WlPanel
var _version_label: Label
var _notes_label: Label
var _status_label: Label
var _download_button: Button
var _open_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	_build()
	visible = false


func setup(checker: UpdateChecker) -> void:
	_checker = checker
	if not is_node_ready():
		await ready
	_checker.update_available.connect(_on_update_available)
	_checker.no_update.connect(_on_no_update)
	_checker.download_finished.connect(_on_download_finished)
	_checker.download_failed.connect(_on_download_failed)


func show_update(version: String, notes: String) -> void:
	_version_label.text = "Neue Version: %s" % version
	_notes_label.text = _clean_notes(notes)
	_status_label.text = ""
	_download_button.disabled = false
	_open_button.disabled = true
	visible = true
	_download_button.grab_focus()


func _clean_notes(notes: String) -> String:
	if notes.is_empty():
		return "Keine Beschreibung vorhanden."
	var lines: Array[String] = []
	for raw: String in notes.split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty() or line.begins_with("**Full Changelog**"):
			continue
		lines.append(line)
		if lines.size() >= 5:
			break
	return "\n".join(lines) if not lines.is_empty() else "Keine Beschreibung vorhanden."


func _on_update_available(version: String, notes: String, _url: String) -> void:
	show_update(version, notes)


func _on_no_update() -> void:
	visible = false


func _on_download_finished(path: String) -> void:
	_status_label.text = "Heruntergeladen: %s" % path
	_download_button.disabled = true
	_open_button.disabled = false


func _on_download_failed(reason: String) -> void:
	_status_label.text = "Download fehlgeschlagen (%s). Release-Seite öffnen." % reason
	_download_button.disabled = false


func _build() -> void:
	var root: Control = Control.new()
	root.name = "UpdateRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = WlType.build_theme()
	add_child(root)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_panel = WlPanel.new()
	_panel.name = "UpdatePanel"
	_panel.custom_minimum_size = Vector2(620.0, 0.0)
	_panel.accent = WlPalette.YELLOW
	_panel.padding = 26.0
	center.add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)

	var title: Label = Label.new()
	title.text = "UPDATE VERFÜGBAR"
	title.add_theme_font_override("font", WlType.font_display())
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", WlPalette.YELLOW)
	column.add_child(title)

	_version_label = _make_label("", 22)
	column.add_child(_version_label)

	_notes_label = _make_label("", 13)
	_notes_label.add_theme_color_override("font_color", WlPalette.TEXT_MUTED)
	_notes_label.custom_minimum_size = Vector2(0.0, 110.0)
	column.add_child(_notes_label)

	_status_label = _make_label("", 13)
	_status_label.add_theme_color_override("font_color", WlPalette.CYAN_SOFT)
	column.add_child(_status_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)

	_download_button = _make_button("HERUNTERLADEN")
	_download_button.pressed.connect(_on_download_pressed)
	buttons.add_child(_download_button)

	_open_button = _make_button("DATEI ÖFFNEN")
	_open_button.disabled = true
	_open_button.pressed.connect(_on_open_pressed)
	buttons.add_child(_open_button)

	var release_button: Button = _make_button("RELEASE-SEITE")
	release_button.pressed.connect(_on_release_pressed)
	buttons.add_child(release_button)

	var later_button: Button = _make_button("SPÄTER")
	later_button.pressed.connect(_on_later_pressed)
	buttons.add_child(later_button)


func _make_button(text: String) -> Button:
	var button: WlButton = WlButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(150.0, 40.0)
	return button


func _make_label(text: String, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", WlType.font_mono())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", WlPalette.TEXT)
	return label


func _on_download_pressed() -> void:
	if _checker != null:
		_checker.download_latest()
		_status_label.text = "Download läuft …"


func _on_open_pressed() -> void:
	if _checker != null:
		_checker.open_download()


func _on_release_pressed() -> void:
	if _checker != null:
		_checker.open_release()


func _on_later_pressed() -> void:
	visible = false
	dismissed.emit()
