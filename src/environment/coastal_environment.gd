class_name CoastalEnvironment
extends Node3D
## Bright, faceted tropical coast for Wave League.
##
## Builds the postcard lighting (sky, sun, fill light, light haze) and a fully
## procedural low-poly coastline that frames the arena: a sand beach, faceted
## hills, a pastel hillside town, palms, piers, boats, a lighthouse and distant
## islets. Everything sits outside the pitch and is visual only - no colliders,
## no wave sources, so match physics is untouched.
##
## Optional authored props at `res://assets/models/beach_props.glb` and
## `pier_props.glb` replace the procedural beach/pier clutter when present.

const MODEL_LOADER: GDScript = preload("res://src/environment/model_loader.gd")

const SAND_DARK: Color = Color(0.93, 0.79, 0.54)
const SAND_LIGHT: Color = Color(1.0, 0.92, 0.70)
const GRASS_DARK: Color = Color(0.29, 0.60, 0.27)
const GRASS_LIGHT: Color = Color(0.55, 0.83, 0.37)
const ROCK_LIGHT: Color = Color(0.88, 0.74, 0.55)
const ROCK_DARK: Color = Color(0.64, 0.49, 0.35)
const WOOD: Color = Color(0.75, 0.54, 0.33)
const WOOD_DARK: Color = Color(0.52, 0.36, 0.22)
const FOAM: Color = Color(0.96, 0.99, 1.0)
const PALM_GREEN: Color = Color(0.27, 0.66, 0.28)
const PALM_GREEN_LIGHT: Color = Color(0.42, 0.80, 0.36)

## East coast: the main beach and hillside town.
const EAST_SHORE: Vector2 = Vector2(58.0, 0.0)
const EAST_LAND_DIR: Vector2 = Vector2(1.0, 0.0)
const EAST_LENGTH: float = 270.0
const EAST_DEPTH: float = 104.0
const EAST_PEAK: float = 30.0
const EAST_PHASE: float = 0.7

## North headland behind the orange goal.
const NORTH_SHORE: Vector2 = Vector2(0.0, 92.0)
const NORTH_LAND_DIR: Vector2 = Vector2(0.0, 1.0)
const NORTH_LENGTH: float = 320.0
const NORTH_DEPTH: float = 66.0
const NORTH_PEAK: float = 27.0
const NORTH_PHASE: float = 2.1

const HOUSE_COLORS: Array[Color] = [
	Color(0.96, 0.46, 0.38),
	Color(0.95, 0.62, 0.68),
	Color(0.99, 0.90, 0.72),
	Color(0.58, 0.79, 0.96),
	Color(0.36, 0.75, 0.73),
	Color(0.99, 0.82, 0.45),
	Color(0.80, 0.69, 0.92),
	Color(0.93, 0.55, 0.42),
]
const ROOF_COLORS: Array[Color] = [
	Color(0.82, 0.40, 0.29),
	Color(0.90, 0.51, 0.35),
	Color(0.96, 0.93, 0.86),
	Color(0.72, 0.36, 0.30),
]

@export var sun_rotation_degrees: Vector3 = Vector3(-44.0, -141.0, 0.0)
@export var sun_energy: float = 1.8

var _materials: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Alle dekorativen Meshes (Terrain, Stadt, Palmen, Piers, Boote, Surf).
## Beleuchtung bleibt direkt am Knoten und wird nie ausgeblendet.
var _decor: Node3D


func _ready() -> void:
	_rng.seed = 20260413
	_build_lighting()
	_build_coast(EAST_SHORE, EAST_LAND_DIR, EAST_LENGTH, EAST_DEPTH, Vector2i(58, 24), EAST_PEAK, EAST_PHASE)
	_build_coast(NORTH_SHORE, NORTH_LAND_DIR, NORTH_LENGTH, NORTH_DEPTH, Vector2i(64, 14), NORTH_PEAK, NORTH_PHASE)
	_build_islets()
	_build_town()
	_build_palms()
	_build_beach_clutter()
	_build_piers()
	_build_boats()
	_build_surf()
	_group_decor()


