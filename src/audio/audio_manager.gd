class_name AudioManager
extends Node
## Central audio hub for Wave League.
##
## Every event first looks for an authored file under `res://assets/audio/`,
## falling back to a synthesized [AudioStreamWAV] so the game is audible and
## testable before any sound asset exists. Loops are 3D players parented to the
## emitter; one-shots come from a small positional pool.
##
## The project file cannot register autoloads for this task, so the sandbox
## instantiates one and every system reaches it through [member instance].

enum Event {
	ENGINE,
	BOOST,
	CARVE,
	SPLASH,
	BALL_HIT,
	COUNTDOWN,
	COUNTDOWN_GO,
	GOAL,
	OVERTIME,
	MATCH_END,
	BOOST_PAD,
	MUSIC,
	SHIP_HORN,
	WEATHER_RAIN,
	WEATHER_STORM,
	DUCK_QUACK,
	WHALE_RISE,
	CROWD,
	VOICE_COUNT_3,
	VOICE_COUNT_2,
	VOICE_COUNT_1,
	VOICE_GO,
	VOICE_GOAL,
	VOICE_BOOST,
	VOICE_CRASH,
	VOICE_WIN,
	VOICE_LOSE,
	VOICE_WRONG_WAY,
	VOICE_STARTUP,
	VOICE_WATERCRAFT_SELECT,
	VOICE_ARE_YOU_READY,
	VOICE_START_ENGINE,
	VOICE_GET_READY,
}

## Zustandsbasierte Music-Tracks aus dem Wave-Race-64-Platzhalter-Set.
enum MusicTrack {
	TITLE,
	OPTIONS,
	WATERCRAFT_SELECT,
	TRAINING,
	MATCH_SUNNY,
	MATCH_SUNSET,
	RESULTS_WIN,
	RESULTS_LOSE,
	SPLIT_RESULTS,
	MATCH_LOOP,
}

const MUSIC_TRACK_FILES: Array[String] = [
	"title_theme", "options", "watercraft_select", "dolphin_park",
	"sunny_beach", "sunset_bay", "place_1st", "place_2nd", "vs_finish",
	"match_loop",
]
const MUSIC_VOLUME_DB: float = -20.0
## Stimmen ca. 30 % leiser (0.7 linear ~ -3.1 dB), zentral fuer alle Voice-Cues.
const VOICE_VOLUME_LINEAR: float = 0.7

const VOICE_DIRECTORY: String = "res://assets/audio/voices/"
const SFX_DIRECTORY: String = "res://assets/audio/sfx/"
const MUSIC_DIRECTORY: String = "res://assets/audio/music/"
## Match-Tracks liegen in einem eigenen Ordner, damit neue Songs einfach
## ergaenzt werden koennen (siehe MATCH_TRACK_FILES).
const MATCH_MUSIC_DIRECTORY: String = "res://assets/audio/music/match/"
const MATCH_TRACK_FILES: Array[String] = ["dolphin_park", "sunny_beach", "sunset_bay"]
const PRERACE_VOICE_EVENTS: Array[int] = [
	int(Event.VOICE_ARE_YOU_READY),
	int(Event.VOICE_START_ENGINE),
	int(Event.VOICE_GET_READY),
]
const MIX_RATE: int = 22050
const POOL_SIZE: int = 12
const MUFFLED_BUS_NAME: StringName = &"WaterMuffled"
const SFX_BUS_NAME: StringName = &"SFX"
const MUSIC_BUS_NAME: StringName = &"Music"

## Global access point; null until the sandbox creates the manager.
static var instance: AudioManager = null

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer3D] = []
var _pool_index: int = 0
var _music_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer
var _prerace_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _crowd_player: AudioStreamPlayer
var _crowd_timer: Timer
var _music_track_current: int = -1
var _music_playlist: Array[int] = []
var _music_playlist_index: int = 0
var _music_fade_tween: Tween
var _music_duck_tween: Tween
var _music_duck_base_db: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _prerace_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_ui_event: int = -1
var _last_prerace_event: int = -1


func _ready() -> void:
	# Tweens/Timer dieses Knotens duerfen bei get_tree().paused nicht einfrieren:
	# sonst bleiben Music-Fade, Ducking und Crowd-Stop haengen.
	process_mode = Node.PROCESS_MODE_ALWAYS
	instance = self
	add_to_group(&"audio_manager")
	_rng.seed = 7717
	_prerace_rng.randomize()
	_setup_buses()
	_build_streams()
	_build_pool()


