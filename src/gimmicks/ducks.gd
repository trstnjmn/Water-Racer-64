class_name Ducks
extends GimmickBase
## Enten bleiben auf dem Wasser, wiegen fast nichts und lassen sich von Jetski
## und Ball anschubsen, ohne das Fahrzeug merklich zu bremsen.
##
## Jede Ente ist ein eigener, sehr leichter RigidBody3D mit Kugel-Collider.
## Eine vertikale Feder haelt sie auf der gemeinsamen Wellenhoehe
## (gravity_scale = 0), horizontale Daempfung laesst sie nach einem Treffer
## langsam ausgleiten. Ein Aufricht-Regler dreht sie nach dem Kentern selbst-
## staendig zurueck. Keine Flucht-Animation; bei Kontakt mit Jetski/Ball quakt
## die Ente (authored duck-quack.mp3, mit Cooldown). Keine Arena-Collider-Aenderung.

enum DuckState {
	GONE,
	LANDED,
}

@export var duck_count: int = 4
@export var spawn_radius: float = 24.0
@export var land_height: float = 0.28
## Leichte Ente (Jetski: 180 kg) -> kaum Impuls auf das Fahrzeug.
@export var duck_mass: float = 0.6
@export var collider_radius: float = 0.5
@export var collider_offset_y: float = 0.0
## Feder auf die Wellenoberflaeche, als Beschleunigung (m/s^2 pro Meter).
@export var water_follow_stiffness: float = 60.0
@export var water_follow_damping: float = 10.0
@export var linear_damping: float = 5.0
@export var angular_damping: float = 4.0
@export var collider_friction: float = 0.2
@export var collider_bounce: float = 0.1
## Aufricht-Regler als Winkelbeschleunigung (rad/s^2 pro Radiant).
@export var upright_stiffness: float = 20.0
@export var upright_damping: float = 8.0
## Ab dieser Entfernung vom Mittelpunkt wird eine Ente zurueckgesetzt.
@export var max_drift_radius: float = 42.0
## Sanftes autonomes Schwimmen auf dem geteilten Simulations-Takt.
@export var swim_speed: float = 1.8
@export var swim_accel: float = 3.0
@export var swim_turn_min_sec: float = 1.8
@export var swim_turn_max_sec: float = 3.6
@export var swim_radius: float = 30.0
@export var quack_cooldown_sec: float = 0.6

var _ducks: Array[RigidBody3D] = []
var _states: Array[int] = []
## Zwei Fluegel-Pivots pro Ente (prozeduraler Fallback), flach abgelegt.
var _wing_pivots: Array[Node3D] = []
var _swim_directions: Array[Vector2] = []
var _swim_timers: Array[float] = []
var _flap_time: float = 0.0
var _quack_cooldown: float = 0.0


func _ready() -> void:
	var root: Node3D = visual_root()
	var body_mat: StandardMaterial3D = material(Color(0.94, 0.82, 0.32))
	var beak: StandardMaterial3D = material(Color(0.95, 0.48, 0.16))
	for index: int in range(duck_count):
		var duck: RigidBody3D = _make_duck(index)
		root.add_child(duck)
		if MODEL_LOADER.attach(duck, "duck.glb", 1.6, -0.3) == null:
			var wings: Array[Node3D] = []
			build_duck(duck, body_mat, beak, wings)
			for wing: Node3D in wings:
				_wing_pivots.append(wing)
		_add_collider(duck)
		duck.body_entered.connect(_on_duck_hit.bind(index))
		_set_duck_active(duck, false)
		_ducks.append(duck)
		_states.append(DuckState.GONE)
		_swim_directions.append(Vector2.RIGHT)
		_swim_timers.append(0.0)


func _make_duck(index: int) -> RigidBody3D:
	var duck: RigidBody3D = RigidBody3D.new()
	duck.name = "Duck%d" % index
	duck.mass = duck_mass
	duck.gravity_scale = 0.0
	duck.linear_damp = linear_damping
	duck.angular_damp = angular_damping
	duck.can_sleep = false
	duck.contact_monitor = true
	duck.max_contacts_reported = 2
	var material_res: PhysicsMaterial = PhysicsMaterial.new()
	material_res.friction = collider_friction
	material_res.bounce = collider_bounce
	duck.physics_material_override = material_res
	return duck


