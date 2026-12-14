class_name TitleScreen
extends Control
## Dekorativer Titel-Layer fürs Hauptmenü: riesiges, transluzentes Logo
## und Wireframe-Wellen im Hintergrund. Kein Input, kein eigener Flow.

const TITLE: String = "WAVE LEAGUE"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		return

	var font: Font = WlType.font_display()
	var size_px: float = clampf(s.x * 0.115, 48.0, 168.0)
	var text_width: float = font.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, int(size_px)).x
	var pos: Vector2 = Vector2((s.x - text_width) * 0.5, s.y * 0.34)
	draw_string(font, pos, TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(size_px), WlPalette.alpha(WlPalette.CYAN, 0.10))

	for row: int in 3:
		var rect: Rect2 = Rect2(
			Vector2(-s.x * 0.05, s.y * (0.58 + row * 0.10)),
			Vector2(s.x * 1.10, s.y * 0.18)
		)
		WlIcons.draw(
			WlIcons.Icon.WAVE, self, rect,
			WlPalette.alpha(WlPalette.CYAN, 0.12 - row * 0.025), 1.5
		)
