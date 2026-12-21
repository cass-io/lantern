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
const CANOPY := preload("res://assets/materials/redwood_canopy.tres")
const CANOPY_WARM := preload("res://assets/materials/redwood_canopy_warm.tres")
const MOSS := preload("res://assets/materials/forest_moss.tres")
const DIRT := preload("res://assets/materials/dirt_trail.tres")
const WATER := preload("res://assets/materials/river_water.tres")
const ROCK := preload("res://assets/materials/ridge_rock.tres")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const BOX := preload("res://scenes/props/box_prop.tscn")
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
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.34, 0.46, 0.2)
	ground.roughness = 0.94
	ground.cull_mode = BaseMaterial3D.CULL_DISABLED
	inst.material_override = ground
	add_child(inst)
	_build_trails()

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
	if trail < 6.0:
		dirt = 1.0 - trail / 6.0
	var moss := 0.0
	if z < -26.0:
		moss = clampf((-26.0 - z) / 40.0, 0.0, 1.0)
	var rock := 0.0
	if y > 6.0:
		rock = clampf((y - 6.0) / 6.0, 0.0, 1.0)
	if river < 5.0:
		dirt = maxf(dirt, 0.55)
	return Color(dirt, moss, rock, 1.0)


func _build_trails() -> void:
	for path in _trail_points():
		for i in path.size() - 1:
			var a: Vector3 = path[i]
			var b: Vector3 = path[i + 1]
			var mid := (a + b) * 0.5
			var length := Vector2(b.x - a.x, b.z - a.z).length()
			var mesh := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(4.6, 0.06, length + 0.8)
			mesh.mesh = box
			mesh.material_override = DIRT
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.position = Vector3(mid.x, height_at(mid.x, mid.z) + 0.05, mid.z)
			add_child(mesh)
			mesh.look_at(Vector3(b.x, mesh.position.y, b.z), Vector3.UP)


func _build_water() -> void:
	var points := _river_points()
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var mid := (a + b) * 0.5
		var length := Vector2(b.x - a.x, b.z - a.z).length()
		var mesh := MeshInstance3D.new()
		mesh.name = "River_%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(5.4, 0.08, length + 1.2)
		mesh.mesh = box
		mesh.material_override = WATER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position = Vector3(mid.x, height_at(mid.x, mid.z) + 0.42, mid.z)
		add_child(mesh)
		mesh.look_at(Vector3(b.x, mesh.position.y, b.z), Vector3.UP)
	# Canal outflow: a short channel leaving the east walk.
	var canal := MeshInstance3D.new()
	canal.name = "CanalOutflow"
	var canal_box := BoxMesh.new()
	canal_box.size = Vector3(4.6, 0.08, 12.0)
	canal.mesh = canal_box
	canal.material_override = WATER
	canal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canal.position = Vector3(38.0, 0.05, -16.0)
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
	_multimesh_trunks(spots, rng)
	_multimesh_canopies(spots, rng, 0)
	_multimesh_canopies(spots, rng, 1)
	_multimesh_canopies(spots, rng, 2)
	for spot in spots:
		_tree_collision(spot, rng)


func _multimesh_trunks(spots: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.38
	mesh.bottom_radius = 0.62
	mesh.height = 1.0
	mesh.radial_segments = 8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var spot := spots[i]
		var height := rng.randf_range(11.0, 18.5)
		var basis := Basis.IDENTITY.scaled(Vector3(rng.randf_range(0.9, 1.35), height, rng.randf_range(0.9, 1.35)))
		basis = basis.rotated(Vector3.UP, rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(basis, spot + Vector3(0.0, height * 0.5, 0.0)))
		spots[i] = Vector3(spot.x, height, spot.z)
	var inst := MultiMeshInstance3D.new()
	inst.name = "RedwoodTrunks"
	inst.multimesh = mm
	inst.material_override = BARK
	add_child(inst)
	set_meta("tree_heights", spots)


func _multimesh_canopies(spots: Array[Vector3], rng: RandomNumberGenerator, layer: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = 1.0
	mesh.height = 1.7
	mesh.radial_segments = 8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	var stored: Array = get_meta("tree_heights")
	for i in spots.size():
		var rec: Vector3 = stored[i]
		var ground := height_at(rec.x, rec.z)
		var height := rec.y
		var y := ground + height * (0.52 + float(layer) * 0.16)
		var scale := rng.randf_range(2.8, 4.0) - float(layer) * 0.55
		var basis := Basis.IDENTITY.scaled(Vector3(scale, scale * 0.95, scale))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(rec.x, y, rec.z)))
	var inst := MultiMeshInstance3D.new()
	inst.name = "RedwoodCanopy_%d" % layer
	inst.multimesh = mm
	inst.material_override = CANOPY if layer != 1 else CANOPY_WARM
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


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
	_scatter_mesh("Ferns", _fern_mesh(), MOSS, 260, rng, 0.35, 0.7)
	_scatter_mesh("Wildflowers", _flower_mesh(), CANOPY_WARM, 140, rng, 0.18, 0.32)
	_scatter_rocks(rng)
	_scatter_kenney_rocks(rng)


