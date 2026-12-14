class_name BlueprintBackdrop
extends Control
## Blaupausen-Hintergrund: Raster, Crosshairs und wanderndes Wellenband.
## Nur für Menüs/Overlays. HUD nutzt die statische Variante (animate = false).

@export var grid_step: float = 40.0:
	set(new_value):
		grid_step = maxf(16.0, new_value)
		queue_redraw()
@export var animate: bool = true:
	set(new_value):
		animate = new_value
		set_process(animate)
		queue_redraw()
@export var wave_speed: float = 0.25:
	set(new_value):
		wave_speed = maxf(0.0, new_value)
@export var wave_amplitude: float = 18.0:
	set(new_value):
		wave_amplitude = maxf(0.0, new_value)
		queue_redraw()
@export var show_waves: bool = true:
	set(new_value):
		show_waves = new_value
		queue_redraw()

## Globaler Motion-Schalter (reduce_motion aus MatchSettings).
static var motion_enabled: bool = true

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(animate)


func _process(delta: float) -> void:
	if not motion_enabled or not is_visible_in_tree():
		return
	_time += delta * wave_speed
	queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		return

	draw_rect(Rect2(Vector2.ZERO, s), WlPalette.NAVY)
	var step: float = grid_step
	var x: float = 0.0
	while x <= s.x:
		var color: Color = WlPalette.GRID_STRONG if fmod(x, step * 5.0) < 0.5 else WlPalette.GRID
		draw_line(Vector2(x, 0.0), Vector2(x, s.y), color, 1.0, true)
		x += step
	var y: float = 0.0
	while y <= s.y:
		var color: Color = WlPalette.GRID_STRONG if fmod(y, step * 5.0) < 0.5 else WlPalette.GRID
		draw_line(Vector2(0.0, y), Vector2(s.x, y), color, 1.0, true)
		y += step

	_draw_crosshairs(s)

	if show_waves:
		for row: int in 3:
			var points: PackedVector2Array = PackedVector2Array()
			var base_y: float = s.y * (0.62 + row * 0.09)
			var i: int = 0
			while i <= 48:
				var px: float = s.x * float(i) / 48.0
				var py: float = base_y + sin(px * 0.008 + _time * 2.0 + float(row) * 1.1) * wave_amplitude
				points.append(Vector2(px, py))
				i += 1
			draw_polyline(points, WlPalette.alpha(WlPalette.CYAN, 0.16 - row * 0.035), 1.5, true)


func _draw_crosshairs(s: Vector2) -> void:
	var len: float = 14.0
	var pad: float = 18.0
	var color: Color = WlPalette.GRID_STRONG
	draw_line(Vector2(pad, 0.0), Vector2(pad, len), color, 1.0, true)
	draw_line(Vector2(0.0, pad), Vector2(len, pad), color, 1.0, true)
	draw_line(Vector2(s.x - pad, 0.0), Vector2(s.x - pad, len), color, 1.0, true)
	draw_line(Vector2(s.x, pad), Vector2(s.x - len, pad), color, 1.0, true)
	draw_line(Vector2(pad, s.y), Vector2(pad, s.y - len), color, 1.0, true)
	draw_line(Vector2(0.0, s.y - pad), Vector2(len, s.y - pad), color, 1.0, true)
	draw_line(Vector2(s.x - pad, s.y), Vector2(s.x - pad, s.y - len), color, 1.0, true)
	draw_line(Vector2(s.x, s.y - pad), Vector2(s.x - len, s.y - pad), color, 1.0, true)