## Reparentet alle dekorativen Nodes unter _decor und nimmt ihnen den
## Schattenwurf. Die Küste ist Kulisse ausserhalb des Spielfelds: im 4er-Split
## wird sie ausgeblendet, und vier Sonnen-Schattenatlas-Passes braucht sie
## ohnehin nicht.
func _group_decor() -> void:
	_decor = Node3D.new()
	_decor.name = "Decor"
	add_child(_decor)
	for child: Node in get_children():
		if child == _decor or child.name in ["WorldEnvironment", "Sun", "SkyFill"]:
			continue
		remove_child(child)
		_decor.add_child(child)
	for visual: Node in _decor.find_children("*", "MeshInstance3D", true, false):
		(visual as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Im Splitscreen Kulisse ausblenden (Beleuchtung/Sky bleiben aktiv).
func set_decor_visible(enabled: bool) -> void:
	if _decor != null:
		_decor.visible = enabled


# --- Lighting -------------------------------------------------------------


func _build_lighting() -> void:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.10, 0.47, 0.94)
	sky_material.sky_horizon_color = Color(0.72, 0.90, 1.0)
	sky_material.sky_curve = 0.12
	sky_material.sky_energy_multiplier = 1.05
	sky_material.ground_bottom_color = Color(0.02, 0.09, 0.16)
	sky_material.ground_horizon_color = Color(0.10, 0.34, 0.48)
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.06

	var sky: Sky = Sky.new()
	sky.sky_material = sky_material

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.85
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.74, 0.90, 0.99)
	environment.fog_light_energy = 0.9
	environment.fog_density = 0.0016
	environment.fog_sky_affect = 0.15
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.1
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.02
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.08

	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	# Light travels towards +X/-Y/+Z, so at kickoff the camera has the sun behind
	# its left shoulder and the coast is front-lit (never a silhouette).
	sun.rotation_degrees = sun_rotation_degrees
	sun.light_color = Color(1.0, 0.96, 0.87)
	sun.light_energy = sun_energy
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 0.8
	sun.shadow_blur = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260.0
	add_child(sun)

	# Cool bounce from the opposite side keeps shaded hulls and rock faces bright
	# without washing the shadow structure out.
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.rotation_degrees = Vector3(-16.0, 148.0, 0.0)
	fill.light_color = Color(0.70, 0.85, 1.0)
	fill.light_energy = 0.30
	fill.shadow_enabled = false
	add_child(fill)


# --- Terrain --------------------------------------------------------------


func _shore_height(inland: float, along: float, peak: float, phase: float) -> float:
	if inland <= 0.0:
		return -2.5
	var t: float = clampf(inland / 92.0, 0.0, 1.0)
	var beach: float = smoothstep(0.0, 0.062, t) * 1.5
	var ridge: float = (
		0.74
		+ 0.30 * sin(along * 0.028 + phase)
		+ 0.18 * sin(along * 0.071 + phase * 2.3)
	)
	var hills: float = smoothstep(0.12, 0.88, t) * peak * clampf(ridge, 0.35, 1.35)
	var bumps: float = (
		sin(along * 0.23 + inland * 0.19 + phase)
		+ sin(along * 0.09 - inland * 0.13)
	) * smoothstep(0.10, 0.50, t)
	return -0.35 + beach + hills + bumps


func _coast_height(
	world_x: float,
	world_z: float,
	shore: Vector2,
	land_dir: Vector2,
	peak: float,
	phase: float
) -> float:
	var point: Vector2 = Vector2(world_x, world_z) - shore
	var inland: float = point.dot(land_dir)
	var along: float = point.dot(Vector2(-land_dir.y, land_dir.x))
	return _shore_height(inland, along, peak, phase)


