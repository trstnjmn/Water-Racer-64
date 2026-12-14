# Voice-Clips — Wave Race 64 (D07b)

Die Voice-Dateien sind **noch nicht im Repo**. Die Quellseiten waren beim
Einbau nicht erreichbar (101soundboards HTTP 504, The Sounds Resource
Cloudflare). Die API und die Events sind bereits verdrahtet: Sobald Dateien
unter diesen Namen liegen, werden sie automatisch statt der Synthese-Fallbacks
verwendet (`AudioManager._load_or_build`).

| Dateiname | Quell-Clip | Verwendung |
|---|---|---|
| `voice_count_3.ogg` | Announcer (16000 Hz) 14 — „Three." | Countdown 3 |
| `voice_count_2.ogg` | Announcer (16000 Hz) 13 — „2." | Countdown 2 |
| `voice_count_1.ogg` | Announcer (16000 Hz) 12 — „ONE!" | Countdown 1 |
| `voice_go.ogg` | Announcer (16000 Hz) 15 — „Go!" | Kickoff |
| `voice_goal.ogg` | Announcer (16000 Hz) 16 — „You did it!" | Tor |
| `voice_boost.ogg` | Riders 02 — „Woo!" | Boost / Sprung |
| `voice_crash.ogg` | Riders 14 — „NOOOOO!" | Harte Landung |
| `voice_win.ogg` | Announcer (16000 Hz) 34 — „You're the champion!" | Results Sieg |
| `voice_lose.ogg` | Announcer (16000 Hz) 35 — „Second place. Way to go." | Results Niederlage |
| `voice_wrong_way.ogg` | Announcer (16000 Hz) 24 — „Wrong way!" | Falsche Richtung |

**Quellen:**
- https://www.101soundboards.com/boards/1600019-wave-race-64-nintendo-64-voices
- https://sounds.spriters-resource.com/nintendo_64/waverace64/asset/415169/

**Lizenz:** Wie die Musik — Nintendo-kommerziell, nur als lokaler Platzhalter.
Konvertierung: WAV/MP3 → `.ogg` (`ffmpeg -c:a libvorbis -q:a 4`).
