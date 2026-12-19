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
## Feuert bei jeder Countdown-Sekunde (3/2/1) für Overlay und Ansager.
signal countdown_tick(seconds: int)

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
	TWO_V_TWO,
	## Mehrspieler auf gemeinsamem Bildschirm, Mensch/Bot pro Slot.
	LOCAL,
}

const TEAM_A: int = 0
const TEAM_B: int = 1
const POSSESSION_WINDOW_SEC: float = 2.5
const SHOT_MIN_SPEED: float = 6.0
const SAVE_ZONE_LENGTH: float = 30.0

## Statistik pro Teilnehmer. Bleibt über Goal-Pausen erhalten und wird nur bei
## setup()/restart() zurückgesetzt.
class PlayerStats extends RefCounted:
	var ski: JetSki = null
	var label: String = ""
	var team: int = TEAM_A
	var goals: int = 0
	var shots: int = 0
	var saves: int = 0
	var possession_sec: float = 0.0
	var top_speed: float = 0.0
	var boost_used_sec: float = 0.0

@export_range(60.0, 600.0, 1.0) var match_duration_sec: float = 180.0
@export var initial_countdown_sec: float = 3.0
@export var kickoff_countdown_sec: float = 3.0
@export var goal_pause_sec: float = 1.5
## 0 = kein Tor-Limit. Das erste Team, das dieses Torziel erreicht, gewinnt.
@export_range(0, 20, 1) var goal_limit: int = 5
## 0 = Mercy aus. Bei diesem Tordifferenz-Vorsprung endet das Match sofort.
@export_range(0, 20, 1) var mercy_goal_diff: int = 5

var _arena: WaveArena
var _ball: RigidBody3D
var _team_a: Array[JetSki] = []
var _team_b: Array[JetSki] = []
var _phase: int = Phase.COUNTDOWN
var _phase_timer: float = 0.0
var _time_remaining: float = 0.0
var _score_a: int = 0
var _score_b: int = 0
var _overtime_elapsed: float = 0.0
var _last_scoring_team: int = TEAM_A
var _winner: int = -1
var _sudden_death_goal: bool = false
var _pending_end_winner: int = -1
var _last_countdown_second: int = -1

var _stats: Array[PlayerStats] = []
var _last_touch_ski: JetSki = null
var _last_touch_elapsed: float = POSSESSION_WINDOW_SEC
var _last_shooter: JetSki = null
var _last_shooter_team: int = TEAM_A
var _last_shooter_elapsed: float = 99.0
var _mode: int = Mode.ONE_V_ONE
## The menu owns this: the clock must not run before a match was started and
## must stop again while the main menu is shown.
var _running: bool = false


## Wires the match to the arena and its teams, then starts the kickoff.
## Team B may be empty so training scenes can run with one hull.
func setup(
	arena: WaveArena,
	ball: RigidBody3D,
	team_a: Array,
	team_b: Array = []
) -> void:
	_arena = arena
	_ball = ball
	_team_a = _as_jet_ski_array(team_a)
	_team_b = _as_jet_ski_array(team_b)
	_score_a = 0
	_score_b = 0
	_time_remaining = match_duration_sec
	_overtime_elapsed = 0.0
	_winner = -1
	_sudden_death_goal = false
	_pending_end_winner = -1
	_reset_stats()

	if _ball != null and not _ball.ball_touched.is_connected(_on_ball_touched):
		_ball.connect("ball_touched", Callable(self, "_on_ball_touched"))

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


## Aktualisiert die Teams ohne Score/Clock zurückzusetzen.
func set_teams(team_a: Array, team_b: Array) -> void:
	_team_a = _as_jet_ski_array(team_a)
	_team_b = _as_jet_ski_array(team_b)
	if _arena != null:
		_arena.call("set_participants", _ball, _team_a, _team_b)


static func _as_jet_ski_array(values: Array) -> Array[JetSki]:
	var result: Array[JetSki] = []
	for raw: Variant in values:
		if raw is JetSki:
			result.append(raw as JetSki)
	return result


## Kompatibilität für alte 1v1-Aufrufer: ersetzt Team B durch einen Gegner
## oder leert es bei null.
func set_opponent(ski: JetSki) -> void:
	var team_b: Array[JetSki] = []
	if ski != null:
		team_b.append(ski)
	set_teams(_team_a, team_b)


## Duration <= 0 means unlimited (training): the clock never expires.
func set_match_duration(sec: float) -> void:
	match_duration_sec = maxf(sec, 0.0)
	if not is_unlimited() and _phase == Phase.PLAYING:
		_time_remaining = minf(_time_remaining, match_duration_sec)


