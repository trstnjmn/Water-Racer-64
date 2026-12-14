class_name DevTools
extends RefCounted
## Zentrale Entscheidung, ob Dev-Werkzeuge aktiv sind.
##
## Debug-Builds: immer an. Release-Builds: nur mit `--dev` auf der Kommandozeile
## oder mit `user://wave_league_dev.cfg` ([dev] enabled=true). So kann eine
## Beta die Parameter-Tools enthalten, ohne dass sie sich ständig aufdrängen.

const CONFIG_PATH: String = "user://wave_league_dev.cfg"
const DEV_FLAG: String = "--dev"
const ENABLE_FLAG: String = "--enable-dev"

static var enabled: bool = false


static func detect() -> bool:
	var flag: bool = _has_flag(DEV_FLAG)
	if _has_flag(ENABLE_FLAG):
		_write_config(true)
	enabled = OS.is_debug_build() or flag or _config_enabled()
	return enabled


static func _write_config(value: bool) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value("dev", "enabled", value)
	config.save(CONFIG_PATH)


static func _has_flag(flag: String) -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	args.append_array(OS.get_cmdline_args())
	for arg: String in args:
		if arg == flag:
			return true
	return false


static func _config_enabled() -> bool:
	if not FileAccess.file_exists(CONFIG_PATH):
		return false
	var config: ConfigFile = ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return false
	return bool(config.get_value("dev", "enabled", false))