func _build_coast(
	shore: Vector2,
	land_dir: Vector2,
	length: float,
	depth: float,
	cells: Vector2i,
	peak: float,
	phase: float
) -> void:
	var along_dir: Vector2 = Vector2(-land_dir.y, land_dir.x)
	var columns: int = maxi(cells.x, 1)
	var rows: int = maxi(cells.y, 1)
	var points: PackedVector3Array = PackedVector3Array()
	points.resize((columns + 1) * (rows + 1))

	for row: int in range(rows + 1):
		var inland: float = lerpf(-10.0, depth, float(row) / float(rows))
		for column: int in range(columns + 1):
			var side: float = (float(column) / float(columns) - 0.5) * length
			var ground: Vector2 = shore + along_dir * side + land_dir * inland
			points[row * (columns + 1) + column] = Vector3(
				ground.x,
				_shore_height(inland, side, peak, phase),
				ground.y
			)

	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for row: int in range(rows):
		for column: int in range(columns):
			var top_left: int = row * (columns + 1) + column
			var top_right: int = top_left + 1
			var bottom_left: int = top_left + columns + 1
			var bottom_right: int = bottom_left + 1
			_add_terrain_triangle(
				surface, points[top_left], points[bottom_left], points[top_right], phase
			)
			_add_terrain_triangle(
				surface, points[top_right], points[bottom_left], points[bottom_right], phase
			)

	# Flat facets: every triangle owns its vertices, so generated normals stay
	# per-face and the low-poly coastline keeps its crisp edges.
	surface.generate_normals()
	var mesh: ArrayMesh = surface.commit()
	mesh.surface_set_material(0, _terrain_material())
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.name = "CoastTerrain"
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(visual)


func _add_terrain_triangle(
	surface: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	phase: float
) -> void:
	var center: Vector3 = (a + b + c) / 3.0
	var color: Color = _terrain_color(center, phase)
	for point: Vector3 in [a, b, c]:
		surface.set_color(color)
		surface.add_vertex(point)


func _terrain_color(center: Vector3, phase: float) -> Color:
	var height: float = center.y
	var base: Color
	if height < 1.1:
		base = SAND_DARK.lerp(SAND_LIGHT, clampf((height + 0.5) / 1.6, 0.0, 1.0))
	elif height < 3.4:
		base = SAND_LIGHT.lerp(GRASS_DARK, clampf((height - 1.1) / 2.3, 0.0, 1.0))
	elif height < 12.0:
		base = GRASS_DARK.lerp(GRASS_LIGHT, clampf((height - 3.4) / 8.6, 0.0, 1.0))
	else:
		var rock: float = clampf((height - 12.0) / 10.0, 0.0, 1.0)
		var patches: float = clampf((sin(center.x * 0.14 + center.z * 0.10 + phase) - 0.35) * 1.8, 0.0, 1.0)
		base = GRASS_LIGHT.lerp(ROCK_LIGHT, maxf(rock, patches))
	var jitter: float = sin(center.x * 0.9 + center.z * 1.3 + phase * 5.0) * 0.035
	if jitter >= 0.0:
		return base.lightened(jitter)
	return base.darkened(-jitter)


func _terrain_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	material.metallic = 0.0
	material.metallic_specular = 0.2
	return material


# --- Islets, surf and rocks ----------------------------------------------


func _build_islets() -> void:
	_build_islet(Vector2(-104.0, 62.0), 26.0, 16.0, 1.3, true)
	_build_islet(Vector2(-122.0, -58.0), 26.0, 11.0, 3.7, false)
	_build_islet(Vector2(16.0, -104.0), 20.0, 8.0, 5.1, false)
	_build_islet(Vector2(-58.0, -96.0), 14.0, 6.0, 0.4, false)

	var boulder_positions: Array[Vector2] = [
		Vector2(54.0, -62.0), Vector2(52.5, -20.0), Vector2(55.0, 18.0),
		Vector2(53.0, 48.0), Vector2(51.0, 74.0),
	]
	for index: int in range(boulder_positions.size()):
		var spot: Vector2 = boulder_positions[index]
		var size: float = 1.4 + float(index % 3) * 0.5
		_add_sphere(
			self,
			Vector3(spot.x, 0.2, spot.y),
			Vector3(size * 1.3, size * 0.7, size),
			_material(ROCK_DARK.lerp(ROCK_LIGHT, 0.35), 0.95),
			6,
			4
		)


