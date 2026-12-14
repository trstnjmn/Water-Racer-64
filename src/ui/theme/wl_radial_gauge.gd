class_name WlRadialGauge
extends Control
## Zirkulärer Boost-Gauge im Stil der Masterplan-Folien.

const START_DEG: float = -225.0
const SWEEP_DEG: float = 270.0

@export_range(0.0, 1.0, 0.01) var value: float = 1.0:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		queue_redraw()
@export var label_text: String = "BOOST":
	set(new_value):
		label_text = new_value
		queue_redraw()
@export var accent: Color = WlPalette.ORANGE:
	set(new_value):
		accent = new_value
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(96.0, 96.0)


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.40

	draw_arc(center, radius, deg_to_rad(START_DEG), deg_to_rad(START_DEG + SWEEP_DEG), 48, WlPalette.alpha(accent, 0.18), 8.0, true)
	draw_arc(center, radius, deg_to_rad(START_DEG), deg_to_rad(START_DEG + SWEEP_DEG), 48, WlPalette.alpha(accent, 0.55), 1.5, true)

	if value > 0.0:
		draw_arc(
			center, radius,
			deg_to_rad(START_DEG),
			deg_to_rad(START_DEG + SWEEP_DEG * value),
			48, accent, 5.0, true
		)

	for i: int in 11:
		var angle: float = deg_to_rad(START_DEG + SWEEP_DEG * float(i) / 10.0)
		var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * (radius + 4.0)
		var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * (radius + 9.0)
		draw_line(inner, outer, WlPalette.alpha(WlPalette.TEXT_MUTED, 0.8), 1.0, true)

	var font: Font = WlType.font_mono()
	var percent: String = "%d%%" % int(roundf(value * 100.0))
	draw_string(font, Vector2(center.x, center.y + 2.0), percent, HORIZONTAL_ALIGNMENT_CENTER, -1.0, WlType.SIZE_NUMBER, WlPalette.TEXT)
	draw_string(font, Vector2(center.x, center.y + WlType.SIZE_NUMBER + 8.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, WlType.SIZE_CAPTION, WlPalette.TEXT_MUTED)
