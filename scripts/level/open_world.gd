class_name OpenWorld
extends Node3D
## Seamless country beyond Lantern's walls.
##
## Terrain, trails, the woodland river, and the redwood scatter live here.
## Landmarks are built by [WoodlandLandmarks] so this node stays the ground
## the rest of the forest stands on. Height queries stay valid after _ready
## so harvest nodes and enemies can sit on the hills.

const CELL := 2.0
const MIN_X := -160.0
const MAX_X := 160.0
const MIN_Z := -200.0
const MAX_Z := 140.0

const CITY_MIN_X := -60.0
const CITY_MAX_X := 58.0
const CITY_MIN_Z := -23.0
const CITY_MAX_Z := 51.0

const BARK := preload("res://assets/materials/redwood_bark.tres")
const MOSS := preload("res://assets/materials/forest_moss.tres")
const DIRT := preload("res://assets/materials/dirt_trail.tres")
const WATER := preload("res://assets/materials/river_water.tres")
const ROCK := preload("res://assets/materials/ridge_rock.tres")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const BOX := preload("res://scenes/props/box_prop.tscn")
const FOLIAGE_SHADER := preload("res://assets/shaders/foliage_card.gdshader")
const NEEDLE_CARD := preload("res://assets/textures/generated/needle_card.png")
const TERRAIN_SHADER := preload("res://assets/shaders/terrain_splat.gdshader")
const FLOOR_ALBEDO := preload("res://assets/textures/ambientcg/forest_floor/color.jpg")
const FLOOR_NORMAL := preload("res://assets/textures/ambientcg/forest_floor/normal.jpg")
const FLOOR_ROUGH := preload("res://assets/textures/ambientcg/forest_floor/roughness.jpg")
const MOSS_ALBEDO := preload("res://assets/textures/ambientcg/moss/color.jpg")
const MOSS_NORMAL := preload("res://assets/textures/ambientcg/moss/normal.jpg")
const MOSS_ROUGH := preload("res://assets/textures/ambientcg/moss/roughness.jpg")
const DIRT_ALBEDO := preload("res://assets/textures/ambientcg/dirt/color.jpg")
const DIRT_NORMAL := preload("res://assets/textures/ambientcg/dirt/normal.jpg")
const DIRT_ROUGH := preload("res://assets/textures/ambientcg/dirt/roughness.jpg")
const ROCK_ALBEDO := preload("res://assets/textures/ambientcg/rock/color.jpg")
const ROCK_NORMAL := preload("res://assets/textures/ambientcg/rock/normal.jpg")
const ROCK_ROUGH := preload("res://assets/textures/ambientcg/rock/roughness.jpg")
const GRASS_A := preload("res://assets/models/kenney/nature/grass_large.glb")
const GRASS_B := preload("res://assets/models/quaternius/nature/Grass.glb")
const FERN := preload("res://assets/models/kenney/nature/plant_flatTall.glb")
const BUSH := preload("res://assets/models/kenney/nature/plant_bushDetailed.glb")
const FLOWER := preload("res://assets/models/kenney/nature/flower_yellowA.glb")
const LOG_MOSS := preload("res://assets/models/quaternius/nature/WoodLog_Moss.glb")
const STUMP := preload("res://assets/models/quaternius/nature/TreeStump_Moss.glb")
const ROCK_MOSS := preload("res://assets/models/quaternius/nature/Rock_Moss_2.glb")
const ROCK_MOSS_B := preload("res://assets/models/quaternius/nature/Rock_Moss_5.glb")
const SIGN := preload("res://assets/models/kenney/survival/signpost-single.glb")
const BRIDGE := preload("res://assets/models/kenney/nature/bridge_wood.glb")
const BRIDGE_SIDE := preload("res://assets/models/kenney/nature/bridge_side_wood.glb")
const KENNEY_ROCK := preload("res://assets/models/kenney/fantasy-town/rock-large.glb")