func _build_islet(center: Vector2, radius: float, peak: float, phase: float, lighthouse: bool) -> void:
	_add_cylinder(
		self,
		radius * 1.04,
		radius * 1.1,
		2.0,
		11,
		Vector3(center.x, -0.4, center.y),
		_material(SAND_LIGHT, 0.95)
	)
	var rock_material: StandardMaterial3D = _material(ROCK_DARK.lerp(ROCK_LIGHT, 0.4), 0.95)
	for index: int in range(3):
		var angle: float = phase + float(index) * 2.1
		var offset: Vector3 = Vector3(cos(angle) * radius * 0.32, 0.0, sin(angle) * radius * 0.32)
		_add_sphere(
			self,
			Vector3(center.x + offset.x, peak * 0.35, center.y + offset.z),
			Vector3(radius * 0.75, peak * 0.75, radius * 0.68),
			rock_material,
			7,
			4
		)
	_add_sphere(
		self,
		Vector3(center.x, peak * 0.86, center.y),
		Vector3(radius * 0.55, peak * 0.32, radius * 0.50),
		_material(GRASS_LIGHT.lerp(GRASS_DARK, 0.25), 0.95),
		7,
		3
	)
	if lighthouse:
		_build_lighthouse(Vector3(center.x, peak * 1.08, center.y))


func _build_surf() -> void:
	var foam_material: StandardMaterial3D = StandardMaterial3D.new()
	foam_material.albedo_color = Color(FOAM.r, FOAM.g, FOAM.b, 0.85)
	foam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_material.emission_enabled = true
	foam_material.emission = Color(0.75, 0.94, 1.0)
	foam_material.emission_energy_multiplier = 0.5
	foam_material.roughness = 0.6
	foam_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	# East shoreline: wide breaker plus a thin outer line, running along z.
	_add_surf_strip(foam_material, Vector3(59.0, 0.38, 0.0), Vector3(1.6, 0.08, 250.0))
	_add_surf_strip(foam_material, Vector3(57.8, 0.22, 0.0), Vector3(0.9, 0.08, 250.0))
	# North shoreline: runs along x.
	_add_surf_strip(foam_material, Vector3(0.0, 0.38, 93.0), Vector3(292.0, 0.08, 1.6))
	_add_surf_strip(foam_material, Vector3(0.0, 0.22, 91.8), Vector3(292.0, 0.08, 0.9))


func _add_surf_strip(
	material: StandardMaterial3D,
	position: Vector3,
	size: Vector3
) -> void:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)


# --- Town ----------------------------------------------------------------


func _build_town() -> void:
	var house_count: int = 0
	for row: int in range(8):
		for column: int in range(3):
			var roll: float = _rng.randf()
			if roll < 0.18:
				continue
			var x: float = 92.0 + float(column) * 8.5 + _rng.randf_range(-1.8, 1.8)
			var z: float = -38.0 + float(row) * 11.5 + _rng.randf_range(-2.4, 2.4)
			var ground: float = _coast_height(x, z, EAST_SHORE, EAST_LAND_DIR, EAST_PEAK, EAST_PHASE)
			if ground < 1.2:
				continue
			var width: float = _rng.randf_range(3.4, 5.6)
			var depth: float = _rng.randf_range(3.2, 5.2)
			var height: float = _rng.randf_range(2.8, 4.6)
			_build_house(
				Vector3(x, ground - 0.9, z),
				width,
				depth,
				height,
				HOUSE_COLORS[house_count % HOUSE_COLORS.size()],
				ROOF_COLORS[house_count % ROOF_COLORS.size()],
				_rng.randf_range(-0.35, 0.35)
			)
			house_count += 1


func _build_house(
	base: Vector3,
	width: float,
	depth: float,
	height: float,
	wall_color: Color,
	roof_color: Color,
	yaw: float
) -> void:
	var house: Node3D = Node3D.new()
	house.position = base
	house.rotation.y = yaw
	add_child(house)

	# Terrace under the house so a downhill corner never floats over the slope.
	_add_box(
		house,
		Vector3(width * 1.18, 1.6, depth * 1.18),
		Vector3(0.0, -0.55, 0.0),
		_material(ROCK_DARK.lerp(SAND_DARK, 0.5), 0.95)
	)

	_add_box(
		house,
		Vector3(width, height, depth),
		Vector3(0.0, height * 0.5, 0.0),
		_material(wall_color, 0.85)
	)

	var roof: MeshInstance3D = MeshInstance3D.new()
	var roof_mesh: PrismMesh = PrismMesh.new()
	roof_mesh.size = Vector3(width * 1.12, height * 0.52, depth * 1.10)
	roof_mesh.left_to_right = 0.5
	roof.mesh = roof_mesh
	roof.material_override = _material(roof_color, 0.8)
	roof.position = Vector3(0.0, height + height * 0.26, 0.0)
	house.add_child(roof)

	# A dark doorway and two bright windows read as a town even at 100 m.
	_add_box(
		house,
		Vector3(width * 0.30, height * 0.42, 0.12),
		Vector3(0.0, height * 0.21, depth * 0.5 + 0.06),
		_material(Color(0.20, 0.24, 0.32), 0.9)
	)
	for side: int in [-1, 1]:
		_add_box(
			house,
			Vector3(width * 0.22, height * 0.22, 0.1),
			Vector3(float(side) * width * 0.26, height * 0.62, depth * 0.5 + 0.05),
			_material(Color(1.0, 0.93, 0.70), 0.4)
		)