func _add_collider(duck: RigidBody3D) -> void:
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = collider_radius
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "DuckCollision"
	collision.shape = shape
	collision.position = Vector3(0.0, collider_offset_y, 0.0)
	duck.add_child(collision)


## Eine unsichtbare Ente darf auch physikalisch nicht mehr im Weg sein.
func _set_duck_active(duck: RigidBody3D, enabled: bool) -> void:
	duck.visible = enabled
	duck.freeze = not enabled
	duck.collision_layer = 1 if enabled else 0
	duck.collision_mask = 1 if enabled else 0
	if not enabled:
		duck.linear_velocity = Vector3.ZERO
		duck.angular_velocity = Vector3.ZERO


func activate() -> void:
	active = true
	trigger()


func deactivate() -> void:
	active = false
	reset()


func trigger() -> void:
	active = true
	for index: int in range(_ducks.size()):
		_land_duck(index)


func _land_duck(index: int) -> void:
	var duck: RigidBody3D = _ducks[index]
	var position: Vector3 = _spawn_position()
	duck.global_position = Vector3(
		position.x, water_height(position) + land_height, position.z
	)
	duck.global_rotation = Vector3.ZERO
	duck.linear_velocity = Vector3.ZERO
	duck.angular_velocity = Vector3.ZERO
	_set_duck_active(duck, true)
	_states[index] = DuckState.LANDED
	_choose_swim(index)


func _choose_swim(index: int) -> void:
	var angle: float = _rng.randf() * TAU
	_swim_directions[index] = Vector2(cos(angle), sin(angle))
	_swim_timers[index] = _rng.randf_range(swim_turn_min_sec, swim_turn_max_sec)


func _spawn_position() -> Vector3:
	var angle: float = _rng.randf() * TAU
	var radius: float = _rng.randf() * spawn_radius
	return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


## GimmickManager.reset() feuert bei Kickoff/Tor/Match-Ende. Solange das
## Gimmick getoggelt ist, duerfen die Enten dadurch nicht verschwinden: sie
## werden stattdessen sofort neu auf dem Wasser platziert.
func reset() -> void:
	if active:
		trigger()
		return
	for index: int in range(_ducks.size()):
		_set_duck_active(_ducks[index], false)
		_states[index] = DuckState.GONE
	_quack_cooldown = 0.0


func tick(delta: float) -> void:
	if not active:
		return
	_quack_cooldown = maxf(_quack_cooldown - delta, 0.0)
	_flap_time += delta
	_animate_wings()
	for index: int in range(_ducks.size()):
		# Selbstheilung: eine getoggelte Ente ist immer sichtbar und gelandet.
		if _states[index] == DuckState.GONE or not _ducks[index].visible:
			_land_duck(index)
		var duck: RigidBody3D = _ducks[index]
		var position: Vector3 = duck.global_position
		if Vector2(position.x, position.z).length() > max_drift_radius:
			_land_duck(index)
			position = duck.global_position
		var target_y: float = water_height(position) + land_height
		var error: float = target_y - position.y
		var accel: float = error * water_follow_stiffness - duck.linear_velocity.y * water_follow_damping
		duck.apply_central_force(Vector3.UP * accel * duck_mass)
		_apply_swim(index, duck, position, delta)
		_apply_upright(duck)


## Kleine horizontale Lenkkraft statt starrer Pfade; Schubsen bleibt wirksam,
## weil die Kraft nur auf die Schwimm-Geschwindigkeit hin korrigiert.
func _apply_swim(index: int, duck: RigidBody3D, position: Vector3, delta: float) -> void:
	_swim_timers[index] -= delta
	if _swim_timers[index] <= 0.0:
		_choose_swim(index)
	var flat: Vector2 = Vector2(position.x, position.z)
	if flat.length() > swim_radius:
		_swim_directions[index] = -flat.normalized()
		_swim_timers[index] = _rng.randf_range(swim_turn_min_sec, swim_turn_max_sec)
	var desired: Vector2 = _swim_directions[index] * swim_speed
	var current: Vector2 = Vector2(duck.linear_velocity.x, duck.linear_velocity.z)
	# Die lineare Daempfung (linear_damping) wuerde sonst fast die ganze
	# Lenkkraft auffressen; kompensieren, damit die Ente wirklich sichtbar
	# mit swim_speed unterwegs ist und Richtungswechsel auffallen.
	var steering: Vector2 = (desired - current) * swim_accel + current * linear_damping
	duck.apply_central_force(Vector3(steering.x, 0.0, steering.y) * duck_mass)


