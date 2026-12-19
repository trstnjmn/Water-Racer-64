class_name MatchSettings
extends Resource
## Shared match options for the main menu, pause menu and match startup.
##
## One resource instance is owned by the sandbox and handed to both menus, so a
## change in the pause menu is immediately visible in the main menu and vice
## versa. Audio and camera values are applied through the owning systems, never
## stored in a second place.

signal settings_changed

var _camera_ref: MatchCamera = null
## action name -> physical keycode. Leer = InputMap-Default beibehalten.
var input_bindings: Dictionary = {}
@export_range(0, 1, 1) var language: int = WlI18n.Language.DE

## Duration 0 means an unlimited match (training). Mode values mirror
## [enum MatchManager.Mode]; kept as int to avoid a cyclic class dependency.
const DEFAULT_MODE: int = 1
const DURATION_LABELS: Array[String] = ["2 Min.", "3 Min.", "5 Min.", "Unbegrenzt"]
const DURATION_VALUES: Array[float] = [120.0, 180.0, 300.0, 0.0]
const GOAL_LIMIT_LABELS: Array[String] = ["Kein Limit", "3 Tore", "5 Tore", "7 Tore", "10 Tore"]
const GOAL_LIMIT_VALUES: Array[int] = [0, 3, 5, 7, 10]
const MERCY_LABELS: Array[String] = ["Aus", "+3", "+5", "+7"]
const MERCY_VALUES: Array[int] = [0, 3, 5, 7]

@export var mode: int = DEFAULT_MODE
## Dev environment default: unlimited match time (index 3 in DURATION_VALUES).
@export var duration_sec: float = 0.0
@export var ball_cam_default: bool = true
## Dev-Overlay ist standardmäßig aus und ist kein Spieler-Option mehr.
## F3 bleibt als Dev-Hotkey erhalten.
@export var dev_overlay_enabled: bool = false
## Spec 2.4 mood and weather, individually switchable at runtime.
@export var time_of_day: int = EnvironmentManager.TimeOfDay.SUNNY_DAY
@export var weather: int = EnvironmentManager.Weather.CLEAR
## Spec 2.4 gimmicks, individually toggleable.
@export var gimmick_dolphin_waves: bool = false
@export var gimmick_dolphin_opponent: bool = false
@export var gimmick_ducks: bool = false
@export var gimmick_whale: bool = false
## Local split-screen setup: 2-4 human slots, remaining slots filled by bots.
@export_range(2, 4, 1) var local_players: int = 2
@export var fill_bots: bool = true
## Neues Mehrspieler-Setup: Spielerzahl, Split ja/nein und Mensch/Bot pro Slot.
@export_range(2, 4, 1) var multiplayer_players: int = 2
@export var multiplayer_split: bool = true
var multiplayer_human_slots: Array[bool] = [true, true, false, false]
## Gewaehltes Wasserfahrzeug pro Start-Slot (0=Delfin, 1=Jetski, 2=Hai).
const WATERCRAFT_SLOT_COUNT: int = 4
const WATERCRAFT_VARIANT_COUNT: int = 3
var watercraft_slots: Array[int] = [1, 2, 0, 1]
@export_range(0.0, 1.0, 0.01) var master_volume: float = 1.0
@export_range(0.0, 1.0, 0.01) var sfx_volume: float = 1.0
@export_range(0.0, 1.0, 0.01) var music_volume: float = 1.0
## Grafik/Kamera/Controller (WL-011).
@export_range(0, 2, 1) var graphics_quality: int = 2
@export_range(70.0, 130.0, 1.0) var camera_fov: float = 105.0
@export_range(5.0, 35.0, 1.0) var camera_stiffness: float = 18.0
@export_range(0.4, 2.0, 0.05) var look_sensitivity: float = 1.0
@export_range(0.02, 0.4, 0.01) var look_deadzone: float = 0.18
## Match-Regeln (WL-006).
@export var goal_limit: int = 5
@export var mercy_goal_diff: int = 5
## Accessibility / Präsentation (D06).
@export var reduce_motion: bool = false
@export var ui_sound_enabled: bool = true
@export var infinite_boost: bool = false
@export var auto_updates: bool = true
@export var radar_visible: bool = true
@export_range(0.8, 1.6, 0.05) var font_scale: float = 1.0


func set_mode(value: int) -> void:
	if mode == value:
		return
	mode = value
	settings_changed.emit()


