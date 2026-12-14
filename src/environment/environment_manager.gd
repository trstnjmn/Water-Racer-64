class_name EnvironmentManager
extends Node
## Modular time-of-day and weather system for Wave League (Spec 2.4).
##
## Everything is applied at runtime on top of the existing authored coastline:
## the manager finds the WorldEnvironment / Sun / SkyFill that
## CoastalEnvironment built and only changes their parameters. No scene, shader,
## wave math or collision asset is modified.
##
## Weather effects: procedural rain particles following the camera, lighting and
## fog tint (which also darkens the water without a shader rebuild), storm gusts
## as physical forces on jet-ski and ball, and extra wave impulses through the
## existing WaveManager API. All state is driven by the shared simulation clock.

enum TimeOfDay {
	SUNNY_DAY,
	SUNSET_EVENING,
}

enum Weather {
	CLEAR,
	RAIN,
	STORM,
}

const WAVE_MANAGER_PATH: String = "/root/WaveManager"
const TIME_LABELS: Array[String] = ["Sonniger Tag", "Sonnenuntergang"]
const WEATHER_LABELS: Array[String] = ["Klar", "Regen", "Sturm"]

@export var rain_particle_count: int = 420
@export var storm_particle_count: int = 900
@export var rain_area_radius: float = 55.0
@export var rain_height: float = 28.0
@export var rain_velocity_min: float = 18.0
@export var rain_velocity_max: float = 26.0
## Peak lateral gust force on the 180 kg hull (~5 m/s^2 at the default).
@export var storm_wind_force: float = 900.0
## The 0.12 kg ball needs a far smaller force than the hull.
@export var ball_wind_scale: float = 0.002
@export var gust_period_sec: float = 3.5
@export var storm_impulse_interval_sec: float = 2.0
@export var storm_impulse_amplitude: float = 0.35
@export var storm_impulse_radius: float = 70.0
@export var storm_impulse_lifetime_sec: float = 4.0
@export var rain_ambience_volume_db: float = -16.0
@export var storm_ambience_volume_db: float = -12.0

var simulation_time: float = 0.0
## Im Hauptmenue keine Boen und keine neuen Wellen-Impulse.
var _simulation_enabled: bool = true

var _coast: Node3D
var _ski: JetSki
var _ball: GameBall
var _camera: Camera3D
var _waves: Node
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _rain: CPUParticles3D
var _time_of_day: int = TimeOfDay.SUNNY_DAY
var _weather: int = Weather.CLEAR
var _impulse_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20260414
	_waves = get_node_or_null(WAVE_MANAGER_PATH)
	_find_lighting()
	_build_rain()
	apply_state()


## Nullable references: a dev scene may omit any of these systems.
func setup(
	coast: Node3D,
	ski: JetSki,
	ball: GameBall,
	camera: Camera3D
) -> void:
	_coast = coast
	_ski = ski
	_ball = ball
	_camera = camera
	_find_lighting()


func set_simulation_time(clock: float) -> void:
	simulation_time = clock


func set_simulation_enabled(enabled: bool) -> void:
	_simulation_enabled = enabled


func get_time_of_day() -> int:
	return _time_of_day


func get_weather() -> int:
	return _weather


func set_time_of_day(value: int) -> void:
	_time_of_day = clampi(value, TimeOfDay.SUNNY_DAY, TimeOfDay.SUNSET_EVENING)
	apply_state()


func set_weather(value: int) -> void:
	_weather = clampi(value, Weather.CLEAR, Weather.STORM)
	apply_state()


## Re-applies lighting, rain, ambience and wave/wind settings for the current
## combination of time of day and weather.
func apply_state() -> void:
	_apply_lighting()
	_apply_rain()
	_apply_ambience()
	_impulse_timer = 0.0


func _find_lighting() -> void:
	if _coast == null or not is_instance_valid(_coast):
		return
	var world: WorldEnvironment = _coast.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		_environment = world.environment
		if _environment.sky != null:
			_sky_material = _environment.sky.sky_material as ProceduralSkyMaterial
	_sun = _coast.get_node_or_null("Sun") as DirectionalLight3D
	_fill = _coast.get_node_or_null("SkyFill") as DirectionalLight3D


