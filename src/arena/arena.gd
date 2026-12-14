class_name WaveArena
extends Node3D
## Closed Wave League arena built procedurally.
##
## A 100 x 65 m pitch surrounded by a tall glass enclosure with chamfered 45°
## corners, a ceiling for high air balls and two recessed goal boxes. Every wall
## reaches far below the deepest wave trough, so neither the ball nor the jet-ski
## can slip underneath the boards. Goal zones are plain detection areas: the
## arena only emits a goal event and performs a simple kickoff reset, leaving
## scoring, timers and match state to the match manager. A symmetric set of
## small and large boost pads floats on the shared wave surface.

signal goal_scored(goal_index: int)
signal kickoff_started

const BOOST_PAD_SCRIPT: GDScript = preload("res://src/arena/boost_pad.gd")
const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")

const FIELD_LENGTH: float = 100.0
const FIELD_WIDTH: float = 65.0
const KICKOFF_SPACING: float = 4.0
const HALF_LENGTH: float = FIELD_LENGTH * 0.5
const HALF_WIDTH: float = FIELD_WIDTH * 0.5

## Bright arcade team palette: Team A blue/cyan, Team B orange/red.
## Blueprint-Palette (D05): gleiche Farbsemantik wie UI und HUD.
const TEAM_BLUE: Color = WlPalette.TEAM_A
const TEAM_CYAN: Color = WlPalette.CYAN_SOFT
const TEAM_ORANGE: Color = WlPalette.TEAM_B
const TEAM_RED: Color = WlPalette.ORANGE
const TRIM_WHITE: Color = WlPalette.TEXT

## Chamfer size of the 45° corner walls.
const CHAMFER: float = 8.0
## The enclosure extends from below the deepest trough to above the play space.
const WALL_BOTTOM: float = -8.0
const WALL_TOP: float = 18.0
const WALL_HEIGHT: float = WALL_TOP - WALL_BOTTOM
const WALL_CENTER_Y: float = (WALL_TOP + WALL_BOTTOM) * 0.5
const WALL_THICKNESS: float = 0.6
const WALL_BAND_Y: float = 1.0

const GOAL_WIDTH: float = 14.0
const GOAL_BOTTOM: float = -1.5
const GOAL_TOP: float = 6.5
const GOAL_DEPTH: float = 4.0
## Goal zones start one ball radius behind the line, so a goal only counts once
## the ball centre has actually crossed it.
const BALL_CLEARANCE: float = 1.5
const GOAL_TRIGGER_DEPTH: float = 2.0

@export var wall_bounce: float = 0.2
@export var wall_friction: float = 0.12
## Arena-side auto kickoff. The match manager disables this and drives the
## goal pause plus kickoff countdown itself.
@export var auto_kickoff: bool = true
@export var kickoff_delay: float = 0.8
## Kickoff ball is hidden and frozen during the countdown, then dropped from
## above into a random point inside this central circle when play starts.
@export var kickoff_drop_radius: float = 12.0
@export var kickoff_drop_height: float = 14.0
@export var ball_countdown_position: Vector3 = Vector3(0.0, 30.0, 0.0)
## The player spawns in the blue (Team A) half and attacks the orange goal.
@export var jet_ski_kickoff_position: Vector3 = Vector3(0.0, 1.2, -12.0)
@export var jet_ski_kickoff_yaw: float = PI
## The opponent spawns in the orange (Team B) half facing the blue goal.
@export var opponent_kickoff_position: Vector3 = Vector3(0.0, 1.2, 12.0)
@export var opponent_kickoff_yaw: float = 0.0

var simulation_time: float = 0.0

var _external_time: bool = false
var _ball: RigidBody3D
var _team_a: Array[RigidBody3D] = []
var _team_b: Array[RigidBody3D] = []
var _kickoff_pending: bool = false
var _kickoff_timer: float = 0.0
var _goal_areas: Array[Area3D] = []
var _boost_pads: Array[Node3D] = []

