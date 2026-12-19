# Wave League – Completion Roadmap & Agent Task Board

> **Zweck:** Arbeitsdokument für Agenten (und Menschen), um Wave League von der
> spielbaren Sandbox zu einem „fertigen" Spiel zu bringen.
> **Status:** lebendes Dokument – Status-Spalten und Progress-Log werden pro Task
> aktualisiert.
>
> - **Repo:** `/home/torsten/DEV/Wave-League` (`origin: git@github.com:trstnjmn/Wave-League.git`)
> - **Basis-Commit:** `04e064c` („feat: dev free cam, bot-vs-bot mode and modular gimmicks")
> - **Engine:** Godot `4.8.stable` (Projekt-Feature `4.8`, Spec nennt 4.4+)
> - **Physik:** Jolt, **Renderer:** Forward+
> - **Sprache:** GDScript, statisch typisiert
> - **Stand:** 2026-12-19

---

## 0. So arbeitet ein Agent mit diesem Dokument

1. **Task auswählen** – immer den ersten offenen Task der höchsten Priorität nehmen,
   dessen Abhängigkeiten (`Hängt ab von`) erfüllt sind. Keine Tasks überspringen.
2. **Task-Details lesen** (Abschnitt 4), nicht nur die Tabelle.
3. **Nur die dort genannten Dateien anfassen** (Scoped Edits, siehe Guardrails).
4. **Implementieren**, danach **Verifikation** aus Abschnitt 6 ausführen.
5. **Akzeptanzkriterien** des Tasks prüfen – erst dann Status auf `DONE` setzen.
6. **Status-Tabelle aktualisieren** und einen Eintrag im Progress-Log (Abschnitt 9)
   ergänzen: Datum, Agent, Commit-Hash, ggf. Abweichungen.
7. **Ein Task = ein Commit.** Commit-Messages im vorhandenen Stil:
   `feat: …`, `fix: …`, `tweak: …`, `chore: …`, `refactor: …`, `test: …`.
8. Wird ein Task zu groß: in Sub-Tasks (`WL-xxx.a`, `WL-xxx.b`) aufteilen und die
   Tabelle erweitern. **Kein Task wird als „fertig" markiert, wenn nur die UI existiert
   und die Logik fehlt** (oder umgekehrt).

**Wenn eine Anforderung unklar ist:** nicht raten, sondern die kleinste
rückwärtskompatible Variante implementieren und die offene Frage im Progress-Log
notieren. Produktentscheidungen (z. B. Online-Multiplayer, Monetarisierung) nicht
eigenmächtig treffen.

---

## 1. Guardrails (verbindlich)

Übernommen aus `openspec/spec.md` und den vorhandenen Konventionen:

- **Statische Typisierung:** jede Variable, jeder Parameter, jeder Rückgabewert
  explizit typisiert (z. B. `var speed: float = 0.0`,
  `func get_phase() -> int:`). Keine untypisierten `Variant`-Inferenzen.
- **Code-First:** `.tscn`-Dateien bleiben minimal (nur Root-Node + Script).
  Nodes, UI, Collision, Meshes, Materialien werden in `.gd` aufgebaut.
- **Scoped Edits:** nur Dateien des aktiven Tasks ändern. Keine Refactors
  „nebenbei", keine neuen Abstraktionen ohne Not, keine Audio-/Bild-Asset-
  Änderungen (`.ogg`, `.wav`, `.mp3`, `.png`) ohne explizite Anforderung.
  **Animierte/geriggte `.glb`-Varianten sind in expliziten Animations-Tasks
  erlaubt** (siehe `openspec/spec.md` §1/§4).
- **Deterministische Wellen:** Wellenhöhe/-normale ausschließlich über
  `WaveManager` (`get_wave_height`, `get_wave_normal`). Rendering und Physik
  müssen dieselbe Quelle nutzen.
- **Injektion statt Suche:** Systeme werden über `setup(...)` verdrahtet
  (bestehendes Muster). Optionale Referenzen sind nullable und werden mit
  `is_instance_valid()` / `!= null` geprüft.
- **Signale statt Polling:** Match-/Arena-Zustand über die vorhandenen Signale
  (`phase_changed`, `score_changed`, `goal_scored`, `match_ended`, …).
- **Menüs:** `PROCESS_MODE_ALWAYS` für alles, was bei `get_tree().paused = true`
  bedienbar bleiben muss. Pause-Flag vor jedem Übergang zurücksetzen.
- **Fokus-Hygiene:** versteckte `CanvasLayer` dürfen keinen fokussierten Button
  behalten (sonst schluckt `ui_accept` Spiel-Eingaben). Muster:
  `_release_focus()` wie in `main_menu.gd` / `pause_menu.gd`.
- **Keine zyklischen Klassenabhängigkeiten:** `MatchSettings` speichert Modi als
  `int`, nicht als `MatchManager.Mode`, um Zyklen zu vermeiden.
- **UI-Sprache:** Bis zur Lokalisierung (WL-011) sind neue Strings **Deutsch**,
  als `const` am Dateikopf. Kein Mix innerhalb einer Ansicht.
- **Kein Debug-Kram im Release:** Debug-Overlay, Free-Cam, Trigger-Hotkeys und
  `print()`-Spam werden über `OS.is_debug_build()` bzw. Settings gegated.
- **OpenSpec als Source of Truth:** Verbindliche Verhaltens-Specs liegen in
  `openspec/specs/` (14 Capabilities, erzeugt aus der archivierten Baseline
  `wave-league-baseline`). Laufende Änderungen gehören in `openspec/changes/`,
  erledigte in `openspec/changes/archive/`. Prüfung mit
  `openspec validate --all --strict`; Architektur in `docs/ARCHITECTURE.md`.

---

## 2. Ist-Stand (Architektur-Landkarte)

Alles wird zur Laufzeit verdrahtet; `run/main_scene` ist
`res://src/game/main.tscn` (Produktions-Entry). Die Debug-Sandbox bleibt als
Dev-Szene erhalten und ist nicht mehr Startpunkt.

| Bereich | Einstieg | Zustand |
|---|---|---|
| Spiel-Wiring | `src/game/game_root.gd` | baut Wasser, Arena, Ball, Team-Listen, Kameras, Match, Bots, HUD, Menüs, Gimmicks, Audio, Dev-Panel |
| Wasser | `src/water/wave_manager.gd` (Autoload), `water_mesh.gd`, `gerstner_water.gdshader`, `buoyancy_probe.gd` | Gerstner + dynamische Quellen, Bootswellen |
| Jet-Ski | `src/jetski/jet_ski.gd` (~1900 Zeilen), `jet_ski_controls.gd` | Throttle, Boost, Air-Jump, Air-Roll, Flip, Self-Righting, Spray |
| Ball | `src/ball/game_ball.gd`, `ball_marker.gd` | RigidBody + Buoyancy + Marker/Pointer |
| Arena | `src/arena/arena.gd`, `boost_pad.gd`, `wave_ship*.gd` | 100×65 m, Glas, Tore, Boost-Pads, Kickoff |
| Match | `src/match/match_manager.gd` | COUNTDOWN/PLAYING/GOAL_SCORED/OVERTIME/ENDED, Score, Uhr |
| Modi | `MatchManager.Mode` | Training, 1v1, Bot-vs-Bot, Local-Split, 2v2, Local (Shared Screen) |
| AI | `src/ai/bot_controller.gd` | 1 Bot pro Team, Angriff/Verteidigung/Boost/Recovery |
| Kamera | `src/camera/match_camera.gd`, `dev_free_camera.gd` | Chase-Cam, Ball-Cam, FOV, Free-Cam (F8) |
| UI | `src/ui/match_hud.gd`, `main_menu.gd`, `pause_menu.gd`, `match_settings.gd`, `options_panel.gd` | HUD, Menüs, Optionen (Audio/Wetter/Gimmicks), Persistenz via `SettingsStore` |
| Audio | `src/audio/audio_manager.gd` | Engine/Boost/Carve-Loops, Musik-Playlists, Announcer-Voices, authored SFX |
| Environment | `src/environment/environment_manager.gd`, `coastal_environment.gd`, `model_loader.gd` | Tageszeit, Wetter (Regen/Sturm), Küste |
| Gimmicks | `src/gimmicks/gimmick_manager.gd` + Einzel-Scripts | Delfinwellen, Delfin-Gegner, Enten, Wal |
| Dev | `src/dev/dev_tools.gd`, `src/debug/dev_event_panel.gd` | F3–F8 nur im Debug-Build bzw. per `--dev`/`--enable-dev` |
| Doku | `openspec/specs/`, `openspec/spec.md`, `README.md`, `docs/ARCHITECTURE.md` | 14 Capability-Specs (OpenSpec), Spec-Datei als Verweis, README mit Start/Build/Test |

**Hinweis:** Die Zwei-Teilnehmer-Annahme ist mit WL-005 aufgelöst
(`set_participants(ball, team_a, team_b)`); Rosters werden aus Slot-Parität
gebaut. Der verbleibende Blocker für weitere Modi ist Produktentscheidung,
nicht Architektur.

---

## 3. Task Board

Legende Status: `TODO` · `WIP` · `DONE` · `BLOCKED` · `IDEA`
Größe: `S` ≤ halber Tag · `M` 1–2 Tage · `L` 3–5 Tage · `XL` > 1 Woche

### P0 – Blocker (ohne diese ist es kein fertiges Spiel)

| ID | Task | Größe | Hängt ab von | Status |
|---|---|---|---|---|
| WL-001 | Ergebnis-Screen + Match-End-Flow (Soft-Lock beheben) | M | – | DONE |
| WL-002 | Einstellungen persistent speichern | S | – | DONE |
| WL-003 | Echte Spiel-Szene + Dev/Release-Trennung | M | – | DONE |
| WL-004 | Export-Presets, Version, Build-Pipeline | S | WL-003 | DONE |
| WL-005 | Teilnehmer-/Roster-Refactor (N Skier pro Team) | L | – | DONE |

### P1 – Kernspiel (aus der eigenen Spec)

| ID | Task | Größe | Hängt ab von | Status |
|---|---|---|---|---|
| WL-006 | Match-Regeln (Tor-Limit, Mercy, Timeout) | M | WL-005 | DONE |
| WL-007 | Match-Statistiken + Results-Daten | M | WL-001 | DONE |
| WL-008 | Goal-Cam, Zeitlupe, Tor-Feier | M | WL-001, WL-007 | DONE |
| WL-009 | Training: Drills, Onboarding, Steuerungs-Overlay | M | WL-002 | DONE |
| WL-010 | HUD-Ausbau (Minimap, Team-Marker, Pad-Status) | M | WL-005 | DONE |
| WL-011 | Grafik-, Kamera- und Controller-Optionen | M | WL-002 | DONE |
| WL-012 | Input-Remapping + Persistenz | M | WL-002 | DONE |
| WL-013 | Lokalisierung DE/EN | M | – | DONE |
| WL-014 | Accessibility-Basics | S | WL-013 | DONE |

### P2 – Ausbau / Plattform

| ID | Task | Größe | Hängt ab von | Status |
|---|---|---|---|---|
| WL-015 | Splitscreen 2 Spieler | L | WL-005 | DONE |
| WL-016 | 2v2 mit Bot-Teamkollege + Rollen | M | WL-005, WL-006 | DONE |
| WL-017 | Audio-Content & dynamischer Mix | M | – | DONE |
| WL-018 | VFX-/Präsentations-Politur | M | WL-008 | DONE |
| WL-019 | Test-Harness + CI (headless Smoke-Tests) | M | WL-003 | DONE |
| WL-020 | Progression/Unlocks/Achievements (lokal) | L | WL-002, WL-007 | TODO |
| WL-021 | Online-Multiplayer | XL | WL-015 | IDEA (Produktentscheidung) |
| WL-022 | Doku-/Repo-Hygiene (README, Spec-Artefakt, Architektur) | S | – | TODO |

---

## 4. Task-Details

### WL-001 – Ergebnis-Screen + Match-End-Flow  *(P0, M)*

**Problem:** Nach `Phase.ENDED` zeigt das HUD nur „BLUE WINS"/„MATCH ENDED".
`PauseMenu.can_open()` liefert für `ENDED` `false`, und der einzige Weg ins
Hauptmenü führt über die Pause → **der Spieler ist nach Abpfiff gefangen**.

**Ziel:** Ein Ergebnis-Overlay mit Endstand, Statistiken (sobald WL-007 da ist),
„Nochmal" und „Hauptmenü"; jederzeit per Esc/Start erreichbar; kein Soft-Lock.

**Dateien:**
- neu: `src/ui/match_results.gd` (prozedurales `CanvasLayer`, Layer 25–29)
- `src/ui/pause_menu.gd` (`can_open()` für `ENDED` öffnen oder Esc gezielt
  an Results weiterleiten)
- `src/debug/jet_ski_sandbox.gd` (Signale verdrahten, Overlay ein-/ausblenden)
- optional `src/match/match_manager.gd` (nur wenn zusätzliche Getter nötig)

**Schritte:**
1. Overlay mit `process_mode = PROCESS_MODE_ALWAYS`, `layer = 25` (unter Pause 30,
   über HUD), vollem Backdrop und zentriertem Panel bauen.
2. Auf `MatchManager.match_ended` nach kurzer Verzögerung (≈ 1,0 s) einblenden:
   Gewinner, Endstand, Dauer/Modus; Buttons „Nochmal", „Hauptmenü".
3. „Nochmal" → Sandbox-`_start_match()`; „Hauptmenü" → `_show_main_menu()`.
   Beide müssen das Overlay ausblenden und `get_tree().paused = false` setzen.
4. Fokus: erster Button fokussiert; beim Ausblenden `_release_focus()`.
   Keyboard (Enter/Esc), Maus und Gamepad (A/B, D-Pad) müssen funktionieren.
5. Pause-Verhalten klären: im `ENDED` darf Esc das Results-Overlay nicht
   doppelt öffnen; Pause-Menü und Results dürfen sich nicht überlagern.
6. Restart über Pause-Menü muss das Overlay zuverlässig schließen.

**Akzeptanz:**
- Match endet → Results erscheint, Spiel ist nicht eingefroren.
- „Nochmal" startet mit identischen Settings (Modus, Dauer, Wetter, Gimmicks).
- „Hauptmenü" führt zurück, Menü ist bedienbar, kein fokussierter Geister-Button.
- Nach Results kann ein neues Match gestartet und normal beendet werden.
- Keine `SCRIPT ERROR`/`Node not found`-Meldungen.

**Nicht im Scope:** Statistiken (WL-007), Goal-Cam (WL-008), Online.

**Verifikation:** Match mit kurzer Dauer (oder Dev-Panel
`trigger_end_match`) beenden; alle drei Wege (Nochmal, Menü, Esc) testen.

---

### WL-002 – Einstellungen persistent speichern  *(P0, S)*

**Problem:** `MatchSettings` ist ein In-Memory-`Resource`. Lautstärke, Dauer,
Modus, Ball-Cam, Wetter, Tageszeit und Gimmick-Flags sind nach Neustart weg.

**Ziel:** `ConfigFile` in `user://`, laden beim Start, speichern bei Änderung.

**Dateien:**
- `src/ui/match_settings.gd` (API `load_from_user()`, `save_to_user()`)
- `src/debug/jet_ski_sandbox.gd` (Load vor `_apply_mode`, Save-Verdrahtung)
- optional neu: `src/core/settings_store.gd` für Datei-I/O (bessere Testbarkeit)

**Schritte:**
1. Pfad festlegen: `user://wave_league.cfg`; Sektionen `audio`, `match`,
   `environment`, `gimmicks`, `camera`, `dev`.
2. Beim Start laden; fehlende Datei/Schlüssel → Defaults, keine Errors.
   Werte validieren/clampen (z. B. Modus-Index, Dauer, Volume 0–1).
3. Bei `settings_changed` speichern (debounced, z. B. 0,5 s) oder gezielt beim
   Verlassen der Optionen – nicht bei jedem Slider-Pixel. Variante wählen und
   im Progress-Log begründen.
4. `apply_*`-Methoden bleiben die einzige Stelle, die Live-Systeme aktualisiert.
5. Defekte/partielle Datei darf das Spiel nicht crashen (Fallback + Warnung).

**Akzeptanz:** App neu starten → alle Optionen unverändert; Datei löschen →
saubere Defaults; Slider-Änderung wird übernommen und persistiert.

**Nicht im Scope:** Input-Remaps (WL-012), Grafikoptionen (WL-011).

---

### WL-003 – Echte Spiel-Szene + Dev/Release-Trennung  *(P0, M)*

**Problem:** `run/main_scene` ist die Debug-Sandbox; Dev-Overlay ist per Default
AN (`MatchSettings.dev_overlay_enabled = true`); F3–F8, R-Kickoff und
`print()`-Spam sind Teil des Produkts.

**Ziel:** Produkt-Entry-Point (`src/game/main.gd` + minimale `.tscn`), der die
bestehende Verdrahtung nutzt; Dev-Features nur im Debug-Build.

**Dateien:**
- neu: `src/game/main.gd`, `src/game/main.tscn` (Root + Script)
- `project.godot` (`run/main_scene`)
- `src/debug/jet_ski_sandbox.gd` (in `main.gd` überführen oder als dünne
  Dev-Variante behalten)
- `src/ui/match_settings.gd` (Dev-Default `false`)

**Schritte:**
1. Verdrahtung aus der Sandbox in `GameRoot`/`main.gd` übernehmen, Verhalten
   unverändert. Wenn möglich per `class_name` oder Vererbung, ohne Copy-Paste-
   Duplikat.
2. Dev-Overlay, Free-Cam, Trigger-Hotkeys, Debug-`print()` an
   `OS.is_debug_build()` binden. Release: Overlay aus, keine Debug-Tasten.
3. `dev_overlay_enabled` Default `false`; im Debug-Build darf ihn das Options-
   Panel weiterhin einschalten.
4. Alte Sandbox-Szene als Dev-Szene behalten (`res://src/debug/...`), aber nicht
   mehr als Main Scene.
5. Menü-Input-Patching (`_ensure_menu_input_actions`) mit übernehmen – ohne das
   fehlt Gamepad-A im Menü.

**Akzeptanz:** Release-/Debug-Start landet im Hauptmenü (nicht im Dev-Overlay);
Debug-Build behält alle Dev-Tools; kein Match-Regressionsverlust; keine
`print()`-Flut im Release-Log.

---

### WL-004 – Export-Presets, Version, Build  *(P0, S)*

**Problem:** Keine `export_presets.cfg`, keine Version, kein Build-Skript.

**Ziel:** Reproduzierbarer Export für Linux + Windows (macOS optional).

**Dateien:** `export_presets.cfg` (neu), `project.godot` (Version, Fenstergröße,
Icon), optional `build/` (gitignored), `.gitignore`.

**Schritte:**
1. `application/config/version` + `config/name` prüfen; Fenstergröße/Modus
   setzen (z. B. 1280×720, resizable, VSync).
2. Presets „Linux/X11" und „Windows Desktop" mit sinnvollen Export-Filtern
   (keine `.gd`-Quellen, keine Debug-Szenen).
3. Kurzes Build-Skript/README-Abschnitt (`godot --headless --export-release …`).
4. Sicherstellen, dass der Export ohne fehlende Assets startet (Smoke-Test).

**Akzeptanz:** beide Exporte starten bis ins Hauptmenü; Version im Fenster/Log;
keine Debug-Szenen im Paket.

---

### WL-005 – Teilnehmer-/Roster-Refactor  *(P0, L)*

**Problem:** Arena und Match gehen von zwei Skiern aus:
`set_participants(ball, jet_ski, opponent_ski)`, `_perform_kickoff()` mit zwei
festen Positionen, `MatchManager.setup(..., opponent_ski = null)`. Ohne diesen
Refactor sind 2v2/3v3/4v4 und Splitscreen nicht sauber baubar.

**Ziel:** Teams als Listen; Kickoff-Positionen pro Team/Index; Reset aller
Teilnehmer; Scoring bleibt team-basiert.

**Dateien:** `src/arena/arena.gd`, `src/match/match_manager.gd`,
`src/debug/jet_ski_sandbox.gd`, `src/ai/bot_controller.gd` (nur wenn Team-API
nötig), `src/ui/match_hud.gd` (nur falls Fokus-Ziel betroffen).

**Schritte:**
1. Neue API entwerfen: `set_participants(ball, team_a: Array[RigidBody3D],
   team_b: Array[RigidBody3D])`; Kickoff-Positionen aus Feldmaßen ableiten
   (Tor-seitig gestaffelt), nicht hardcoden.
2. `MatchManager.setup(...)` auf Teilnehmerlisten umstellen; `set_opponent`
   ablösen oder als Kompatibilitäts-Wrapper behalten.
3. Kickoff/Goal-Reset iteriert über alle Teilnehmer; Bots und Spieler-Ski
   erhalten ihre Startpose (Yaw zum Anstoßpunkt).
4. Bestehende 1v1-Aufrufe migrieren; HUD/Kamera bleibt fokussiert auf genau
   einen Spieler-Ski.
5. Verhalten von `TRAINING` (kein Gegner) und `BOT_VS_BOT` (beide Teams)
   erhalten.

**Akzeptanz:** 1v1, Training, Bot-vs-Bot verhalten sich exakt wie vorher;
temporär 2 Skier pro Team testen (Platzierung/Rest ohne Fehler); keine
Null-Referenzen bei fehlendem Gegner.

**Nicht im Scope:** Splitscreen-Viewports (WL-015), neue Modi im Menü (WL-016).

---

### WL-006 – Match-Regeln  *(P1, M)*

**Ziel:** Konfigurierbare Regeln: Tor-Limit (z. B. 5), Mercy Rule (z. B. +5),
Timeout/Verlängerung, „Golden Goal"-Label; Regeln im Results/HUD sichtbar.

**Dateien:** `src/match/match_manager.gd`, `src/ui/options_panel.gd`,
`src/ui/match_settings.gd`, `src/ui/match_hud.gd`.

**Akzeptanz:** Match endet beim Tor-Limit oder Mercy korrekt; Overtime/Golden
Goal unverändert; Regeln pro Match konfigurierbar (mind. Dauer + Tor-Limit).

---

### WL-007 – Match-Statistiken  *(P1, M)*

**Ziel:** Pro Teilnehmer: Tore, Schüsse, Vorlagen (optional), Paraden, Ballbesitz,
Top-Speed, Boost-Nutzung; Team-Summen + MVP. Datenquelle in `MatchManager`
(nicht im HUD berechnen).

**Dateien:** `src/match/match_manager.gd` (neue Datentypen/Signale),
`src/ball/game_ball.gd` (nur wenn Ballbesitz-Erkennung dort besser passt),
`src/ui/match_results.gd` (Anzeige), `src/ui/match_hud.gd` (optional Live-Stats).

**Akzeptanz:** Ein Tor erzeugt konsistente Schuss-/Tor-Zahlen; Stats überleben
Goal-Pause; Results zeigt sie; 0-Tore/0-Schüsse-Fall korrekt.

**Hinweis:** Ballbesitz = letzter Ski-Kontakt innerhalb X Metern/Sekunden –
Definition im Progress-Log dokumentieren.

---

### WL-008 – Goal-Cam, Zeitlupe, Tor-Feier  *(P1, M)*

**Ziel:** Kurzer Kamera-Cut (Tor oder Ball-Orbit), Slow-Motion (~0,4× für ~1 s),
VFX/Countdown, danach sauberer Kickoff. Überspringbar.

**Dateien:** `src/camera/match_camera.gd` (API `play_goal_cam(goal_index)`),
`src/debug/jet_ski_sandbox.gd` (Signal), `src/gimmicks`/Arena unberührt.

**Akzeptanz:** Kein Snap/Flackern am Cut-Ende; `Engine.time_scale` wird
zuverlässig auf 1.0 zurückgesetzt (auch bei Restart/Menü); Ball-Cam und
Kickoff-Hold bleiben konsistent.

---

### WL-009 – Training, Onboarding, Steuerung  *(P1, M)*

**Ziel:** Trainingsmodus mit 2–3 Drills (Freies Fahren, Schusstraining,
Boost-Pad-Runde), Ball-Reset-Hotkey, Steuerungs-Overlay beim ersten Start
(persistiert), klare Modusbeschreibungen im Menü.

**Dateien:** neu `src/game/training.gd` (oder `src/training/`),
`src/ui/main_menu.gd`, `src/ui/help_overlay.gd` (neu),
`src/ui/match_settings.gd` (Flag „Onboarding gesehen").

**Akzeptanz:** Training startet ohne Gegner; Drills zählen sichtbar; Reset
funktioniert jederzeit; Overlay erscheint genau einmal (bzw. über Menü erneut).

---

### WL-010 – HUD-Ausbau  *(P1, M)*

**Ziel:** Minimap/Radar (Arena + Ball + Teams), Team-Marker/Nameplates über
Skiern, Boost-Pad-Status, optional Tor-Hilfe/Kickoff-Hinweis.

**Dateien:** `src/ui/match_hud.gd` (+ neue prozedurale Sub-Controls),
`src/arena/arena.gd` (nur Getter), `src/ball/game_ball.gd` (Positions-Getter
falls nötig).

**Akzeptanz:** Lesbar bei 720p und 4K, keine Per-Frame-Allokationen, funktioniert
mit 2 und 4+ Teilnehmern, Ball-Pointer bleibt korrekt.

---

### WL-011 – Grafik-, Kamera- und Controller-Optionen  *(P1, M)*

**Ziel:** Auflösung/Fenstermodus/VSync/FPS-Limit, Qualitätsstufe, FOV,
Kamera-Sensitivität/Invert/Distanz, Controller-Deadzone; alles persistent.

**Dateien:** `src/ui/options_panel.gd`, `src/ui/match_settings.gd`,
`src/camera/match_camera.gd`, `src/ui/pause_menu.gd` (nur Refresh).

**Akzeptanz:** Änderungen wirken sofort; „Zurücksetzen" möglich; keine kaputten
Zustände nach Moduswechsel; Werte überleben Neustart.

---

### WL-012 – Input-Remapping + Persistenz  *(P1, M)*

**Ziel:** Tasten/Buttons neu belegen (Keyboard + Gamepad), Konflikte erkennen,
Deadzone setzen, zurücksetzen; Speicherung in `user://`.

**Dateien:** neu `src/ui/input_options.gd`, `src/core/input_config.gd`,
`project.godot` (nur Default-Aktionen, keine Runtime-Hacks mehr).

**Wichtig:** Die Runtime-Patches für `ui_accept` (Gamepad-A) und `ui_cancel`
(Entfernen von B) aus `jet_ski_sandbox.gd` in die Input-Konfiguration überführen,
sonst gehen sie beim Szenenwechsel verloren.

**Akzeptanz:** Remap wirkt sofort im Match; Konflikt-Warnung; Reset auf Defaults;
Persistenz; Menü bleibt mit Gamepad bedienbar.

---

### WL-013 – Lokalisierung DE/EN  *(P1, M)*

**Ziel:** Alle UI-Strings über `tr()`/Übersetzungsdateien; Sprachumschaltung in
den Optionen, persistent; Deutsch als Default.

**Dateien:** neu `src/localization/` bzw. `assets/i18n/strings.csv`,
`src/ui/options_panel.gd`, alle UI-Scripts (Strings ersetzen),
`project.godot` (Locale-Settings).

**Akzeptanz:** Kein hartcodierter UI-String mehr in `src/ui/`; Umschalten ohne
Neustart (oder mit klarer Ansage); Fallback bei fehlendem Key = Deutsch.

---

### WL-014 – Accessibility-Basics  *(P1, S)*

**Ziel:** UI-Skalierung, Farbenblind-freundliche Team-Farben (Muster statt nur
Farbe), reduzierte Kamerabewegung/Shake, Untertitel für Callouts, größere
Schrift.

**Dateien:** `src/ui/options_panel.gd`, `src/ui/match_hud.gd`,
`src/camera/match_camera.gd`, `src/ui/match_settings.gd`.

**Akzeptanz:** Optionen wirken live und persistent; HUD bleibt bei 150 % lesbar;
Team-Unterscheidung auch ohne Farbwahrnehmung.

---

### WL-015 – Splitscreen 2 Spieler  *(P2, L)*

**Ziel:** Zwei lokale Spieler, vertikaler Split, je eigene Kamera + HUD-Elemente,
Gamepad-Zuordnung (Device 0/1), gemeinsames Match.

**Dateien:** neu `src/game/splitscreen.gd` (Viewport-Setup),
`src/camera/match_camera.gd` (pro Viewport), `src/ui/match_hud.gd` (pro Spieler
oder kompakt), `src/ui/main_menu.gd` (Modus), `src/ui/match_settings.gd`.

**Akzeptanz:** Beide Spieler steuern getrennt, keine Input-Kopplung; Audio/HUD
konsistent; Pause pausiert beide; Rückkehr ins Menü räumt Viewports sauber ab.

**Abhängigkeit:** WL-005 zwingend.

---

### WL-016 – 2v2 mit Bot-Teamkollege  *(P2, M)*

**Ziel:** 2v2/3v3/4v4-Varianten mit Bots füllen; einfache Rollen (Striker/Goalie)
und Team-KI, die nicht mit dem eigenen Teamkollegen kollidiert.

**Dateien:** `src/ai/bot_controller.gd`, `src/debug/jet_ski_sandbox.gd` (bzw.
`main.gd`), `src/ui/main_menu.gd`, `src/match/match_manager.gd`.

**Akzeptanz:** Bots besetzen sinnvolle Rollen, kein Doppel-Ansturm; Match läuft
stabil mit ≥ 4 Teilnehmern; HUD/Kamera fokussieren den Spieler.

---

### WL-017 – Audio-Content & dynamischer Mix  *(P2, M)*

**Ziel:** Echte Ambience (Wellen, Möwen, Wind), getrennte Menü-/Match-Musik,
dynamischer Mix (Boost/Unterwasser/Sturm), UI-Sounds konsistent; Lizenzangaben.

**Dateien:** `src/audio/audio_manager.gd`, `assets/audio/` (nur mit Freigabe!),
`assets/audio/CREDITS.md`.

**Akzeptanz:** Kein Synth-Loop als „Musik" im Release; Lautstärke-Busse bleiben
getrennt; keine Clipping-Spitzen; Credits vollständig.

---

### WL-018 – VFX-/Präsentations-Politur  *(P2, M)*

**Ziel:** Tor-Explosion/Partikel, Boost-Trail, Sieger-Pose/Sieger-VFX,
Scoreboard-Animation, optional Konfetti/Spray.

**Dateien:** `src/ball/game_ball.gd`, `src/arena/arena.gd`,
`src/ui/match_hud.gd`, `src/ui/match_results.gd`.

**Akzeptanz:** Effekte sind an/aus schaltbar (Performance), keine Partikel-Leaks,
kein Einbruch unter 60 FPS auf Referenzhardware.

---

### WL-019 – Test-Harness + CI  *(P2, M)*

**Ziel:** Headless-Smoke-Tests + CI auf GitHub Actions: Projekt lädt, Match
startet, Tor zählt, Overtime, Match-Ende, Results; statische Typ-Prüfung.

**Dateien:** neu `tests/` (GdUnit4 oder eigenes Headless-Script),
`.github/workflows/ci.yml`, `README.md` (Testanleitung).

**Akzeptanz:** CI grün auf `main`; ein absichtlich gebrochener Test schlägt fehl;
Laufzeit < ~3 min.

---

### WL-020 – Progression/Unlocks/Achievements  *(P2, L)*

**Ziel:** Lokale Progression (XP/Level), Unlocks (Skins, Trails, Gimmicks/Arenen
laut Spec §2.4), Achievements, persistiert; UI im Hauptmenü.

**Dateien:** neu `src/meta/progression.gd`, `src/ui/progression_panel.gd`,
`src/ui/main_menu.gd`, `src/ui/match_settings.gd` (nur Save-Pfad).

**Akzeptanz:** Fortschritt überlebt Neustart; Unlocks schalten echte Features
frei (keine Dead Buttons); Reset möglich.

---

### WL-021 – Online-Multiplayer  *(IDEA, XL)*

**Ziel:** Lobbys, Host/Join, Synchronisation von Skiern, Ball, Score, Wetter.
Technisch: Godot `MultiplayerSynchronizer`/ENet oder Steam-Sockets.

**Voraussetzung:** WL-005, WL-015, WL-019. **Produktentscheidung nötig**
(Serverkosten, Matchmaking, NAT, Anti-Cheat). Nicht ohne Freigabe starten.

---

### WL-022 – Doku-/Repo-Hygiene  *(P0/P2, S)*

- ~~`openspec/spec.md` beginnt mit dem Shell-Artefakt
  `cat << 'EOF' > openspec/spec.md` → entfernen, Inhalt prüfen.~~ **(erledigt 2026-12-14)**
- `README.md` von einer Zeile auf: Kurzbeschreibung, Steuerung, Start,
  Test-/Build-Anleitung, Ordnerstruktur.
- Architektur-Notiz (`docs/ARCHITECTURE.md`) mit Systemen, Signalen, Datenfluss
  (kann aus Abschnitt 2 dieses Dokuments entstehen).
- Prüfen, dass keine Debug-/Temp-Skripte im Root liegen.

**Akzeptanz:** Neuer Entwickler/Agent kann das Projekt in < 10 Min. starten;
Spec ist syntaktisch intakt.

---

## 5. Ideen-Backlog (nicht eingeplant – Produktentscheidung nötig)

Diese Ideen sind bewusst **keine** Tasks. Aufnahme in den Task-Board nur nach
Explizit-Freigabe. Impact/Aufwand als grobe Orientierung.

### Gameplay
- **Wellen als Skill-Mechanik:** Boost beim Überfahren eines Kamms („Crest-Boost"),
  Tube-Ride im Sturm, Wipeout-Risiko bei schlechter Landung. *(hoch/M)*
- **Trick-System (Wave Race):** 360/Backflip/Barrel Roll → Boost + Combo-Anzeige. *(hoch/M)*
- **Ball-Control/Flick:** Ball kurz am Ski halten, Flick per Sprung. *(hoch/L)*
- **Boost-Pad-Varianten:** große Pads auf Wellenkämmen, Respawn-Timer, Bojen. *(mittel/S)*
- **Torwart-Rolle/Goalie-Boje:** stationäre Verteidigung, Goal-Line-Saves. *(mittel/M)*
- **Wellen-Risiko:** Kentern + manueller Reset-Hotkey mit Strafe (Boost-Verlust). *(mittel/S)*

### Modi & Meta
- **Splitscreen 2P** (siehe WL-015) als Lokal-Hit. *(hoch/L)*
- **2v2 mit Bot-Teammate** (siehe WL-016). *(hoch/M)*
- **Drills/Challenges:** „10 Tore in 60 s", „Wellen-Tor", Ghost-Replay. *(hoch/M)*
- **Daily Seed:** feste Wellen-/Wetter-Kombination, Bestenliste. *(mittel/S)*
- **Progression/Unlocks** (siehe WL-020). *(hoch/L)*
- **Lokale Bestenlisten/Match-History/Ghosts.** *(mittel/M)*
- **Arena-Kanal:** Bot-vs-Bot als zuschaubarer „Sender" mit Kameramodi. *(niedrig/S)*

### Präsentation
- **Goal-Cam/Replay/Slow-Mo** (siehe WL-008). *(hoch/M)*
- **Text-Callouts** („GOAL!", „WHAT A SAVE!", „OVERTIME!"). *(hoch/S)*
- **Photo-Mode** auf Basis der Dev-Free-Cam + Screenshot/Share. *(mittel/S)*
- **Wetter als Gameplay:** Regen = Grip, Sturm = Böen/Wellen, Nebel = Sicht,
  Sonnenuntergang = Gegenlicht. *(hoch/M)*
- **Arena-Varianten:** Hafen, Lagune, Offshore-Plattform, Nachtflut. *(hoch/L)*
- **Interaktive Gimmicks:** Wal blockiert physikalisch, Delfin klaut Ball,
  Enten = „Duck-Ball"-Bonus. *(mittel/M)*
- **UI-Politur:** Minimap, Team-Marker, Pad-Icons, Scoreboard-Animation. *(mittel/M)*
- **Modell-Animationen (spätere Phase):** Wal, Delfin, Ente und der Character
  auf dem Jetski sollen animiert werden — Notiz und Rahmenbedingungen in
  `openspec/spec.md` §4. *(mittel/M–L)*

### Technik/Release
- **Settings-Presets** Low/Med/High, dynamische Auflösung. *(mittel/M)*
- **Steam Deck / Gamepad-First** UI und Default-Belegung. *(mittel/M)*
- **Cross-Platform-Export** Linux/Windows/macOS + Versionierung. *(hoch/S)*
- **Crash-Reporting/Logging** (lokal, opt-in). *(niedrig/M)*

---

## 6. Verifikation & Regression-Checkliste

**Basis-Smoke-Test (nach jedem Task):**
```bash
cd /home/torsten/DEV/Wave-League
godot --headless --path . --quit-after 5 2>&1 | tee /tmp/wl-smoke.log
grep -nE "SCRIPT ERROR|Parse Error|Node not found|Invalid call" /tmp/wl-smoke.log && echo "FAIL" || echo "OK"
```
*(Headless startet die Main Scene; Audio/3D-Warnungen sind erwartbar, echte
Script-Fehler nicht.)*

**Zusätzlich bei UI-/Match-Tasks manuell:**
1. Start → Hauptmenü sichtbar, fokussierbar, kein Dev-Overlay (Release-Build).
2. Training starten → kein Gegner, unbegrenzte Zeit, Ball-Reset.
3. 1v1 starten → Countdown, Tor, Kickoff, Pause/Resume.
4. Bot-vs-Bot starten → Kamera/HUD auf Team B, kein Doppel-Audio.
5. Match-Ende → Results, Nochmal, Hauptmenü (WL-001).
6. Optionen: Lautstärke, Wetter, Tageszeit, Gimmicks live; Neustart → persistiert.
7. Gamepad + Tastatur: Menü-Navigation, Pause (Start/Esc), Boost/Jump.
8. Nach Menu-Wechsel keine Geister-Fokusse, `get_tree().paused == false`.
9. Konsole frei von `SCRIPT ERROR`, `Invalid access`, `null instance`.

**Definition of Done für „fertig" (Gesamtprojekt):**
- [ ] WL-001 … WL-005 abgeschlossen
- [ ] Mindestens ein Modus mit mehr als 2 Teilnehmern (2v2) spielbar
- [ ] Results + Stats + Rematch
- [ ] Settings/Input persistiert
- [ ] Release-Export startet auf Zielplattform
- [ ] CI/Smoke-Tests grün
- [ ] README + Spec intakt
- [ ] Keine bekannten Blocker/Soft-Locks

---

## 7. Bekannte Fallstricke (aus dem Code)

- **`PauseMenu.can_open()`** schließt `Phase.ENDED` aus → ohne WL-001 ist das
  Spiel nach Abpfiff gefangen.
- **Zwei-Ski-Annahmen:** `WaveArena.set_participants(...)` mit optionalem
  Opponent, feste Kickoff-Positionen in `_perform_kickoff()`,
  `MatchManager.setup(..., opponent_ski = null)`. Jede 3+-Teilnehmer-Änderung
  muss diese Stellen zuerst generalisieren.
- **Runtime-Input-Patches:** `_ensure_menu_input_actions()` patcht
  `ui_accept`/`ui_cancel` in `jet_ski_sandbox.gd`. Beim Umzug der Main Scene
  mitnehmen, sonst ist Gamepad-A im Menü tot und B löst Pause aus.
- **AudioManager-Lifecycle:** `AudioManager.instance` wird in `_ready()` gesetzt
  und in `_exit_tree()` genullt. `MatchManager._play_cue()` prüft bereits auf
  `null` – neue Systeme müssen das auch tun (headless!).
- **Layer-Reihenfolge:** Dev 40, Pause 30, Hauptmenü 20, HUD 1. Results muss
  zwischen HUD und Pause liegen (z. B. 25) und darf die Pause nicht blockieren.
- **`get_tree().paused`** in jedem Übergang (Results ↔ Pause ↔ Menü) explizit
  setzen; sonst bleibt das Spiel nach dem Menü eingefroren.
- **Fokus-Leaks:** Verstecktes Menü mit fokussiertem Button schluckt Input.
  `_release_focus()` beim Ausblenden aufrufen.
- **`MatchHUD.setup()`** baut die UI nicht neu, es aktualisiert nur Referenzen.
  Fokusziel wechseln ist okay; neue Controls in `_build_ui()` ergänzen.
- **Wellen-Mesh:** 240×195 Segmente über 320×260 m – Mesh-Rebuilds nicht pro
  Frame auslösen; `set_simulation_time` nutzen.
- **Kein `.tscn`-Inhalt:** Neue Szenen minimal halten (Root + Script); UI,
  Collision und Meshes prozedural.
- **Statische Typisierung:** Godot behandelt fehlende Typen als Warnung, die
  Spec verlangt sie explizit. Keine `:=`-Inferenz bei öffentlichen APIs.

---

## 8. Progress-Log

Format: `Datum · Agent · Task · Commit · Notiz`

| Datum | Agent | Task | Commit | Notiz |
|---|---|---|---|---|
| 2026-12-14 | Analyse | – | `04e064c` | Roadmap erstellt |
| 2026-12-14 | Build-Agent | WL-001 | uncommitted | `src/ui/match_results.gd` + Verdrahtung; Pause öffnet jetzt auch bei `ENDED`; Headless-Check (Results → Rematch → End → Menü) PASS. Spec-Artefakt in `openspec/spec.md` entfernt. |
| 2026-12-14 | OpenCode | WL-007 | `ae12a2b` | `GameBall.ball_touched` als einzige Kontaktquelle; `MatchManager.PlayerStats` mit Toren, Schüssen, Paraden, Ballbesitz, Top-Speed und Boost-Nutzung. Ballbesitz-Definition: letzter Ski-Kontakt innerhalb von 2,5 s zählt als Besitzer; Schuss = Ballgeschwindigkeit >6 m/s Richtung Gegentor; Parade = Kontakt im eigenen Drittel mit Ball >6 m/s Richtung eigenes Tor. Tore werden dem letzten Schützen (innerhalb 8 s) sonst dem letzten Kontakt zugeschrieben. Stats überleben Goal-Pause, Results zeigen Team-Summen, pro Spieler und MVP. Headless-Test: 1 Schuss + 1 Tor → konsistente Zahlen. |
| 2026-12-14 | OpenCode | WL-006 | `1ea93e9` | Konfigurierbares Tor-Limit (0/3/5/7/10) und Mercy (+3/+5/+7), gespeichert in MatchSettings und beim Start ins MatchManager gesetzt. Sieger wird nach der Tor-Pause über `_pending_end_winner` beendet — Torfeier bleibt erhalten. Training ignoriert beide Regeln. HUD-Caption „ERSTE ZU n · MERCY +n", Results zeigen die Regeln zusätzlich. Headless-Tests: 3 Tore bei Limit 3 → ENDED/Team A; Mercy +2 bei zwei Toren → ENDED/Team A. Overtime/Golden Goal unverändert. |
| 2026-12-14 | OpenCode | WL-005 | `1b0c489` | `WaveArena.set_participants(ball, team_a, team_b)` + Kickoff-Staffelung aus `KICKOFF_SPACING` (4 m), `set_participants_1v1()` als Kompatibilitätswrapper. `MatchManager.setup/set_teams` auf Team-Listen, `set_opponent()` als Wrapper; Kontroll-Enable und Restart iterieren über beide Teams. Öffentliche Array-Parameter bewusst untypisiert (typisierte Arrays scheitern an `Object.call()`), Interna bleiben statisch typisiert. GameRoot baut Teams aus Slot-Parität (gerade=A, ungerade=B) und überspringt geparkte Slots. Headless-Test 2v2: A bei x=±2/z=−12, B bei x=±2/z=+12; 1v1/Training/Bot-vs-Bot Smoke PASS. |
| 2026-12-14 | OpenCode | WL-004 | `86b840f` | `export_presets.cfg` mit Linux/X11 + Windows Desktop, `script_export_mode=2`, Debug-/Doku-Filter. Version `0.1.0`, Fenster 1280×720/resizable/VSync, Version im Window-Title. `tools/export.sh`, `build/` gitignored, README ergänzt. Verdrahtung von `src/debug/jet_ski_sandbox.gd` nach `src/game/game_root.gd` verschoben; Dev-Skripte werden nur noch dynamisch im Debug geladen, damit Filter greifen. **Einschränkung:** Export-Templates für 4.8 sind hier nicht installiert — Presets werden von Godot erkannt, der eigentliche Release-Export konnte nicht gefahren werden. parser + main-scene smoke PASS. |
| 2026-12-14 | OpenCode | WL-003 | `e8fe698` | Neuer Produkt-Entry `src/game/main.gd` + `main.tscn`, erbt per Pfad von der Sandbox (kein Copy-Paste). `run/main_scene` umgestellt. Dev-Panel, Free-Cam, R-Kickoff und prints an `OS.is_debug_build()` gebunden. **Abweichung:** Der Dev-Overlay-Schalter bleibt auf ausdrücklichen Wunsch auch im Debug-Build nicht mehr in den Optionen; `dev_overlay_enabled` ist Default `false` und nur noch per Code/F3 erreichbar. Debug-Start landet weiter im Hauptmenü, Dev-Tools bleiben im Debug-Build verfügbar. Parse + Smoke PASS. |
| 2026-12-14 | OpenCode | WL-010 | `18202c3` | `HudRadar` (Arena, Pads aktiv/Cooldown, Ball, alle Teilnehmer), `HudTeamMarkers` (projektierte P1–P8-Plates), Wetter-Icon. Abhängigkeit WL-005 pragmatisch über optionalen `participants`-Parameter in `MatchHUD.setup()` erfüllt; funktioniert mit 2 und 4 Teilnehmern. Geometrie/Pad-Label gecacht → keine Per-Frame-Allokationen. Parse + Smoke + HUD-Instanziierung PASS. |
| 2026-12-14 | OpenCode | WL-002 | `ce7578a` | `SettingsStore` (ConfigFile in `user://wave_league.cfg`), `MatchSettings.load_from_user()/save_to_user()`, Validierung/Clamping aller Werte. Variante **Debounce 0,5 s** gewählt: Slider erzeugen viele Events, aber nur eine Schreiboperation; zusätzlich Save bei Quit und `_exit_tree`. Defekte Datei → Defaults ohne Fehler. Headless-Roundtrip + Bad-File-Test PASS. |
| 2026-12-14/19 | OpenCode | WL-008…WL-019 | diverse | Goal-Cam/Zeitlupe, Training/Onboarding, Grafik-/Kamera-/Controller-Optionen, Input-Remapping, DE/EN, Accessibility, Splitscreen 2–4 Spieler, 2v2 mit Bot-Teamkollege, Audio-Content/dynamischer Mix, VFX-Politur, Test-Harness + CI. Status laut Tabelle `DONE`; Verifikation über die 349 Headless-Checks in `tests/smoke.gd` und `tests/split_screen_smoke.gd`. |
| 2026-12-19 | Build-Agent | Wasserfahrzeug-Auswahl | `39756bc`, `4c9f8f0`, `52294d3` | Auswahlbildschirm mit drei Rider-Modellen und Pre-Race-Announcer, 3D-Vorschau mit animiertem Wasser, danach pro Spieler eigene Panels mit Einzelbestätigung und kompakter Vorschau; Auswahl startet erst, wenn alle bestätigt haben. |
| 2026-12-19 | OpenCode | WL-022 (Teil) | `25f1c5e`, Branch `docs/openspec-baseline` | OpenSpec 2.4.1 installiert und initialisiert, 14 Capability-Specs als Baseline-Change geschrieben und archiviert, `openspec/spec.md` zum Verweis umgebaut, `docs/ARCHITECTURE.md` ergänzt, Ist-Stand und Doku-Verweise hier korrigiert. |

---

## 9. Offene Produktentscheidungen

Diese Fragen muss der Mensch beantworten, bevor die jeweiligen Tasks starten:

1. **Umfang „fertig":** Reicht 1v1 + 2v2 lokal, oder ist Online Pflicht? (WL-021)
2. **Plattformen:** Linux/Windows/macOS/Steam Deck – welche zuerst? (WL-004)
3. **Kunststil:** Prozeduraler Look bleibt, oder echte Assets/Modelle? (WL-017/018)
4. **Preis/Vertrieb:** Steam/Itch – beeinflusst Achievements, Cloud-Saves, Build.
5. **Lokalisierung:** Nur DE/EN oder mehr? (WL-013)
6. **Progression:** Unlocks rein kosmetisch oder Gameplay-relevant? (WL-020)
