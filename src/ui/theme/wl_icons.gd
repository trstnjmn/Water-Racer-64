class_name WlIcons
## Prozedurale Wireframe-Icons im Stil der Masterplan-Folien.
##
## Alle Icons werden in ein normalisiertes 0..1-Raster gezeichnet und über
## `draw()` auf einen CanvasItem gerendert. Keine Bildassets, keine .tscn,
## skaliert crisp bei jedem Font-Scale. Optional mit Glow-Kante.

enum Icon {
	WAVE,
	JETSKI,
	BALL,
	BOOST,
	GOAL,
	RADAR,
	DOLPHIN,
	WHALE,
	DUCK,
	SHIP,
	SUN,
	MOON,
	RAIN,
	STORM,
	GEAR,
	SOUND,
	INPUT,
	CLOCK,
}

const ICON_NAMES: Array[String] = [
	"Welle", "Jetski", "Ball", "Boost", "Tor", "Radar",
	"Delfin", "Wal", "Ente", "Schiff", "Sonne", "Mond",
	"Regen", "Sturm", "Optionen", "Ton", "Controller", "Uhr",
]


static func icon_name(icon: int) -> String:
	var index: int = clampi(icon, 0, ICON_NAMES.size() - 1)
	return ICON_NAMES[index]


## Zeichnet ein Icon in `rect`. `weight` ist die Linienbreite in Pixeln.
static func draw(icon: int, item: CanvasItem, rect: Rect2, color: Color, weight: float = 2.0) -> void:
	match icon:
		Icon.WAVE: _wave(item, rect, color, weight)
		Icon.JETSKI: _jetski(item, rect, color, weight)
		Icon.BALL: _ball(item, rect, color, weight)
		Icon.BOOST: _boost(item, rect, color, weight)
		Icon.GOAL: _goal(item, rect, color, weight)
		Icon.RADAR: _radar(item, rect, color, weight)
		Icon.DOLPHIN: _dolphin(item, rect, color, weight)
		Icon.WHALE: _whale(item, rect, color, weight)
		Icon.DUCK: _duck(item, rect, color, weight)
		Icon.SHIP: _ship(item, rect, color, weight)
		Icon.SUN: _sun(item, rect, color, weight)
		Icon.MOON: _moon(item, rect, color, weight)
		Icon.RAIN: _rain(item, rect, color, weight)
		Icon.STORM: _storm(item, rect, color, weight)
		Icon.GEAR: _gear(item, rect, color, weight)
		Icon.SOUND: _sound(item, rect, color, weight)
		Icon.INPUT: _input(item, rect, color, weight)
		Icon.CLOCK: _clock(item, rect, color, weight)
		_: _wave(item, rect, color, weight)


# --- Zeichen-Helfer -----------------------------------------------------------

static func _pt(rect: Rect2, x: float, y: float) -> Vector2:
	return rect.position + Vector2(x * rect.size.x, y * rect.size.y)


static func _center(rect: Rect2) -> Vector2:
	return rect.position + rect.size * 0.5


static func _radius(rect: Rect2, r: float) -> float:
	return r * minf(rect.size.x, rect.size.y)


static func _line(item: CanvasItem, rect: Rect2, a: Vector2, b: Vector2, color: Color, weight: float) -> void:
	item.draw_line(_pt(rect, a.x, a.y), _pt(rect, b.x, b.y), color, weight, true)


static func _glow_line(item: CanvasItem, rect: Rect2, a: Vector2, b: Vector2, color: Color, weight: float) -> void:
	item.draw_line(_pt(rect, a.x, a.y), _pt(rect, b.x, b.y), WlPalette.alpha(color, 0.18), weight * 3.0, true)
	_line(item, rect, a, b, color, weight)


static func _path(rect: Rect2, coords: Array[Vector2]) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for c: Vector2 in coords:
		points.append(_pt(rect, c.x, c.y))
	return points


static func _poly(item: CanvasItem, rect: Rect2, coords: Array[Vector2], color: Color, weight: float, closed: bool = false) -> void:
	var points: PackedVector2Array = _path(rect, coords)
	if closed:
		points.append(points[0])
	item.draw_polyline(points, color, weight, true)


static func _glow_poly(item: CanvasItem, rect: Rect2, coords: Array[Vector2], color: Color, weight: float, closed: bool = false) -> void:
	_poly(item, rect, coords, WlPalette.alpha(color, 0.16), weight * 3.0, closed)
	_poly(item, rect, coords, color, weight, closed)


