class_name UpdateDialog
extends CanvasLayer
## Zeigt eine verfügbare Beta-Version und verwaltet den automatischen Download.

signal dismissed

static var is_open: bool = false

var _checker: UpdateChecker
var _release_url: String = ""
var _panel: WlPanel
var _version_label: Label
var _notes_label: Label
var _status_label: Label
var _download_button: Button
var _open_button: Button
var _release_button: Button
var _later_button: Button
var _title_label: Label
var _last_version: String = ""
var _last_notes: String = ""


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
	_last_version = version
	_last_notes = notes
	_version_label.text = WlI18n.t("update.version") % version
	_notes_label.text = _clean_notes(notes)
	_status_label.text = ""
	_download_button.disabled = false
	_open_button.disabled = true
	visible = true
	is_open = true
	_download_button.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		event.set_input_as_handled()


func _close() -> void:
	visible = false
	is_open = false
	dismissed.emit()


func _clean_notes(notes: String) -> String:
	if notes.is_empty():
		return WlI18n.t("update.no_notes")
	var lines: Array[String] = []
	for raw: String in notes.split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty() or line.begins_with("**Full Changelog**"):
			continue
		lines.append(line)
		if lines.size() >= 5:
			break
	return "\n".join(lines) if not lines.is_empty() else WlI18n.t("update.no_notes")


func _on_update_available(version: String, notes: String, url: String) -> void:
	_release_url = url
	show_update(version, notes)


func _on_no_update() -> void:
	visible = false
	is_open = false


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

	_title_label = Label.new()
	_title_label.text = WlI18n.t("update.title")
	_title_label.add_theme_font_override("font", WlType.font_display())
	_title_label.add_theme_font_size_override("font_size", 30)
	_title_label.add_theme_color_override("font_color", WlPalette.YELLOW)
	column.add_child(_title_label)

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

	_download_button = _make_button(WlI18n.t("update.button.download"))
	_download_button.pressed.connect(_on_download_pressed)
	buttons.add_child(_download_button)

	_open_button = _make_button(WlI18n.t("update.button.open"))
	_open_button.disabled = true
	_open_button.pressed.connect(_on_open_pressed)
	buttons.add_child(_open_button)

	_release_button = _make_button(WlI18n.t("update.button.release"))
	_release_button.pressed.connect(_on_release_pressed)
	buttons.add_child(_release_button)

	_later_button = _make_button(WlI18n.t("update.button.later"))
	_later_button.pressed.connect(_on_later_pressed)
	buttons.add_child(_later_button)


func refresh_localization() -> void:
	if not is_node_ready():
		return
	_title_label.text = WlI18n.t("update.title")
	_version_label.text = WlI18n.t("update.version") % _last_version
	_notes_label.text = _clean_notes(_last_notes)
	_download_button.text = WlI18n.t("update.button.download")
	_open_button.text = WlI18n.t("update.button.open")
	_release_button.text = WlI18n.t("update.button.release")
	_later_button.text = WlI18n.t("update.button.later")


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
		_status_label.text = WlI18n.t("update.downloading")


func _on_open_pressed() -> void:
	if _checker != null:
		_checker.open_download()


func _on_release_pressed() -> void:
	var url: String = _release_url if not _release_url.is_empty() else UpdateChecker.RELEASES_URL
	DisplayServer.clipboard_set(url)
	_status_label.text = "URL kopiert: %s" % url
	var error: int = OS.shell_open(url)
	if error != OK:
		OS.execute("xdg-open", [url])
		_status_label.text = "Browser evtl. blockiert — URL wurde kopiert: %s" % url


func _on_later_pressed() -> void:
	_close()
