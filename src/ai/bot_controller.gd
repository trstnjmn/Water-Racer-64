class_name BotController
extends Node
## Competitive but beatable 1v1 jet-ski opponent.
##
## The controller only writes into [member JetSki.controls]; the hull runs the
## exact same thrust, steering, buoyancy, boost, jump, flip and surface-contact
## code as the player. It predicts a ball intercept, picks a role (attack,
## shadow defense, clear, boost pickup, kickoff), shoots at a goal corner and
## uses jumps, flips and wall jumps for high balls.
##
## It is a [Node] so physics frames can be ordered explicitly: the controller
## runs before the hull and therefore acts on freshly written commands.

const TEAM_A: int = 0
const TEAM_B: int = 1
const BALL_DAMP: float = 0.06

enum Role {
	ATTACK,
	SHADOW,
	CLEAR,
	BOOST,
}

## Team this bot plays for. Team A defends the blue goal (-Z), Team B the orange
## goal (+Z).
@export var team: int = TEAM_B

@export_group("Attack")
## Distance the bot wants between itself and the ball before pushing it.
@export var attack_offset: float = 3.0
## Extra lateral room while looping around the ball.
@export var loop_side_offset: float = 6.0
## Minimum lateral clearance behind the ball that still counts as lined up.
@export var hit_lateral_threshold: float = 1.5
## Minimum heading alignment (dot product) before the bot burns boost.
@export var boost_alignment: float = 0.85
## Aim at a goal corner instead of the centre, offset from the post.
@export var shot_corner_inset: float = 2.0
## Distance from the intercept at which the bot commits to a power hit.
@export var shot_commit_distance: float = 14.0

@export_group("Defense")
## Ball distance to the own goal that makes the bot rotate back.
@export var defense_trigger_distance: float = 34.0
## How far goal-side of the ball the bot parks when defending.
@export var defense_offset: float = 3.0
## The bot clears instead of shadowing once the ball is this close to its goal.
@export var clear_distance: float = 18.0

@export_group("Prediction")
@export var prediction_step: float = 0.08
@export var prediction_max_horizon: float = 1.2
@export var prediction_speed: float = 18.0
@export var wall_restitution: float = 0.85

@export_group("Boost")
## Below this tank level the bot detours to a large pad when there is no pressure.
@export var boost_seek_threshold: float = 25.0
## Detour only if the ball is farther away than this.
@export var boost_seek_ball_distance: float = 22.0
@export var boost_min_percent_to_fire: float = 2.0

@export_group("Jump & Flip")
## Vertical ball distance at which the bot jumps for a high ball.
@export var jump_ball_height: float = 1.7
## Horizontal ball distance at which the bot jumps for a high ball.
@export var jump_ball_distance: float = 8.0
## Time after takeoff in which the bot attempts the second jump / flip.
@export var flip_window_sec: float = 0.75

@export_group("Recovery")
@export var stuck_speed_threshold: float = 1.2
@export var stuck_trigger_sec: float = 1.0
@export var wall_recovery_sec: float = 0.7
@export var capsize_pulse_sec: float = 0.35

## Heading error gain for the steering command.
@export var steer_gain: float = 1.6
## Air yaw gain used to keep the nose pointed at the target while airborne.
@export var air_yaw_gain: float = 1.2

var jet_ski: JetSki
var ball: RigidBody3D
var match_manager: MatchManager
var arena: WaveArena

var _stuck_timer: float = 0.0
var _wall_recovery_timer: float = 0.0
var _wall_recovery_steer: float = 0.0
var _capsize_pulse_timer: float = 0.0
var _jump_cooldown: float = 0.0
var _airborne_time: float = 0.0
var _flip_attempted: bool = false
var _bot_jump_active: bool = false
var _loop_active: bool = false
var _loop_side: float = 1.0
var _role: int = Role.ATTACK
var _pad_target: Node3D


func _ready() -> void:
	# Run before the hull's own physics tick so commands are never one frame late.
	process_physics_priority = -50