func _exit_tree() -> void:
	for player: AudioStreamPlayer3D in _pool:
		player.stop()
		player.stream = null
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	if _ui_player != null:
		_ui_player.stop()
		_ui_player.stream = null
	if _prerace_player != null:
		_prerace_player.stop()
		_prerace_player.stream = null
	if _horn_player != null:
		_horn_player.stop()
		_horn_player.stream = null
	if _ambience_player != null:
		_ambience_player.stop()
		_ambience_player.stream = null
	if _crowd_player != null:
		_crowd_player.stop()
		_crowd_player.stream = null
	if _crowd_timer != null:
		_crowd_timer.stop()
	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	if _music_duck_tween != null and _music_duck_tween.is_valid():
		_music_duck_tween.kill()
		var index: int = AudioServer.get_bus_index(String(MUSIC_BUS_NAME))
		if index >= 0:
			AudioServer.set_bus_volume_db(index, _music_duck_base_db)
	_streams.clear()
	if instance == self:
		instance = null


## Name of the low-pass bus used for muffled underwater/landing audio.
func get_muffled_bus() -> StringName:
	return MUFFLED_BUS_NAME


## Creates a looping 3D player attached to [param parent] and starts it.
func play_loop(
	event: Event,
	parent: Node3D,
	volume_db: float = -14.0
) -> AudioStreamPlayer3D:
	var stream: AudioStream = _streams.get(event) as AudioStream
	_enable_loop(stream)
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = "AudioLoop"
	player.stream = stream
	player.volume_db = volume_db
	player.bus = SFX_BUS_NAME
	player.unit_size = 7.0
	player.max_distance = 120.0
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	parent.add_child(player)
	player.play()
	return player


## Importierte Ogg/MP3-Loops haben loop=false in der .import-Datei; das zur
## Laufzeit zu setzen aendert kein Asset, verhindert aber den 10.7-s-Stopp des
## Motorsounds. Synth-Fallbacks (AudioStreamWAV) sind bereits LOOP_FORWARD.
func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


## Plays a pooled positional one-shot.
func play_one_shot(
	event: Event,
	world_position: Vector3,
	volume_db: float = -6.0,
	pitch_scale: float = 1.0
) -> void:
	var stream: AudioStream = _streams.get(event) as AudioStream
	if stream == null or _pool.is_empty():
		return
	var player: AudioStreamPlayer3D = _take_player()
	player.stream = stream
	player.global_position = world_position
	player.volume_db = volume_db
	player.pitch_scale = clampf(pitch_scale, 0.3, 3.0)
	player.play()


## Plays a non-positional UI/match cue (countdown, goal, overtime, end).
func play_ui(
	event: Event,
	volume_db: float = -8.0,
	pitch_scale: float = 1.0
) -> void:
	if _ui_player == null:
		_ui_player = AudioStreamPlayer.new()
		_ui_player.name = "UI"
		_ui_player.bus = SFX_BUS_NAME
		add_child(_ui_player)
	_ui_player.stream = _streams.get(event) as AudioStream
	var gain_db: float = volume_db
	if _is_voice_event(event):
		gain_db += linear_to_db(VOICE_VOLUME_LINEAR)
	_ui_player.volume_db = gain_db
	_ui_player.pitch_scale = clampf(pitch_scale, 0.3, 3.0)
	_last_ui_event = int(event)
	_ui_player.play()


## Alle Voice-Events liegen am Ende des Enums und werden gemeinsam gedämpft.
func _is_voice_event(event: Event) -> bool:
	return int(event) >= int(Event.VOICE_COUNT_3)


## Einmaliger Ansager beim Spielstart ("Wave Race").
func play_startup_voice() -> void:
	play_ui(Event.VOICE_STARTUP, -4.0, 1.0)


## Ansager beim Oeffnen der Fahrzeugauswahl ("Select your watercraft please").
func play_watercraft_select_voice() -> void:
	play_ui(Event.VOICE_WATERCRAFT_SELECT, -4.0, 1.0)


## Zufaellige Pre-Race-Zeile beim Matchstart ("Are you ready?", "Start your
## engine", "Get ready for the first race"). Eigener Player, damit der
## Countdown-Beat die Zeile nicht sofort abschneidet.
func play_random_prerace_voice() -> int:
	var pick_index: int = _prerace_rng.randi_range(0, PRERACE_VOICE_EVENTS.size() - 1)
	var event_id: int = PRERACE_VOICE_EVENTS[pick_index]
	_last_prerace_event = event_id
	if _prerace_player == null:
		_prerace_player = AudioStreamPlayer.new()
		_prerace_player.name = "PreraceAnnouncer"
		_prerace_player.bus = SFX_BUS_NAME
		add_child(_prerace_player)
	_prerace_player.stream = _streams.get(event_id) as AudioStream
	_prerace_player.volume_db = -4.0 + linear_to_db(VOICE_VOLUME_LINEAR)
	_prerace_player.pitch_scale = 1.0
	_prerace_player.play()
	return event_id