# --- Vegetation and beach clutter ----------------------------------------


func _build_palms() -> void:
	for index: int in range(16):
		var x: float = _rng.randf_range(61.0, 84.0)
		var z: float = _rng.randf_range(-118.0, 118.0)
		var ground: float = _coast_height(x, z, EAST_SHORE, EAST_LAND_DIR, EAST_PEAK, EAST_PHASE)
		if ground < 0.2 or ground > 7.0:
			continue
		_build_palm(
			Vector3(x, ground - 0.3, z),
			_rng.randf_range(4.5, 7.5),
			_rng.randf_range(-0.14, 0.14)
		)


func _build_palm(base: Vector3, height: float, lean: float) -> void:
	var palm: Node3D = Node3D.new()
	palm.position = base
	palm.rotation.y = _rng.randf_range(0.0, TAU)
	add_child(palm)

	var trunk_material: StandardMaterial3D = _material(WOOD, 0.9)
	var segments: int = 3
	var segment_height: float = height / float(segments)
	for index: int in range(segments):
		var offset: float = float(index) * segment_height
		_add_cylinder(
			palm,
			0.16 - 0.022 * float(index),
			0.19 - 0.022 * float(index),
			segment_height * 1.06,
			5,
			Vector3(lean * offset * 1.6, offset + segment_height * 0.5, 0.0),
			trunk_material
		)

	var crown: Vector3 = Vector3(lean * height * 1.6, height, 0.0)
	for index: int in range(5):
		var angle: float = TAU * float(index) / 5.0
		var leaf: MeshInstance3D = MeshInstance3D.new()
		var leaf_mesh: SphereMesh = SphereMesh.new()
		leaf_mesh.radius = 1.0
		leaf_mesh.height = 2.0
		leaf_mesh.radial_segments = 5
		leaf_mesh.rings = 3
		leaf.mesh = leaf_mesh
		leaf.material_override = _material(
			PALM_GREEN.lerp(PALM_GREEN_LIGHT, 0.25 + 0.4 * float(index % 2)), 0.85
		)
		leaf.position = crown + Vector3(cos(angle) * 1.25, -0.25, sin(angle) * 1.25)
		leaf.scale = Vector3(0.55, 0.10, 1.55)
		leaf.rotation = Vector3(0.0, -angle + PI * 0.5, -0.34)
		palm.add_child(leaf)

	_add_sphere(
		palm,
		crown + Vector3(0.0, -0.15, 0.0),
		Vector3(0.42, 0.32, 0.42),
		_material(Color(0.55, 0.36, 0.20), 0.9),
		5,
		3
	)


func _build_beach_clutter() -> void:
	var anchor: Node3D = Node3D.new()
	anchor.name = "BeachProps"
	anchor.position = Vector3(64.0, 0.0, 4.0)
	add_child(anchor)

	if MODEL_LOADER.attach(anchor, "beach_props.glb", 10.0, 0.0) != null:
		anchor.position.y = _coast_height(64.0, 4.0, EAST_SHORE, EAST_LAND_DIR, EAST_PEAK, EAST_PHASE)
		return

	var theme_colors: Array[Color] = [
		Color(0.98, 0.36, 0.30),
		Color(0.20, 0.72, 0.98),
		Color(1.0, 0.80, 0.24),
		Color(0.32, 0.82, 0.62),
	]
	for index: int in range(7):
		var x: float = _rng.randf_range(60.0, 66.0)
		var z: float = _rng.randf_range(-96.0, 96.0)
		var ground: float = _coast_height(x, z, EAST_SHORE, EAST_LAND_DIR, EAST_PEAK, EAST_PHASE)
		if ground < 0.1:
			continue
		_build_umbrella(
			Vector3(x, ground, z),
			theme_colors[index % theme_colors.size()]
		)