## Wires the bot to a hull, the ball, the match phase source and the arena.
func setup(
	ski: JetSki,
	ball_body: RigidBody3D,
	manager: MatchManager,
	wave_arena: WaveArena = null
) -> void:
	jet_ski = ski
	ball = ball_body
	match_manager = manager
	arena = wave_arena
	reset()


## Clears every transient recovery/jump timer. Called on kickoff resets.
func reset() -> void:
	_stuck_timer = 0.0
	_wall_recovery_timer = 0.0
	_wall_recovery_steer = 0.0
	_capsize_pulse_timer = 0.0
	_jump_cooldown = 0.0
	_airborne_time = 0.0
	_flip_attempted = false
	_bot_jump_active = false
	_loop_active = false
	_loop_side = 1.0
	_role = Role.ATTACK
	_pad_target = null
	if jet_ski != null:
		jet_ski.controls.reset()


func _physics_process(delta: float) -> void:
	if jet_ski == null:
		return

	var controls: JetSkiControls = jet_ski.controls
	controls.reset()

	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	_wall_recovery_timer = maxf(_wall_recovery_timer - delta, 0.0)
	_capsize_pulse_timer = maxf(_capsize_pulse_timer - delta, 0.0)

	if not _match_allows_play():
		_stuck_timer = 0.0
		_airborne_time = 0.0
		_flip_attempted = false
		return

	var water_contact: float = jet_ski.get_water_contact()
	var in_water: bool = water_contact > 0.02
	_update_airborne(delta, in_water)

	if jet_ski.is_capsized():
		_apply_capsize_recovery(controls)
		return

	if _wall_recovery_timer > 0.0:
		_apply_wall_recovery(controls)
		return

	if ball == null:
		_stuck_timer = 0.0
		return

	var ski_pos: Vector3 = jet_ski.global_position
	var ball_pos: Vector3 = ball.global_position
	var own_goal: Vector3 = Vector3(0.0, 0.0, _own_goal_z())
	var attack_goal: Vector3 = Vector3(0.0, 0.0, -_own_goal_z())
	var ball_distance: float = _flat(ball_pos - ski_pos).length()
	var horizon: float = clampf(ball_distance / prediction_speed, 0.15, prediction_max_horizon)
	var intercept: Vector3 = _predict_ball(horizon)

	_select_role(ski_pos, intercept, own_goal)
	var target: Vector3 = _role_target(intercept, ski_pos, own_goal, attack_goal)

	var local_forward: Vector3 = _flat(-jet_ski.global_transform.basis.z)
	if local_forward.length_squared() < 0.0001:
		local_forward = Vector3.FORWARD
	local_forward = local_forward.normalized()

	var to_target: Vector3 = _flat(target - ski_pos)
	if to_target.length_squared() < 0.01:
		to_target = _flat(attack_goal - ski_pos)
	if to_target.length_squared() < 0.01:
		to_target = local_forward
	to_target = to_target.normalized()

	var angle: float = local_forward.signed_angle_to(to_target, Vector3.UP)
	var abs_angle: float = absf(angle)
	var forward_speed: float = jet_ski.linear_velocity.dot(local_forward)
	var close_to_ball: bool = ball_distance < 6.0 and _role != Role.BOOST

	var active_steer_gain: float = steer_gain
	if close_to_ball:
		active_steer_gain = 0.9
	controls.steer = clampf(-angle * active_steer_gain, -1.0, 1.0)

	# The handbrake raises the yaw authority and lets the tail slide, which is
	# what the bot needs to swing back around the ball instead of orbiting it.
	if in_water:
		controls.handbrake = clampf((abs_angle - 1.0) / 0.6, 0.0, 1.0)

	# Committed hit: charge straight through with gentle steering only.
	var ball_dir: Vector3 = _flat(intercept - ski_pos)
	var ball_ahead: bool = false
	var charge_side: bool = false
	var push_dir: Vector3 = _shot_direction(intercept, attack_goal)
	if ball_dir.length_squared() > 0.0001:
		ball_dir = ball_dir.normalized()
		ball_ahead = local_forward.dot(ball_dir) > 0.7
		charge_side = _flat(ski_pos - intercept).dot(-push_dir) > 0.0
	var charging: bool = (
		_role != Role.BOOST
		and ball_distance < 9.0
		and ball_distance > 3.0
		and ball_ahead
		and charge_side
	)
	if charging:
		controls.steer = clampf(-angle * 0.35, -0.5, 0.5)

	_apply_throttle(controls, forward_speed, target, ski_pos, abs_angle, ball_distance, charging)
	_apply_boost(controls, local_forward, to_target, abs_angle, ball_distance, water_contact)
	_update_jump(controls, ski_pos, intercept, local_forward, angle, water_contact)
	if not in_water:
		_update_air_control(controls, angle)
	else:
		_update_stuck_recovery(controls, local_forward, ball_pos, ski_pos, delta)