var _wall_material: PhysicsMaterial
var _glass_material: StandardMaterial3D
var _frame_material: StandardMaterial3D
var _blue_material: StandardMaterial3D
var _orange_material: StandardMaterial3D
var _net_material: StandardMaterial3D


func _ready() -> void:
	_build_materials()
	_build_perimeter()
	_build_ceiling()
	_build_goals()
	_build_boost_pads()


func _process(delta: float) -> void:
	if not _external_time:
		simulation_time += delta
		_sync_pad_time()

	if not _kickoff_pending:
		return
	_kickoff_timer -= delta
	if _kickoff_timer <= 0.0:
		_kickoff_pending = false
		_perform_kickoff()


## Drives the floating boost pads from the shared simulation clock.
func set_simulation_time(time_sec: float) -> void:
	simulation_time = time_sec
	_external_time = true
	_sync_pad_time()


func _sync_pad_time() -> void:
	for pad: Node3D in _boost_pads:
		pad.call("set_simulation_time", simulation_time)


## Lets the match manager own the delay between a goal and the kickoff reset.
func set_auto_kickoff(enabled: bool) -> void:
	auto_kickoff = enabled
	if not enabled:
		_kickoff_pending = false
		_kickoff_timer = 0.0


## Registers all participants per team. Kickoff poses are derived from the
## exported base positions plus an index stagger, so 1v1 and 2v2 share one path.
func set_participants(ball: RigidBody3D, team_a: Array, team_b: Array) -> void:
	_ball = ball
	_team_a.clear()
	_team_b.clear()
	for raw: Variant in team_a:
		var ski: RigidBody3D = raw as RigidBody3D
		if is_instance_valid(ski):
			_team_a.append(ski)
	for raw: Variant in team_b:
		var ski_b: RigidBody3D = raw as RigidBody3D
		if is_instance_valid(ski_b):
			_team_b.append(ski_b)


## Compatibility helper for old single-opener 1v1 call sites.
func set_participants_1v1(
	ball: RigidBody3D,
	jet_ski: RigidBody3D,
	opponent_ski: RigidBody3D = null
) -> void:
	var team_a: Array[RigidBody3D] = []
	var team_b: Array[RigidBody3D] = []
	if jet_ski != null:
		team_a.append(jet_ski)
	if opponent_ski != null:
		team_b.append(opponent_ski)
	set_participants(ball, team_a, team_b)


## Resets ball and jet-skis immediately, skipping any pending kickoff delay.
## With [param drop_immediately] false the ball stays parked until the match
## countdown ends and [method drop_ball_for_kickoff] is called.
func force_kickoff(drop_immediately: bool = true) -> void:
	_kickoff_pending = false
	_kickoff_timer = 0.0
	_perform_kickoff()
	if drop_immediately:
		drop_ball_for_kickoff()


## Drops the ball from above into a random point of the central circle. Uses
## sqrt(randf()) so points are spread evenly over the area, not clumped in the
## middle, and unfreezes the body so it falls under gravity.
func drop_ball_for_kickoff() -> void:
	if _ball == null:
		return
	var angle: float = randf() * TAU
	var radius: float = kickoff_drop_radius * sqrt(randf())
	var drop_position: Vector3 = Vector3(
		cos(angle) * radius, kickoff_drop_height, sin(angle) * radius
	)
	if _ball is GameBall:
		(_ball as GameBall).reset_state(drop_position)
	else:
		_ball.global_position = drop_position
		_ball.linear_velocity = Vector3.ZERO
		_ball.angular_velocity = Vector3.ZERO
		_ball.sleeping = false
	_ball.freeze = false
	_ball.visible = true


## Hides and freezes the ball out of play while the kickoff countdown runs.
func _park_ball_for_countdown() -> void:
	if _ball == null:
		return
	if _ball is GameBall:
		(_ball as GameBall).reset_state(ball_countdown_position)
	else:
		_ball.global_position = ball_countdown_position
		_ball.linear_velocity = Vector3.ZERO
		_ball.angular_velocity = Vector3.ZERO
		_ball.sleeping = false
	_ball.freeze = true
	_ball.visible = false


