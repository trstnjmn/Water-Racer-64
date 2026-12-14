class_name MatchManager
extends Node
## Match flow for Wave League.
##
## Owns the phase state, score, clock and sudden-death overtime. The arena only
## reports which goal was crossed; this manager counts the goal for the opposing
## team, pauses briefly, then asks the arena for a clean kickoff reset and runs a
## short kickoff countdown. Team A defends the blue goal (index 0) and Team B the
## orange goal (index 1).

signal phase_changed(phase: int)
signal score_changed(team_a: int, team_b: int)
signal goal_scored(scoring_team: int)
signal match_ended(winner_team: int)
signal mode_changed(mode: int)

enum Phase {
	COUNTDOWN,
	PLAYING,
	GOAL_SCORED,
	OVERTIME,
	ENDED,
}

## Only the two modes the spec lists as first-phase are exposed.
enum Mode {
	TRAINING,
	ONE_V_ONE,
	BOT_VS_BOT,
	LOCAL_SPLIT,
}

const TEAM_A: int = 0
const TEAM_B: int = 1

@export_range(60.0, 600.0, 1.0) var match_duration_sec: float = 180.0
@export var initial_countdown_sec: float = 3.0
@export var kickoff_countdown_sec: float = 2.0
@export var goal_pause_sec: float = 1.5

var _arena: WaveArena
var _ball: RigidBody3D
var _jet_ski: JetSki
var _opponent_ski: JetSki
var _phase: int = Phase.COUNTDOWN
var _phase_timer: float = 0.0
var _time_remaining: float = 0.0
var _score_a: int = 0
var _score_b: int = 0
var _overtime_elapsed: float = 0.0
var _last_scoring_team: int = TEAM_A
var _winner: int = -1
var _sudden_death_goal: bool = false
var _last_countdown_second: int = -1
var _mode: int = Mode.ONE_V_ONE
## The menu owns this: the clock must not run before a match was started and
## must stop again while the main menu is shown.
var _running: bool = false


## Wires the match to the arena and its participants, then starts the kickoff.
## The opponent ski is optional so training scenes can run with one hull.
func setup(
	arena: WaveArena,
	ball: RigidBody3D,
	jet_ski: JetSki,
	opponent_ski: JetSki = null
) -> void:
	_arena = arena
	_ball = ball
	_jet_ski = jet_ski
	_opponent_ski = opponent_ski
	_score_a = 0
	_score_b = 0
	_time_remaining = match_duration_sec
	_overtime_elapsed = 0.0
	_winner = -1
	_sudden_death_goal = false

	if _arena != null:
		_arena.set_auto_kickoff(false)
		if not _arena.goal_scored.is_connected(_on_arena_goal):
			_arena.goal_scored.connect(_on_arena_goal)
		_arena.force_kickoff(false)

	_phase_timer = maxf(initial_countdown_sec, 0.0)
	_last_countdown_second = -1
	_running = true
	_set_phase(Phase.COUNTDOWN)
	_set_controls(false)
	score_changed.emit(_score_a, _score_b)


func get_mode() -> int:
	return _mode


func set_mode(mode: int) -> void:
	if _mode == mode:
		return
	_mode = mode
	mode_changed.emit(mode)


func set_opponent(ski: JetSki) -> void:
	_opponent_ski = ski


## Duration <= 0 means unlimited (training): the clock never expires.
func set_match_duration(sec: float) -> void:
	match_duration_sec = maxf(sec, 0.0)
	if not is_unlimited() and _phase == Phase.PLAYING:
		_time_remaining = minf(_time_remaining, match_duration_sec)


func is_unlimited() -> bool:
	return match_duration_sec <= 0.0


func can_pause() -> bool:
	return _running and _phase != Phase.ENDED


func set_match_running(running: bool) -> void:
	_running = running


## Full restart with the currently configured mode, opponent and duration.
func restart() -> void:
	if _arena == null or _ball == null or _jet_ski == null:
		push_warning("MatchManager.restart() called before setup().")
		return
	setup(_arena, _ball, _jet_ski, _opponent_ski)


func _process(delta: float) -> void:
	if not _running:
		return
	match _phase:
		Phase.COUNTDOWN:
			_phase_timer = maxf(_phase_timer - delta, 0.0)
			var second: int = int(ceil(_phase_timer))
			if second > 0 and second != _last_countdown_second:
				_last_countdown_second = second
				# Der alte Piepton wird durch die Voice-Clips ersetzt. Solange
				# keine Dateien liegen, liefert AudioManager Synth-Fallbacks.
				var voice: int = _voice_for_second(second)
				if voice >= 0:
					_play_cue(voice as AudioManager.Event, -4.0)
				else:
					_play_cue(AudioManager.Event.COUNTDOWN, -8.0)
			if _phase_timer <= 0.0:
				_set_phase(Phase.PLAYING)
				if _arena != null:
					_arena.drop_ball_for_kickoff()
				_set_controls(true)
				_play_cue(AudioManager.Event.VOICE_GO, -4.0)
		Phase.PLAYING:
			if not is_unlimited():
				_time_remaining = maxf(_time_remaining - delta, 0.0)
				if _time_remaining <= 0.0:
					_handle_time_expired()
		Phase.GOAL_SCORED:
			_phase_timer = maxf(_phase_timer - delta, 0.0)
			if _phase_timer <= 0.0:
				if _sudden_death_goal:
					_end_match(_last_scoring_team)
				else:
					_begin_kickoff_countdown()
		Phase.OVERTIME:
			_overtime_elapsed += delta
		Phase.ENDED:
			pass