const LANDMARKS := {
	"Amberpine Lodge": Vector3(8.0, 0.0, -78.0),
	"Old Sawmill": Vector3(52.0, 0.0, -68.0),
	"Heartwood Shrine": Vector3(-18.0, 0.0, -128.0),
	"High Ridge": Vector3(42.0, 0.0, -158.0),
	"North Gate": Vector3(38.0, 0.0, -22.0),
	"Piazza": Vector3(0.0, 0.0, 2.0),
}

var _width := 0
var _depth := 0
var _heights := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()


func _ready() -> void:
	add_to_group("open_world")
	_noise.seed = 17
	_noise.frequency = 0.018
	_noise.fractal_octaves = 4
	_ridge.seed = 91
	_ridge.frequency = 0.04
	_compute_heights()
	_build_terrain()
	_build_water()
	_build_forest()
	_build_scatter()
	_build_logs_and_bridges()
	var landmarks := WoodlandLandmarks.new()
	landmarks.name = "Landmarks"
	add_child(landmarks)
	landmarks.build(self)
	var air := WoodlandAtmosphere.new()
	air.name = "Atmosphere"
	add_child(air)


func height_at(x: float, z: float) -> float:
	if _heights.is_empty():
		return 0.0
	var fx := clampf((x - MIN_X) / CELL, 0.0, float(_width - 1) - 0.001)
	var fz := clampf((z - MIN_Z) / CELL, 0.0, float(_depth - 1) - 0.001)
	var x0 := int(fx)
	var z0 := int(fz)
	var tx := fx - float(x0)
	var tz := fz - float(z0)
	var h00 := _sample(x0, z0)
	var h10 := _sample(x0 + 1, z0)
	var h01 := _sample(x0, z0 + 1)
	var h11 := _sample(x0 + 1, z0 + 1)
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func stand_at(x: float, z: float, lift: float = 0.35) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)


func in_woodland(at: Vector3) -> bool:
	return at.z < -24.0 and at.x > -70.0 and at.x < 95.0 and at.z > -185.0


func _compute_heights() -> void:
	_width = int(round((MAX_X - MIN_X) / CELL)) + 1
	_depth = int(round((MAX_Z - MIN_Z) / CELL)) + 1
	_heights.resize(_width * _depth)
	for z_i in _depth:
		for x_i in _width:
			var x := MIN_X + float(x_i) * CELL
			var z := MIN_Z + float(z_i) * CELL
			_heights[z_i * _width + x_i] = _height_raw(x, z)


func _height_raw(x: float, z: float) -> float:
	if _in_city(x, z, 1.5):
		return -0.18
	var hills := _noise.get_noise_2d(x, z) * 3.4 + _ridge.get_noise_2d(x * 0.7, z * 0.7) * 1.6
	var h := 0.15 + hills
	if z < -24.0:
		h += 0.55 + _noise.get_noise_2d(x * 1.4, z * 1.4) * 0.8
	# High ridge overlook: a walkable plateau looking back at the city.
	var ridge_d := Vector2(x - 42.0, z + 158.0).length()
	if ridge_d < 28.0:
		var t := 1.0 - ridge_d / 28.0
		h = lerpf(h, 11.4, t * t)
	# Landmark clearings stay gentle so lodges and shrines sit flat.
	h = _flatten_clearing(h, x, z, 8.0, -78.0, 11.0, 0.55)
	h = _flatten_clearing(h, x, z, 52.0, -68.0, 12.0, 0.35)
	h = _flatten_clearing(h, x, z, -18.0, -128.0, 12.0, 1.15)
	h = _flatten_clearing(h, x, z, 42.0, -158.0, 10.0, 11.4)
	# Gate aprons stay at city height so the roads leave without a step.
	h = _flatten_clearing(h, x, z, 38.0, -28.0, 10.0, 0.02)
	h = _flatten_clearing(h, x, z, -64.0, 4.0, 8.0, 0.02)
	h = _flatten_clearing(h, x, z, 62.0, 3.0, 8.0, 0.02)
	h = _flatten_clearing(h, x, z, 0.0, 56.0, 8.0, 0.02)
	h = _flatten_clearing(h, x, z, -42.0, -28.0, 8.0, 0.02)
	var trail := _trail_distance(x, z)
	if trail < 7.5:
		var road_h := _road_height(x, z)
		var w := 1.0 - trail / 7.5
		h = lerpf(h, road_h, w * w)
	var river := _river_distance(x, z)
	if river < 6.5:
		var carve := 1.0 - river / 6.5
		h -= carve * carve * 1.15
	h = _edge_cliff(h, x, z)
	return h


