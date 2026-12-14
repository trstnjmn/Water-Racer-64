class_name HudTeamMarkers
extends Control
## Nameplates über den Jetskis. Projektiert Weltpositionen über die
## Match-Kamera und zeichnet kompakte, abgeschrägte Marker-Plates.

const BOT_LABEL: String = "BOT"
const OFFSET_Y: float = -14.0

var _camera: Camera3D = null
var _participants: Array[JetSki] = []
var _local_player: JetSki = null
var _markers: Array[Marker] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(camera: Camera3D, participants: Array[JetSki], local_player: JetSki = null) -> void:
	_camera = camera
	_participants = participants
	_local_player = local_player
	for marker: Marker in _markers:
		remove_child(marker)
		marker.queue_free()
	_markers.clear()
	for index: int in mini(participants.size(), 8):
		var marker: Marker = Marker.new()
		marker.label_text = "P%d" % (index + 1)
		marker.accent = WlPalette.team_color(index)
		add_child(marker)
		_markers.append(marker)


## Pro Frame: nur Positionen und Sichtbarkeit aktualisieren, keine Allokationen.
func update_markers() -> void:
	for index: int in range(_markers.size()):
		var marker: Marker = _markers[index]
		if index >= _participants.size():
			marker.visible = false
			continue
		var ski: JetSki = _participants[index]
		if not is_instance_valid(ski) or _camera == null:
			marker.visible = false
			continue
		# Geparkte Slots (z. B. P3/P4 im 1v1) und das eigene Fahrzeug
		# bekommen keinen Marker.
		if not ski.visible or ski == _local_player:
			marker.visible = false
			continue
		var is_bot: bool = not bool(ski.get("is_player_controlled"))
		marker.label_text = BOT_LABEL if is_bot else "P%d" % (index + 1)
		var world: Vector3 = ski.global_position + Vector3(0.0, 2.6, 0.0)
		if not _camera.is_position_in_frustum(world):
			marker.visible = false
			continue
		var projected: Vector2 = _camera.unproject_position(world)
		marker.visible = true
		marker.position = projected + Vector2(-marker.plate_size.x * 0.5, OFFSET_Y)


class Marker extends Control:
	var label_text: String = "P1":
		set(value):
			if label_text == value:
				return
			label_text = value
			if _label != null:
				_label.text = value
	var accent: Color = WlPalette.CYAN:
		set(value):
			accent = value
			if _label != null:
				_label.add_theme_color_override("font_color", value)
			queue_redraw()

	var plate_size: Vector2 = Vector2(42.0, 22.0)
	var _label: Label = null
	var _outline: PackedVector2Array = PackedVector2Array()


	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = plate_size
		_label = Label.new()
		_label.text = label_text
		_label.add_theme_font_override("font", WlType.font_mono())
		_label.add_theme_font_size_override("font_size", WlType.SIZE_CAPTION)
		_label.add_theme_color_override("font_color", accent)
		_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_label)
		_rebuild()


	func _rebuild() -> void:
		_outline = WlFrameStyle.closed(
			WlFrameStyle.bevel_points(Rect2(Vector2.ZERO, plate_size), 5.0)
		)
		queue_redraw()


	func _draw() -> void:
		draw_colored_polygon(
			WlFrameStyle.bevel_points(Rect2(Vector2.ZERO, size), 5.0),
			WlPalette.alpha(WlPalette.NAVY_DEEP, 0.86)
		)
		draw_polyline(_outline, accent, 1.0, true)
