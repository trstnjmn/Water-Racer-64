class_name HudRadar
extends Control
## Prozedurale Minimap: Arena, Boost-Pads, Ball und alle Teilnehmer.
## Gezeichnet aus der geteilten Simulation — keine Textur, keine .tscn.

const FIELD_LENGTH: float = 100.0
const FIELD_WIDTH: float = 65.0
const RADAR_SIZE: Vector2 = Vector2(180.0, 210.0)
const PAD_RADIUS: float = 3.5
const PLAYER_RADIUS: float = 4.5
const BALL_RADIUS: float = 3.0

var _participants: Array[JetSki] = []
var _ball: Node3D = null
var _pads: Array[Node3D] = []

var _field: Rect2 = Rect2()
var _outline: PackedVector2Array = PackedVector2Array()
var _frame_fill: PackedVector2Array = PackedVector2Array()
var _frame_outline: PackedVector2Array = PackedVector2Array()
var _pad_points: PackedVector2Array = PackedVector2Array()
var _pad_active: PackedByteArray = PackedByteArray()
var _player_points: PackedVector2Array = PackedVector2Array()
var _ball_point: Vector2 = Vector2.ZERO
var _pad_label: String = "PADS 0/0"
var _cached_pad_total: int = -1
var _cached_pad_active: int = -1


func _init() -> void:
	custom_minimum_size = RADAR_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	resized.connect(_rebuild_geometry)
	_rebuild_geometry()


## Wird pro Frame aus dem HUD gerufen — schreibt nur in vorhandene Arrays.
func update_positions() -> void:
	_pad_points.resize(_pads.size())
	_pad_active.resize(_pads.size())
	for index: int in range(_pads.size()):
		var pad: Node3D = _pads[index]
		if not is_instance_valid(pad) or not pad.visible:
			_pad_active[index] = 0
			continue
		_pad_points[index] = _world_to_radar(pad.global_position)
		_pad_active[index] = 1 if not bool(pad.call("is_on_cooldown")) else 0

	_player_points.resize(_participants.size())
	for index: int in range(_participants.size()):
		var ski: JetSki = _participants[index]
		if not is_instance_valid(ski):
			continue
		_player_points[index] = _world_to_radar(ski.global_position)

	_ball_point = _world_to_radar(_ball.global_position) if is_instance_valid(_ball) else Vector2.ZERO
	queue_redraw()


func setup(participants: Array[JetSki], ball: Node3D, arena: Node3D) -> void:
	_participants = participants
	_ball = ball
	_pads.clear()
	if is_instance_valid(arena):
		var raw_pads: Array = arena.call("get_boost_pads") as Array
		for pad: Node3D in raw_pads:
			if is_instance_valid(pad) and pad.visible:
				_pads.append(pad)
	_rebuild_geometry()


func _rebuild_geometry() -> void:
	var inner_h: float = size.y - 30.0
	var inner_w: float = inner_h * (FIELD_WIDTH / FIELD_LENGTH)
	_field = Rect2(
		Vector2((size.x - inner_w) * 0.5, 15.0),
		Vector2(inner_w, inner_h)
	)
	_outline = PackedVector2Array([
		_field.position,
		Vector2(_field.end.x, _field.position.y),
		_field.end,
		Vector2(_field.position.x, _field.end.y),
		_field.position,
	])
	_frame_fill = WlFrameStyle.bevel_points(Rect2(Vector2.ZERO, size), 8.0)
	_frame_outline = WlFrameStyle.closed(_frame_fill)
	queue_redraw()


func _world_to_radar(world: Vector3) -> Vector2:
	var nx: float = (world.x / FIELD_WIDTH) + 0.5
	var nz: float = (world.z / FIELD_LENGTH) + 0.5
	return Vector2(
		_field.position.x + clampf(nx, 0.0, 1.0) * _field.size.x,
		_field.position.y + clampf(nz, 0.0, 1.0) * _field.size.y
	)


func _draw() -> void:
	if _frame_fill.is_empty():
		return
	draw_colored_polygon(_frame_fill, WlPalette.alpha(WlPalette.NAVY_PANEL, 0.92))
	draw_polyline(_frame_outline, WlPalette.CYAN_DIM, 1.0, true)

	draw_polyline(_outline, WlPalette.alpha(WlPalette.CYAN, 0.62), 1.0, true)
	draw_line(
		Vector2(_field.position.x, _field.end.y - 1.0),
		Vector2(_field.end.x, _field.end.y - 1.0),
		WlPalette.alpha(WlPalette.TEAM_A, 0.55), 2.0, true
	)
	draw_line(
		Vector2(_field.position.x, _field.position.y + 1.0),
		Vector2(_field.end.x, _field.position.y + 1.0),
		WlPalette.alpha(WlPalette.TEAM_B, 0.55), 2.0, true
	)
	draw_circle(_field.position + _field.size * 0.5, 6.0, WlPalette.alpha(WlPalette.CYAN, 0.18), true)

	for index: int in range(_pad_points.size()):
		if index >= _pad_active.size():
			break
		var color: Color = WlPalette.ORANGE if _pad_active[index] == 1 else WlPalette.TEXT_MUTED
		draw_circle(_pad_points[index], PAD_RADIUS, WlPalette.alpha(color, 0.22), true)
		draw_arc(_pad_points[index], PAD_RADIUS, 0.0, TAU, 12, color, 1.0, true)

	for index: int in range(_player_points.size()):
		var color: Color = WlPalette.team_color(index)
		draw_circle(_player_points[index], PLAYER_RADIUS + 3.0, WlPalette.alpha(color, 0.16), true)
		draw_circle(_player_points[index], PLAYER_RADIUS, color, true)

	if is_instance_valid(_ball):
		draw_circle(_ball_point, BALL_RADIUS + 4.0, WlPalette.alpha(WlPalette.CYAN, 0.18), true)
		draw_circle(_ball_point, BALL_RADIUS, WlPalette.TEXT, true)

	_update_pad_label()
	draw_string(
		WlType.font_mono(), Vector2(8.0, size.y - 6.0), _pad_label,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, WlType.SIZE_CAPTION, WlPalette.TEXT_MUTED
	)


func _update_pad_label() -> void:
	var active: int = 0
	for value: int in _pad_active:
		if value == 1:
			active += 1
	if active == _cached_pad_active and _pads.size() == _cached_pad_total:
		return
	_cached_pad_active = active
	_cached_pad_total = _pads.size()
	_pad_label = "PADS %d/%d" % [active, _pads.size()]