func _build_umbrella(base: Vector3, color: Color) -> void:
	var pole_material: StandardMaterial3D = _material(Color(0.92, 0.90, 0.84), 0.6)
	_add_cylinder(self, 0.05, 0.06, 2.2, 5, base + Vector3(0.0, 1.1, 0.0), pole_material)
	_add_cone(
		self,
		1.45,
		0.55,
		9,
		base + Vector3(0.0, 2.15, 0.0),
		_material(color, 0.75)
	)
	_add_box(
		self,
		Vector3(1.5, 0.05, 0.85),
		base + Vector3(0.9, 0.06, 0.5),
		_material(color.lightened(0.35), 0.9),
		0.4
	)


# --- Piers, boats, lighthouse -------------------------------------------


func _build_piers() -> void:
	_build_pier(-30.0)
	_build_pier(34.0)


func _build_pier(center_z: float) -> void:
	var pier: Node3D = Node3D.new()
	pier.name = "Pier"
	pier.position = Vector3(0.0, 0.0, center_z)
	add_child(pier)

	var deck_material: StandardMaterial3D = _material(WOOD, 0.85)
	var deck_start: float = 74.0
	var deck_end: float = 48.0
	var deck_length: float = deck_start - deck_end
	var deck_y: float = 1.55
	_add_box(
		pier,
		Vector3(deck_length, 0.22, 3.0),
		Vector3((deck_start + deck_end) * 0.5, deck_y, 0.0),
		deck_material
	)
	for index: int in range(6):
		var x: float = deck_end + (deck_length / 5.0) * float(index)
		for side: int in [-1, 1]:
			_add_cylinder(
				pier,
				0.16,
				0.16,
				8.0,
				6,
				Vector3(x, deck_y - 4.0, float(side) * 1.25),
				_material(WOOD_DARK, 0.9)
			)
	for index: int in range(9):
		_add_box(
			pier,
			Vector3(0.18, 0.06, 3.1),
			Vector3(deck_end + deck_length * float(index) / 8.0, deck_y + 0.14, 0.0),
			_material(WOOD_DARK, 0.9)
		)

	var props: Node3D = Node3D.new()
	props.position = Vector3(deck_start - 3.5, deck_y + 0.11, 0.0)
	pier.add_child(props)
	if MODEL_LOADER.attach(props, "pier_props.glb", 3.4, 0.0) != null:
		return
	_add_box(props, Vector3(1.0, 0.9, 0.9), Vector3(0.0, 0.45, 0.6), _material(WOOD_DARK, 0.85))
	_add_box(props, Vector3(0.8, 0.7, 0.7), Vector3(0.9, 0.35, -0.4), _material(WOOD, 0.85), 0.3)


func _build_boats() -> void:
	_build_motor_boat(Vector3(48.0, 0.0, -36.0), _rng.randf_range(0.0, TAU), Color(0.97, 0.97, 0.95))
	_build_motor_boat(Vector3(45.0, 0.0, 40.0), _rng.randf_range(0.0, TAU), Color(0.22, 0.70, 0.98))
	_build_sailboat(Vector3(-42.0, 0.0, 104.0), 3.4)
	_build_sailboat(Vector3(22.0, 0.0, 116.0), 4.0)
	_build_sailboat(Vector3(-96.0, 0.0, -22.0), 3.0)
	_build_sailboat(Vector3(-74.0, 0.0, -88.0), 3.6)


func _build_motor_boat(position: Vector3, yaw: float, hull_color: Color) -> void:
	var boat: Node3D = Node3D.new()
	boat.position = position
	boat.rotation.y = yaw
	add_child(boat)

	_add_box(boat, Vector3(1.7, 0.75, 4.4), Vector3(0.0, 0.35, 0.0), _material(hull_color, 0.5))
	_add_box(boat, Vector3(1.45, 0.35, 2.2), Vector3(0.0, 0.78, 0.2), _material(Color(0.14, 0.18, 0.24), 0.7))
	_add_box(boat, Vector3(1.2, 0.5, 0.1), Vector3(0.0, 1.05, -0.9), _material(Color(0.55, 0.88, 1.0), 0.15))
	_add_box(boat, Vector3(0.4, 0.55, 0.3), Vector3(0.0, 0.4, 2.3), _material(Color(0.18, 0.20, 0.24), 0.6))