func get_last_ui_event() -> int:
	return _last_ui_event


func get_last_prerace_event() -> int:
	return _last_prerace_event


## Non-positional ship horn. A distant warning must stay audible regardless of
## how far offshore the ship is, so this deliberately bypasses the positional
## one-shot pool (and its inverse-distance attenuation). It also gets its own
## player so countdown / goal cues are not interrupted.
## Looping rain / storm ambience. Uses the authored file when present and a
## synthesized filtered-noise fallback otherwise, so weather never needs an
## audio asset to be audible.
func play_weather_ambience(event: Event, volume_db: float = -16.0) -> void:
	if _ambience_player == null:
		_ambience_player = AudioStreamPlayer.new()
		_ambience_player.name = "WeatherAmbience"
		_ambience_player.bus = SFX_BUS_NAME
		add_child(_ambience_player)
	var stream: AudioStream = _streams.get(event) as AudioStream
	if stream == null:
		return
	if _ambience_player.stream == stream and _ambience_player.playing:
		_ambience_player.volume_db = volume_db
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = volume_db
	_ambience_player.play()


func stop_weather_ambience() -> void:
	if _ambience_player != null:
		_ambience_player.stop()


func play_horn(volume_db: float = -2.0) -> void:
	if _horn_player == null:
		_horn_player = AudioStreamPlayer.new()
		_horn_player.name = "ShipHorn"
		_horn_player.bus = SFX_BUS_NAME
		add_child(_horn_player)
	_horn_player.stream = _streams.get(Event.SHIP_HORN) as AudioStream
	_horn_player.volume_db = volume_db
	_horn_player.play()


## Einziger Aufbauort des Music-Players, inkl. Rotation bei Track-Ende.
func _ensure_music_player() -> AudioStreamPlayer:
	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.name = "Music"
		_music_player.bus = MUSIC_BUS_NAME
		add_child(_music_player)
		_music_player.finished.connect(_on_music_finished)
	return _music_player


## Starts (or restarts) the non-positional music/ambience stream.
func play_music(event: Event = Event.MUSIC, volume_db: float = -18.0) -> void:
	var player: AudioStreamPlayer = _ensure_music_player()
	player.stream = _streams.get(event) as AudioStream
	player.volume_db = volume_db
	player.play()


## Playlist pro Spielzustand: wenn ein Track endet, wechselt die Musik zum
## naechsten Titel statt in Stille zu laufen.
func _playlist_for(track: int) -> Array[int]:
	match track:
		MusicTrack.OPTIONS:
			return [MusicTrack.OPTIONS]
		MusicTrack.TITLE:
			return [MusicTrack.TITLE]
		MusicTrack.WATERCRAFT_SELECT:
			return [MusicTrack.WATERCRAFT_SELECT]
		MusicTrack.TRAINING:
			return [MusicTrack.TRAINING]
		MusicTrack.MATCH_SUNNY:
			return [MusicTrack.MATCH_SUNNY]
		MusicTrack.MATCH_SUNSET:
			return [MusicTrack.MATCH_SUNSET]
		_:
			return [track]


## Spielt einen zustandsbasierten Music-Track mit sanftem Fade-in und setzt die
## Playlist fuer diesen Zustand. Ein bereits laufender Track wird nicht neu gestartet.
func play_music_track(track: int, fade_sec: float = 0.8) -> void:
	var index: int = clampi(track, 0, MUSIC_TRACK_FILES.size() - 1)
	if index == _music_track_current and _music_player != null and _music_player.playing:
		return
	_music_playlist = _playlist_for(index)
	_music_playlist_index = maxi(_music_playlist.find(index), 0)
	_start_track(index, fade_sec)


func _start_track(index: int, fade_sec: float) -> void:
	var path: String = _track_path(index)
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer = _ensure_music_player()
	_music_track_current = index
	player.stream = stream
	player.play()
	if fade_sec <= 0.0:
		player.volume_db = MUSIC_VOLUME_DB
		return
	player.volume_db = -60.0
	if _music_fade_tween != null and _music_fade_tween.is_valid():
		_music_fade_tween.kill()
	_music_fade_tween = create_tween()
	_music_fade_tween.tween_property(player, "volume_db", MUSIC_VOLUME_DB, fade_sec)


