# Physik-Tuning (Debug)

Live-Overlay für alle physikalischen Parameter — nur im Debug-Build.

## Bedienung

- **F4** öffnet/schließt das Panel (F3 bleibt das alte Dev-Panel).
- Slider ändern Werte **sofort** an allen Jetskis, Bällen und deren
  Buoyancy-Probes — auch an Objekten, die nach einem Kickoff neu erzeugt werden.
- **Speichern** schreibt `user://wave_league_physics.json` (Arbeitsstand,
  wird beim nächsten Debug-Start automatisch geladen).
- **Export JSON** schreibt `res://docs/physics_tuning.json` — die Datei, die
  du mir zum Übernehmen der Werte geben kannst.
- **Laden** liest den Arbeitsstand, **Reset** stellt die Code-Defaults wieder
  her. **Esc** schließt das Panel.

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

- Masse, Kollisionsformen und Wellenmathematik sind **keine** Tuning-Werte —
  die bleiben Code-Konstanten, sonst kann die Simulation instabil werden.
- Im Release wird `PhysicsTuning` nicht verwendet; die `@export`-Defaults
  gelten. Nach Freigabe der Werte werden sie als neue Defaults übernommen und
  das Panel kann entfernt oder weiterhin debug-only belassen werden.