func _apply_lighting() -> void:
	if _environment == null:
		return
	var sunset: bool = _time_of_day == TimeOfDay.SUNSET_EVENING
	var tint: float = 0.0
	match _weather:
		Weather.RAIN:
			tint = 0.55
		Weather.STORM:
			# Kaum dunkler als Regen: Sturm soll rauer wirken, aber das Wasser
			# lesbar lassen (alter Wert 0.85 liess es fast schwarz werden).
			tint = 0.65
		_:
			tint = 0.0

	var sky_top: Color = Color(0.10, 0.47, 0.94)
	var sky_horizon: Color = Color(0.72, 0.90, 1.0)
	var fog_color: Color = Color(0.74, 0.90, 0.99)
	var sun_color: Color = Color(1.0, 0.96, 0.87)
	var sun_energy: float = 1.8
	var sun_rotation: Vector3 = Vector3(-44.0, -141.0, 0.0)
	var ambient: float = 0.85
	var fog_density: float = 0.0016
	var brightness: float = 1.02
	var saturation: float = 1.08
	var glow: float = 0.35

	if sunset:
		sky_top = Color(0.24, 0.18, 0.42)
		sky_horizon = Color(1.0, 0.58, 0.32)
		fog_color = Color(0.95, 0.62, 0.48)
		sun_color = Color(1.0, 0.62, 0.34)
		sun_energy = 1.35
		# Low sun and stronger glow give warm, long reflections without fogging
		# the pitch enough to hide the ball.
		sun_rotation = Vector3(-14.0, -141.0, 0.0)
		ambient = 0.70
		fog_density = 0.0020
		brightness = 0.98
		saturation = 1.18
		glow = 0.55

	var overcast_top: Color = Color(0.07, 0.09, 0.13)
	var overcast_horizon: Color = Color(0.30, 0.34, 0.40)
	if _weather == Weather.RAIN or _weather == Weather.STORM:
		var storm: bool = _weather == Weather.STORM
		# Sturm nutzt dieselbe lesbare Regen-Palette, nur minimal dunkler.
		overcast_top = Color(0.14, 0.18, 0.24) if storm else Color(0.18, 0.22, 0.28)
		overcast_horizon = Color(0.48, 0.53, 0.60) if storm else Color(0.55, 0.60, 0.66)
		fog_color = fog_color.lerp(
			Color(0.42, 0.48, 0.55) if storm else Color(0.48, 0.54, 0.60), tint
		)
		fog_density = lerpf(fog_density, 0.0042 if storm else 0.0035, tint)
		brightness = lerpf(brightness, 0.90 if storm else 0.92, tint)
		saturation = lerpf(saturation, 0.82 if storm else 0.85, tint)
		glow = lerpf(glow, 0.30 if storm else 0.35, tint)
	else:
		fog_color = fog_color.lerp(Color(0.28, 0.32, 0.38), tint)
		fog_density = lerpf(fog_density, 0.0050, tint)
		brightness = lerpf(brightness, 0.85, tint)
		saturation = lerpf(saturation, 0.78, tint)
		glow = lerpf(glow, 0.25, tint)
	sun_energy = lerpf(sun_energy, sun_energy * 0.40, tint)
	ambient = lerpf(ambient, ambient * 0.60, tint)

	if _sky_material != null:
		_sky_material.sky_top_color = sky_top.lerp(overcast_top, tint)
		_sky_material.sky_horizon_color = sky_horizon.lerp(overcast_horizon, tint)
		_sky_material.sky_energy_multiplier = lerpf(1.05, 0.75, tint)
	_environment.ambient_light_energy = ambient
	_environment.fog_light_color = fog_color
	_environment.fog_density = fog_density
	_environment.fog_light_energy = lerpf(0.9, 0.65, tint)
	_environment.glow_intensity = glow
	_environment.adjustment_brightness = brightness
	_environment.adjustment_saturation = saturation
	if _sun != null:
		_sun.rotation_degrees = sun_rotation
		_sun.light_color = sun_color
		_sun.light_energy = sun_energy
	if _fill != null:
		_fill.light_energy = lerpf(0.30, 0.18, tint)


