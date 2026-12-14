# Voice-Clips — Wave Race 64 (D07b)

Die Clips liegen jetzt als `.mp3` im Ordner (von 101soundboards) und wurden
zusätzlich in die von `AudioManager` erwarteten `.ogg`-Namen konvertiert.
Dateien mit den `voice_*.ogg`-Namen werden automatisch statt der
Synthese-Fallbacks verwendet.

| Zieldatei | Quell-MP3 | Verwendung |
|---|---|---|
| `voice_count_3.ogg` | `...-announcer-16000hz-14-three.mp3` | Countdown 3 |
| `voice_count_2.ogg` | `...-announcer-16000hz-13-2.mp3` | Countdown 2 |
| `voice_count_1.ogg` | `...-announcer-16000hz-12-one.mp3` | Countdown 1 |
| `voice_go.ogg` | `...-announcer-16000hz-15-go.mp3` | Kickoff |
| `voice_goal.ogg` | `...-announcer-16000hz-16-you-did-it.mp3` | Tor |
| `voice_boost.ogg` | `...-riders-02-woo.mp3` | Boost / Sprung |
| `voice_crash.ogg` | `...-riders-14-nooooo.mp3` | Harte Landung |
| `voice_win.ogg` | `...-announcer-16000hz-18-way-to-go.mp3` | Results Sieg (Ersatz für „You're the champion!", nicht vorhanden) |
| `voice_lose.ogg` | `...-announcer-16000hz-20-nice-try.mp3` | Results Niederlage (Ersatz für „Second place", nicht vorhanden) |
| `voice_wrong_way.ogg` | — | **fehlt weiterhin** → Synth-Fallback (`Wrong way!` 16000/24 nicht im Ordner) |

## Names-Auffälligkeiten in den MP3s

- `...-riders-01-o.mp3`: Original „O..." — Filename auf `o` gekürzt, OK.
- `...-instructor-13-...-a.mp3` und `...-instructor-14-...-push-.mp3`: Namen
  abgeschnitten, aber die Nummern 13/14 sind eindeutig.
- `...-instructor-10-...-hold (1).mp3`: versehentlicher Doppel-Download von
  Clip 10 — eine der beiden Dateien kann gelöscht werden.
- Nicht vorhanden: Announcer 16000 Hz 08, 23–41; 14500 Hz 05 und 09–14;
  Riders 09; Instructor 01–03 und 11. Für die aktuell verdrahteten Events
  ist das unkritisch.

## Lizenz

Nintendo-kommerziell, nur als lokaler Platzhalter — siehe `../SOURCES.md`.
Konvertierung: `ffmpeg -c:a libvorbis -q:a 4`.