func set_duration(value: float) -> void:
	if is_equal_approx(duration_sec, value):
		return
	duration_sec = value
	settings_changed.emit()


func set_ball_cam_default(value: bool) -> void:
	if ball_cam_default == value:
		return
	ball_cam_default = value
	settings_changed.emit()


func set_dev_overlay(enabled: bool) -> void:
	if dev_overlay_enabled == enabled:
		return
	dev_overlay_enabled = enabled
	settings_changed.emit()


func set_time_of_day(value: int) -> void:
	var clamped: int = clampi(value, 0, EnvironmentManager.TIME_LABELS.size() - 1)
	if time_of_day == clamped:
		return
	time_of_day = clamped
	settings_changed.emit()


func set_weather(value: int) -> void:
	var clamped: int = clampi(value, 0, EnvironmentManager.WEATHER_LABELS.size() - 1)
	if weather == clamped:
		return
	weather = clamped
	settings_changed.emit()


func set_local_players(value: int) -> void:
	var clamped: int = clampi(value, 2, 4)
	if local_players == clamped:
		return
	local_players = clamped
	settings_changed.emit()


func set_fill_bots(value: bool) -> void:
	if fill_bots == value:
		return
	fill_bots = value
	settings_changed.emit()


func set_multiplayer_players(value: int) -> void:
	var clamped: int = clampi(value, 2, 4)
	if multiplayer_players == clamped:
		return
	multiplayer_players = clamped
	settings_changed.emit()


func set_multiplayer_split(value: bool) -> void:
	if multiplayer_split == value:
		return
	multiplayer_split = value
	settings_changed.emit()


func set_slot_human(index: int, value: bool) -> void:
	if index < 0 or index >= multiplayer_human_slots.size():
		return
	if multiplayer_human_slots[index] == value:
		return
	multiplayer_human_slots[index] = value
	settings_changed.emit()


func is_slot_human(index: int) -> bool:
	return index >= 0 and index < multiplayer_human_slots.size() and multiplayer_human_slots[index]


func get_watercraft_slot(index: int) -> int:
	if index < 0 or index >= watercraft_slots.size():
		return 1
	return clampi(watercraft_slots[index], 0, WATERCRAFT_VARIANT_COUNT - 1)


func set_watercraft_slot(index: int, variant: int) -> void:
	if index < 0 or index >= watercraft_slots.size():
		return
	var clamped: int = clampi(variant, 0, WATERCRAFT_VARIANT_COUNT - 1)
	if watercraft_slots[index] == clamped:
		return
	watercraft_slots[index] = clamped
	settings_changed.emit()


func is_gimmick_enabled(index: int) -> bool:
	match index:
		GimmickManager.Gimmick.DOLPHIN_WAVES:
			return gimmick_dolphin_waves
		GimmickManager.Gimmick.DOLPHIN_OPPONENT:
			return gimmick_dolphin_opponent
		GimmickManager.Gimmick.DUCKS:
			return gimmick_ducks
		GimmickManager.Gimmick.WHALE:
			return gimmick_whale
	return false


func set_gimmick(index: int, enabled: bool) -> void:
	if is_gimmick_enabled(index) == enabled:
		return
	match index:
		GimmickManager.Gimmick.DOLPHIN_WAVES:
			gimmick_dolphin_waves = enabled
		GimmickManager.Gimmick.DOLPHIN_OPPONENT:
			gimmick_dolphin_opponent = enabled
		GimmickManager.Gimmick.DUCKS:
			gimmick_ducks = enabled
		GimmickManager.Gimmick.WHALE:
			gimmick_whale = enabled
		_:
			return
	settings_changed.emit()


func set_reduce_motion(enabled: bool) -> void:
	if reduce_motion == enabled:
		return
	reduce_motion = enabled
	settings_changed.emit()
	apply_all()


func set_language(value: int) -> void:
	language = clampi(value, 0, 1)
	WlI18n.set_language(language)
	settings_changed.emit()


func get_binding(action: String) -> int:
	if input_bindings.has(action):
		return int(input_bindings[action])
	if not InputMap.has_action(action):
		return 0
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			if key.physical_keycode != 0:
				return key.physical_keycode
	return 0


func set_binding(action: String, keycode: int) -> void:
	if keycode == 0 or not InputMap.has_action(action):
		return
	input_bindings[action] = keycode
	apply_input()
	settings_changed.emit()


