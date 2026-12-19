# Wave League — Design System (Blueprint UI)

> **Quelle:** `Wave_League_Masterplan.pdf` (14 Folien). Dieses Dokument ist die
> verbindliche Umsetzung der dort gezeigten Bildsprache für Menüs, Overlays und HUD.
>
> **Geltungsbereich:** alle Dateien unter `src/ui/` sowie die In-World-Materialien
> von Arena, Wasser, Boost-Pads und Gimmicks (`D05`).

---

## 1. Identität

**„90er-Low-Poly-Tropen + technisches Blaupausen-HUD."**

Die Präsentation benutzt Grafiken wie technische Zeichnungen: dunkler Nachthimmel,
feines Koordinatenraster, Crosshairs, abgeschrägte Panels, Leuchtfarben an Kanten
und Datenbänder, die von einem Zustand zum nächsten fließen. Genau das übernehmen
wir — nicht als Dekoration, sondern als **Informationshierarchie**:

| Farbe | Bedeutung | Verwendung |
|---|---|---|
| Cyan `#22D3EE` | System, Spieler, Team A, interaktiv | Fokus, Buttons, HUD-Werte, Raster |
| Orange `#FF8A3D` | Gegner, Team B, Action, Boost | Boost-Gauge, Gegner-Marker, Presse-States |
| Gelb `#FFD84D` | Regel, Highlight, „Merke"-Banner | Nur Regeln und Schlüsselhinweise — nie für Zustände |
| Navy `#061A2B` | Fläche | Hintergrund, Panel-Füllung |
| Weiß `#E8F7FF` | Text | Primärer Text |
| grau `#8FB8C9` | Sekundärtext | Labels, deaktivierte Elemente |

Blau/Orange ist colorblind-sicher. Gelb immer nur auf dunklem Grund.

---

## 2. Typografie

| Rolle | Font | Größe | Verwendung |
|---|---|---|---|
| Title | Chakra Petch Bold Italic | 52 | Logo, Splash, Siegerbanner |
| Heading | Chakra Petch Bold Italic | 30 | Screen-Titel, Panel-Köpfe |
| Number | Share Tech Mono | 22 | Score, Timer, Boost-Werte |
| Label | Share Tech Mono | 16 | Buttons, Menüpunkte, Callouts |
| Caption | Share Tech Mono | 13 | Fußnoten, HUD-Details, Readouts |

Beide Fonts liegen unter `assets/fonts/` und sind **OFL-lizenziert**
(`OFL-ChakraPetch.txt`, `OFL-ShareTechMono.txt`). Sie unterstützen deutsche
Umlaute. Zugriff ausschließlich über `WlType` — nie `load()` in UI-Dateien.

Variations werden gesetzt mit `WlType.apply_variation(control, WlType.Variation.HEADING)`.

---

## 3. Geometrie & Panel-Regeln

- **8px-Raster** für alle Abstände; Panel-Innenabstand 24px, mindestens 16px.
- **Abgeschrägte Ecken:** 8px Cut an allen vier Ecken (`WlPanel` zeichnet das
  Polygon). Keine runden Ecken, keine Schatten mit weichem Falloff.
- **Rahmen:** 1px Außenlinie in Cyan/Orange, dazu 1px Innenlinie im Abstand
  von 4px mit 35 % Alpha. Kein Doppelrahmen mit voller Deckkraft.
- **Glow:** nur als zweite, 3× breite Linie mit 16–18 % Alpha. Nie als
  `drop_shadow`-Filter auf Text.
- **Crosshairs:** in jeder Panel-Ecke ein 6px langes Fadenkreuz in `GRID_STRONG`.
- **Connector:** Callouts werden mit einer 1px-Linie zum Objekt geführt,
  endend in einem 3px Glow-Node.
- **Gelbes Banner:** nur für Regeltexte, vollbreit, dunkler Text auf Gelb.

**Do / Don't**