func _on_music_finished() -> void:
	if _music_playlist.is_empty():
		if _music_track_current >= 0:
			_start_track(_music_track_current, 0.8)
		else:
			play_music()
		return
	_music_playlist_index += 1
	if _music_playlist_index >= _music_playlist.size():
		if _is_match_track(_music_track_current):
			play_random_match_track(0.8)
			return
		_music_playlist_index = 0
	_start_track(_music_playlist[_music_playlist_index], 0.8)


func _is_match_track(track: int) -> bool:
	return track == MusicTrack.TRAINING or track == MusicTrack.MATCH_SUNNY or track == MusicTrack.MATCH_SUNSET


func _track_path(index: int) -> String:
	if index == MusicTrack.TRAINING or index == MusicTrack.MATCH_SUNNY or index == MusicTrack.MATCH_SUNSET:
		return MATCH_MUSIC_DIRECTORY + MUSIC_TRACK_FILES[index] + ".ogg"
	return MUSIC_DIRECTORY + MUSIC_TRACK_FILES[index] + ".ogg"


## Zufaellige, gemischte Reihenfolge der drei Match-Songs. Ein Track wird
## hoechstens einmal pro Runde gespielt; danach wird neu gemischt.
func play_random_match_track(fade_sec: float = 0.8) -> void:
	var playlist: Array[int] = [
		MusicTrack.TRAINING, MusicTrack.MATCH_SUNNY, MusicTrack.MATCH_SUNSET
	]
	playlist.shuffle()
	_music_playlist = playlist
	_music_playlist_index = 0
	_start_track(playlist[0], fade_sec)


func current_music_track() -> int:
	return _music_track_current


## Duckt den Music-Bus kurz (Torfeier/Goal-Cam). Ein laufender Duck wird
## zuerst auf seinen Ursprungswert zurueckgesetzt, damit sich die Daempfung
## bei mehreren Toren nicht aufsummiert (Musik wurde sonst dauerhaft leiser).
func duck_music(amount_db: float = -8.0, hold_sec: float = 0.9) -> void:
	var index: int = AudioServer.get_bus_index(String(MUSIC_BUS_NAME))
	if index < 0:
		return
	if _music_duck_tween != null and _music_duck_tween.is_valid():
		_music_duck_tween.kill()
		AudioServer.set_bus_volume_db(index, _music_duck_base_db)
	var base_db: float = AudioServer.get_bus_volume_db(index)
	_music_duck_base_db = base_db
	var ducked_db: float = base_db + minf(amount_db, 0.0)
	var setter: Callable = func(value: float) -> void: AudioServer.set_bus_volume_db(index, value)
	_music_duck_tween = create_tween()
	_music_duck_tween.tween_method(setter, base_db, ducked_db, 0.12)
	_music_duck_tween.tween_interval(maxf(0.0, hold_sec))
	_music_duck_tween.tween_method(setter, ducked_db, base_db, 0.45)


## Kurzer People-/Jubel-Loop unter der Torfeier. Der Timer laeuft mit
## PROCESS_MODE_ALWAYS und ignoriert time_scale, damit der Loop auch beim
## Pausieren waehrend der Torfeier zuverlaessig gestoppt wird.
func play_crowd(duration_sec: float = 1.8) -> void:
	if _crowd_player == null:
		_crowd_player = AudioStreamPlayer.new()
		_crowd_player.name = "Crowd"
		_crowd_player.bus = SFX_BUS_NAME
		add_child(_crowd_player)
	var stream: AudioStream = _streams.get(Event.CROWD) as AudioStream
	if stream == null:
		return
	if _crowd_timer == null:
		_crowd_timer = Timer.new()
		_crowd_timer.name = "CrowdTimer"
		_crowd_timer.one_shot = true
		_crowd_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		_crowd_timer.ignore_time_scale = true
		add_child(_crowd_timer)
		_crowd_timer.timeout.connect(_on_crowd_timeout)
	_crowd_player.stream = stream
	_crowd_player.volume_db = -14.0
	_crowd_player.play()
	_crowd_timer.start(maxf(0.1, duration_sec))


func _on_crowd_timeout() -> void:
	if _crowd_player != null:
		_crowd_player.stop()


func _take_player() -> AudioStreamPlayer3D:
	for player: AudioStreamPlayer3D in _pool:
		if not player.playing:
			return player
	var fallback: AudioStreamPlayer3D = _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	return fallback


func _build_pool() -> void:
	for index: int in range(POOL_SIZE):
		var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		player.name = "OneShot%d" % index
		player.bus = SFX_BUS_NAME
		player.unit_size = 8.0
		player.max_distance = 110.0
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(player)
		_pool.append(player)


