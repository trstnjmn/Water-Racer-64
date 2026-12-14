# Wave League

Rocket League trifft Wave Race 64 — ein physikgetriebenes Arcade-Sportspiel in
Godot 4.8 (Jolt, Forward+).

## Start

Im Editor: `src/game/main.tscn` als Hauptszene öffnen und starten.
Per CLI: `godot --path .` — das Projekt startet direkt im Hauptmenü.

Die Dev-Sandbox (`src/debug/jet_ski_sandbox.tscn`) bleibt für F3–F8, Free-Cam
und Kickoff-Hotkey erhalten und ist nur im Debug-Build vollständig verfügbar.

## Build / Export

Version: `0.1.0` (`application/config/version` in `project.godot`).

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

## Dokumentation

- `docs/ROADMAP.md` — Task Board und Progress-Log
- `docs/DESIGN_SYSTEM.md` — Design-System (Blueprint-Stil)
- `openspec/spec.md` — technische Spezifikation
- `assets/audio/SOURCES.md` — Audio-Quellen und Lizenzhinweise
