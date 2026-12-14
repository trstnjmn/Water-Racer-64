class_name UpdateChecker
extends Node
## Prüft die GitHub-Releases auf eine neuere Version und lädt das passende
## Archiv automatisch in user://updates herunter (WL-Beta-Updater).
##
## Hinweis: Das eigene Executable kann unter Windows nicht überschrieben
## werden, solange es läuft. Deshalb installiert der Updater nicht selbst,
## sondern legt das Archiv bereit und öffnet den Ordner bzw. die Release-Seite.

signal update_available(version: String, notes: String, release_url: String)
signal no_update()
signal download_finished(path: String)
signal download_failed(reason: String)

## /releases/latest ignoriert Pre-Releases — deshalb die Liste abfragen.
const API_URL: String = "https://api.github.com/repos/trstnjmn/Water-Racer-64/releases?per_page=5"
const RELEASES_URL: String = "https://github.com/trstnjmn/Water-Racer-64/releases"
const UPDATE_DIR: String = "user://updates"

var _http: HTTPRequest
var _download: HTTPRequest
var _asset_url: String = ""
var _asset_name: String = ""
var _busy: bool = false
var latest_version: String = ""
var latest_notes: String = ""
var latest_url: String = ""
var downloaded_path: String = ""
var auto_check_enabled: bool = true

static var instance: UpdateChecker = null


func _ready() -> void:
	instance = self
	_http = HTTPRequest.new()
	_http.name = "ReleaseCheck"
	add_child(_http)
	_http.request_completed.connect(_on_release_checked)
	_download = HTTPRequest.new()
	_download.name = "AssetDownload"
	add_child(_download)
	_download.request_completed.connect(_on_asset_downloaded)


func _exit_tree() -> void:
	if instance == self:
		instance = null


func check() -> void:
	if _busy or _http == null:
		return
	_busy = true
	var headers: PackedStringArray = PackedStringArray([
		"User-Agent: WaveLeague-Updater", "Accept: application/vnd.github+json"
	])
	_http.request(API_URL, headers, HTTPClient.METHOD_GET, "")


func download_latest() -> void:
	if _asset_url.is_empty() or _download == null:
		return
	var headers: PackedStringArray = PackedStringArray(["User-Agent: WaveLeague-Updater"])
	_download.request(_asset_url, headers, HTTPClient.METHOD_GET, "")


func open_download() -> void:
	if downloaded_path.is_empty():
		return
	var absolute: String = ProjectSettings.globalize_path(downloaded_path)
	OS.shell_open(absolute)


func open_release() -> void:
	if latest_url.is_empty():
		latest_url = RELEASES_URL
	OS.shell_open(latest_url)


func _on_release_checked(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		no_update.emit()
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	var data: Dictionary = {}
	if parsed is Array:
		for raw: Variant in (parsed as Array):
			var candidate: Dictionary = raw as Dictionary
			if bool(candidate.get("draft", false)):
				continue
			data = candidate
			break
	elif parsed is Dictionary:
		data = parsed as Dictionary
	else:
		no_update.emit()
		return
	if data.is_empty():
		no_update.emit()
		return
	latest_version = String(data.get("tag_name", ""))
	latest_notes = String(data.get("body", ""))
	latest_url = String(data.get("html_url", ""))
	if not _is_newer(latest_version):
		no_update.emit()
		return
	_pick_asset(data.get("assets", []))
	update_available.emit(latest_version, latest_notes, latest_url)


func _is_newer(tag: String) -> bool:
	var current: String = String(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var remote_base: String = tag.trim_prefix("v").split("-")[0]
	var current_base: String = current.trim_prefix("v").split("-")[0]
	var remote_parts: PackedStringArray = remote_base.split(".")
	var current_parts: PackedStringArray = current_base.split(".")
	for index: int in range(maxi(remote_parts.size(), current_parts.size())):
		var r: int = int(remote_parts[index]) if index < remote_parts.size() else 0
		var c: int = int(current_parts[index]) if index < current_parts.size() else 0
		if r > c:
			return true
		if r < c:
			return false
	return tag != "v" + current and not current.ends_with(tag.trim_prefix(current_base))


func _pick_asset(assets: Variant) -> void:
	_asset_url = ""
	_asset_name = ""
	if not (assets is Array):
		return
	var want_windows: bool = OS.get_name() == "Windows"
	for raw: Variant in (assets as Array):
		var asset: Dictionary = raw as Dictionary
		var name: String = String(asset.get("name", ""))
		var matches: bool = (
			(name.contains("Windows") or name.contains("windows"))
			if want_windows else
			(name.contains("Linux") or name.contains("linux"))
		)
		if matches and name.ends_with(".zip"):
			_asset_url = String(asset.get("browser_download_url", ""))
			_asset_name = name
			return


func _on_asset_downloaded(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		download_failed.emit("HTTP %d" % response_code)
		return
	var dir: DirAccess = DirAccess.open("user://")
	if dir != null and not dir.dir_exists("updates"):
		dir.make_dir("updates")
	var name: String = _asset_name if not _asset_name.is_empty() else "WaveLeague-update.zip"
	downloaded_path = UPDATE_DIR + "/" + name
	var file: FileAccess = FileAccess.open(downloaded_path, FileAccess.WRITE)
	if file == null:
		download_failed.emit("Datei konnte nicht geschrieben werden")
		return
	file.store_buffer(body)
	file.close()
	download_finished.emit(downloaded_path)
