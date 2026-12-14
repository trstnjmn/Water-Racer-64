class_name PhysicsDebug
extends Node3D
## Debug-Visualisierung für Auftriebspunkte und Kollisionsformen.
## Nur im Dev-Build erzeugt; standardmäßig ausgeblendet.
## Die Drähte sind echte LINES (ImmediateMesh), da Godot 4 kein
## Material-wireframe mehr kennt.

var _enabled: bool = false
var _visuals: Array[Node3D] = []


func _ready() -> void:
	visible = true


## Baut die Marker einmalig aus den echten Kollisionsformen und Proben.
func setup(root: Node) -> void:
	_visuals.clear()
	for ski: Node in root.find_children("*", "JetSki", true, false):
		var body: JetSki = ski as JetSki
		var hull: CollisionShape3D = body.get_node_or_null("HullCollision") as CollisionShape3D
		if hull != null and hull.shape is BoxShape3D:
			_add_wire_box(body, (hull.shape as BoxShape3D).size, WlPalette.CYAN)
		for probe: Node in body.find_children("*", "BuoyancyProbe", true, false):
			_add_wire_sphere(probe, 0.35, WlPalette.CYAN)

	for ball: Node in root.find_children("*", "GameBall", true, false):
		var collision: CollisionShape3D = ball.get_node_or_null("BallCollision") as CollisionShape3D
		if collision != null and collision.shape is SphereShape3D:
			_add_wire_sphere(ball, (collision.shape as SphereShape3D).radius * 2.0, WlPalette.ORANGE)
		for probe: Node in ball.find_children("*", "BuoyancyProbe", true, false):
			_add_wire_sphere(probe, 0.6, WlPalette.ORANGE)

	set_enabled(false)


func toggle() -> void:
	set_enabled(not _enabled)


func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	for visual: Node3D in _visuals:
		if is_instance_valid(visual):
			visual.visible = enabled


func _add_wire_box(parent: Node3D, size: Vector3, color: Color) -> void:
	var h: Vector3 = size * 0.5
	var corners: Array[Vector3] = [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z),
		Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z),
		Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	var edges: Array[int] = [
		0, 1, 1, 2, 2, 3, 3, 0,
		4, 5, 5, 6, 6, 7, 7, 4,
		0, 4, 1, 5, 2, 6, 3, 7,
	]
	var lines: Array[Vector3] = []
	for index: int in edges:
		lines.append(corners[edges[index]])
	_add_lines(parent, lines, color)


func _add_wire_sphere(parent: Node3D, diameter: float, color: Color) -> void:
	var radius: float = diameter * 0.5
	var lines: Array[Vector3] = []
	var segments: int = 24
	for axis: int in 3:
		for index: int in segments:
			var a0: float = TAU * float(index) / float(segments)
			var a1: float = TAU * float(index + 1) / float(segments)
			lines.append(_circle_point(axis, a0, radius))
			lines.append(_circle_point(axis, a1, radius))
	_add_lines(parent, lines, color)


func _circle_point(axis: int, angle: float, radius: float) -> Vector3:
	var x: float = cos(angle) * radius
	var y: float = sin(angle) * radius
	match axis:
		0: return Vector3(0.0, x, y)
		1: return Vector3(x, 0.0, y)
		_: return Vector3(x, y, 0.0)


func _add_lines(parent: Node3D, points: Array[Vector3], color: Color) -> void:
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for point: Vector3 in points:
		mesh.surface_add_vertex(point)
	mesh.surface_end()

	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.6

	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "PhysicsDebugWire"
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visible = false
	parent.add_child(instance)
	_visuals.append(instance)
