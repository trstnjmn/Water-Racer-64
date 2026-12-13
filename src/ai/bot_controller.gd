class_name BotController
extends Node
## Simple, fair 1v1 jet-ski opponent.
##
## The controller only writes into [member JetSki.controls]; the hull runs the
## exact same thrust, steering, buoyancy, boost, jump and collision code as the
## player. It attacks the opponent goal, rotates back between the ball and its
## own goal when the ball gets dangerous, and recovers from capsize or a wall
## block. It never drives during the countdown or after the match ended.
##
## It is a [Node] so physics frames can be ordered explicitly: the controller
## runs before the hull and therefore acts on freshly written commands.

const TEAM_A: int = 0
const TEAM_B: int = 1

## Team this bot plays for. Team A defends the blue goal (-Z), Team B the orange
## goal (+Z).
@export var team: int = TEAM_B

@export_group("Attack")
## Distance the bot wants between itself and the ball before pushing it.
@export var attack_offset: float = 3.0
## Extra lateral room while looping around the ball.
@export var loop_side_offset: float = 6.0
## Minimum lateral clearance behind the ball that still counts as lined up.
## The tolerated offset grows with the distance behind the ball.
@export var hit_lateral_threshold: float = 1.5
## Minimum heading alignment (dot product) before the bot burns boost.
@export var boost_alignment: float = 0.9
## Do not waste boost when the ball is already closer than this. Boosting into
## the ball makes the hull overshoot and lose the touch, so it is reserved for
## long chases.
@export var boost_min_ball_distance: float = 20.0

@export_group("Defense")
## Ball distance to the own goal that makes the bot rotate back.
@export var defense_trigger_distance: float = 34.0
## How far goal-side of the ball the bot parks when defending.
@export var defense_offset: float = 3.0

@export_group("Jump & Flip")
## Horizontal ball distance at which the bot jumps for a high ball.
@export var jump_ball_distance: float = 5.0
## Minimum heading alignment (dot product) before a jump.
@export var jump_alignment: float = 0.88
## The ball must float at least this high above the hull before the bot jumps.
## Jumping at a ball that is already within normal hull reach only makes the
## hull sail over it.
@export var jump_ball_height: float = 1.7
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


func _ready() -> void:
	# Run before the hull's own physics tick so commands are never one frame late.
	process_physics_priority = -50


## Wires the bot to a hull, the ball and the match phase source.
func setup(ski: JetSki, ball_body: RigidBody3D, manager: MatchManager) -> void:
	jet_ski = ski
	ball = ball_body
	match_manager = manager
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
	var own_goal: Vector3 = Vector3(0.0, ball_pos.y, _own_goal_z())
	var attack_goal: Vector3 = Vector3(0.0, ball_pos.y, -_own_goal_z())

	var defending: bool = _flat(own_goal - ball_pos).length() < defense_trigger_distance
	var target: Vector3 = (
		_defense_target(ball_pos, ski_pos, own_goal)
		if defending
		else _attack_target(ball_pos, ski_pos, attack_goal)
	)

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
	var ball_distance: float = _flat(ball_pos - ski_pos).length()
	var close_to_ball: bool = ball_distance < 6.0
	var forward_speed: float = jet_ski.linear_velocity.dot(local_forward)

	# Steering gain fades near the ball so the hull cannot curve away from a ball
	# that is already within reach.
	var active_steer_gain: float = steer_gain
	if close_to_ball:
		active_steer_gain = 0.9
	controls.steer = clampf(-angle * active_steer_gain, -1.0, 1.0)

	# A hard turn is slow on a jet-ski. The handbrake raises the yaw authority
	# and lets the tail slide, which is what the bot needs to swing back around
	# the ball instead of orbiting it.
	if in_water:
		controls.handbrake = clampf((abs_angle - 1.0) / 0.6, 0.0, 1.0)

	# Committed hit: when the ball is ahead and the bot is on the correct side
	# (own-goal side of it), charge straight through. Gentle steering only, so
	# the hull cannot curve away at the last moment.
	var ball_dir: Vector3 = _flat(ball_pos - ski_pos)
	var ball_ahead: bool = false
	var charge_side: bool = false
	if ball_dir.length_squared() > 0.0001:
		ball_dir = ball_dir.normalized()
		ball_ahead = local_forward.dot(ball_dir) > 0.7
		var own_goal_dir: Vector3 = _flat(own_goal - ball_pos)
		if own_goal_dir.length_squared() > 0.0001:
			charge_side = _flat(ski_pos - ball_pos).dot(own_goal_dir.normalized()) > 0.0
	var charging: bool = ball_distance < 9.0 and ball_distance > 4.0 and ball_ahead and charge_side
	if charging:
		controls.steer = clampf(-angle * 0.35, -0.5, 0.5)

	# A jet-ski cannot turn while it is fast, and hard braking barely works while
	# the hull planes on its own bow wave. Speed is therefore tied to the aim and
	# to the distance: the bot slows down early instead of racing into the ball
	# and shooting past it.
	var target_distance: float = _flat(target - ski_pos).length()
	var speed_limit: float = clampf(target_distance * 0.9, 3.0, 12.0)
	speed_limit *= clampf(1.0 - abs_angle / 2.4, 0.35, 1.0)

	var ball_speed: float = _flat(ball.linear_velocity).length()
	if ball_distance < 14.0:
		speed_limit = minf(speed_limit, 6.0)
	if ball_distance < 4.0:
		# Dribble: match the ball's speed plus a small closing rate so touches
		# stay short taps instead of knocks that outrun the hull.
		speed_limit = minf(speed_limit, ball_speed + 1.2)
	if charging:
		speed_limit = maxf(speed_limit, minf(ball_distance * 0.8, 6.0))

	if forward_speed < speed_limit:
		controls.throttle = 1.0
		controls.brake = 0.0
	else:
		controls.throttle = 0.0
		controls.brake = clampf((forward_speed - speed_limit) / 3.0, 0.0, 1.0)

	var alignment: float = local_forward.dot(to_target)
	if (
		alignment > boost_alignment
		and abs_angle < 0.25
		and ball_distance > boost_min_ball_distance
		and forward_speed < speed_limit
		and water_contact > 0.05
		and jet_ski.get_boost_percent() > 5.0
	):
		controls.boost = true

	_update_jump(controls, ski_pos, ball_pos, local_forward, angle, water_contact)
	if not in_water:
		_update_air_control(controls, angle)
	else:
		_update_stuck_recovery(controls, local_forward, ball_pos, ski_pos, delta)