func _build_rain() -> void:
	_rain = CPUParticles3D.new()
	_rain.name = "WeatherRain"
	_rain.emitting = false
	_rain.amount = rain_particle_count
	_rain.lifetime = 1.4
	_rain.direction = Vector3(0.0, -1.0, 0.0)
	_rain.spread = 8.0
	_rain.gravity = Vector3(0.0, -24.0, 0.0)
	_rain.initial_velocity_min = rain_velocity_min
	_rain.initial_velocity_max = rain_velocity_max
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(rain_area_radius, 1.0, rain_area_radius)
	_rain.color = Color(0.78, 0.88, 0.98, 0.55)

	var drop_mesh: QuadMesh = QuadMesh.new()
	drop_mesh.size = Vector2(0.05, 0.8)
	var drop_material: StandardMaterial3D = StandardMaterial3D.new()
	drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	drop_material.albedo_color = Color(0.78, 0.88, 0.98, 0.55)
	drop_mesh.material = drop_material
	_rain.mesh = drop_mesh
	add_child(_rain)


func _apply_rain() -> void:
	if _rain == null:
		return
	var active: bool = _weather == Weather.RAIN or _weather == Weather.STORM
	_rain.emitting = active
	_rain.visible = active
	if _weather == Weather.STORM:
		_rain.amount = storm_particle_count
		_rain.spread = 16.0
		_rain.initial_velocity_min = rain_velocity_min * 1.3
		_rain.initial_velocity_max = rain_velocity_max * 1.3
	else:
		_rain.amount = rain_particle_count
		_rain.spread = 8.0
		_rain.initial_velocity_min = rain_velocity_min
		_rain.initial_velocity_max = rain_velocity_max


func _apply_ambience() -> void:
	var audio: AudioManager = AudioManager.instance
	if audio == null or not audio.has_method("play_weather_ambience"):
		return
	match _weather:
		Weather.RAIN:
			audio.play_weather_ambience(AudioManager.Event.WEATHER_RAIN, rain_ambience_volume_db)
		Weather.STORM:
			audio.play_weather_ambience(AudioManager.Event.WEATHER_STORM, storm_ambience_volume_db)
		_:
			audio.stop_weather_ambience()


func _physics_process(delta: float) -> void:
	if not _simulation_enabled or _weather != Weather.STORM:
		return
	_apply_gusts()
	_update_storm_impulses(delta)


## Two superimposed sine gusts give a changing lateral wind instead of constant
## drift. Forces stay well below the hull's thrust so the match stays playable.
func _apply_gusts() -> void:
	var phase: float = TAU * simulation_time / maxf(gust_period_sec, 0.1)
	var gust: float = sin(phase) * 0.6 + sin(phase * 2.7) * 0.4
	var wind: Vector3 = Vector3(1.0, 0.0, 0.35).normalized() * gust * storm_wind_force
	if _ski != null and is_instance_valid(_ski):
		_ski.apply_central_force(wind)
	if _ball != null and is_instance_valid(_ball):
		_ball.apply_central_force(wind * ball_wind_scale)


func _update_storm_impulses(delta: float) -> void:
	_impulse_timer -= delta
	if _impulse_timer > 0.0 or _waves == null:
		return
	_impulse_timer = storm_impulse_interval_sec
	if not _waves.has_method("register_dynamic_impulse"):
		return
	var angle: float = _rng.randf() * TAU
	var radius: float = _rng.randf() * 28.0
	var origin: Vector3 = Vector3(
		cos(angle) * radius, 0.0, sin(angle) * radius
	)
	_waves.call(
		"register_dynamic_impulse",
		origin,
		storm_impulse_amplitude,
		storm_impulse_radius,
		9.0,
		7.0,
		storm_impulse_lifetime_sec,
		Vector2.ZERO,
		simulation_time
	)


func _process(_delta: float) -> void:
	if _rain == null or not _rain.emitting or _camera == null:
		return
	if not is_instance_valid(_camera):
		return
	var position: Vector3 = _camera.global_position
	_rain.global_position = Vector3(position.x, rain_height, position.z)