func apply_input() -> void:
	for raw_action: Variant in input_bindings.keys():
		var action: StringName = StringName(String(raw_action))
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		var key_event: InputEventKey = InputEventKey.new()
		key_event.physical_keycode = int(input_bindings[raw_action])
		InputMap.action_add_event(action, key_event)


func set_graphics_quality(value: int) -> void:
	var clamped: int = clampi(value, 0, 2)
	if graphics_quality == clamped:
		return
	graphics_quality = clamped
	settings_changed.emit()
	apply_graphics(null)


func set_camera_fov(value: float) -> void:
	camera_fov = clampf(value, 70.0, 130.0)
	settings_changed.emit()
	_apply_camera()


func set_camera_stiffness(value: float) -> void:
	camera_stiffness = clampf(value, 5.0, 35.0)
	settings_changed.emit()
	_apply_camera()


func set_look_sensitivity(value: float) -> void:
	look_sensitivity = clampf(value, 0.4, 2.0)
	settings_changed.emit()
	_apply_camera()


func set_look_deadzone(value: float) -> void:
	look_deadzone = clampf(value, 0.02, 0.4)
	settings_changed.emit()
	_apply_camera()


func set_goal_limit(value: int) -> void:
	var clamped: int = clampi(value, 0, 20)
	if goal_limit == clamped:
		return
	goal_limit = clamped
	settings_changed.emit()


func set_mercy_goal_diff(value: int) -> void:
	var clamped: int = clampi(value, 0, 20)
	if mercy_goal_diff == clamped:
		return
	mercy_goal_diff = clamped
	settings_changed.emit()


func set_infinite_boost(enabled: bool) -> void:
	if infinite_boost == enabled:
		return
	infinite_boost = enabled
	settings_changed.emit()
	apply_all()


func set_auto_updates(enabled: bool) -> void:
	if auto_updates == enabled:
		return
	auto_updates = enabled
	settings_changed.emit()
	apply_all()


func set_radar_visible(enabled: bool) -> void:
	if radar_visible == enabled:
		return
	radar_visible = enabled
	settings_changed.emit()
	apply_all()


func set_font_scale(value: float) -> void:
	font_scale = clampf(value, 0.8, 1.6)
	WlType.set_font_scale(font_scale)
	settings_changed.emit()


func set_ui_sound(enabled: bool) -> void:
	if ui_sound_enabled == enabled:
		return
	ui_sound_enabled = enabled
	settings_changed.emit()
	apply_all()