| Do | Don't |
|---|---|
| Wireframe-Linien, Node-Punkte | Foto-Texturen, Gradient-Buttons |
| Harte Kanten, 1px Linien | Runde Ecken, weiche Schatten |
| Cyan/Orange/Gelb semantisch nutzen | Farben für Deko zweckentfremden |
| Mono für Zahlen | Proportionale Fonts für Timer/Score |

---

## 4. Icon-Katalog

Alle Icons liegen in `src/ui/theme/wl_icons.gd` als `WlIcons.Icon`-Enum und
werden prozedural gezeichnet (`draw()` in ein `Rect2`). Keine PNG/SVG-Dateien.

| Icon | Verwendung |
|---|---|
| `WAVE` | Wasser, Wellenmodus, Sandbox |
| `JETSKI` | Fahrzeug, Spieler, Steuerung |
| `BALL` | Ball, Ball-Cam, Ziel |
| `BOOST` | Boost-Tank, Boost-Pads |
| `GOAL` | Tor, Results, Statistiken |
| `RADAR` | Minimap, Team-Marker |
| `DOLPHIN` / `WHALE` / `DUCK` / `SHIP` | Gimmicks, Options-Toggles |
| `SUN` / `MOON` / `RAIN` / `STORM` | Tageszeit und Wetter |
| `GEAR` / `SOUND` / `INPUT` / `CLOCK` | Optionen, Audio, Controller, Timer |

Jedes Icon hat einen deutschen Namen über `WlIcons.icon_name(icon)` für
Tooltips und Accessibility.

---

## 5. Bildschirmaufbau

### Menüs
- Hintergrund: `BlueprintBackdrop` — Raster, Crosshairs, langsam wanderndes
  Wellenband. Kein statisches Bild.
- Titel immer oben links mit 8px Cut; Modus-Auswahl als Karten, nicht als
  `OptionButton`.
- Fokus muss **sichtbar** sein: 2px Cyan-Rahmen + leichte Hintergrund-Aufhellung.
- Gamepad und Tastatur haben identische Pfade; versteckte Layer geben den
  Fokus über `_release_focus()` ab (bestehende Konvention).
- Klassische Controller-Bedienung: D-Pad/Stick bewegt den Fokus, A bestätigt,
  B geht zurück, LB/RB wechselt Tabs. Kein Bedienelement darf Maus oder
  Tastatur voraussetzen.
- Kein separater „Match starten"-Button: die Modus-Karten sind die Aktionen und
  führen direkt in die Wasserfahrzeugauswahl (Mehrspieler mit vorgeschaltetem
  Setup). Der Fokus liegt beim Öffnen auf der ersten Modus-Karte.