func _build_sailboat(position: Vector3, yaw: float) -> void:
	var boat: Node3D = Node3D.new()
	boat.position = position
	boat.rotation.y = yaw
	add_child(boat)

	_add_box(boat, Vector3(1.4, 0.6, 4.0), Vector3(0.0, 0.3, 0.0), _material(Color(0.96, 0.97, 0.99), 0.6))
	_add_cylinder(boat, 0.05, 0.06, 5.2, 5, Vector3(0.0, 2.6, 0.2), _material(Color(0.85, 0.86, 0.9), 0.6))

	var sail: MeshInstance3D = MeshInstance3D.new()
	var sail_mesh: PrismMesh = PrismMesh.new()
	sail_mesh.size = Vector3(0.06, 3.6, 2.2)
	sail_mesh.left_to_right = 0.08
	sail.mesh = sail_mesh
	sail.material_override = _material(Color(0.98, 0.99, 1.0), 0.7)
	sail.position = Vector3(0.0, 3.1, 0.2)
	boat.add_child(sail)


func _build_lighthouse(base: Vector3) -> void:
	var tower: Node3D = Node3D.new()
	tower.name = "Lighthouse"
	tower.position = base
	add_child(tower)

	var white: StandardMaterial3D = _material(Color(0.98, 0.97, 0.93), 0.7)
	var red: StandardMaterial3D = _material(Color(0.92, 0.26, 0.24), 0.7)
	var bands: int = 5
	var height: float = 12.0
	for index: int in range(bands):
		var radius_bottom: float = 1.75 - 0.13 * float(index)
		var radius_top: float = radius_bottom - 0.13
		_add_cylinder(
			tower,
			radius_top,
			radius_bottom,
			height / float(bands),
			9,
			Vector3(0.0, (height / float(bands)) * (float(index) + 0.5), 0.0),
			red if index % 2 == 1 else white
		)

	_add_cylinder(
		tower,
		1.35,
		1.35,
		0.35,
		10,
		Vector3(0.0, height + 0.2, 0.0),
		_material(Color(0.14, 0.16, 0.20), 0.7)
	)
	# Lantern room with a warm glow.
	var lantern: StandardMaterial3D = StandardMaterial3D.new()
	lantern.albedo_color = Color(1.0, 0.92, 0.62)
	lantern.emission_enabled = true
	lantern.emission = Color(1.0, 0.82, 0.42)
	lantern.emission_energy_multiplier = 2.4
	lantern.roughness = 0.2
	_add_cylinder(tower, 0.85, 0.85, 1.5, 8, Vector3(0.0, height + 1.1, 0.0), lantern)
	_add_cone(tower, 1.25, 1.5, 8, Vector3(0.0, height + 2.6, 0.0), red)


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	return _mesh_material(color, roughness, 0.0)


func _mesh_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	_materials[key] = material
	return material


# --- Primitive helpers ----------------------------------------------------


func _add_box(
	parent: Node3D,
	size: Vector3,
	position: Vector3,
	material: StandardMaterial3D,
	yaw: float = 0.0
) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	visual.rotation.y = yaw
	parent.add_child(visual)
	return visual


func _add_cylinder(
	parent: Node3D,
	top_radius: float,
	bottom_radius: float,
	height: float,
	segments: int,
	position: Vector3,
	material: StandardMaterial3D
) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	parent.add_child(visual)
	return visual


func _add_cone(
	parent: Node3D,
	radius: float,
	height: float,
	segments: int,
	position: Vector3,
	material: StandardMaterial3D
) -> MeshInstance3D:
	return _add_cylinder(parent, 0.0, radius, height, segments, position, material)


func _add_sphere(
	parent: Node3D,
	position: Vector3,
	scale: Vector3,
	material: StandardMaterial3D,
	segments: int,
	rings: int
) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	visual.scale = scale
	parent.add_child(visual)
	return visual
