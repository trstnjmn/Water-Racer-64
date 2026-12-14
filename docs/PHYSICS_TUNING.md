# Physik-Tuning (Debug)

Live-Overlay für alle physikalischen Parameter — nur im Debug-Build.

## Bedienung

- **F3** öffnet das Dev-Panel, **F4** das Physik-Panel. Beide sind jetzt
  **eigene Fenster** außerhalb des Spielfelds (`embed_subwindows=false`) und
  lassen sich frei verschieben; F8 bleibt der Free-Cam-Hotkey, das Schiff
  wird im Dev-Panel jetzt mit **F9** ausgelöst.
- Jede Zeile zeigt **Parameter, betroffenes Objekt, Slider, aktueller Wert,
  Originalwert** und einen **↺**-Button zum Zurücksetzen genau dieses Werts;
  darunter steht eine kurze Erklärung. Es gibt 110 sicher verstellbare Werte für Jetski,
  Jetski-Probes, Ball und Ball-Probes — inklusive aller Boost-, Geschwindigkeits-,
  Luft-, Flip- und Landungsparameter.
- Slider ändern Werte **sofort** an allen Jetskis, Bällen und deren
  Buoyancy-Probes — auch an Objekten, die nach einem Kickoff neu erzeugt werden.
- **Speichern** schreibt `user://wave_league_physics.json` (Arbeitsstand,
  wird beim nächsten Debug-Start automatisch geladen).
- **Export JSON** schreibt `res://docs/physics_tuning.json` — die Datei, die
  du mir zum Übernehmen der Werte geben kannst.
- **Laden** liest den Arbeitsstand, **Reset** stellt alle Code-Defaults wieder
  her. **Esc** schließt das Panel.
- Die vier Kategorien (**Jetski**, **Jetski-Probe**, **Ball**, **Ball-Probe**)
  lassen sich über **▾/▸** auf-/zuklappen.
- Mit **★/☆** neben einem Parameter markierst du Favoriten. Sie erscheinen
  zusätzlich ganz oben unter **FAVORITEN** und bleiben in
  `user://wave_league_physics_favorites.json` erhalten.
- Im F3-Dev-Panel gibt es den Button **„◇ Proben & Hitbox ein/aus"**: Er zeigt
  die Auftriebspunkte als Drahtkugeln und die Kollisionsformen als Drahtgitter.

## Dateiformat

```json
{
  "version": 1,
  "jetski/roll_damping": 312.0,
  "jetski_probe/buoyancy_force": 1725.0,
  "ball/water_drag": 0.8,
  "ball_probe/vertical_damping": 1.4
}
```

Flache, benannte Pfade; `version` kennzeichnet das Format. Unbekannte oder
falsch typisierte Felder werden beim Laden ignoriert. `docs/physics_tuning.json`
enthält den aktuellen Stand aller Parameter als Startpunkt.

## Gruppen

| Präfix | Objekt |
|---|---|
| `jetski/` | `JetSki` — Roll, Pitch, Adhesion, Landung, Recovery, Flip |
| `jetski_probe/` | Buoyancy-Probes der Jetskis |
| `ball/` | `GameBall` — Drag, Auftrieb, Aufrichten, Speed-Cap |
| `ball_probe/` | Buoyancy-Probes des Balls |

## Wichtig

- Masse, Kollisionsformen, Fonts und Wellenmathematik sind **keine** Tuning-Werte —
  die bleiben Code-Konstanten, sonst kann die Simulation instabil werden.
- `restitution`/`friction` werden beim Anwenden auch direkt in das
  `PhysicsMaterial` des Balls geschrieben.
- Im Release wird `PhysicsTuning` nicht verwendet; die `@export`-Defaults
  gelten. Nach Freigabe der Werte werden sie als neue Defaults übernommen und
  das Panel kann entfernt oder weiterhin debug-only belassen werden.