func _in_city(x: float, z: float, pad: float) -> bool:
	return x > CITY_MIN_X - pad and x < CITY_MAX_X + pad and z > CITY_MIN_Z - pad and z < CITY_MAX_Z + pad


func _flatten_clearing(h: float, x: float, z: float, cx: float, cz: float, radius: float, target: float) -> float:
	var d := Vector2(x - cx, z - cz).length()
	if d >= radius:
		return h
	var t := 1.0 - d / radius
	return lerpf(h, target, t * t)


func _road_height(x: float, z: float) -> float:
	# Trails climb with the ridge but stay gentle enough for a bhop chain.
	if z < -140.0:
		var t := clampf((-140.0 - z) / 20.0, 0.0, 1.0)
		return lerpf(1.4, 11.2, t)
	if z < -24.0:
		return 0.35 + _noise.get_noise_2d(x * 0.4, z * 0.4) * 0.35
	return 0.04


func _edge_cliff(h: float, x: float, z: float) -> float:
	var edge := minf(minf(x - MIN_X, MAX_X - x), minf(z - MIN_Z, MAX_Z - z))
	if edge > 14.0:
		return h
	var t := 1.0 - edge / 14.0
	return h + t * t * 9.5


func _sample(x_i: int, z_i: int) -> float:
	x_i = clampi(x_i, 0, _width - 1)
	z_i = clampi(z_i, 0, _depth - 1)
	return _heights[z_i * _width + x_i]


func _build_terrain() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	verts.resize(_width * _depth)
	norms.resize(_width * _depth)
	colors.resize(_width * _depth)
	uvs.resize(_width * _depth)
	for z_i in _depth:
		for x_i in _width:
			var x := MIN_X + float(x_i) * CELL
			var z := MIN_Z + float(z_i) * CELL
			var y := _sample(x_i, z_i)
			var i := z_i * _width + x_i
			verts[i] = Vector3(x, y, z)
			uvs[i] = Vector2(x, z) * 0.04
			colors[i] = _ground_color(x, z, y)
	for z_i in _depth:
		for x_i in _width:
			var i := z_i * _width + x_i
			var hx := _sample(mini(x_i + 1, _width - 1), z_i) - _sample(maxi(x_i - 1, 0), z_i)
			var hz := _sample(x_i, mini(z_i + 1, _depth - 1)) - _sample(x_i, maxi(z_i - 1, 0))
			norms[i] = Vector3(-hx, CELL * 2.0, -hz).normalized()
	for z_i in _depth - 1:
		for x_i in _width - 1:
			var i := z_i * _width + x_i
			indices.append(i)
			indices.append(i + 1)
			indices.append(i + _width)
			indices.append(i + 1)
			indices.append(i + _width + 1)
			indices.append(i + _width)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var inst := MeshInstance3D.new()
	inst.name = "TerrainMesh"
	inst.mesh = mesh
	inst.material_override = _terrain_material()
	add_child(inst)

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := HeightMapShape3D.new()
	shape.map_width = _width
	shape.map_depth = _depth
	shape.map_data = _heights
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3(CELL, 1.0, CELL)
	body.position = Vector3((MIN_X + MAX_X) * 0.5, 0.0, (MIN_Z + MAX_Z) * 0.5)
	body.add_child(col)
	add_child(body)