func is_unlimited() -> bool:
	return match_duration_sec <= 0.0


func can_pause() -> bool:
	return _running and _phase != Phase.ENDED


## False, solange das Hauptmenue aktiv ist: Bots und Goal-Trigger duerfen
## unter dem Menue nicht weiterlaufen, auch wenn die Phase PLAYING geblieben ist.
func is_running() -> bool:
	return _running


func set_match_running(running: bool) -> void:
	_running = running


## Full restart with the currently configured mode, opponent and duration.
func restart() -> void:
	if _arena == null or _ball == null or _team_a.is_empty():
		push_warning("MatchManager.restart() called before setup().")
		return
	setup(_arena, _ball, _team_a, _team_b)


func _process(delta: float) -> void:
	if not _running:
		return
	match _phase:
		Phase.COUNTDOWN:
			# Ein grosses erstes Frame-Delta (Weltaufbau, Audio-Synthese) darf
			# keine Ansager-Sekunde ueberspringen: den Schritt begrenzen, damit
			# 3-2-1 immer vollstaendig durchlaufen wird.
			_phase_timer = maxf(_phase_timer - minf(delta, 0.1), 0.0)
			var second: int = int(ceil(_phase_timer))
			if second > 0 and second != _last_countdown_second:
				_last_countdown_second = second
				_announce_countdown(second)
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
				if _pending_end_winner >= 0:
					_end_match(_pending_end_winner)
				elif _sudden_death_goal:
					_end_match(_last_scoring_team)
				else:
					_begin_kickoff_countdown()
		Phase.OVERTIME:
			_overtime_elapsed += delta
		Phase.ENDED:
			pass

	if _phase == Phase.PLAYING or _phase == Phase.OVERTIME:
		_sample_stats(delta)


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


func get_goal_limit() -> int:
	return goal_limit


func get_mercy_goal_diff() -> int:
	return mercy_goal_diff


## Wird vom Menü vor dem Kickoff gesetzt, ohne den laufenden Match-State zu
## verändern.
func set_rules(limit: int, mercy_diff: int) -> void:
	goal_limit = clampi(limit, 0, 20)
	mercy_goal_diff = clampi(mercy_diff, 0, 20)


func _reset_stats() -> void:
	_stats.clear()
	for team: int in [TEAM_A, TEAM_B]:
		var participants: Array[JetSki] = _team_a if team == TEAM_A else _team_b
		var prefix: String = "A" if team == TEAM_A else "B"
		for index: int in range(participants.size()):
			var stat: PlayerStats = PlayerStats.new()
			stat.ski = participants[index]
			stat.team = team
			stat.label = "%s%d" % [prefix, index + 1]
			_stats.append(stat)
	_last_touch_ski = null
	_last_touch_elapsed = POSSESSION_WINDOW_SEC
	_last_shooter = null
	_last_shooter_team = TEAM_A
	_last_shooter_elapsed = 99.0


func _find_stats(ski: JetSki) -> PlayerStats:
	for stat: PlayerStats in _stats:
		if stat.ski == ski:
			return stat
	return null


## Ballkontakt aus GameBall: Schüsse, Ballbesitz und Paraden.
func _on_ball_touched(ski_node: Node3D, ball_velocity: Vector3, position: Vector3) -> void:
	if not (ski_node is JetSki) or (_phase != Phase.PLAYING and _phase != Phase.OVERTIME):
		return
	var shooter: JetSki = ski_node as JetSki
	var stat: PlayerStats = _find_stats(shooter)
	if stat == null:
		return
	_last_touch_ski = shooter
	_last_touch_elapsed = 0.0

	var attack_z: float = -SAVE_ZONE_LENGTH if stat.team == TEAM_A else SAVE_ZONE_LENGTH
	var to_attack: Vector3 = Vector3(0.0, 0.0, attack_z) - position
	if to_attack.length_squared() > 0.01 and ball_velocity.dot(to_attack.normalized()) > SHOT_MIN_SPEED:
		stat.shots += 1
		_last_shooter = shooter
		_last_shooter_team = stat.team
		_last_shooter_elapsed = 0.0

	var own_z: float = SAVE_ZONE_LENGTH if stat.team == TEAM_A else -SAVE_ZONE_LENGTH
	var to_own: Vector3 = Vector3(0.0, 0.0, own_z) - position
	if (
		absf(position.z) > SAVE_ZONE_LENGTH * 0.5
		and to_own.length_squared() > 0.01
		and ball_velocity.dot(to_own.normalized()) > SHOT_MIN_SPEED
	):
		stat.saves += 1