func set_volume(bus: StringName, value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	match bus:
		&"Master":
			master_volume = clamped
		&"SFX":
			sfx_volume = clamped
		&"Music":
			music_volume = clamped
		_:
			return
	settings_changed.emit()
	apply_audio()


func get_volume(bus: StringName) -> float:
	match bus:
		&"Master":
			return master_volume
		&"SFX":
			return sfx_volume
		&"Music":
			return music_volume
	return 1.0


func duration_index() -> int:
	for index: int in range(DURATION_VALUES.size()):
		if is_equal_approx(DURATION_VALUES[index], duration_sec):
			return index
	return 1


func goal_limit_index() -> int:
	for index: int in range(GOAL_LIMIT_VALUES.size()):
		if GOAL_LIMIT_VALUES[index] == goal_limit:
			return index
	return 2


func mercy_index() -> int:
	for index: int in range(MERCY_VALUES.size()):
		if MERCY_VALUES[index] == mercy_goal_diff:
			return index
	return 2


## Flache Map für SettingsStore. Neue Optionen müssen hier und in
## load_from_user() ergänzt werden — die Reihenfolge ist egal.
func to_store_values() -> Dictionary:
	return {
		"audio/master": master_volume,
		"audio/sfx": sfx_volume,
		"audio/music": music_volume,
		"match/mode": mode,
		"match/duration": duration_sec,
		"match/local_players": local_players,
		"match/fill_bots": fill_bots,
		"match/mp_players": multiplayer_players,
		"match/mp_split": multiplayer_split,
		"match/mp_human_0": multiplayer_human_slots[0],
		"match/mp_human_1": multiplayer_human_slots[1],
		"match/mp_human_2": multiplayer_human_slots[2],
		"match/mp_human_3": multiplayer_human_slots[3],
		"match/watercraft_0": watercraft_slots[0],
		"match/watercraft_1": watercraft_slots[1],
		"match/watercraft_2": watercraft_slots[2],
		"match/watercraft_3": watercraft_slots[3],
		"ui/language": language,
		"input/steer_left": get_binding("steer_left"),
		"input/steer_right": get_binding("steer_right"),
		"input/throttle": get_binding("throttle"),
		"input/brake_reverse": get_binding("brake_reverse"),
		"input/jump": get_binding("jump"),
		"input/boost": get_binding("boost"),
		"input/ball_cam_toggle": get_binding("ball_cam_toggle"),
		"graphics/quality": graphics_quality,
		"camera/fov": camera_fov,
		"camera/stiffness": camera_stiffness,
		"controller/look_sensitivity": look_sensitivity,
		"controller/look_deadzone": look_deadzone,
		"match/goal_limit": goal_limit,
		"match/mercy_diff": mercy_goal_diff,
		"camera/ball_cam": ball_cam_default,
		"environment/time_of_day": time_of_day,
		"environment/weather": weather,
		"gimmicks/dolphin_waves": gimmick_dolphin_waves,
		"gimmicks/dolphin_opponent": gimmick_dolphin_opponent,
		"gimmicks/ducks": gimmick_ducks,
		"gimmicks/whale": gimmick_whale,
		"accessibility/reduce_motion": reduce_motion,
		"accessibility/ui_sound": ui_sound_enabled,
		"accessibility/font_scale": font_scale,
		"gameplay/infinite_boost": infinite_boost,
		"updates/auto": auto_updates,
		"ui/radar_visible": radar_visible,
	}


## Lädt user://wave_league.cfg. Fehlende/defekte Werte behalten die Defaults.
func load_from_user() -> void:
	var values: Dictionary = SettingsStore.read_values()
	if values.is_empty():
		return
	master_volume = _clamped_float(values.get("audio/master", master_volume), master_volume, 0.0, 1.0)
	sfx_volume = _clamped_float(values.get("audio/sfx", sfx_volume), sfx_volume, 0.0, 1.0)
	music_volume = _clamped_float(values.get("audio/music", music_volume), music_volume, 0.0, 1.0)
	mode = _clamped_int(values.get("match/mode", mode), mode, 0, 4)
	duration_sec = _clamped_float(values.get("match/duration", duration_sec), duration_sec, 0.0, 600.0)
	local_players = _clamped_int(values.get("match/local_players", local_players), local_players, 2, 4)
	fill_bots = _flag(values.get("match/fill_bots", fill_bots), fill_bots)
	multiplayer_players = _clamped_int(
		values.get("match/mp_players", multiplayer_players), multiplayer_players, 2, 4
	)
	multiplayer_split = _flag(values.get("match/mp_split", multiplayer_split), multiplayer_split)
	for index: int in range(multiplayer_human_slots.size()):
		multiplayer_human_slots[index] = _flag(
			values.get("match/mp_human_%d" % index, multiplayer_human_slots[index]),
			multiplayer_human_slots[index]
		)
	for index: int in range(watercraft_slots.size()):
		watercraft_slots[index] = _clamped_int(
			values.get("match/watercraft_%d" % index, watercraft_slots[index]),
			watercraft_slots[index],
			0,
			WATERCRAFT_VARIANT_COUNT - 1
		)
	language = _clamped_int(values.get("ui/language", language), language, 0, 1)
	WlI18n.set_language(language)
	for action: String in ["steer_left", "steer_right", "throttle", "brake_reverse", "jump", "boost", "ball_cam_toggle"]:
		var raw: Variant = values.get("input/" + action, 0)
		if raw is int and int(raw) != 0:
			input_bindings[action] = int(raw)
	apply_input()
	graphics_quality = _clamped_int(values.get("graphics/quality", graphics_quality), graphics_quality, 0, 2)
	camera_fov = _clamped_float(values.get("camera/fov", camera_fov), camera_fov, 70.0, 130.0)
	camera_stiffness = _clamped_float(values.get("camera/stiffness", camera_stiffness), camera_stiffness, 5.0, 35.0)
	look_sensitivity = _clamped_float(values.get("controller/look_sensitivity", look_sensitivity), look_sensitivity, 0.4, 2.0)
	look_deadzone = _clamped_float(values.get("controller/look_deadzone", look_deadzone), look_deadzone, 0.02, 0.4)
	goal_limit = _clamped_int(values.get("match/goal_limit", goal_limit), goal_limit, 0, 20)
	mercy_goal_diff = _clamped_int(values.get("match/mercy_diff", mercy_goal_diff), mercy_goal_diff, 0, 20)
	ball_cam_default = _flag(values.get("camera/ball_cam", ball_cam_default), ball_cam_default)
	time_of_day = _clamped_int(
		values.get("environment/time_of_day", time_of_day), time_of_day,
		0, EnvironmentManager.TIME_LABELS.size() - 1
	)
	weather = _clamped_int(
		values.get("environment/weather", weather), weather,
		0, EnvironmentManager.WEATHER_LABELS.size() - 1
	)
	gimmick_dolphin_waves = _flag(values.get("gimmicks/dolphin_waves", gimmick_dolphin_waves), gimmick_dolphin_waves)
	gimmick_dolphin_opponent = _flag(values.get("gimmicks/dolphin_opponent", gimmick_dolphin_opponent), gimmick_dolphin_opponent)
	gimmick_ducks = _flag(values.get("gimmicks/ducks", gimmick_ducks), gimmick_ducks)
	gimmick_whale = _flag(values.get("gimmicks/whale", gimmick_whale), gimmick_whale)
	reduce_motion = _flag(values.get("accessibility/reduce_motion", reduce_motion), reduce_motion)
	ui_sound_enabled = _flag(values.get("accessibility/ui_sound", ui_sound_enabled), ui_sound_enabled)
	font_scale = _clamped_float(values.get("accessibility/font_scale", font_scale), font_scale, 0.8, 1.6)
	infinite_boost = _flag(values.get("gameplay/infinite_boost", infinite_boost), infinite_boost)
	auto_updates = _flag(values.get("updates/auto", auto_updates), auto_updates)
	radar_visible = _flag(values.get("ui/radar_visible", radar_visible), radar_visible)
	WlType.set_font_scale(font_scale)


func save_to_user() -> void:
	SettingsStore.write_values(to_store_values())


static func _clamped_float(raw: Variant, fallback: float, min_value: float, max_value: float) -> float:
	if raw is float or raw is int:
		return clampf(float(raw), min_value, max_value)
	return clampf(fallback, min_value, max_value)


static func _clamped_int(raw: Variant, fallback: int, min_value: int, max_value: int) -> int:
	if raw is float or raw is int:
		return clampi(int(raw), min_value, max_value)
	return clampi(fallback, min_value, max_value)


static func _flag(raw: Variant, fallback: bool) -> bool:
	if raw is bool:
		return bool(raw)
	return fallback


## Pushes volume and camera defaults into the live systems. Safe to call while
## the game is paused or before the match scene is fully wired.
func apply_all(camera: MatchCamera = null) -> void:
	apply_audio()
	BlueprintBackdrop.motion_enabled = not reduce_motion
	WlUiAudio.enabled = ui_sound_enabled
	if camera != null:
		_camera_ref = camera
		camera.set_ball_cam_enabled(ball_cam_default)
	_apply_camera()


func _apply_camera() -> void:
	if _camera_ref == null or not is_instance_valid(_camera_ref):
		return
	_camera_ref.set("base_fov", camera_fov)
	_camera_ref.set("camera_stiffness", camera_stiffness)
	_camera_ref.set("max_look_yaw", 1.75 * look_sensitivity)
	_camera_ref.set("look_deadzone", look_deadzone)


## Water-Mesh-Auflösung an die Qualitätsstufe anpassen (0 = niedrig, 2 = hoch).
func apply_graphics(water: Node3D) -> void:
	var segments: Array[Vector2i] = [
		Vector2i(120, 96), Vector2i(180, 144), Vector2i(240, 195)
	]
	var target: Vector2i = segments[clampi(graphics_quality, 0, 2)]
	if water != null:
		if water.has_method("set_mesh_segments"):
			water.call("set_mesh_segments", target)
		else:
			water.set("mesh_segments", target)


func apply_audio() -> void:
	var audio: AudioManager = AudioManager.instance
	if audio == null:
		return
	audio.set_bus_volume(&"Master", master_volume)
	audio.set_bus_volume(&"SFX", sfx_volume)
	audio.set_bus_volume(&"Music", music_volume)