func _ground_color(x: float, z: float, y: float) -> Color:
	var trail := _trail_distance(x, z)
	var river := _river_distance(x, z)
	var dirt := 0.0
	if trail < 2.4:
		dirt = 1.0 - trail / 2.4
	elif trail < 4.2:
		dirt = 0.28 * (1.0 - (trail - 2.4) / 1.8)
	var moss := 0.34
	if not _in_city(x, z, 3.0):
		moss = 0.88
	if z < -26.0:
		moss = clampf(0.55 + (-26.0 - z) / 50.0, 0.55, 1.0)
	var rock := 0.0
	if y > 6.0:
		rock = clampf((y - 6.0) / 6.0, 0.0, 1.0)
	if river < 2.8:
		dirt = maxf(dirt, 0.45 * (1.0 - river / 2.8))
	return Color(dirt, moss, rock, 1.0)


func _terrain_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TERRAIN_SHADER
	mat.set_shader_parameter("floor_albedo", FLOOR_ALBEDO)
	mat.set_shader_parameter("floor_normal", FLOOR_NORMAL)
	mat.set_shader_parameter("floor_rough", FLOOR_ROUGH)
	mat.set_shader_parameter("moss_albedo", MOSS_ALBEDO)
	mat.set_shader_parameter("moss_normal", MOSS_NORMAL)
	mat.set_shader_parameter("moss_rough", MOSS_ROUGH)
	mat.set_shader_parameter("dirt_albedo", DIRT_ALBEDO)
	mat.set_shader_parameter("dirt_normal", DIRT_NORMAL)
	mat.set_shader_parameter("dirt_rough", DIRT_ROUGH)
	mat.set_shader_parameter("rock_albedo", ROCK_ALBEDO)
	mat.set_shader_parameter("rock_normal", ROCK_NORMAL)
	mat.set_shader_parameter("rock_rough", ROCK_ROUGH)
	mat.set_shader_parameter("uv_scale", 0.11)
	return mat


func _build_water() -> void:
	var river := MeshInstance3D.new()
	river.name = "River"
	river.mesh = MeshForge.river_ribbon(_river_points(), 6.2, func(x: float, z: float) -> float:
		return height_at(x, z) + 0.52
	)
	river.material_override = WATER
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)
	var canal := MeshInstance3D.new()
	canal.name = "CanalOutflow"
	canal.mesh = MeshForge.river_ribbon(PackedVector3Array([
		Vector3(38.0, 0.0, -10.0),
		Vector3(38.0, 0.0, -16.0),
		Vector3(38.0, 0.0, -22.0),
	]), 4.8, func(x: float, z: float) -> float:
		return height_at(x, z) + 0.12
	)
	canal.material_override = WATER
	canal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(canal)


func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var spots: Array[Vector3] = []
	var attempts := 0
	while spots.size() < 210 and attempts < 2400:
		attempts += 1
		var x := rng.randf_range(-62.0, 88.0)
		var z := rng.randf_range(-178.0, -28.0)
		if _in_city(x, z, 4.0):
			continue
		if _trail_distance(x, z) < 5.2:
			continue
		if _river_distance(x, z) < 5.0:
			continue
		if _near_landmark(x, z, 18.0):
			continue
		if height_at(x, z) > 9.6:
			continue
		var crowded := false
		for other in spots:
			if Vector2(other.x - x, other.z - z).length() < 5.4:
				crowded = true
				break
		if crowded:
			continue
		spots.append(Vector3(x, height_at(x, z), z))
	_multimesh_trunks(spots, rng, "RedwoodTrunks", 16.0, 24.5, 1.7, 2.55, true)
	_multimesh_boughs(spots, rng, "RedwoodBoughs")
	_scatter_pines(rng)
	for spot in spots:
		_tree_collision(spot, rng)


func _multimesh_trunks(spots: Array[Vector3], rng: RandomNumberGenerator, node_name: String, min_h: float, max_h: float, min_g: float, max_g: float, store_heights: bool) -> void:
	var mesh := MeshForge.redwood_trunk(4)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var spot := spots[i]
		var height := rng.randf_range(min_h, max_h)
		var girth := rng.randf_range(min_g, max_g)
		var lean := rng.randf_range(-0.04, 0.04)
		var basis := Basis.IDENTITY.scaled(Vector3(girth, height, girth))
		basis = basis.rotated(Vector3.UP, rng.randf() * TAU)
		basis = basis.rotated(Vector3.RIGHT, lean)
		mm.set_instance_transform(i, Transform3D(basis, spot))
		spots[i] = Vector3(spot.x, height, spot.z)
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.material_override = BARK
	add_child(inst)
	if store_heights:
		set_meta("tree_heights", spots)
	else:
		set_meta(node_name, spots)