func _sample_stats(delta: float) -> void:
	_last_touch_elapsed += delta
	_last_shooter_elapsed += delta
	if _last_touch_ski != null and _last_touch_elapsed <= POSSESSION_WINDOW_SEC:
		var touch_stat: PlayerStats = _find_stats(_last_touch_ski)
		if touch_stat != null:
			touch_stat.possession_sec += delta
	for stat: PlayerStats in _stats:
		if not is_instance_valid(stat.ski):
			continue
		stat.top_speed = maxf(stat.top_speed, stat.ski.linear_velocity.length())
		var controls: JetSkiControls = stat.ski.get("controls") as JetSkiControls
		if controls != null and controls.boost:
			stat.boost_used_sec += delta


func get_stats() -> Array[PlayerStats]:
	return _stats


func get_team_totals(team: int) -> Dictionary:
	var result: Dictionary = {"goals": 0, "shots": 0, "saves": 0, "possession_sec": 0.0}
	for stat: PlayerStats in _stats:
		if stat.team != team:
			continue
		result["goals"] = int(result["goals"]) + stat.goals
		result["shots"] = int(result["shots"]) + stat.shots
		result["saves"] = int(result["saves"]) + stat.saves
		result["possession_sec"] = float(result["possession_sec"]) + stat.possession_sec
	return result


# --- Dev panel triggers ---------------------------------------------------

## Scores for [param scoring_team]. Only effective in PLAYING / OVERTIME, the
## same guard the real goal signal uses.
func trigger_goal(scoring_team: int) -> void:
	_on_arena_goal(1 if scoring_team == TEAM_A else 0)


func trigger_overtime() -> void:
	_overtime_elapsed = 0.0
	_sudden_death_goal = false
	_pending_end_winner = -1
	_set_phase(Phase.OVERTIME)
	_play_cue(AudioManager.Event.OVERTIME, -6.0)


func trigger_end_match(winner: int) -> void:
	_end_match(winner)


func reset_match_timer() -> void:
	_time_remaining = match_duration_sec


func _on_arena_goal(goal_index: int) -> void:
	if not _running:
		return
	if _phase != Phase.PLAYING and _phase != Phase.OVERTIME:
		return

	var scoring_team: int = TEAM_A if goal_index == 1 else TEAM_B
	if scoring_team == TEAM_A:
		_score_a += 1
	else:
		_score_b += 1
	_last_scoring_team = scoring_team
	_sudden_death_goal = _phase == Phase.OVERTIME

	# Tor dem letzten Schützen zuschreiben, sonst dem letzten Ballkontakt.
	var scorer: PlayerStats = null
	if _last_shooter_team == scoring_team and _last_shooter_elapsed <= 8.0:
		scorer = _find_stats(_last_shooter)
	if scorer == null and _last_touch_ski != null:
		var touch: PlayerStats = _find_stats(_last_touch_ski)
		if touch != null and touch.team == scoring_team:
			scorer = touch
	if scorer != null:
		scorer.goals += 1

	goal_scored.emit(scoring_team)
	score_changed.emit(_score_a, _score_b)
	_play_cue(AudioManager.Event.GOAL, -4.0)

	_pending_end_winner = -1
	if _mode != Mode.TRAINING:
		var leader: int = TEAM_A if _score_a > _score_b else TEAM_B
		var diff: int = absi(_score_a - _score_b)
		if goal_limit > 0 and maxi(_score_a, _score_b) >= goal_limit:
			_pending_end_winner = leader
		elif mercy_goal_diff > 0 and diff >= mercy_goal_diff:
			_pending_end_winner = leader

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


## Einziger Ausgabepunkt fuer den Countdown: Overlay und Voice-Cue bleiben
## damit synchron, auch wenn ein Frame-Delta ungewoehnlich gross ist.
func _announce_countdown(second: int) -> void:
	countdown_tick.emit(second)
	# Der alte Piepton wird durch die Voice-Clips ersetzt. Solange keine
	# Dateien liegen, liefert AudioManager Synth-Fallbacks.
	var voice: int = _voice_for_second(second)
	if voice >= 0:
		_play_cue(voice as AudioManager.Event, -4.0)
	else:
		_play_cue(AudioManager.Event.COUNTDOWN, -8.0)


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
	for ski: JetSki in _team_a:
		if is_instance_valid(ski):
			ski.set_controls_enabled(enabled)
	for ski: JetSki in _team_b:
		if is_instance_valid(ski):
			ski.set_controls_enabled(enabled)


func _set_phase(phase: int) -> void:
	_phase = phase
	phase_changed.emit(phase)
	if DevTools.enabled:
		print("Match phase: ", get_phase_name())