static func _circle(item: CanvasItem, rect: Rect2, x: float, y: float, r: float, color: Color, weight: float, filled: bool = false) -> void:
	item.draw_circle(_pt(rect, x, y), _radius(rect, r), color, filled, -1.0 if filled else weight, true)


static func _arc(item: CanvasItem, rect: Rect2, cx: float, cy: float, r: float, from_deg: float, to_deg: float, color: Color, weight: float) -> void:
	var center: Vector2 = _pt(rect, cx, cy)
	item.draw_arc(center, _radius(rect, r), deg_to_rad(from_deg), deg_to_rad(to_deg), 32, color, weight, true)


static func _dot(item: CanvasItem, rect: Rect2, x: float, y: float, r: float, color: Color) -> void:
	item.draw_circle(_pt(rect, x, y), _radius(rect, r), color, true, -1.0, true)


# --- Symbole ------------------------------------------------------------------

static func _wave(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	for row: int in 3:
		var y0: float = 0.30 + row * 0.20
		var pts: Array[Vector2] = []
		for i: int in 13:
			var x: float = 0.04 + i * 0.077
			pts.append(Vector2(x, y0 + sin(x * TAU * 1.4 + row * 0.9) * 0.09))
		_glow_poly(item, rect, pts, color, weight)
	_dot(item, rect, 0.72, 0.22, 0.035, WlPalette.CYAN_SOFT)


static func _jetski(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.06, 0.64), Vector2(0.18, 0.80), Vector2(0.70, 0.80),
		Vector2(0.94, 0.60), Vector2(0.78, 0.52), Vector2(0.24, 0.52)
	], color, weight, true)
	_glow_line(item, rect, Vector2(0.42, 0.52), Vector2(0.42, 0.30), color, weight)
	_line(item, rect, Vector2(0.34, 0.30), Vector2(0.56, 0.30), color, weight)
	_circle(item, rect, 0.56, 0.20, 0.07, color, weight)
	_line(item, rect, Vector2(0.54, 0.27), Vector2(0.60, 0.48), color, weight)
	_line(item, rect, Vector2(0.06, 0.64), Vector2(0.02, 0.74), color, weight)
	_line(item, rect, Vector2(0.02, 0.88), Vector2(0.30, 0.88), WlPalette.alpha(color, 0.5), weight * 0.7)


static func _ball(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_circle(item, rect, 0.50, 0.50, 0.32, color, weight)
	_poly(item, rect, [
		Vector2(0.50, 0.30), Vector2(0.69, 0.43), Vector2(0.62, 0.65),
		Vector2(0.38, 0.65), Vector2(0.31, 0.43)
	], color, weight, true)
	_line(item, rect, Vector2(0.50, 0.30), Vector2(0.50, 0.18), color, weight * 0.8)
	_line(item, rect, Vector2(0.69, 0.43), Vector2(0.82, 0.38), color, weight * 0.8)
	_line(item, rect, Vector2(0.31, 0.43), Vector2(0.18, 0.38), color, weight * 0.8)
	_line(item, rect, Vector2(0.62, 0.65), Vector2(0.66, 0.79), color, weight * 0.8)
	_line(item, rect, Vector2(0.38, 0.65), Vector2(0.34, 0.79), color, weight * 0.8)


static func _boost(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.56, 0.04), Vector2(0.26, 0.54), Vector2(0.47, 0.54),
		Vector2(0.36, 0.96), Vector2(0.76, 0.40), Vector2(0.53, 0.40)
	], color, weight, true)


static func _goal(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.10, 0.22), Vector2(0.90, 0.22), Vector2(0.90, 0.76), Vector2(0.10, 0.76)
	], color, weight, true)
	for i: int in 5:
		var x: float = 0.10 + i * 0.20
		_line(item, rect, Vector2(x, 0.22), Vector2(x, 0.76), WlPalette.alpha(color, 0.55), weight * 0.7)
	for i: int in 3:
		var y: float = 0.22 + i * 0.27
		_line(item, rect, Vector2(0.10, y), Vector2(0.90, y), WlPalette.alpha(color, 0.55), weight * 0.7)