func _multimesh_boughs(spots: Array[Vector3], rng: RandomNumberGenerator, node_name: String) -> void:
	var mesh := MeshForge.redwood_boughs(11)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	var stored: Array = get_meta("tree_heights") if node_name == "RedwoodBoughs" else get_meta("YoungTrunks")
	for i in spots.size():
		var rec: Vector3 = stored[i]
		var ground := height_at(rec.x, rec.z)
		var height := rec.y
		var scale := height / 20.0
		var girth := rng.randf_range(0.88, 1.12)
		var basis := Basis.IDENTITY.scaled(Vector3(scale * girth, scale, scale * girth))
		basis = basis.rotated(Vector3.UP, rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(basis, Vector3(rec.x, ground, rec.z)))
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.material_override = _foliage_material(Color(0.7, 0.86, 0.48, 1.0))
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _foliage_material(tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FOLIAGE_SHADER
	mat.set_shader_parameter("card", NEEDLE_CARD)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("sway", 0.06)
	return mat


func _scatter_pines(rng: RandomNumberGenerator) -> void:
	# Younger redwoods fill the understory. Cone pines made the ridge read as stacked toys.
	var spots: Array[Vector3] = []
	var attempts := 0
	while spots.size() < 70 and attempts < 900:
		attempts += 1
		var x := rng.randf_range(-60.0, 86.0)
		var z := rng.randf_range(-176.0, -30.0)
		if _in_city(x, z, 4.0):
			continue
		if _trail_distance(x, z) < 4.6:
			continue
		if _river_distance(x, z) < 4.4:
			continue
		if _near_landmark(x, z, 10.0):
			continue
		if height_at(x, z) > 9.6:
			continue
		spots.append(Vector3(x, height_at(x, z), z))
	if spots.is_empty():
		return
	_multimesh_trunks(spots, rng, "YoungTrunks", 9.5, 14.0, 1.05, 1.55, false)
	_multimesh_boughs(spots, rng, "YoungBoughs")


func _tree_collision(spot: Vector3, rng: RandomNumberGenerator) -> void:
	var stored: Array = get_meta("tree_heights")
	var height := 14.0
	for rec in stored:
		var item: Vector3 = rec
		if is_equal_approx(item.x, spot.x) and is_equal_approx(item.z, spot.z):
			height = item.y
			break
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = minf(height, 8.0)
	shape.shape = cyl
	shape.position = Vector3(0.0, cyl.height * 0.5, 0.0)
	body.position = Vector3(spot.x, height_at(spot.x, spot.z), spot.z)
	body.add_child(shape)
	add_child(body)
	rng.randf()


func _build_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_scatter_multimesh("GrassTufts", GRASS_A, 520, rng, 1.6, 2.8, 2.6, _tinted_nature(GRASS_A, Color(0.42, 0.58, 0.28)))
	_scatter_multimesh("GrassClumps", GRASS_B, 340, rng, 1.3, 2.3, 2.4, _tinted_nature(GRASS_B, Color(0.38, 0.54, 0.26)))
	_scatter_multimesh("Ferns", FERN, 260, rng, 1.5, 2.6, 2.8, _tinted_nature(FERN, Color(0.4, 0.56, 0.3)))
	_scatter_multimesh("Bushes", BUSH, 110, rng, 1.4, 2.4, 3.4, _tinted_nature(BUSH, Color(0.36, 0.5, 0.26)))
	_scatter_multimesh("Wildflowers", FLOWER, 160, rng, 1.1, 1.9, 2.6)
	_scatter_clearing(Vector3(8.0, 0.0, -78.0), 9.5, rng)
	_scatter_clearing(Vector3(-18.0, 0.0, -128.0), 8.5, rng)
	_scatter_clearing(Vector3(52.0, 0.0, -68.0), 8.0, rng)
	_scatter_rocks(rng)
	_scatter_stumps_and_signs(rng)
	_scatter_kenney_rocks(rng)


func _scatter_multimesh(node_name: String, packed: PackedScene, count: int, rng: RandomNumberGenerator, min_s: float, max_s: float, trail_pad: float, override_mat: Material = null) -> void:
	var mesh := MeshForge.mesh_from_scene(packed)
	if mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var placed := 0
	var guard := 0
	while placed < count and guard < count * 8:
		guard += 1
		var x := rng.randf_range(-58.0, 84.0)
		var z := rng.randf_range(-172.0, -30.0)
		if _trail_distance(x, z) < trail_pad or _river_distance(x, z) < 3.6:
			continue
		if _near_landmark(x, z, 3.2):
			continue
		var s := rng.randf_range(min_s, max_s)
		var basis := Basis.IDENTITY.scaled(Vector3(s, s, s)).rotated(Vector3.UP, rng.randf() * TAU)
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, height_at(x, z), z)))
		placed += 1
	mm.instance_count = placed
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	var mat := override_mat if override_mat != null else MeshForge.material_from_scene(packed)
	if mat != null:
		inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _scatter_clearing(center: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var mesh := MeshForge.mesh_from_scene(GRASS_B)
	if mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 48
	for i in 48:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(radius * 0.45, radius)
		var x := center.x + cos(ang) * dist
		var z := center.z + sin(ang) * dist
		var s := rng.randf_range(1.2, 2.1)
		var basis := Basis.IDENTITY.scaled(Vector3(s, s, s)).rotated(Vector3.UP, rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, height_at(x, z), z)))
	var inst := MultiMeshInstance3D.new()
	inst.name = "ClearingGrass"
	inst.multimesh = mm
	inst.material_override = _tinted_nature(GRASS_B, Color(0.4, 0.55, 0.27))
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _scatter_rocks(rng: RandomNumberGenerator) -> void:
	for i in 46:
		var x := rng.randf_range(-55.0, 80.0)
		var z := rng.randf_range(-170.0, -32.0)
		if _trail_distance(x, z) < 3.2:
			continue
		var packed: PackedScene = ROCK_MOSS if i % 2 == 0 else ROCK_MOSS_B
		var node := packed.instantiate() as Node3D
		var s := rng.randf_range(1.1, 2.2)
		node.position = Vector3(x, height_at(x, z), z)
		node.rotation_degrees.y = rng.randf() * 360.0
		node.scale = Vector3(s, s * 0.85, s)
		_paint_nature(node, ROCK)
		add_child(node)
		if i % 3 == 0:
			_rock_collision(x, z, s)