func _setup_buses() -> void:
	# Each bus is created independently so a partially set up AudioServer still
	# ends up with all three volume channels.
	for bus_name: StringName in [SFX_BUS_NAME, MUSIC_BUS_NAME, MUFFLED_BUS_NAME]:
		if AudioServer.get_bus_index(String(bus_name)) >= 0:
			continue
		var index: int = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, String(bus_name))
		AudioServer.set_bus_send(index, &"Master")

	var muffled_index: int = AudioServer.get_bus_index(String(MUFFLED_BUS_NAME))
	if AudioServer.get_bus_effect_count(muffled_index) == 0:
		var filter: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
		filter.cutoff_hz = 620.0
		filter.resonance = 0.6
		AudioServer.add_bus_effect(muffled_index, filter)


## Linear 0-1 volume for one of the Master / SFX / Music buses. A zero value
## mutes instead of producing -inf dB.
func set_bus_volume(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(String(bus_name))
	if index < 0:
		return
	var clamped: float = clampf(linear, 0.0, 1.0)
	# Eine explizite Lautstaerke-Einstellung gewinnt gegen einen laufenden Duck,
	# sonst schreibt dessen Tween den alten base_db zurueck.
	if bus_name == MUSIC_BUS_NAME and _music_duck_tween != null and _music_duck_tween.is_valid():
		_music_duck_tween.kill()
	if clamped <= 0.001:
		AudioServer.set_bus_mute(index, true)
		return
	AudioServer.set_bus_mute(index, false)
	AudioServer.set_bus_volume_db(index, linear_to_db(clamped))
	if bus_name == MUSIC_BUS_NAME:
		_music_duck_base_db = linear_to_db(clamped)


func _build_streams() -> void:
	var engine_stream: AudioStream = _load_or_build("engine_loop", SFX_DIRECTORY, _synth_engine())
	_streams[Event.ENGINE] = engine_stream
	# Boost ist derselbe Loop, nur schneller (Pitch in JetSki._update_audio).
	_streams[Event.BOOST] = engine_stream
	_streams[Event.CARVE] = _load_or_build("carve_loop", SFX_DIRECTORY, _synth_carve())
	_streams[Event.SPLASH] = _load_or_build("splash", SFX_DIRECTORY, _synth_splash())
	_streams[Event.BALL_HIT] = _load_or_build("ball_hit", SFX_DIRECTORY, _synth_ball_hit())
	_streams[Event.COUNTDOWN] = _load_or_build("countdown", SFX_DIRECTORY, _synth_beep(880.0, 0.12))
	_streams[Event.COUNTDOWN_GO] = _load_or_build("countdown_go", SFX_DIRECTORY, _synth_beep(1320.0, 0.26))
	_streams[Event.GOAL] = _load_or_build("goal", SFX_DIRECTORY, _synth_goal())
	_streams[Event.OVERTIME] = _load_or_build("overtime", SFX_DIRECTORY, _synth_overtime())
	_streams[Event.MATCH_END] = _load_or_build("match_end", SFX_DIRECTORY, _synth_match_end())
	_streams[Event.BOOST_PAD] = _load_or_build("boost_pad", SFX_DIRECTORY, _synth_boost_pad())
	_streams[Event.MUSIC] = _load_or_build("match_loop", MUSIC_DIRECTORY, _synth_music())
	_streams[Event.SHIP_HORN] = _load_or_build("ship_horn", SFX_DIRECTORY, _synth_horn())
	_streams[Event.WEATHER_RAIN] = _load_or_build("rain_ambience", SFX_DIRECTORY, _synth_rain(7717, 0.82, 0.35))
	_streams[Event.WEATHER_STORM] = _load_or_build("storm_ambience", SFX_DIRECTORY, _synth_rain(9137, 0.91, 0.55))
	# Authored Ente-Sound (statt Synth-Fallback).
	_streams[Event.DUCK_QUACK] = _load_or_build("duck-quack", SFX_DIRECTORY, _synth_quack())
	# Authored Walkloesung (4,1 s) statt Synth-Fallback; Synth bleibt Reserve.
	_streams[Event.WHALE_RISE] = _load_or_build("whale-sound", SFX_DIRECTORY, _synth_whale_rise())
	_streams[Event.CROWD] = _load_or_build("crowd_noise", SFX_DIRECTORY, _synth_rain(31337, 0.7, 0.18))
	# Voice-Platzhalter: fehlende Dateien fallen auf kurze Töne zurück, damit
	# das Spiel auch ohne die (lizenzgeschützten) Clips vollständig klingt.
	_streams[Event.VOICE_COUNT_3] = _load_or_build("voice_count_3", VOICE_DIRECTORY, _synth_beep(520.0, 0.18))
	_streams[Event.VOICE_COUNT_2] = _load_or_build("voice_count_2", VOICE_DIRECTORY, _synth_beep(580.0, 0.18))
	_streams[Event.VOICE_COUNT_1] = _load_or_build("voice_count_1", VOICE_DIRECTORY, _synth_beep(660.0, 0.18))
	_streams[Event.VOICE_GO] = _load_or_build("voice_go", VOICE_DIRECTORY, _synth_beep(880.0, 0.24))
	_streams[Event.VOICE_GOAL] = _load_or_build("voice_goal", VOICE_DIRECTORY, _synth_beep(1046.0, 0.30))
	_streams[Event.VOICE_BOOST] = _load_or_build("voice_boost", VOICE_DIRECTORY, _synth_beep(740.0, 0.14))
	_streams[Event.VOICE_CRASH] = _load_or_build("voice_crash", VOICE_DIRECTORY, _synth_beep(220.0, 0.28))
	_streams[Event.VOICE_WIN] = _load_or_build("voice_win", VOICE_DIRECTORY, _synth_beep(784.0, 0.32))
	_streams[Event.VOICE_LOSE] = _load_or_build("voice_lose", VOICE_DIRECTORY, _synth_beep(392.0, 0.32))
	_streams[Event.VOICE_WRONG_WAY] = _load_or_build("voice_wrong_way", VOICE_DIRECTORY, _synth_beep(330.0, 0.24))
	_streams[Event.VOICE_STARTUP] = _load_or_build(
		"wave-race-64-announcer-16000hz-01-wave-race", VOICE_DIRECTORY, _synth_beep(880.0, 0.24)
	)
	_streams[Event.VOICE_WATERCRAFT_SELECT] = _load_or_build(
		"wave-race-64-instructor-05-select-your-watercraft-please",
		VOICE_DIRECTORY,
		_synth_beep(660.0, 0.24)
	)
	_streams[Event.VOICE_ARE_YOU_READY] = _load_or_build(
		"wave-race-64-announcer-16000hz-04-are-you-ready",
		VOICE_DIRECTORY,
		_synth_beep(720.0, 0.30)
	)
	_streams[Event.VOICE_START_ENGINE] = _load_or_build(
		"wave-race-64-announcer-16000hz-03-start-your-engine",
		VOICE_DIRECTORY,
		_synth_beep(640.0, 0.34)
	)
	_streams[Event.VOICE_GET_READY] = _load_or_build(
		"wave-race-64-announcer-16000hz-02-get-ready-for-the-first-race",
		VOICE_DIRECTORY,
		_synth_beep(560.0, 0.40)
	)


func _load_or_build(
	base_name: String,
	directory: String,
	fallback: AudioStream
) -> AudioStream:
	for extension: String in [".ogg", ".wav", ".mp3"]:
		var path: String = directory + base_name + extension
		if ResourceLoader.exists(path):
			var resource: Resource = load(path)
			if resource is AudioStream:
				return resource as AudioStream
	return fallback


# --- Synthetic fallbacks --------------------------------------------------


func _new_buffer(duration_sec: float) -> PackedFloat32Array:
	var count: int = maxi(int(round(duration_sec * float(MIX_RATE))), 1)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	samples.fill(0.0)
	return samples


func _to_wav(samples: PackedFloat32Array, looping: bool) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index: int in range(samples.size()):
		var value: int = int(round(clampf(samples[index], -1.0, 1.0) * 32767.0))
		bytes.encode_s16(index * 2, value)
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	else:
		stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


func _synth_engine() -> AudioStreamWAV:
	# Dunkler, dicker Twin-Zylinder (Harley-Charakter): tiefe Zündfrequenz,
	# starke Grundwelle, ungleichmäßiger Doppel-Schlag und viel gefiltertes
	# Rumpeln. Alle Frequenzen sind ganzzahlige Vielfache von 0,5 Hz, damit die
	# 2-Sekunden-Schleife ohne Klick nahtlos bleibt.
	var firing_hz: float = 24.0
	var sub_hz: float = 12.0
	var lfo_hz: float = 3.0
	var rendered: PackedFloat32Array = _new_buffer(2.0)
	var smoothed: float = 0.0
	var noise_1: float = 0.0
	var noise_2: float = 0.0

	for index: int in range(rendered.size()):
		var t: float = float(index) / float(MIX_RATE)
		var cycle: float = fmod(t * firing_hz, 1.0)

		# Grundton mit wenigen, stark gedämpften Obertönen — kein scharfes Sägezahn.
		var tone: float = 0.0
		for harmonic: int in range(1, 6):
			var amplitude: float = 1.0 / pow(float(harmonic), 2.1)
			tone += sin(TAU * firing_hz * float(harmonic) * t) * amplitude
		tone *= 0.5

		# Zwei ungleichmäßige Zündungen pro Umdrehung: "potato-potato".
		var second: float = cycle - 0.35
		if second < 0.0:
			second += 1.0
		var thump: float = (
			exp(-cycle * 11.0) * 0.42
			+ exp(-second * 15.0) * 0.24
		) * sin(TAU * 52.0 * t)

		var sub: float = sin(TAU * sub_hz * t) * 0.32
		var lfo: float = 0.86 + 0.14 * sin(TAU * lfo_hz * t)

		# Zweistufig tiefpassgefiltertes Rauschen = dunkles Motor-Rumpeln.
		noise_1 = lerpf(noise_1, _rng.randf_range(-1.0, 1.0), 0.05)
		noise_2 = lerpf(noise_2, noise_1, 0.11)
		var rumble: float = noise_2 * 0.5

		var value: float = (tone + sub + thump) * lfo + rumble
		smoothed = lerpf(smoothed, value, 0.42)
		rendered[index] = smoothed

	var loop_length: int = rendered.size() / 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(loop_length)
	for index: int in range(loop_length):
		samples[index] = rendered[loop_length + index]

	_normalize(samples, 0.62)
	return _to_wav(samples, true)


func _normalize(samples: PackedFloat32Array, target: float) -> void:
	var peak: float = 0.0
	for value: float in samples:
		peak = maxf(peak, absf(value))
	if peak < 0.0001:
		return
	var gain: float = target / peak
	for index: int in range(samples.size()):
		samples[index] *= gain


func _synth_boost() -> AudioStreamWAV:
	# Wie der Motor, nur doppelt so schnell und minimal heller: gleicher
	# ungleichmäßiger Twin-Schlag, aber 48 Hz Zündung und mehr Obertonanteil.
	# 0,5 s Loop, alle Frequenzen ganzzahlige Vielfache von 2 Hz -> klickfrei.
	var firing_hz: float = 48.0
	var sub_hz: float = 24.0
	var lfo_hz: float = 6.0
	var samples: PackedFloat32Array = _new_buffer(0.5)
	var smoothed: float = 0.0
	var noise_1: float = 0.0
	var noise_2: float = 0.0

	for index: int in range(samples.size()):
		var t: float = float(index) / float(MIX_RATE)
		var cycle: float = fmod(t * firing_hz, 1.0)
		var tone: float = 0.0
		for harmonic: int in range(1, 7):
			var amplitude: float = 1.0 / pow(float(harmonic), 1.9)
			tone += sin(TAU * firing_hz * float(harmonic) * t) * amplitude
		tone *= 0.42

		var second: float = cycle - 0.35
		if second < 0.0:
			second += 1.0
		var thump: float = (
			exp(-cycle * 12.0) * 0.30
			+ exp(-second * 16.0) * 0.18
		) * sin(TAU * 104.0 * t)

		var sub: float = sin(TAU * sub_hz * t) * 0.18
		var lfo: float = 0.88 + 0.12 * sin(TAU * lfo_hz * t)
		noise_1 = lerpf(noise_1, _rng.randf_range(-1.0, 1.0), 0.09)
		noise_2 = lerpf(noise_2, noise_1, 0.16)
		var rumble: float = noise_2 * 0.28

		var value: float = (tone + sub + thump) * lfo + rumble
		smoothed = lerpf(smoothed, value, 0.35)
		samples[index] = smoothed

	_normalize(samples, 0.5)
	return _to_wav(samples, true)


func _synth_carve() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.5)
	var low: float = 0.0
	for index: int in range(samples.size()):
		var noise: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.10)
		samples[index] = (noise - low) * 0.22
	return _to_wav(samples, true)