func get_phase() -> int:
	return _phase


func get_phase_name() -> String:
	match _phase:
		Phase.COUNTDOWN:
			return "COUNTDOWN"
		Phase.PLAYING:
			return "PLAYING"
		Phase.GOAL_SCORED:
			return "GOAL_SCORED"
		Phase.OVERTIME:
			return "OVERTIME"
		Phase.ENDED:
			return "ENDED"
	return "UNKNOWN"


func get_time_remaining() -> float:
	return _time_remaining


func get_phase_time_left() -> float:
	return _phase_timer


func get_score_a() -> int:
	return _score_a


func get_score_b() -> int:
	return _score_b


func get_overtime_elapsed() -> float:
	return _overtime_elapsed


func get_winner() -> int:
	return _winner


func is_overtime() -> bool:
	return _phase == Phase.OVERTIME


# --- Dev panel triggers ---------------------------------------------------

## Scores for [param scoring_team]. Only effective in PLAYING / OVERTIME, the
## same guard the real goal signal uses.
func trigger_goal(scoring_team: int) -> void:
	_on_arena_goal(1 if scoring_team == TEAM_A else 0)


func trigger_overtime() -> void:
	_overtime_elapsed = 0.0
	_sudden_death_goal = false
	_set_phase(Phase.OVERTIME)
	_play_cue(AudioManager.Event.OVERTIME, -6.0)


func trigger_end_match(winner: int) -> void:
	_end_match(winner)


func reset_match_timer() -> void:
	_time_remaining = match_duration_sec


func _on_arena_goal(goal_index: int) -> void:
	if _phase != Phase.PLAYING and _phase != Phase.OVERTIME:
		return

	var scoring_team: int = TEAM_A if goal_index == 1 else TEAM_B
	if scoring_team == TEAM_A:
		_score_a += 1
	else:
		_score_b += 1
	_last_scoring_team = scoring_team
	_sudden_death_goal = _phase == Phase.OVERTIME

	goal_scored.emit(scoring_team)
	score_changed.emit(_score_a, _score_b)
	_play_cue(AudioManager.Event.GOAL, -4.0)
	_phase_timer = maxf(goal_pause_sec, 0.0)
	_set_controls(false)
	_set_phase(Phase.GOAL_SCORED)


func _handle_time_expired() -> void:
	_time_remaining = 0.0
	if _score_a == _score_b:
		_overtime_elapsed = 0.0
		_sudden_death_goal = false
		_set_phase(Phase.OVERTIME)
		_play_cue(AudioManager.Event.OVERTIME, -6.0)
	else:
		_end_match(TEAM_A if _score_a > _score_b else TEAM_B)


func _begin_kickoff_countdown() -> void:
	if _arena != null:
		_arena.force_kickoff(false)
	_phase_timer = maxf(kickoff_countdown_sec, 0.0)
	_last_countdown_second = -1
	_set_controls(false)
	_set_phase(Phase.COUNTDOWN)


func _end_match(winner_team: int) -> void:
	_winner = winner_team
	_sudden_death_goal = false
	_set_controls(false)
	_set_phase(Phase.ENDED)
	match_ended.emit(winner_team)
	_play_cue(AudioManager.Event.MATCH_END, -4.0)


## Countdown-Sekunde auf den passenden Announcer-Platzhalter abbilden.
func _voice_for_second(second: int) -> int:
	match second:
		3: return AudioManager.Event.VOICE_COUNT_3
		2: return AudioManager.Event.VOICE_COUNT_2
		1: return AudioManager.Event.VOICE_COUNT_1
	return -1


func _play_cue(event: AudioManager.Event, volume_db: float = -6.0) -> void:
	var audio: AudioManager = AudioManager.instance
	if audio != null:
		audio.play_ui(event, volume_db, 1.0)


func _set_controls(enabled: bool) -> void:
	if _jet_ski != null:
		_jet_ski.set_controls_enabled(enabled)
	if _opponent_ski != null:
		_opponent_ski.set_controls_enabled(enabled)


func _set_phase(phase: int) -> void:
	_phase = phase
	phase_changed.emit(phase)
	if OS.is_debug_build():
		print("Match phase: ", get_phase_name())
