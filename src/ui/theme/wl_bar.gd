class_name WlBar
extends Control
## Segmentierter Balken für Boost, Reglerstände und Ladeanzeigen.

@export_range(0.0, 1.0, 0.01) var value: float = 1.0:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		queue_redraw()
@export var accent: Color = WlPalette.CYAN:
	set(new_value):
		accent = new_value
		queue_redraw()
@export var segments: int = 10:
	set(new_value):
		segments = clampi(new_value, 1, 40)
		queue_redraw()
@export var height: float = 14.0:
	set(new_value):
		height = maxf(6.0, new_value)
		update_minimum_size()
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(80.0, height)


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var cut: float = minf(4.0, rect.size.y * 0.3)
	var outline: PackedVector2Array = WlFrameStyle.closed(WlFrameStyle.bevel_points(rect, cut))
	draw_colored_polygon(WlFrameStyle.bevel_points(rect, cut), WlPalette.alpha(accent, 0.12))
	draw_polyline(outline, WlPalette.alpha(accent, 0.75), 1.0, true)

	var fill_rect: Rect2 = Rect2(rect.position, Vector2(rect.size.x * value, rect.size.y))
	if fill_rect.size.x > 2.0:
		var fill_points: PackedVector2Array = WlFrameStyle.bevel_points(fill_rect, cut)
		draw_colored_polygon(fill_points, WlPalette.alpha(accent, 0.85))
		draw_polyline(WlFrameStyle.closed(fill_points), accent, 1.0, true)

	for i: int in segments + 1:
		var x: float = rect.position.x + rect.size.x * float(i) / float(segments)
		draw_line(Vector2(x, rect.position.y + 2.0), Vector2(x, rect.end.y - 2.0), WlPalette.alpha(WlPalette.NAVY_DEEP, 0.65), 1.0, true)