func get_goal_zone_count() -> int:
	return _goal_areas.size()


func get_boost_pad_count() -> int:
	return _boost_pads.size()


## Live pad nodes for AI routing: position, large_pad and is_on_cooldown().
func get_boost_pads() -> Array[Node3D]:
	return _boost_pads


func _build_boost_pads() -> void:
	var large_positions: Array[Vector2] = [
		Vector2(-24.0, -38.0),
		Vector2(24.0, -38.0),
		Vector2(-24.0, 38.0),
		Vector2(24.0, 38.0),
	]
	var small_positions: Array[Vector2] = [
		Vector2(0.0, -20.0),
		Vector2(0.0, 20.0),
		Vector2(-28.0, 0.0),
		Vector2(28.0, 0.0),
		Vector2(-14.0, -10.0),
		Vector2(14.0, -10.0),
		Vector2(-14.0, 10.0),
		Vector2(14.0, 10.0),
	]

	for field_position: Vector2 in large_positions:
		_spawn_boost_pad(field_position, true)
	for field_position: Vector2 in small_positions:
		_spawn_boost_pad(field_position, false)


func _spawn_boost_pad(field_position: Vector2, large: bool) -> void:
	var pad: Node3D = Node3D.new()
	var size_name: String = "Large" if large else "Small"
	pad.name = "BoostPad%s%d" % [size_name, _boost_pads.size() + 1]
	pad.set_script(BOOST_PAD_SCRIPT)
	pad.set("large_pad", large)
	pad.position = Vector3(field_position.x, 0.0, field_position.y)
	add_child(pad)
	pad.call("set_simulation_time", simulation_time)
	_boost_pads.append(pad)


func _build_materials() -> void:
	_wall_material = PhysicsMaterial.new()
	_wall_material.bounce = wall_bounce
	_wall_material.friction = wall_friction

	_glass_material = StandardMaterial3D.new()
	_glass_material.albedo_color = WlPalette.alpha(WlPalette.CYAN, 0.12)
	_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_material.roughness = 0.06
	_glass_material.metallic = 0.10
	_glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass_material.emission_enabled = true
	_glass_material.emission = WlPalette.CYAN
	_glass_material.emission_energy_multiplier = 0.18

	_frame_material = StandardMaterial3D.new()
	_frame_material.albedo_color = WlPalette.CYAN_SOFT
	_frame_material.metallic = 0.30
	_frame_material.roughness = 0.25
	_frame_material.emission_enabled = true
	_frame_material.emission = WlPalette.CYAN
	_frame_material.emission_energy_multiplier = 0.35

	_blue_material = _make_emissive_material(TEAM_BLUE, 1.8)
	_orange_material = _make_emissive_material(TEAM_ORANGE, 1.8)

	_net_material = StandardMaterial3D.new()
	_net_material.albedo_color = WlPalette.alpha(WlPalette.CYAN_SOFT, 0.45)
	_net_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_net_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_net_material.cull_mode = BaseMaterial3D.CULL_DISABLED