func _scatter_stumps_and_signs(rng: RandomNumberGenerator) -> void:
	for i in 14:
		var x := rng.randf_range(-50.0, 76.0)
		var z := rng.randf_range(-166.0, -34.0)
		if _trail_distance(x, z) < 4.0 or _near_landmark(x, z, 8.0):
			continue
		var node := STUMP.instantiate() as Node3D
		node.position = Vector3(x, height_at(x, z), z)
		node.rotation_degrees.y = rng.randf() * 360.0
		var s := rng.randf_range(1.2, 1.8)
		node.scale = Vector3(s, s, s)
		_paint_nature(node, BARK)
		add_child(node)
	for path in _trail_points():
		if path.size() < 2:
			continue
		var at: Vector3 = path[0]
		var sign := SIGN.instantiate() as Node3D
		sign.position = Vector3(at.x + 2.4, height_at(at.x + 2.4, at.z), at.z)
		_paint_nature(sign, WOOD)
		add_child(sign)


func _scatter_kenney_rocks(rng: RandomNumberGenerator) -> void:
	for i in 12:
		var x := rng.randf_range(-40.0, 70.0)
		var z := rng.randf_range(-150.0, -40.0)
		if _trail_distance(x, z) < 4.0:
			continue
		var node := KENNEY_ROCK.instantiate() as Node3D
		node.position = Vector3(x, height_at(x, z), z)
		node.rotation_degrees.y = rng.randf() * 360.0
		var s := rng.randf_range(1.1, 1.8)
		node.scale = Vector3(s, s, s)
		_paint_nature(node, ROCK)
		add_child(node)


