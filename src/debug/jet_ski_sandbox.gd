extends Node3D
## Minimal playable jet-ski sandbox.
##
## Builds the water field, closed arena, playable ball, jet-ski prototype,
## environment, match camera, boost pads, match loop and HUD at runtime.
## No gimmicks or main menus.

const WATER_MESH_SCRIPT: GDScript = preload("res://src/water/water_mesh.gd")
const ARENA_SCRIPT: GDScript = preload("res://src/arena/arena.gd")
const GAME_BALL_SCRIPT: GDScript = preload("res://src/ball/game_ball.gd")
const JET_SKI_SCRIPT: GDScript = preload("res://src/jetski/jet_ski.gd")
const MATCH_CAMERA_SCRIPT: GDScript = preload("res://src/camera/match_camera.gd")
const MATCH_MANAGER_SCRIPT: GDScript = preload("res://src/match/match_manager.gd")
const MATCH_HUD_SCRIPT: GDScript = preload("res://src/ui/match_hud.gd")
const BOT_CONTROLLER_SCRIPT: GDScript = preload("res://src/ai/bot_controller.gd")

var _camera: Camera3D
var _water: MeshInstance3D
var _arena: Node3D
var _ball: RigidBody3D
var _jet_ski: RigidBody3D
var _opponent_ski: RigidBody3D
var _match_manager: Node
var _bot: Node
var _hud: CanvasLayer
var _simulation_time: float = 0.0


func _ready() -> void:
	_create_environment()
	_create_sun()
	_create_water()
	_create_arena()
	_create_ball()
	_create_jet_ski()
	_create_opponent_jet_ski()
	_create_camera()
	_bind_arena()
	_create_match()
	_create_bot()
	_create_hud()
	print("Jet-ski sandbox: W/Up throttle, S/Down brake/reverse, A/D or arrows steer, Space jump, Shift boost, Y camera toggle, right stick look, Esc quit. R kickoff reset. Boost pads float on the waves. 1v1 vs the orange bot.")


func _process(delta: float) -> void:
	_simulation_time += delta
	if _water != null:
		_water.call("set_simulation_time", _simulation_time)
	if _arena != null:
		_arena.call("set_simulation_time", _simulation_time)
	if _ball != null:
		_ball.call("set_simulation_time", _simulation_time)
	if _jet_ski != null:
		_jet_ski.call("set_simulation_time", _simulation_time)
	if _opponent_ski != null:
		_opponent_ski.call("set_simulation_time", _simulation_time)
	if _camera != null:
		_camera.call("set_simulation_time", _simulation_time)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.physical_keycode == KEY_ESCAPE:
			get_tree().quit()
		elif key.physical_keycode == KEY_R and _arena != null:
			_arena.call("force_kickoff")


func _create_environment() -> void:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.19, 0.42, 0.68)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.90)
	sky_material.ground_bottom_color = Color(0.04, 0.12, 0.18)
	sky_material.ground_horizon_color = Color(0.55, 0.70, 0.78)

	var sky: Sky = Sky.new()
	sky.sky_material = sky_material

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62, 0.78, 0.88)
	environment.fog_density = 0.004

	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)


func _create_sun() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	add_child(sun)


func _create_water() -> void:
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.set_script(WATER_MESH_SCRIPT)
	_water.set("animate", false)
	add_child(_water)


func _create_arena() -> void:
	_arena = Node3D.new()
	_arena.name = "WaveArena"
	_arena.set_script(ARENA_SCRIPT)
	add_child(_arena)


func _create_ball() -> void:
	_ball = RigidBody3D.new()
	_ball.name = "GameBall"
	_ball.set_script(GAME_BALL_SCRIPT)
	_ball.position = Vector3(0.0, 2.2, 0.0)
	add_child(_ball)


func _create_jet_ski() -> void:
	_jet_ski = RigidBody3D.new()
	_jet_ski.name = "JetSki"
	_jet_ski.set_script(JET_SKI_SCRIPT)
	_jet_ski.set("hull_color", Color(0.2, 0.55, 1.0))
	_jet_ski.position = Vector3(0.0, 1.2, -12.0)
	_jet_ski.rotation.y = PI
	add_child(_jet_ski)


func _create_opponent_jet_ski() -> void:
	_opponent_ski = RigidBody3D.new()
	_opponent_ski.name = "OpponentJetSki"
	_opponent_ski.set_script(JET_SKI_SCRIPT)
	_opponent_ski.set("is_player_controlled", false)
	_opponent_ski.set("hull_color", Color(1.0, 0.45, 0.12))
	_opponent_ski.position = Vector3(0.0, 1.2, 12.0)
	add_child(_opponent_ski)


func _create_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "MatchCamera"
	_camera.set_script(MATCH_CAMERA_SCRIPT)
	add_child(_camera)
	_camera.make_current()
	_camera.call("set_targets", _jet_ski, _ball)
	_camera.call("snap_to_target")


func _create_match() -> void:
	_match_manager = Node.new()
	_match_manager.name = "MatchManager"
	_match_manager.set_script(MATCH_MANAGER_SCRIPT)
	add_child(_match_manager)
	_match_manager.call("setup", _arena, _ball, _jet_ski, _opponent_ski)


func _create_bot() -> void:
	_bot = Node.new()
	_bot.name = "BotController"
	_bot.set_script(BOT_CONTROLLER_SCRIPT)
	add_child(_bot)
	_bot.call("setup", _opponent_ski, _ball, _match_manager)


func _create_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "MatchHUD"
	_hud.set_script(MATCH_HUD_SCRIPT)
	add_child(_hud)
	_hud.call("setup", _match_manager, _jet_ski)


func _bind_arena() -> void:
	_arena.call("set_participants", _ball, _jet_ski, _opponent_ski)
	_arena.connect("goal_scored", _on_goal_scored)
	_arena.connect("kickoff_started", _on_kickoff_started)


func _on_goal_scored(goal_index: int) -> void:
	print("Sandbox: goal event on side ", goal_index)


func _on_kickoff_started() -> void:
	if _bot != null:
		_bot.call("reset")
	if _camera != null:
		_camera.call("snap_to_target")