func _match_allows_play() -> bool:
	if match_manager == null:
		return true
	var phase: int = match_manager.get_phase()
	return phase == MatchManager.Phase.PLAYING or phase == MatchManager.Phase.OVERTIME


func _own_goal_z() -> float:
	return WaveArena.HALF_LENGTH if team == TEAM_B else -WaveArena.HALF_LENGTH


## Attack: drive to a point just behind the ball on the line to the enemy goal,
## then push through it. When the bot is on the goal side, it loops around the
## ball first instead of nudging it the wrong way.
func _attack_target(ball_pos: Vector3, ski_pos: Vector3, attack_goal: Vector3) -> Vector3:
	var push_dir: Vector3 = _flat(attack_goal - ball_pos)
	if push_dir.length_squared() < 0.0001:
		push_dir = Vector3.FORWARD
	return _approach_target(ball_pos, ski_pos, push_dir.normalized(), attack_offset)


## Defense: stand between the ball and the own goal. If already goal-side,
## drive straight through the ball to clear it away from the goal. The ball is
## pushed away from the own goal, so the push direction is the mirror image.
func _defense_target(ball_pos: Vector3, ski_pos: Vector3, own_goal: Vector3) -> Vector3:
	var push_dir: Vector3 = _flat(ball_pos - own_goal)
	if push_dir.length_squared() < 0.0001:
		push_dir = Vector3.BACK
	return _approach_target(ball_pos, ski_pos, push_dir.normalized(), defense_offset)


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

	# On the correct side and inside the push cone: drive through the ball. A
	# wide cone would let the hull clip the ball sideways and dribble it into its
	# own goal, so the tolerated lateral offset grows only slowly with depth.
	if along > 0.0 and lateral < hit_lateral_threshold + along * 0.5:
		_loop_active = false
		return ball_pos

	var right: Vector3 = push_dir.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	right = right.normalized()

	# Loop state: swing wide around the ball until the hull is properly behind
	# it, then line up on the goal line. The latch keeps the bot from flipping
	# between both targets and orbiting the ball.
	if _loop_active:
		if along > 0.5 or ball_distance > 30.0:
			_loop_active = false
	elif along < 0.0 and ball_distance < 30.0:
		_loop_active = true
		_loop_side = -1.0 if from_ball.dot(right) < 0.0 else 1.0

	if _loop_active:
		return ball_pos + right * _loop_side * loop_side_offset + back * standoff

	return ball_pos + back * standoff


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


## Jumps for a ball that floats out of normal reach and flips toward it in the
## air.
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
	to_ball = to_ball.normalized()
	var ball_alignment: float = local_forward.dot(to_ball)
	var ball_height: float = ball_pos.y - ski_pos.y

	# Jump only for a ball that floats clearly above normal hull reach; anything
	# lower is hit better with the hull on the water.
	if (
		water_contact > 0.3
		and ball_distance < jump_ball_distance
		and ball_alignment > jump_alignment
		and ball_height > jump_ball_height
	):
		controls.jump = true
		_jump_cooldown = 0.3
		_flip_attempted = false
		_bot_jump_active = true
		return

	# Only flip after a deliberate jump for a high ball. Wave hops must never
	# turn into flips, because a flip slams the hull forward out of control.
	if (
		_bot_jump_active
		and not _flip_attempted
		and _airborne_time > 0.12
		and _airborne_time < flip_window_sec
		and ball_distance < jump_ball_distance + 4.0
		and ball_alignment > 0.35
	):
		# A forward flip with a lateral component that follows the ball.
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
	# Steer the tail toward the ball so the reverse burst turns the nose back
	# into play instead of straight into the wall.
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
	controls.jump = false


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