func _make_emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _build_perimeter() -> void:
	var straight_length: float = FIELD_LENGTH - 2.0 * CHAMFER
	for side: int in [-1, 1]:
		var x: float = float(side) * (HALF_WIDTH + WALL_THICKNESS * 0.5)
		_add_wall(
			"SideWall%s" % ("Right" if side > 0 else "Left"),
			Vector3(WALL_THICKNESS, WALL_HEIGHT, straight_length),
			Vector3(x, WALL_CENTER_Y, 0.0),
			0.0
		)

	var end_half: float = HALF_WIDTH - CHAMFER
	var goal_half: float = GOAL_WIDTH * 0.5
	var end_segment_width: float = end_half - goal_half
	var end_segment_center: float = goal_half + end_segment_width * 0.5
	var lintel_height: float = WALL_TOP - GOAL_TOP
	var sill_height: float = GOAL_BOTTOM - WALL_BOTTOM

	for side: int in [-1, 1]:
		var z: float = float(side) * (HALF_LENGTH + WALL_THICKNESS * 0.5)
		for x_sign: int in [-1, 1]:
			_add_wall(
				"EndWall%s%d" % ["Front" if side > 0 else "Back", x_sign],
				Vector3(end_segment_width, WALL_HEIGHT, WALL_THICKNESS),
				Vector3(float(x_sign) * end_segment_center, WALL_CENTER_Y, z),
				0.0
			)
		_add_wall(
			"GoalLintel%s" % ("Front" if side > 0 else "Back"),
			Vector3(GOAL_WIDTH, lintel_height, WALL_THICKNESS),
			Vector3(0.0, GOAL_TOP + lintel_height * 0.5, z),
			0.0,
			false
		)
		_add_wall(
			"GoalSill%s" % ("Front" if side > 0 else "Back"),
			Vector3(GOAL_WIDTH, sill_height, WALL_THICKNESS),
			Vector3(0.0, WALL_BOTTOM + sill_height * 0.5, z),
			0.0,
			false
		)

	var corner_length: float = CHAMFER * sqrt(2.0)
	for x_sign: int in [-1, 1]:
		for z_sign: int in [-1, 1]:
			var start: Vector2 = Vector2(float(x_sign) * HALF_WIDTH, float(z_sign) * (HALF_LENGTH - CHAMFER))
			var end: Vector2 = Vector2(float(x_sign) * (HALF_WIDTH - CHAMFER), float(z_sign) * HALF_LENGTH)
			var direction: Vector2 = (end - start).normalized()
			var midpoint: Vector2 = (start + end) * 0.5
			var yaw: float = atan2(direction.x, direction.y)
			_add_wall(
				"CornerWall%d%d" % [x_sign, z_sign],
				Vector3(WALL_THICKNESS, WALL_HEIGHT, corner_length),
				Vector3(midpoint.x, WALL_CENTER_Y, midpoint.y),
				yaw
			)


func _build_ceiling() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Ceiling"
	body.position = Vector3(0.0, WALL_TOP + WALL_THICKNESS * 0.5, 0.0)
	body.physics_material_override = _wall_material

	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(FIELD_WIDTH + WALL_THICKNESS * 2.0, WALL_THICKNESS, FIELD_LENGTH + WALL_THICKNESS * 2.0)
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

	_add_box_visual(body, shape.size, _glass_material, Vector3.ZERO, false)


func _build_goals() -> void:
	for side: int in [-1, 1]:
		var goal_index: int = 0 if side < 0 else 1
		var z_center: float = float(side) * (HALF_LENGTH + GOAL_DEPTH * 0.5)
		var z_back: float = float(side) * (HALF_LENGTH + GOAL_DEPTH + WALL_THICKNESS * 0.5)
		var recess_height: float = GOAL_TOP - WALL_BOTTOM
		var recess_center_y: float = (GOAL_TOP + WALL_BOTTOM) * 0.5

		_add_wall(
			"GoalBack%d" % goal_index,
			Vector3(GOAL_WIDTH + WALL_THICKNESS * 2.0, recess_height, WALL_THICKNESS),
			Vector3(0.0, recess_center_y, z_back),
			0.0,
			false
		)
		for x_sign: int in [-1, 1]:
			_add_wall(
				"GoalSide%d%d" % [goal_index, x_sign],
				Vector3(WALL_THICKNESS, recess_height, GOAL_DEPTH),
				Vector3(float(x_sign) * (GOAL_WIDTH * 0.5 + WALL_THICKNESS * 0.5), recess_center_y, z_center),
				0.0,
				false
			)
		_add_wall(
			"GoalCeiling%d" % goal_index,
			Vector3(GOAL_WIDTH, WALL_THICKNESS, GOAL_DEPTH),
			Vector3(0.0, GOAL_TOP + WALL_THICKNESS * 0.5, z_center),
			0.0,
			false
		)

		var team_material: StandardMaterial3D = _blue_material if goal_index == 0 else _orange_material
		_add_goal_frame(side, team_material)
		_add_goal_line(side, team_material)
		_add_goal_net(side)
		_add_goal_area(goal_index, side)


