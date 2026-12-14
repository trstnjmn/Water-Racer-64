class_name WlPalette
## Zentrale Farbpalette des Wave-League-Blueprint-Stils.
##
## Semantik (verbindlich für alle UI-Dateien):
##   Cyan   = System, Spieler, Team A, interaktiv
##   Orange = Gegner, Team B, Action, Boost
##   Gelb   = Regel, Highlight, "Merke"-Banner (niemals für Zustände)
##
## Keine UI-Datei darf eigene Color-Konstanten definieren. Neue Farben gehören
## hierher und bekommen einen semantichen Namen, keinen Aussehensnamen.

# --- Flächen -----------------------------------------------------------------
const NAVY_DEEP: Color = Color("#04121F")
const NAVY: Color = Color("#061A2B")
const NAVY_PANEL: Color = Color("#0A2840")
const NAVY_PANEL_SOLID: Color = Color(0.039, 0.157, 0.251, 0.97)
const NAVY_PANEL_TRANSPARENT: Color = Color(0.039, 0.157, 0.251, 0.86)

# --- Primär: Cyan -------------------------------------------------------------
const CYAN: Color = Color("#22D3EE")
const CYAN_SOFT: Color = Color("#7FDBFF")
const CYAN_DIM: Color = Color(0.133, 0.827, 0.933, 0.42)
const CYAN_GLOW: Color = Color(0.133, 0.827, 0.933, 0.16)

# --- Sekundär: Orange ---------------------------------------------------------
const ORANGE: Color = Color("#FF8A3D")
const ORANGE_SOFT: Color = Color("#FFB173")
const ORANGE_DIM: Color = Color(1.0, 0.541, 0.239, 0.42)
const ORANGE_GLOW: Color = Color(1.0, 0.541, 0.239, 0.16)

# --- Highlight: Gelb ----------------------------------------------------------
const YELLOW: Color = Color("#FFD84D")
const YELLOW_DIM: Color = Color(1.0, 0.847, 0.302, 0.36)
const YELLOW_GLOW: Color = Color(1.0, 0.847, 0.302, 0.14)

# --- Text & Struktur ----------------------------------------------------------
const TEXT: Color = Color("#E8F7FF")
const TEXT_MUTED: Color = Color("#8FB8C9")
const GRID: Color = Color(0.133, 0.827, 0.933, 0.10)
const GRID_STRONG: Color = Color(0.133, 0.827, 0.933, 0.18)
const WHITE: Color = Color("#FFFFFF")
const BLACK: Color = Color("#020A12")
const SHADOW: Color = Color(0.01, 0.03, 0.06, 0.55)

# --- Teams (Alias, damit HUD/MainMenu dieselbe Quelle nutzen) -----------------
const TEAM_A: Color = CYAN
const TEAM_A_DIM: Color = CYAN_DIM
const TEAM_A_GLOW: Color = CYAN_GLOW
const TEAM_B: Color = ORANGE
const TEAM_B_DIM: Color = ORANGE_DIM
const TEAM_B_GLOW: Color = ORANGE_GLOW

# --- Status -------------------------------------------------------------------
const SUCCESS: Color = Color("#6EE7A8")
const DANGER: Color = Color("#FF5C5C")


## Gibt eine Kopie von `color` mit gesetztem Alpha zurück.
static func alpha(color: Color, a: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(a, 0.0, 1.0))


## Teamfarbe anhand der numerischen Team-ID (0 = A, alles andere = B).
static func team_color(team: int) -> Color:
	return TEAM_A if team == 0 else TEAM_B