## Richtet eine gekenterte Ente selbstaendig wieder auf: Drehmoment entlang der
## Achse, die lokales Oben auf Welt-Oben dreht, gedaempft gegen die Winkel-
## geschwindigkeit. Traegheit ~ Kugel (2/5 * m * r^2), daher skaliert.
func _apply_upright(duck: RigidBody3D) -> void:
	var up: Vector3 = duck.global_transform.basis.y.normalized()
	var axis: Vector3 = up.cross(Vector3.UP)
	if axis.length_squared() < 0.0001:
		if up.dot(Vector3.UP) > 0.0:
			return
		# Exakt auf dem Kopf: irgendeine horizontale Achse tut es.
		axis = duck.global_transform.basis.x
		if axis.length_squared() < 0.0001:
			return
	axis = axis.normalized()
	var angle: float = acos(clampf(up.dot(Vector3.UP), -1.0, 1.0))
	var inertia: float = 0.4 * duck_mass * collider_radius * collider_radius
	var angular_accel: Vector3 = axis * (angle * upright_stiffness) - duck.angular_velocity * upright_damping
	duck.apply_torque(angular_accel * inertia)


## Kontakt-Quack mit Cooldown, damit ein Jetski nicht bei jedem Physics-Tick
## ein neues Quack ausloest. Nur Jetski und Ball zaehlen als Treffer.
func _on_duck_hit(body: Node3D, _index: int) -> void:
	if not active or _quack_cooldown > 0.0:
		return
	if not (body is JetSki or body is GameBall):
		return
	_quack_cooldown = quack_cooldown_sec
	play_cue(AudioManager.Event.DUCK_QUACK, -8.0)


## Leichter Fluegelschlag auf dem Wasser. Bei Lautstaerke/Reduce-Motion gibt es
## keine Extra-Signale; die Bewegung ist rein visuell und am Pivot.
func _animate_wings() -> void:
	for index: int in range(_ducks.size()):
		if _states[index] == DuckState.GONE:
			continue
		var left_index: int = index * 2
		if left_index + 1 >= _wing_pivots.size():
			continue
		var velocity: Vector3 = _ducks[index].linear_velocity
		var speed: float = Vector2(velocity.x, velocity.z).length()
		var ratio: float = clampf(speed / maxf(swim_speed, 0.01), 0.0, 1.5)
		var swing: float = sin(
			_flap_time * (5.0 + 6.0 * ratio) + float(index) * 1.7
		) * (0.12 + 0.28 * ratio)
		_wing_pivots[left_index].rotation.z = swing
		_wing_pivots[left_index + 1].rotation.z = -swing


func build_duck(
	parent: Node3D,
	body: StandardMaterial3D,
	beak: StandardMaterial3D,
	wings: Array[Node3D]
) -> void:
	sphere(parent, 0.42, Vector3.ZERO, Vector3(1.0, 0.8, 1.35), body)
	sphere(parent, 0.24, Vector3(0.0, 0.42, -0.42), Vector3.ONE, body)
	box(parent, Vector3(0.22, 0.10, 0.32), Vector3(0.0, 0.36, -0.72), beak)
	for side: int in [-1, 1]:
		var wing: Node3D = Node3D.new()
		wing.name = "WingPivot%d" % side
		wing.position = Vector3(float(side) * 0.36, 0.05, 0.05)
		parent.add_child(wing)
		box(wing, Vector3(0.12, 0.10, 0.55), Vector3.ZERO, body)
		wings.append(wing)
	fin(parent, Vector3(0.4, 0.18, 0.4), Vector3(0.0, 0.16, 0.55), body)