### Wasserfahrzeug-Auswahl
- Vertikale Liste: Titel, große 3D-Auswahlfläche, darunter die Buttons
  (z. B. „ZURÜCK"). Kein Untertitel, keine leere Seitenspalte.
- Die 3D-Fläche ist das primäre Bedienelement; Split-Auswahl behält ihr
  kompaktes 2×2-Raster pro Spieler.

### HUD
- Oben: TV-Scoreboard mit Team-Flügeln (Cyan/Orange), Timer-Platte mittig.
- Unten rechts: zirkulärer Boost-Gauge; unten links: Radar/Minimap.
- Ball-Pointer: Crosshair mit Glow, kein Pfeil.
- Wetter- und Gimmick-Icons nur als kleine Caption-Leiste,
  nie größer als 24px.
- Bei Split-Screen: alle Maße **relativ zum Viewport**, nicht zum Fenster.

### Overlays
- Pause/Results: Blueprint-Panel auf abgedunkeltem, leicht rasterigem Hintergrund.
- Goal-Countdown: 3-2-1 als Glow-Nodes, gelbes Banner für die Regel.
- Übergänge: Wellen-Wipe, 150–250 ms, abschaltbar via `reduce_motion`.

---

## 6. Audio (WL-D07)

Musik und Stinger stammen aus *Wave Race 64* (Kazumi Totaka). Quellen und
Lizenzstatus werden in `assets/audio/SOURCES.md` dokumentiert; die Dateien
liegen als `.ogg` vor (MP3/FLAC bleiben außerhalb des Repos).

| Zustand | Track |
|---|---|
| Title / Main Menu | `01 Title Theme` |
| Optionen | `02 Options` |
| Moduswahl | `03 Watercraft Select` |
| Training | `04 Welcome to…`, `05 Dolphin Park` |
| Match sonnig | `07 Sunny Beach (1997 Ver.)` |
| Match Sonnenuntergang | `08 Sunset Bay` |
| Overtime | `25 Final Lap` (Stinger) |
| Tor | Goal-Stinger + `Crowd Noise` (Gamerip) |
| Results | `30 1st Place` / `29 2nd Place` / `23 2P Vs. Finish` |

**Lizenz:** Nintendo / Pony Canyon, kommerziell. Nur für privaten Gebrauch
oder als klar gekennzeichneter Platzhalter. Austausch gegen lizenzfreie Musik
nur auf ausdrückliche Anweisung.

---

## 7. Code-Integration

| Datei | Zweck |
|---|---|
| `src/ui/theme/wl_palette.gd` | `WlPalette` — alle Farben |
| `src/ui/theme/wl_type.gd` | `WlType` — Fonts, Variations, `Theme` |
| `src/ui/theme/wl_icons.gd` | `WlIcons` — Wireframe-Icons |
| `src/ui/theme/wl_panel.gd` | abgeschrägte Panels (D02) |
| `src/ui/theme/wl_button.gd` | Buttons mit Fokus-Ring (D02) |
| `src/ui/theme/blueprint_backdrop.gd` | Raster-Hintergrund (D02) |

**Regel:** keine UI-Datei definiert eigene `Color(...)`-Konstanten. Alle
Farben kommen aus `WlPalette`, alle Fonts aus `WlType`, alle Icons aus
`WlIcons`. Statische Typisierung und Code-First bleiben verbindlich.

---

## 8. Motion & Accessibility (D06)

| Setting | Wirkung |
|---|---|
| `reduce_motion` | deaktiviert animierte Raster-Wellen (`BlueprintBackdrop.motion_enabled`) und Wellen-Wipes (`TransitionOverlay`) |
| `ui_sound_enabled` | schaltet Fokus-/Klick-Töne in `WlButton` über `WlUiAudio` stumm |
| Music/SFX/Master | bleiben getrennte Audio-Busse; `AudioManager.play_music_track()` blendet zwischen Zuständen |

**Schriftgröße:** vollständige Live-Skalierung (`font_scale`) ist noch offen
(`WL-014`); aktuell kommen die festen Größen aus `WlType`. Neue Screens
sollten `WlType.Variation` nutzen statt eigener `font_size`-Overrides.

**Lokalisierung:** alle Strings stehen als deutsche `const` am Dateikopf;
eine EN-Tabelle ist Teil von `WL-013` und hier nicht enthalten.

---

## 9. In-World (D05)

| Bereich | Umsetzung |
|---|---|
| Arena | Glas cyan getönt, Frame emittierend cyan, Netze cyan, Tore in Teamfarben aus `WlPalette` |
| Wasser | Navy-/Cyan-Farben aus der Palette, leichte Glow-Kante auf hohen Wellenkämmen im Shader — **keine Änderung an der Wellenmathematik** |
| Boost-Pads | Klein = Cyan, groß = Gelb, Cooldown = gedimmtes Text-Muted |
| Gimmicks | Dezenter Emissions-Glow über `GimmickBase.material()`, Farben bleiben lesbar |

Physik, Kollisionen, Wellenquellen und Gameplay-Verhalten sind unverändert.