func _rock_collision(x: float, z: float, s: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55 * s
	shape.shape = sphere
	body.position = Vector3(x, height_at(x, z) + 0.2, z)
	body.add_child(shape)
	add_child(body)


func _build_logs_and_bridges() -> void:
	_log(Vector3(18.0, 0.0, -52.0), 18.0, 4.6)
	_log(Vector3(22.0, 0.0, -90.0), -12.0, 5.2)
	_log(Vector3(-4.0, 0.0, -108.0), 40.0, 4.8)
	_log(Vector3(34.0, 0.0, -140.0), 8.0, 5.0)
	_bridge(Vector3(30.0, 0.0, -58.0), 12.0)
	_bridge(Vector3(50.0, 0.0, -78.0), -8.0)
	_ford(Vector3(46.0, 0.0, -96.0))


func _log(at: Vector3, yaw: float, length: float) -> void:
	var y := height_at(at.x, at.z)
	var visual := LOG_MOSS.instantiate() as Node3D
	visual.name = "FallenLog"
	visual.position = Vector3(at.x, y, at.z)
	visual.rotation_degrees = Vector3(0.0, yaw, 8.0)
	visual.scale = Vector3(length * 0.28, 1.15, 1.15)
	_paint_nature(visual, BARK)
	add_child(visual)
	var box := BOX.instantiate() as BoxProp
	box.position = Vector3(at.x, y, at.z)
	box.rotation_degrees = Vector3(0.0, yaw, 8.0)
	box.size = Vector3(0.85, 0.72, length)
	box.box_material = BARK
	box.show_mesh = false
	add_child(box)


func _bridge(at: Vector3, yaw: float) -> void:
	var y := height_at(at.x, at.z) + 0.55
	var deck := BOX.instantiate() as BoxProp
	deck.name = "TimberBridge"
	deck.position = Vector3(at.x, y, at.z)
	deck.rotation_degrees.y = yaw
	deck.size = Vector3(3.4, 0.22, 8.4)
	deck.origin_at_base = false
	deck.box_material = WOOD
	deck.show_mesh = false
	add_child(deck)
	var truss := MeshInstance3D.new()
	truss.name = "TimberTruss"
	truss.mesh = MeshForge.timber_truss(8.4, 3.4, 1.2)
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.72, 0.52, 0.32)
	deck_mat.albedo_texture = load("res://assets/textures/ambientcg/timber/color.jpg")
	deck_mat.normal_enabled = true
	deck_mat.normal_texture = load("res://assets/textures/ambientcg/timber/normal.jpg")
	deck_mat.roughness = 0.78
	deck_mat.uv1_triplanar = true
	deck_mat.uv1_scale = Vector3(0.85, 0.85, 0.85)
	deck_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	deck_mat.emission_enabled = true
	deck_mat.emission = Color(0.42, 0.28, 0.16)
	deck_mat.emission_energy_multiplier = 0.35
	truss.material_override = deck_mat
	truss.position = Vector3(at.x, y, at.z)
	truss.rotation_degrees.y = yaw
	add_child(truss)
	var visual := BRIDGE.instantiate() as Node3D
	visual.position = Vector3(at.x, y - 0.15, at.z)
	visual.rotation_degrees.y = yaw
	visual.scale = Vector3(1.7, 1.6, 1.9)
	_tint_nature(visual)
	add_child(visual)
	for side in [-1.6, 1.6]:
		var rail := BOX.instantiate() as BoxProp
		rail.position = Vector3(at.x, y + 0.2, at.z)
		rail.rotation_degrees.y = yaw
		rail.translate_object_local(Vector3(side, 0.0, 0.0))
		rail.size = Vector3(0.12, 0.55, 8.2)
		rail.box_material = WOOD
		rail.show_mesh = false
		add_child(rail)
		var rail_vis := BRIDGE_SIDE.instantiate() as Node3D
		rail_vis.position = rail.position + Vector3(0.0, 0.15, 0.0)
		rail_vis.rotation_degrees.y = yaw
		rail_vis.scale = Vector3(1.5, 1.4, 1.7)
		_tint_nature(rail_vis)
		add_child(rail_vis)