func _add_wall(
	wall_name: String,
	wall_size: Vector3,
	wall_position: Vector3,
	yaw: float,
	add_trim: bool = true
) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = wall_name
	body.position = wall_position
	body.rotation.y = yaw
	body.physics_material_override = _wall_material

	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = wall_size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

	_add_box_visual(body, wall_size, _glass_material, Vector3.ZERO, false)

	if not add_trim:
		return

	var rail_height: float = 0.35
	_add_box_visual(
		body,
		Vector3(wall_size.x + 0.12, rail_height, wall_size.z + 0.12),
		_frame_material,
		Vector3(0.0, wall_size.y * 0.5 - rail_height * 0.5, 0.0),
		true
	)

	_add_wall_bands(body, wall_size)


## Team-coloured band at the water line: the half towards +Z glows orange,
## the half towards -Z glows blue, so each team's end reads instantly.
func _add_wall_bands(body: StaticBody3D, wall_size: Vector3) -> void:
	var band_height: float = 0.34
	var band_y: float = WALL_BAND_Y - WALL_CENTER_Y
	var along_z: bool = wall_size.z >= wall_size.x
	var span: float = wall_size.z if along_z else wall_size.x
	var half_span: float = span * 0.5
	for side: int in [-1, 1]:
		var offset: Vector3 = (
			Vector3(0.0, 0.0, half_span * 0.5 * float(side))
			if along_z
			else Vector3(half_span * 0.5 * float(side), 0.0, 0.0)
		)
		var world_z: float = body.to_global(offset).z
		var material: StandardMaterial3D = _orange_material if world_z > 0.0 else _blue_material
		var band_size: Vector3 = (
			Vector3(wall_size.x + 0.10, band_height, half_span)
			if along_z
			else Vector3(half_span, band_height, wall_size.z + 0.10)
		)
		_add_box_visual(body, band_size, material, Vector3(offset.x, band_y, offset.z), false)


func _add_goal_frame(side: int, material: StandardMaterial3D) -> void:
	var post_height: float = GOAL_TOP - GOAL_BOTTOM
	var post_z: float = float(side) * (HALF_LENGTH + 0.25)

	var pivot: Node3D = Node3D.new()
	pivot.name = "GoalFrame%d" % (0 if side < 0 else 1)
	pivot.position = Vector3(0.0, GOAL_BOTTOM, post_z)
	pivot.rotation.y = 0.0 if side < 0 else PI
	add_child(pivot)

	if MODEL_LOADER.attach(pivot, "goal_frame.glb", GOAL_WIDTH, 0.0) != null:
		return

	for x_sign: int in [-1, 1]:
		_add_box_visual(
			pivot,
			Vector3(0.6, post_height, 0.6),
			material,
			Vector3(float(x_sign) * GOAL_WIDTH * 0.5, post_height * 0.5, 0.0),
			true
		)

	_add_box_visual(
		pivot,
		Vector3(GOAL_WIDTH + 0.6, 0.6, 0.6),
		material,
		Vector3(0.0, post_height, 0.0),
		true
	)


## Glowing line across the goal mouth at water level so the target reads from
## across the pitch.
func _add_goal_line(side: int, material: StandardMaterial3D) -> void:
	_add_box_visual(
		self,
		Vector3(GOAL_WIDTH, 0.10, 0.45),
		material,
		Vector3(0.0, 0.12, float(side) * (HALF_LENGTH + 0.22)),
		false
	)