func _match_allows_play() -> bool:
	if match_manager == null:
		return true
	if not match_manager.is_running():
		return false
	var phase: int = match_manager.get_phase()
	return phase == MatchManager.Phase.PLAYING or phase == MatchManager.Phase.OVERTIME


func _own_goal_z() -> float:
	return WaveArena.HALF_LENGTH if team == TEAM_B else -WaveArena.HALF_LENGTH


## Short forward simulation with gravity, damping and glass-wall reflection.
func _predict_ball(horizon: float) -> Vector3:
	var pos: Vector3 = ball.global_position
	var vel: Vector3 = ball.linear_velocity
	var radius: float = GameBall.BALL_RADIUS
	var x_limit: float = WaveArena.HALF_WIDTH - radius
	var z_limit: float = WaveArena.HALF_LENGTH - radius
	var ceiling: float = WaveArena.WALL_TOP - radius
	var elapsed: float = 0.0
	while elapsed < horizon:
		vel *= maxf(1.0 - BALL_DAMP * prediction_step, 0.0)
		vel.y -= 9.8 * prediction_step
		pos += vel * prediction_step
		if pos.x > x_limit:
			pos.x = 2.0 * x_limit - pos.x
			vel.x = -vel.x * wall_restitution
		elif pos.x < -x_limit:
			pos.x = -2.0 * x_limit - pos.x
			vel.x = -vel.x * wall_restitution
		if pos.z > z_limit:
			pos.z = 2.0 * z_limit - pos.z
			vel.z = -vel.z * wall_restitution
		elif pos.z < -z_limit:
			pos.z = -2.0 * z_limit - pos.z
			vel.z = -vel.z * wall_restitution
		if pos.y > ceiling:
			pos.y = 2.0 * ceiling - pos.y
			vel.y = -vel.y * wall_restitution
		elif pos.y < radius:
			pos.y = radius
			vel.y = absf(vel.y) * 0.4
		elapsed += prediction_step
	return pos


func _select_role(ski_pos: Vector3, intercept: Vector3, own_goal: Vector3) -> void:
	var own_distance: float = _flat(own_goal - intercept).length()
	var ball_distance: float = _flat(intercept - ski_pos).length()
	var boost: float = jet_ski.get_boost_percent()
	_pad_target = null

	if own_distance < clear_distance:
		_role = Role.CLEAR
		return
	if own_distance < defense_trigger_distance:
		_role = Role.SHADOW
		return
	if boost < boost_seek_threshold and ball_distance > boost_seek_ball_distance:
		_pad_target = _find_pad(ski_pos, intercept)
		if _pad_target != null:
			_role = Role.BOOST
			return
	_role = Role.ATTACK


## Nearest active large pad that lies roughly between the bot and the play.
func _find_pad(ski_pos: Vector3, intercept: Vector3) -> Node3D:
	if arena == null:
		return null
	var best: Node3D = null
	var best_score: float = INF
	for pad: Node3D in arena.get_boost_pads():
		if not bool(pad.get("large_pad")):
			continue
		if pad.has_method("is_on_cooldown") and bool(pad.call("is_on_cooldown")):
			continue
		var pad_pos: Vector3 = _flat(pad.global_position)
		var detour: float = (
			_flat(pad_pos - ski_pos).length()
			+ _flat(pad_pos - intercept).length() * 0.35
		)
		if detour < best_score:
			best_score = detour
			best = pad
	return best