func _ford(at: Vector3) -> void:
	var y := height_at(at.x, at.z)
	for i in 5:
		var stone := ROCK_MOSS.instantiate() as Node3D
		stone.name = "FordStone"
		stone.position = Vector3(at.x - 2.0 + float(i) * 1.05, y - 0.05, at.z + sin(float(i)) * 0.3)
		stone.scale = Vector3(0.7, 0.35, 0.65)
		_paint_nature(stone, ROCK)
		add_child(stone)
		var col := BOX.instantiate() as BoxProp
		col.position = stone.position
		col.size = Vector3(0.9, 0.28, 0.8)
		col.box_material = ROCK
		col.show_mesh = false
		add_child(col)


func _tint_nature(node: Node) -> void:
	_paint_nature(node, WOOD)


func _paint_nature(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_paint_nature(child, material)


func _tinted_nature(packed: PackedScene, tint: Color) -> Material:
	var src := MeshForge.material_from_scene(packed)
	if src is StandardMaterial3D:
		var copy := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
		copy.albedo_color = tint
		copy.roughness = 0.86
		return copy
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.86
	return mat


func _near_landmark(x: float, z: float, radius: float) -> bool:
	for key in LANDMARKS.keys():
		var at: Vector3 = LANDMARKS[key]
		if Vector2(at.x - x, at.z - z).length() < radius:
			return true
	return false


func _trail_points() -> Array[PackedVector3Array]:
	return [
		PackedVector3Array([Vector3(38, 0, -22), Vector3(34, 0, -40), Vector3(22, 0, -58), Vector3(8, 0, -78)]),
		PackedVector3Array([Vector3(8, 0, -78), Vector3(28, 0, -74), Vector3(52, 0, -68)]),
		PackedVector3Array([Vector3(52, 0, -68), Vector3(36, 0, -96), Vector3(8, 0, -114), Vector3(-18, 0, -128)]),
		PackedVector3Array([Vector3(-18, 0, -128), Vector3(10, 0, -144), Vector3(42, 0, -158)]),
		PackedVector3Array([Vector3(-42, 0, -22), Vector3(-36, 0, -48), Vector3(-10, 0, -70), Vector3(8, 0, -78)]),
		PackedVector3Array([Vector3(-58, 0, 4), Vector3(-78, 0, 6), Vector3(-96, 0, 18), Vector3(-110, 0, 8)]),
		PackedVector3Array([Vector3(56, 0, 3), Vector3(78, 0, 2), Vector3(98, 0, -8), Vector3(112, 0, 6)]),
		PackedVector3Array([Vector3(0, 0, 50), Vector3(2, 0, 72), Vector3(-8, 0, 92), Vector3(6, 0, 112)]),
		PackedVector3Array([Vector3(8, 0, -78), Vector3(-6, 0, -96), Vector3(-18, 0, -128)]),
	]


func _river_points() -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(38, 0, -18),
		Vector3(40, 0, -36),
		Vector3(48, 0, -54),
		Vector3(54, 0, -68),
		Vector3(50, 0, -86),
		Vector3(44, 0, -108),
		Vector3(32, 0, -130),
		Vector3(24, 0, -150),
	])


func _trail_distance(x: float, z: float) -> float:
	var best := 999.0
	for path in _trail_points():
		best = minf(best, _poly_distance(path, x, z))
	return best


func _river_distance(x: float, z: float) -> float:
	return _poly_distance(_river_points(), x, z)


func _poly_distance(path: PackedVector3Array, x: float, z: float) -> float:
	var best := 999.0
	var p := Vector2(x, z)
	for i in path.size() - 1:
		var a := Vector2(path[i].x, path[i].z)
		var b := Vector2(path[i + 1].x, path[i + 1].z)
		best = minf(best, _segment_distance(p, a, b))
	return best


func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0001:
		t = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