## Simple white net across the back of the recess.
func _add_goal_net(side: int) -> void:
	var net_z: float = float(side) * (HALF_LENGTH + GOAL_DEPTH - 0.30)
	var net_height: float = GOAL_TOP - GOAL_BOTTOM
	var net_center_y: float = (GOAL_TOP + GOAL_BOTTOM) * 0.5
	var columns: int = 11
	var rows: int = 6
	for index: int in range(columns):
		var x: float = -GOAL_WIDTH * 0.5 + GOAL_WIDTH * float(index) / float(columns - 1)
		_add_box_visual(
			self,
			Vector3(0.055, net_height, 0.055),
			_net_material,
			Vector3(x, net_center_y, net_z),
			false
		)
	for index: int in range(rows):
		var y: float = GOAL_BOTTOM + net_height * float(index) / float(rows - 1)
		_add_box_visual(
			self,
			Vector3(GOAL_WIDTH, 0.055, 0.055),
			_net_material,
			Vector3(0.0, y, net_z),
			false
		)


func _add_goal_area(goal_index: int, side: int) -> void:
	var area: Area3D = Area3D.new()
	area.name = "GoalZone%d" % goal_index
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.monitorable = false

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(GOAL_WIDTH - 0.6, GOAL_TOP - GOAL_BOTTOM - 0.4, GOAL_TRIGGER_DEPTH)

	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	area.add_child(collider)

	var trigger_distance: float = HALF_LENGTH + BALL_CLEARANCE + GOAL_TRIGGER_DEPTH * 0.5
	area.position = Vector3(0.0, (GOAL_TOP + GOAL_BOTTOM) * 0.5, float(side) * trigger_distance)
	add_child(area)

	area.body_entered.connect(_on_goal_body_entered.bind(goal_index))
	_goal_areas.append(area)


func _on_goal_body_entered(body: Node3D, goal_index: int) -> void:
	if _kickoff_pending:
		return
	if _ball != null and body != _ball:
		return
	if _ball == null and not (body is GameBall):
		return

	goal_scored.emit(goal_index)
	if OS.is_debug_build():
		print("GOAL! Ball crossed the %s goal line." % ("blue" if goal_index == 0 else "orange"))

	if auto_kickoff:
		_kickoff_pending = true
		_kickoff_timer = maxf(kickoff_delay, 0.0)


func _perform_kickoff() -> void:
	_park_ball_for_countdown()

	_reset_team(_team_a, jet_ski_kickoff_position, jet_ski_kickoff_yaw)
	_reset_team(_team_b, opponent_kickoff_position, opponent_kickoff_yaw)

	kickoff_started.emit()


## Staffelt die Teilnehmer eines Teams seitlich um den Anstoßpunkt.
func _reset_team(team: Array[RigidBody3D], base_position: Vector3, yaw: float) -> void:
	var count: int = team.size()
	for index: int in range(count):
		var ski: RigidBody3D = team[index]
		if not is_instance_valid(ski):
			continue
		var offset_x: float = (float(index) - (float(count) - 1.0) * 0.5) * KICKOFF_SPACING
		_reset_jet_ski(ski, base_position + Vector3(offset_x, 0.0, 0.0), yaw)


func _reset_jet_ski(ski: RigidBody3D, target_position: Vector3, yaw: float) -> void:
	if ski is JetSki:
		(ski as JetSki).reset_state(target_position, yaw)
		return
	ski.global_position = target_position
	ski.global_rotation = Vector3(0.0, yaw, 0.0)
	ski.linear_velocity = Vector3.ZERO
	ski.angular_velocity = Vector3.ZERO
	ski.sleeping = false
	ski.reset_physics_interpolation()


func _add_box_visual(
	parent: Node3D,
	visual_size: Vector3,
	material: StandardMaterial3D,
	local_position: Vector3,
	cast_shadow: bool
) -> void:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = visual_size
	visual.mesh = mesh
	visual.material_override = material
	visual.position = local_position
	visual.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(visual)