static func _radar(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_circle(item, rect, 0.50, 0.50, 0.40, color, weight)
	_circle(item, rect, 0.50, 0.50, 0.26, WlPalette.alpha(color, 0.65), weight * 0.8)
	_circle(item, rect, 0.50, 0.50, 0.11, WlPalette.alpha(color, 0.65), weight * 0.8)
	_line(item, rect, Vector2(0.10, 0.50), Vector2(0.90, 0.50), WlPalette.alpha(color, 0.5), weight * 0.7)
	_line(item, rect, Vector2(0.50, 0.10), Vector2(0.50, 0.90), WlPalette.alpha(color, 0.5), weight * 0.7)
	_glow_line(item, rect, Vector2(0.50, 0.50), Vector2(0.78, 0.22), color, weight)
	_dot(item, rect, 0.72, 0.62, 0.045, WlPalette.ORANGE)


static func _dolphin(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.06, 0.58), Vector2(0.28, 0.42), Vector2(0.54, 0.38),
		Vector2(0.72, 0.24), Vector2(0.84, 0.14)
	], color, weight)
	_poly(item, rect, [
		Vector2(0.06, 0.58), Vector2(0.30, 0.68), Vector2(0.55, 0.62),
		Vector2(0.72, 0.44), Vector2(0.84, 0.14)
	], color, weight)
	_poly(item, rect, [Vector2(0.46, 0.39), Vector2(0.40, 0.14), Vector2(0.57, 0.35)], color, weight, true)
	_glow_poly(item, rect, [
		Vector2(0.84, 0.14), Vector2(0.97, 0.06), Vector2(0.91, 0.24),
		Vector2(0.99, 0.32), Vector2(0.84, 0.14)
	], color, weight, true)
	_dot(item, rect, 0.74, 0.30, 0.025, WlPalette.CYAN_SOFT)


static func _whale(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.08, 0.54), Vector2(0.22, 0.38), Vector2(0.52, 0.32),
		Vector2(0.72, 0.40), Vector2(0.80, 0.56), Vector2(0.60, 0.70),
		Vector2(0.28, 0.70), Vector2(0.08, 0.54)
	], color, weight, true)
	_glow_poly(item, rect, [
		Vector2(0.80, 0.56), Vector2(0.96, 0.44), Vector2(0.90, 0.62),
		Vector2(0.98, 0.76), Vector2(0.78, 0.68)
	], color, weight, true)
	_poly(item, rect, [Vector2(0.36, 0.66), Vector2(0.46, 0.80), Vector2(0.56, 0.68)], color, weight)
	_dot(item, rect, 0.22, 0.48, 0.025, WlPalette.CYAN_SOFT)
	for i: int in 3:
		_line(item, rect, Vector2(0.44 + i * 0.04, 0.30), Vector2(0.40 + i * 0.06, 0.12), WlPalette.alpha(color, 0.7), weight * 0.8)


static func _duck(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.16, 0.72), Vector2(0.30, 0.50), Vector2(0.62, 0.48),
		Vector2(0.80, 0.70), Vector2(0.40, 0.82)
	], color, weight, true)
	_circle(item, rect, 0.64, 0.30, 0.15, color, weight)
	_glow_poly(item, rect, [Vector2(0.77, 0.30), Vector2(0.96, 0.35), Vector2(0.77, 0.40)], WlPalette.ORANGE, weight, true)
	_dot(item, rect, 0.68, 0.26, 0.022, WlPalette.TEXT)
	for i: int in 2:
		var pts: Array[Vector2] = []
		for j: int in 9:
			var x: float = 0.06 + j * 0.11
			pts.append(Vector2(x, 0.90 + sin(x * TAU * 1.6 + i) * 0.025))
		_poly(item, rect, pts, WlPalette.alpha(color, 0.6), weight * 0.8)


static func _ship(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.06, 0.60), Vector2(0.94, 0.60), Vector2(0.82, 0.82), Vector2(0.18, 0.82)
	], color, weight, true)
	for col: int in 3:
		for row: int in 2:
			var x: float = 0.20 + col * 0.18
			var y: float = 0.34 + row * 0.13
			_poly(item, rect, [Vector2(x, y), Vector2(x + 0.14, y), Vector2(x + 0.14, y + 0.10), Vector2(x, y + 0.10)], color, weight * 0.8, true)
	_poly(item, rect, [Vector2(0.76, 0.22), Vector2(0.86, 0.22), Vector2(0.86, 0.58), Vector2(0.76, 0.58)], color, weight, true)
	_line(item, rect, Vector2(0.81, 0.22), Vector2(0.81, 0.08), color, weight * 0.8)
	_wave(item, rect, WlPalette.alpha(color, 0.55), weight * 0.7)