func _synth_splash() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.55)
	var low: float = 0.0
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var noise: float = _rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.18)
		var envelope: float = exp(-t * 6.0)
		samples[index] = (noise * 0.32 + low * 0.48) * envelope
	return _to_wav(samples, false)


func _synth_ball_hit() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.22)
	var phase: float = 0.0
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		phase = fmod(phase + (150.0 - 60.0 * t) / float(MIX_RATE), 1.0)
		var tone: float = sin(phase * TAU) * exp(-t * 8.0) * 0.55
		var click: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 30.0) * 0.28
		samples[index] = tone + click
	return _to_wav(samples, false)


## Short descending quack used when ducks take flight.
func _synth_quack() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.2)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var envelope: float = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.55, 1.0, t))
		var frequency: float = lerpf(640.0, 420.0, t)
		samples[index] = sin(TAU * frequency * float(index) / float(MIX_RATE)) * envelope * 0.34
	return _to_wav(samples, false)


## Low rising tone announcing the whale before it surfaces.
func _synth_whale_rise() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(1.2)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var envelope: float = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.75, 1.0, t))
		var frequency: float = lerpf(72.0, 145.0, t)
		samples[index] = (
			sin(TAU * frequency * float(index) / float(MIX_RATE)) * 0.6
			+ sin(TAU * frequency * 1.5 * float(index) / float(MIX_RATE)) * 0.2
		) * envelope * 0.45
	return _to_wav(samples, false)


