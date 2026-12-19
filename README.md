# Wave League

**[⬇ Beta herunterladen: Linux (AppImage oder ZIP) & Windows](https://github.com/trstnjmn/Water-Racer-64/releases)**

Rocket League trifft Wave Race 64 — ein physikgetriebenes Arcade-Sportspiel in
Godot 4.8 (Jolt, Forward+).

## Start

Im Editor: `src/game/main.tscn` als Hauptszene öffnen und starten.
Per CLI: `godot --path .` — das Projekt startet direkt im Hauptmenü.

Die Dev-Sandbox (`src/debug/jet_ski_sandbox.tscn`) bleibt für F3–F8, Free-Cam
und Kickoff-Hotkey erhalten und ist nur im Debug-Build vollständig verfügbar.

## Build / Export

Version: `0.1.13-beta` (`application/config/version` in `project.godot`).

Voraussetzung: **Godot 4.8 Export-Templates** installiert.

```sh
./tools/export.sh
```

Das Skript erzeugt:

- `build/linux/WaveLeague.x86_64`
- `build/windows/WaveLeague.exe`

Beide Presets liegen in `export_presets.cfg`, schließen Debug-Szenen und
Dokumentation aus und exportieren GDScript als binäre Tokens (keine `.gd`-Quellen
im Paket). `build/` ist gitignored.

Einzelne Exporte:

```sh
godot --headless --path . --export-release "Linux/X11" build/linux/WaveLeague.x86_64
godot --headless --path . --export-release "Windows Desktop" build/windows/WaveLeague.exe
```

## Beta-Builds und Dev-Tools

Ein `v*`-Tag löst `.github/workflows/release.yml` aus: Das Workflow exportiert
**Linux/X11** und **Windows Desktop** als Release-Builds und hängt beide ZIPs
an eine Pre-Release.

Die Dev-Tools (F3 Dev-Panel, F4 Physik-Tuning, F8 Free-Cam) sind im Release
standardmäßig **aus**. Sie lassen sich bewusst aktivieren:

- beim Start mit `--dev`, z. B. `./WaveLeague.x86_64 --dev` bzw. eine
  Windows-Verknüpfung mit `--dev` als Ziel-Parameter;
- dauerhaft mit `--enable-dev` (einmalig) — das schreibt
  `user://wave_league_dev.cfg` mit `[dev] enabled=true`;
- oder direkt durch Anlegen dieser Config-Datei.

Debug-Builds haben die Tools immer aktiv.

## Automatischer Update-Check

Der Release-Build fragt beim Start die GitHub-Releases ab. Gibt es eine
neuere Version, erscheint ein Dialog mit Versionshinweisen und den Buttons:

- **Herunterladen** — lädt das passende Archiv (Linux oder Windows) automatisch
  nach `user://updates/`;
- **Datei öffnen** — öffnet den Ordner mit dem heruntergeladenen Archiv;
- **Release-Seite** — öffnet die Release-Seite im Browser;
- **Später** — schließt den Dialog.

In den Optionen gibt es dafür **Automatisch nach Updates suchen** sowie
**Jetzt nach Update suchen** für eine manuelle Prüfung.

Das eigene Programm kann sich unter Windows nicht selbst überschreiben.
Deshalb installiert der Updater nicht automatisch, sondern stellt das Archiv
bereit — du entpackst es über das bestehende Spiel.

## Dokumentation

- `openspec/specs/` — verbindliche Verhaltens-Specs (14 Capabilities, OpenSpec)
- `openspec/spec.md` — Verweis auf Specs, Config und Architektur
- `docs/ARCHITECTURE.md` — Systeme, Signale, Datenfluss, Guardrails
- `docs/ROADMAP.md` — Task Board, Ideen-Backlog und Progress-Log
- `docs/DESIGN_SYSTEM.md` — Design-System (Blueprint-Stil)
- `docs/PHYSICS_TUNING.md` — Physik-Tuning
- `assets/audio/SOURCES.md` — Audio-Quellen und Lizenzhinweise

## Specs (OpenSpec)

```sh
openspec view                     # Überblick über Specs und Changes
openspec list --specs             # Capabilities
openspec validate --all --strict  # Specs und Delta-Specs prüfen
openspec list --all               # aktive und archivierte Changes
```

Neue Features werden als Change in `openspec/changes/` geplant (Proposal,
Delta-Specs, Design, Tasks) und nach Umsetzung mit `openspec archive` in die
Haupt-Specs überführt.