func _role_target(
	intercept: Vector3,
	ski_pos: Vector3,
	own_goal: Vector3,
	attack_goal: Vector3
) -> Vector3:
	match _role:
		Role.BOOST:
			if _pad_target != null:
				return _pad_target.global_position
			return intercept
		Role.CLEAR:
			return _approach_target(
				intercept, ski_pos, _flat(intercept - own_goal).normalized(), defense_offset
			)
		Role.SHADOW:
			var shadow_dir: Vector3 = _flat(intercept - own_goal).normalized()
			var goal_line: Vector3 = _flat(own_goal - intercept)
			if goal_line.length_squared() > 0.0001:
				shadow_dir = -goal_line.normalized()
			return _approach_target(intercept, ski_pos, shadow_dir, defense_offset)
		_:
			return _approach_target(
				intercept, ski_pos, _shot_direction(intercept, attack_goal), attack_offset
			)


## Aim at whichever goal corner is closer to the ball, not the centre.
func _shot_direction(intercept: Vector3, attack_goal: Vector3) -> Vector3:
	var corner_x: float = (
		WaveArena.GOAL_WIDTH * 0.5 - shot_corner_inset
	) * (1.0 if intercept.x > 0.0 else -1.0)
	var corner: Vector3 = Vector3(corner_x, 0.0, attack_goal.z)
	var dir: Vector3 = _flat(corner - intercept)
	return dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD


## Returns the point the hull should drive to in order to end up behind the ball
## relative to [param push_dir]. Uses a persistent loop side so the approach does
## not flip between two targets and make the hull circle the ball.
func _approach_target(
	ball_pos: Vector3,
	ski_pos: Vector3,
	push_dir: Vector3,
	standoff: float
) -> Vector3:
	var back: Vector3 = -push_dir
	var from_ball: Vector3 = _flat(ski_pos - ball_pos)
	var along: float = from_ball.dot(back)
	var lateral: float = (from_ball - back * along).length()
	var ball_distance: float = from_ball.length()

	if along > 0.0 and lateral < hit_lateral_threshold + along * 0.5:
		_loop_active = false
		return ball_pos

	var right: Vector3 = push_dir.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	right = right.normalized()

	if _loop_active:
		if along > 0.5 or ball_distance > 30.0:
			_loop_active = false
	elif along < 0.0 and ball_distance < 30.0:
		_loop_active = true
		_loop_side = -1.0 if from_ball.dot(right) < 0.0 else 1.0

	if _loop_active:
		return ball_pos + right * _loop_side * loop_side_offset + back * standoff
	return ball_pos + back * standoff


func _apply_throttle(
	controls: JetSkiControls,
	forward_speed: float,
	target: Vector3,
	ski_pos: Vector3,
	abs_angle: float,
	ball_distance: float,
	charging: bool
) -> void:
	# No artificial 6-12 m/s cap: the bot is allowed to actually race. Only a
	# mild aim-based brake keeps it from sailing wide on a hard turn.
	var target_distance: float = _flat(target - ski_pos).length()
	var speed_limit: float = clampf(target_distance * 1.4, 8.0, 30.0)
	speed_limit *= clampf(1.0 - abs_angle / 3.5, 0.5, 1.0)
	if _role == Role.BOOST:
		speed_limit = minf(speed_limit, maxf(target_distance * 1.2, 6.0))
	if ball_distance < 4.0 and _role != Role.BOOST:
		speed_limit = minf(speed_limit, _flat(ball.linear_velocity).length() + 2.0)
	if charging:
		speed_limit = maxf(speed_limit, minf(ball_distance * 0.9, 10.0))

	if forward_speed < speed_limit:
		controls.throttle = 1.0
	else:
		controls.brake = clampf((forward_speed - speed_limit) / 4.0, 0.0, 1.0)


func _apply_boost(
	controls: JetSkiControls,
	local_forward: Vector3,
	to_target: Vector3,
	abs_angle: float,
	ball_distance: float,
	water_contact: float
) -> void:
	if _role == Role.BOOST or water_contact <= 0.05:
		return
	var alignment: float = local_forward.dot(to_target)
	var boost: float = jet_ski.get_boost_percent()
	if boost < boost_min_percent_to_fire:
		return
	var power_hit: bool = (
		_role == Role.ATTACK
		and ball_distance < shot_commit_distance
		and ball_distance > 4.0
	)
	var long_chase: bool = ball_distance > 20.0
	if alignment > boost_alignment and abs_angle < 0.35 and (power_hit or long_chase):
		controls.boost = true