## Filtered noise loop used as rain/storm ambience fallback.
func _synth_rain(seed_value: int, smoothing: float, gain: float) -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(2.0)
	var local_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	local_rng.seed = seed_value
	var smoothed: float = 0.0
	for index: int in range(samples.size()):
		var noise: float = local_rng.randf_range(-1.0, 1.0)
		smoothed = smoothed * smoothing + noise * (1.0 - smoothing)
		samples[index] = smoothed * gain
	return _to_wav(samples, true)


## Deep two-tone foghorn fallback for a passing background ship.
func _synth_horn() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(1.3)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var envelope: float = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.74, 1.0, t))
		# ~160 Hz fundamental: audible on small speakers while still reading as a
		# foghorn, with upper partials carrying the "horn" character.
		var base: float = 160.0
		var tone: float = (
			sin(TAU * base * float(index) / float(MIX_RATE)) * 0.5
			+ sin(TAU * base * 1.5 * float(index) / float(MIX_RATE)) * 0.3
			+ sin(TAU * base * 2.0 * float(index) / float(MIX_RATE)) * 0.15
		)
		samples[index] = tone * envelope * 0.62
	return _to_wav(samples, false)


func _synth_beep(frequency: float, duration_sec: float) -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(duration_sec)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var envelope: float = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.72, 1.0, t))
		samples[index] = sin(TAU * frequency * float(index) / float(MIX_RATE)) * envelope * 0.32
	return _to_wav(samples, false)


