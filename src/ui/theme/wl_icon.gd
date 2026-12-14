class_name WlIcon
extends Control
## Zeichnet ein prozedurales Wireframe-Icon aus WlIcons.

@export var icon: int = WlIcons.Icon.WAVE:
	set(value):
		icon = value
		queue_redraw()
		update_minimum_size()
@export var tint: Color = WlPalette.CYAN:
	set(value):
		tint = value
		queue_redraw()
@export var weight: float = 2.0:
	set(value):
		weight = maxf(0.5, value)
		queue_redraw()
@export var side: float = 24.0:
	set(value):
		side = maxf(8.0, value)
		update_minimum_size()
		queue_redraw()


func _draw() -> void:
	WlIcons.draw(icon, self, Rect2(Vector2.ZERO, size), tint, weight)


func _get_minimum_size() -> Vector2:
	return Vector2(side, side)
