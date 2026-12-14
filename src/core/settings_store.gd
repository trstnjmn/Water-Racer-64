class_name SettingsStore
extends RefCounted
## Datei-I/O für MatchSettings. Arbeitet bewusst nur mit Dictionary-Werten,
## damit keine zyklische Klassenabhängigkeit zu MatchSettings entsteht.

const CONFIG_PATH: String = "user://wave_league.cfg"
const SEPARATOR: String = "/"


## Liest alle Sektionen/Schlüssel als flache "section/key"-Map. Eine fehlende
## oder defekte Datei liefert ein leeres Dictionary — der Aufrufer behält
## dann seine Defaults.
static func read_values() -> Dictionary:
	var values: Dictionary = {}
	var config: ConfigFile = ConfigFile.new()
	var error: int = config.load(CONFIG_PATH)
	if error != OK:
		return values
	for section: StringName in config.get_sections():
		for key: StringName in config.get_section_keys(section):
			var flat_key: String = String(section) + SEPARATOR + String(key)
			values[flat_key] = config.get_value(section, key)
	return values


## Schreibt die Map, ohne unbekannte Schlüssel zu verlieren (vorher laden).
static func write_values(values: Dictionary) -> void:
	var config: ConfigFile = ConfigFile.new()
	# Fehlende Datei ist erwartungsgemäß OK — dann wird eine neue angelegt.
	config.load(CONFIG_PATH)
	for raw_key: Variant in values.keys():
		var flat_key: String = String(raw_key)
		var parts: PackedStringArray = flat_key.split(SEPARATOR, true, 1)
		if parts.size() != 2:
			continue
		config.set_value(StringName(parts[0]), StringName(parts[1]), values[raw_key])
	var error: int = config.save(CONFIG_PATH)
	if error != OK:
		push_warning("MatchSettings: konnte %s nicht schreiben (Fehler %d)" % [CONFIG_PATH, error])
