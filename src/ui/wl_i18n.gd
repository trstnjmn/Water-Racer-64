class_name WlI18n
extends RefCounted
## Mini-Lokalisierung für die UI-Texte (WL-013). Deutsch bleibt Default.

enum Language { DE, EN }

static var language: int = Language.DE

const TEXTS: Dictionary = {
	"menu.subtitle": ["Rocket League trifft Wave Race", "Rocket League meets Wave Race"],
	"menu.start": ["Match starten", "Start match"],
	"menu.resume": ["Fortsetzen", "Resume"],
	"menu.options": ["Optionen", "Options"],
	"menu.options_close": ["Optionen schließen", "Close options"],
	"menu.quit": ["Beenden", "Quit"],
	"menu.modus": ["MODUS WÄHLEN", "SELECT MODE"],
	"options.title": ["OPTIONEN", "OPTIONS"],
	"options.duration": ["Match-Dauer", "Match duration"],
	"options.goal_limit": ["Tor-Limit", "Goal limit"],
	"options.mercy": ["Mercy-Regel", "Mercy rule"],
	"options.time": ["Tageszeit", "Time of day"],
	"options.weather": ["Wetter", "Weather"],
	"options.local_players": ["Lokale Spieler", "Local players"],
	"options.fill_bots": ["Freie Slots mit Bots füllen", "Fill free slots with bots"],
	"options.motion": ["Bewegung reduzieren", "Reduce motion"],
	"options.ui_sound": ["Menü-Töne", "Menu sounds"],
	"options.back": ["ZURÜCK", "BACK"],
	"options.quality": ["Qualität", "Quality"],
	"options.fov": ["Sichtfeld", "Field of view"],
	"options.camera": ["Kamera-Führung", "Camera smoothing"],
	"options.sensitivity": ["Look-Sensitivität", "Look sensitivity"],
	"options.deadzone": ["Stick-Totzone", "Stick deadzone"],
	"options.gimmicks": ["GIMMICKS  (einzeln schaltbar)", "GIMMICKS (toggle individually)"],
	"options.master": ["Master-Lautstärke", "Master volume"],
	"options.sfx": ["SFX-Lautstärke", "SFX volume"],
	"options.music": ["Musik-Lautstärke", "Music volume"],
	"options.keys": ["TASTEN (Klick → neue Taste, Esc = Abbruch)", "KEYS (click, then press key, Esc = cancel)"],
	"pause.title": ["PAUSE", "PAUSED"],
	"pause.resume": ["Fortsetzen", "Resume"],
	"pause.restart": ["Match / Kickoff neu starten", "Restart match / kickoff"],
	"pause.options": ["Optionen", "Options"],
	"pause.menu": ["Zurück zum Hauptmenü", "Back to main menu"],
	"results.title": ["SPIELENDE", "FULL TIME"],
	"results.win_a": ["BLAU GEWINNT", "BLUE WINS"],
	"results.win_b": ["ORANGE GEWINNT", "ORANGE WINS"],
	"results.draw": ["UNENTSCHIEDEN", "DRAW"],
	"results.rematch": ["Nochmal spielen", "Play again"],
	"results.menu": ["Zum Hauptmenü", "Main menu"],
	"goal.title": ["TOR!", "GOAL!"],
	"goal.sub": ["BALL IM NETZ", "BALL IN THE NET"],
	"goal.rule": ["REGEL: TOR ZÄHLT NUR IM WASSER", "RULE: GOAL ONLY COUNTS IN WATER"],
	"countdown.kickoff": ["KICKOFF", "KICKOFF"],
	"training.title": ["TRAINING // STEUERUNG", "TRAINING // CONTROLS"],
	"training.drills": ["DRILLS", "DRILLS"],
}


static func set_language(value: int) -> void:
	language = clampi(value, 0, 1)


static func t(key: String) -> String:
	var entry: Variant = TEXTS.get(key)
	if entry == null:
		return key
	var values: Array = entry as Array
	return String(values[clampi(language, 0, 1)])
