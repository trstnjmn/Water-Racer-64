class_name PhysicsTuning
extends RefCounted
## Zentrale, debug-only Physik-Parameter (WL-Nachtrag).
##
## Werte sind flache Pfade "gruppe/parameter" -> number. Sie werden beim
## Erzeugen der Objekte und beim Laden/Speichern auf alle lebenden
## Jetskis, Bälle und BuoyancyProbes angewendet. Im Release bleibt diese
## Datei unbenutzt — die harten @export-Defaults gelten dort.

const USER_PATH: String = "user://wave_league_physics.json"
const REPO_PATH: String = "res://docs/physics_tuning.json"
const VERSION: int = 1

static var values: Dictionary = {}
static var defaults: Dictionary = {}
static var loaded: bool = false


## Beim Debug-Start einmalig den Arbeitsstand laden.
static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	if OS.is_debug_build() and FileAccess.file_exists(USER_PATH):
		load_from(USER_PATH)


## Registriert den Code-Default eines Parameters (vom Tuning-Panel aufgerufen).
static func register(path: String, fallback: float) -> void:
	if not defaults.has(path):
		defaults[path] = fallback


static func get_value(path: String, fallback: float) -> float:
	if values.has(path):
		return float(values[path])
	return fallback


static func set_value(path: String, value: float) -> void:
	values[path] = value


static func reset() -> void:
	values.clear()


static func apply_to(node: Object, prefix: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	for raw_key: Variant in values.keys():
		var key: String = String(raw_key)
		if not key.begins_with(prefix + "/"):
			continue
		var property: String = key.substr(prefix.length() + 1)
		if node.get(property) != null:
			node.set(property, values[key])


## Alle relevanten Objekte im Baum aktualisieren.
static func apply_all(root: Node) -> void:
	for ski: Node in root.find_children("*", "JetSki", true, false):
		apply_to(ski, "jetski")
	for ball: Node in root.find_children("*", "GameBall", true, false):
		apply_to(ball, "ball")
		# restitution/friction sitzen im PhysicsMaterial, nicht direkt am Ball.
		var physics_material: PhysicsMaterial = ball.get("physics_material_override") as PhysicsMaterial
		if physics_material != null:
			if values.has("ball/restitution"):
				physics_material.bounce = float(values["ball/restitution"])
			if values.has("ball/friction"):
				physics_material.friction = float(values["ball/friction"])
	for probe: Node in root.find_children("*", "BuoyancyProbe", true, false):
		var parent: Node = probe.get_parent()
		if parent is GameBall:
			apply_to(probe, "ball_probe")
		else:
			apply_to(probe, "jetski_probe")


static func save_to(path: String, root: Node = null) -> bool:
	apply_all(root)
	var data: Dictionary = defaults.duplicate()
	for key: Variant in values.keys():
		data[key] = values[key]
	data["version"] = VERSION
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("PhysicsTuning: konnte %s nicht schreiben" % path)
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return true


static func load_from(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	values.clear()
	for raw_key: Variant in (parsed as Dictionary).keys():
		var key: String = String(raw_key)
		var raw_value: Variant = (parsed as Dictionary)[raw_key]
		if key == "version" or not (raw_value is int or raw_value is float):
			continue
		values[key] = float(raw_value)
	return true
