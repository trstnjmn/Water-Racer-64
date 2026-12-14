class_name TransitionOverlay
extends CanvasLayer
## Wellen-Wipe für Menü- und Match-Wechsel. 2 × 0,18 s, per reduce_motion
## abschaltbar. Reines Overlay — die eigentliche Transition läuft parallel.

const HALF_SEC: float = 0.18

enum State { IDLE, COVER, UNCOVER }

var _state: int = State.IDLE
var _progress: float = 0.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	var root: Control = Control.new()
	root.name = "WipeRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.draw.connect(_draw_wipe.bind(root))


func wipe() -> void:
	if not BlueprintBackdrop.motion_enabled:
		return
	_state = State.COVER
	_progress = 0.0
	visible = true


func _process(delta: float) -> void:
	if _state == State.IDLE:
		return
	# Echte Zeit: bei Goal-Slowmo (time_scale < 1) darf der Wipe nicht
	# mehrere Sekunden auf halbem Bildschirm haengen bleiben.
	_progress += (delta / maxf(Engine.time_scale, 0.01)) / HALF_SEC
	if _progress < 1.0:
		return
	if _state == State.COVER:
		_state = State.UNCOVER
		_progress = 0.0
	else:
		_state = State.IDLE
		visible = false


## 0 -> volle Breite beim Zudecken, volle Breite -> 0 beim Aufdecken.
## Der alte Wipe begann bei 0.5 und liess dadurch kurz die halbe Flaeche
## verschwinden.
func _reach_for(width: float) -> float:
	var progress: float = clampf(_progress, 0.0, 1.0)
	return width * (progress if _state == State.COVER else 1.0 - progress)


func _draw_wipe(root: Control) -> void:
	if _state == State.IDLE:
		return
	var s: Vector2 = root.size
	var reach: float = _reach_for(s.x)
	# Bei reach ~ 0 wuerden die Zacken (reach - 22) negativ und das Polygon
	# selbstschneidend -> Triangulation schlaegt fehl.
	if reach < 30.0:
		return
	var points: PackedVector2Array = PackedVector2Array()
	points.append(Vector2(0.0, 0.0))
	points.append(Vector2(reach, 0.0))
	points.append(Vector2(reach + 26.0, s.y * 0.35))
	points.append(Vector2(reach - 22.0, s.y * 0.62))
	points.append(Vector2(reach + 18.0, s.y))
	points.append(Vector2(0.0, s.y))
	root.draw_colored_polygon(points, WlPalette.alpha(WlPalette.NAVY_DEEP, 0.97))
	root.draw_polyline(points, WlPalette.CYAN, 2.0, true)
	root.draw_polyline(points, WlPalette.alpha(WlPalette.CYAN, 0.18), 8.0, true)