func _update_airborne(delta: float, in_water: bool) -> void:
	if in_water:
		_airborne_time = 0.0
		_flip_attempted = false
		_bot_jump_active = false
	else:
		_airborne_time += delta


func _update_air_control(controls: JetSkiControls, angle: float) -> void:
	if _flip_attempted:
		return
	controls.air_yaw = clampf(-angle * air_yaw_gain, -1.0, 1.0)
	# Roll the belly back down when the hull tumbles upside down in the air.
	var hull_up: Vector3 = jet_ski.global_transform.basis.y
	if hull_up.y < 0.2:
		controls.air_roll = 1.0


## Jumps for a ball that floats out of normal reach and flips toward it in the
## air. A belly-planted wall or ceiling uses the hull's new surface jump.
func _update_jump(
	controls: JetSkiControls,
	ski_pos: Vector3,
	ball_pos: Vector3,
	local_forward: Vector3,
	angle: float,
	water_contact: float
) -> void:
	if _jump_cooldown > 0.0:
		return

	var to_ball: Vector3 = _flat(ball_pos - ski_pos)
	if to_ball.length_squared() < 0.0001:
		return
	var ball_distance: float = to_ball.length()
	var ball_alignment: float = local_forward.dot(to_ball.normalized())
	var ball_height: float = ball_pos.y - ski_pos.y

	if (
		ball_height > jump_ball_height
		and ball_distance < jump_ball_distance
		and ball_alignment > 0.35
		and (water_contact > 0.3 or jet_ski.is_belly_on_surface())
	):
		controls.jump = true
		_jump_cooldown = 0.3
		_flip_attempted = false
		_bot_jump_active = true
		return

	if (
		_bot_jump_active
		and not _flip_attempted
		and _airborne_time > 0.12
		and _airborne_time < flip_window_sec
		and ball_distance < jump_ball_distance + 4.0
		and ball_alignment > 0.35
	):
		controls.lean = 1.0
		controls.steer = clampf(-angle * 1.5, -1.0, 1.0)
		controls.jump = true
		_jump_cooldown = 0.3
		_flip_attempted = true
		_bot_jump_active = false


func _update_stuck_recovery(
	controls: JetSkiControls,
	local_forward: Vector3,
	ball_pos: Vector3,
	ski_pos: Vector3,
	delta: float
) -> void:
	var forward_speed: float = jet_ski.linear_velocity.dot(local_forward)
	if controls.throttle >= 0.5 and forward_speed < stuck_speed_threshold:
		_stuck_timer += delta
	else:
		_stuck_timer = maxf(_stuck_timer - delta * 2.0, 0.0)

	if _stuck_timer < stuck_trigger_sec:
		return

	_stuck_timer = 0.0
	_wall_recovery_timer = wall_recovery_sec
	var right: Vector3 = local_forward.cross(Vector3.UP)
	var side: float = 1.0
	if right.length_squared() > 0.0001:
		right = right.normalized()
		if _flat(ball_pos - ski_pos).dot(right) < 0.0:
			side = -1.0
	_wall_recovery_steer = side
	_apply_wall_recovery(controls)


## Short reverse burst with a steering kick to slide off a wall.
func _apply_wall_recovery(controls: JetSkiControls) -> void:
	controls.throttle = 0.0
	controls.brake = 0.85
	controls.steer = _wall_recovery_steer
	controls.boost = false
	controls.jump = jet_ski.is_belly_on_surface()


## Pulse the jump button; the hull interprets it as a self-righting kick while
## capsized in the water.
func _apply_capsize_recovery(controls: JetSkiControls) -> void:
	controls.throttle = 0.0
	controls.brake = 0.0
	controls.steer = 0.0
	controls.boost = false
	if _capsize_pulse_timer <= 0.0:
		controls.jump = true
		_capsize_pulse_timer = capsize_pulse_sec


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