func _scatter_mesh(node_name: String, mesh: Mesh, material: Material, count: int, rng: RandomNumberGenerator, min_s: float, max_s: float) -> void:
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
		if _trail_distance(x, z) < 3.4 or _river_distance(x, z) < 3.6:
			continue
		if _near_landmark(x, z, 6.0):
			continue
		var s := rng.randf_range(min_s, max_s)
		var basis := Basis.IDENTITY.scaled(Vector3(s, s, s)).rotated(Vector3.UP, rng.randf() * TAU)
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, height_at(x, z) + s * 0.4, z)))
		placed += 1
	mm.instance_count = placed
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.material_override = material
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _scatter_rocks(rng: RandomNumberGenerator) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.7
	mesh.height = 0.9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 70
	for i in 70:
		var x := rng.randf_range(-55.0, 80.0)
		var z := rng.randf_range(-170.0, -32.0)
		var s := rng.randf_range(0.7, 1.6)
		var basis := Basis.IDENTITY.scaled(Vector3(s, s * 0.55, s * 0.85))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, height_at(x, z) + 0.15, z)))
		if i % 3 == 0:
			_rock_collision(x, z, s)
	var inst := MultiMeshInstance3D.new()
	inst.name = "MossRocks"
	inst.multimesh = mm
	inst.material_override = ROCK
	add_child(inst)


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
	var box := BOX.instantiate() as BoxProp
	box.name = "FallenLog"
	box.position = Vector3(at.x, y, at.z)
	box.rotation_degrees = Vector3(0.0, yaw, 8.0)
	box.size = Vector3(0.85, 0.72, length)
	box.box_material = BARK
	add_child(box)
	var moss := MeshInstance3D.new()
	var cap := BoxMesh.new()
	cap.size = Vector3(0.9, 0.12, length * 0.92)
	moss.mesh = cap
	moss.material_override = MOSS
	moss.position = Vector3(at.x, y + 0.74, at.z)
	moss.rotation_degrees.y = yaw
	add_child(moss)


func _bridge(at: Vector3, yaw: float) -> void:
	var y := height_at(at.x, at.z) + 0.55
	var deck := BOX.instantiate() as BoxProp
	deck.name = "TimberBridge"
	deck.position = Vector3(at.x, y, at.z)
	deck.rotation_degrees.y = yaw
	deck.size = Vector3(3.4, 0.22, 8.4)
	deck.origin_at_base = false
	deck.box_material = WOOD
	add_child(deck)
	for side in [-1.6, 1.6]:
		var rail := BOX.instantiate() as BoxProp
		rail.position = Vector3(at.x, y + 0.2, at.z)
		rail.rotation_degrees.y = yaw
		rail.translate_object_local(Vector3(side, 0.0, 0.0))
		rail.size = Vector3(0.12, 0.55, 8.2)
		rail.box_material = WOOD
		add_child(rail)


func _ford(at: Vector3) -> void:
	var y := height_at(at.x, at.z)
	for i in 5:
		var stone := BOX.instantiate() as BoxProp
		stone.name = "FordStone"
		stone.position = Vector3(at.x - 2.0 + float(i) * 1.05, y - 0.05, at.z + sin(float(i)) * 0.3)
		stone.size = Vector3(0.9, 0.28, 0.8)
		stone.box_material = ROCK
		add_child(stone)


func _fern_mesh() -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.45
	mesh.height = 0.7
	return mesh


func _flower_mesh() -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.22
	return mesh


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