static func _sun(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_circle(item, rect, 0.50, 0.50, 0.22, color, weight)
	for i: int in 8:
		var angle: float = i * TAU / 8.0
		var inner: Vector2 = Vector2(0.50 + cos(angle) * 0.28, 0.50 + sin(angle) * 0.28)
		var outer: Vector2 = Vector2(0.50 + cos(angle) * 0.42, 0.50 + sin(angle) * 0.42)
		_glow_line(item, rect, inner, outer, color, weight * 0.8)


static func _moon(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_arc(item, rect, 0.50, 0.50, 0.38, -70.0, 70.0, color, weight)
	_arc(item, rect, 0.50, 0.50, 0.38, 110.0, 250.0, color, weight)
	_arc(item, rect, 0.66, 0.50, 0.34, 120.0, 240.0, color, weight)
	_dot(item, rect, 0.34, 0.34, 0.02, WlPalette.CYAN_SOFT)


static func _rain(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_poly(item, rect, [
		Vector2(0.20, 0.52), Vector2(0.20, 0.38), Vector2(0.32, 0.28),
		Vector2(0.46, 0.32), Vector2(0.56, 0.20), Vector2(0.72, 0.26),
		Vector2(0.78, 0.40), Vector2(0.72, 0.52)
	], color, weight, true)
	for x: float in [0.34, 0.52, 0.70]:
		_glow_line(item, rect, Vector2(x, 0.60), Vector2(x - 0.05, 0.82), color, weight * 0.8)


static func _storm(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_poly(item, rect, [
		Vector2(0.20, 0.46), Vector2(0.20, 0.34), Vector2(0.32, 0.24),
		Vector2(0.46, 0.28), Vector2(0.56, 0.16), Vector2(0.72, 0.22),
		Vector2(0.78, 0.36), Vector2(0.72, 0.46)
	], color, weight, true)
	_glow_poly(item, rect, [
		Vector2(0.56, 0.48), Vector2(0.34, 0.78), Vector2(0.49, 0.78),
		Vector2(0.42, 0.96), Vector2(0.72, 0.62), Vector2(0.55, 0.62)
	], color, weight, true)


static func _gear(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_circle(item, rect, 0.50, 0.50, 0.24, color, weight)
	_circle(item, rect, 0.50, 0.50, 0.09, color, weight)
	for i: int in 8:
		var angle: float = i * TAU / 8.0
		_line(item, rect,
			Vector2(0.50 + cos(angle) * 0.26, 0.50 + sin(angle) * 0.26),
			Vector2(0.50 + cos(angle) * 0.40, 0.50 + sin(angle) * 0.40), color, weight)


static func _sound(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.10, 0.40), Vector2(0.28, 0.40), Vector2(0.48, 0.20),
		Vector2(0.48, 0.80), Vector2(0.28, 0.60), Vector2(0.10, 0.60)
	], color, weight, true)
	for r: float in [0.14, 0.26, 0.38]:
		_arc(item, rect, 0.48, 0.50, r, -55.0, 55.0, color, weight * 0.8)


static func _input(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_glow_poly(item, rect, [
		Vector2(0.16, 0.28), Vector2(0.84, 0.28), Vector2(0.92, 0.40),
		Vector2(0.92, 0.72), Vector2(0.78, 0.82), Vector2(0.22, 0.82),
		Vector2(0.08, 0.72), Vector2(0.08, 0.40)
	], color, weight, true)
	_line(item, rect, Vector2(0.22, 0.42), Vector2(0.22, 0.66), color, weight * 0.8)
	_line(item, rect, Vector2(0.10, 0.54), Vector2(0.34, 0.54), color, weight * 0.8)
	_dot(item, rect, 0.68, 0.44, 0.035, WlPalette.ORANGE)
	_dot(item, rect, 0.78, 0.56, 0.035, color)
	_line(item, rect, Vector2(0.44, 0.46), Vector2(0.56, 0.46), WlPalette.alpha(color, 0.7), weight * 0.8)


static func _clock(item: CanvasItem, rect: Rect2, color: Color, weight: float) -> void:
	_circle(item, rect, 0.50, 0.50, 0.40, color, weight)
	_glow_line(item, rect, Vector2(0.50, 0.50), Vector2(0.50, 0.26), color, weight)
	_glow_line(item, rect, Vector2(0.50, 0.50), Vector2(0.70, 0.60), color, weight)
	for i: int in 12:
		var angle: float = i * TAU / 12.0 - PI * 0.5
		_line(item, rect,
			Vector2(0.50 + cos(angle) * 0.34, 0.50 + sin(angle) * 0.34),
			Vector2(0.50 + cos(angle) * 0.39, 0.50 + sin(angle) * 0.39),
			WlPalette.alpha(color, 0.7), weight * 0.7)
