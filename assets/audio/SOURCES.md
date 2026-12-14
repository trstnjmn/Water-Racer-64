# Audio-Quellen — Wave League

## Wave Race 64 (Nintendo 64, 1996/1997)

- **Komponist:** Kazumi Totaka
- **Publisher:** Nintendo / Pony Canyon (PCCG-00425)
- **OST-Quelle:** https://downloads.khinsider.com/game-soundtracks/album/wave-race-64-original-soundtrack
- **Gamerip-Quelle:** https://downloads.khinsider.com/game-soundtracks/album/wave-race-64-n64-gamerip-1996
- **Sprach-Clips (vorgesehen):** https://www.101soundboards.com/boards/1600019-wave-race-64-nintendo-64-voices

### Lizenz / Hinweis

Die Aufnahmen sind **urheberrechtlich geschützt** (Nintendo / Pony Canyon).
Sie liegen hier als **Platzhalter für die lokale Entwicklung** vor. Für ein
öffentliches Repo oder einen Release müssen sie durch lizenzfreie Musik ersetzt
oder mit einer entsprechenden Freigabe versehen werden. Ein Austausch ist ohne
Änderung der Audio-API möglich: Dateien mit demselben Basisnamen überschreiben.

### Konvertierung

Quellen waren MP3; konvertiert mit `ffmpeg -c:a libvorbis -q:a 4` (44,1 kHz,
Stereo) nach `.ogg`. Die Musik-Rohdateien liegen **nicht** im Repo; die
Voice-MP3s jedoch schon (`voices/`). Der Goal-Stinger und der Abpfiff-Stinger
wurden auf je 4 s gekürzt. Der Motor-Loop stammt aus
https://freesound.org/people/richwise/sounds/432304/ (CC0 1.0, Tags „deep/twin/loop").
Der ursprünglich gewünschte SFXMint-V-Twin war nicht erreichbar (HTTP 429).

| Datei | Quell-Track |
|---|---|
| `music/title_theme.ogg` | OST 01 — Title Theme |
| `music/options.ogg` | OST 02 — Options |
| `music/watercraft_select.ogg` | OST 03 — Watercraft Select |
| `music/dolphin_park.ogg` | OST 05 — Dolphin Park |
| `music/sunny_beach.ogg` | OST 07 — Sunny Beach (1997 Ver.) |
| `music/match_loop.ogg` | Kopie von sunny_beach (Rückwärtskompatibilität) |
| `music/sunset_bay.ogg` | OST 08 — Sunset Bay |
| `music/vs_finish.ogg` | OST 23 — 2P Vs. Finish |
| `music/place_2nd.ogg` | OST 29 — 2nd Place |
| `music/place_1st.ogg` | OST 30 — 1st Place |
| `sfx/goal.ogg` | Gamerip 23 — VS. Mode Goal (4 s) |
| `sfx/crowd_noise.ogg` | Gamerip 31 — Crowd Noise |
| `sfx/overtime.ogg` | Gamerip 25 — Final Lap |
| `sfx/match_end.ogg` | OST 21 — Game Over (4 s) |
| `sfx/engine_loop.ogg` | Freesound *XSR700 tickover loop* by richwise — CC0 1.0, HQ-Preview konvertiert. Boost nutzt denselben Loop mit 1,45× Pitch. |

### Noch offen

Voice-Clips aus dem 101soundboards-Board sind benannt („Announcer … Three.",
„Riders … Woo!", „NOOOOO!"). Die Verkabelung steht bereits: `AudioManager`
lädt `assets/audio/voices/voice_*.ogg` und nutzt synthetische Fallbacks,
solange die Dateien fehlen. Countdown (3/2/1/Go), Tor und Results sind
angeschlossen. Dateien und genaue Quell-Clips siehe `voices/VOICES.md`.
