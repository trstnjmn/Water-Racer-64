class_name WlUiAudio
extends RefCounted
## Zentrale UI-Sound-Schalter. WlButton ruft hier ab, statt selbst den
## AudioManager zu kennen. Gesetzt von MatchSettings.apply_all().

static var enabled: bool = true


static func play_focus() -> void:
	if not enabled:
		return
	var audio: AudioManager = AudioManager.instance
	if audio != null:
		audio.play_ui(AudioManager.Event.BOOST_PAD, -20.0)


static func play_press() -> void:
	if not enabled:
		return
	var audio: AudioManager = AudioManager.instance
	if audio != null:
		audio.play_ui(AudioManager.Event.COUNTDOWN_GO, -16.0)