func _synth_goal() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.75)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var frequency: float = 523.0 if t < 0.42 else 784.0
		var envelope: float = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.80, 1.0, t))
		samples[index] = sin(TAU * frequency * float(index) / float(MIX_RATE)) * envelope * 0.30
	return _to_wav(samples, false)


func _synth_overtime() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.6)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var pulse: float = fmod(t * 3.0, 1.0)
		var envelope: float = smoothstep(0.0, 0.05, pulse) * (1.0 - smoothstep(0.5, 0.85, pulse))
		samples[index] = sin(TAU * 660.0 * float(index) / float(MIX_RATE)) * envelope * 0.28
	return _to_wav(samples, false)


func _synth_match_end() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.9)
	var phase: float = 0.0
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		phase = fmod(phase + (700.0 - 380.0 * t) / float(MIX_RATE), 1.0)
		var envelope: float = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.75, 1.0, t))
		samples[index] = sin(phase * TAU) * envelope * 0.28
	return _to_wav(samples, false)


func _synth_boost_pad() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(0.2)
	for index: int in range(samples.size()):
		var t: float = float(index) / float(samples.size())
		var envelope: float = exp(-t * 7.0)
		var tone: float = sin(TAU * 1180.0 * float(index) / float(MIX_RATE))
		var overtone: float = sin(TAU * 1770.0 * float(index) / float(MIX_RATE)) * 0.4
		samples[index] = (tone + overtone) * envelope * 0.24
	return _to_wav(samples, false)


func _synth_music() -> AudioStreamWAV:
	var samples: PackedFloat32Array = _new_buffer(6.0)
	var roots: Array[float] = [130.81, 146.83, 164.81, 146.83]
	for index: int in range(samples.size()):
		var t: float = float(index) / float(MIX_RATE)
		var chord: int = int(t / 1.5) % roots.size()
		var root: float = roots[chord]
		var slow: float = 0.5 + 0.5 * sin(t * TAU * 0.08)
		var value: float = (
			sin(TAU * root * t) * 0.5
			+ sin(TAU * root * 1.5 * t) * 0.3
			+ sin(TAU * root * 2.0 * t) * 0.2
		) * 0.10 * slow
		samples[index] = value
	return _to_wav(samples, true)
