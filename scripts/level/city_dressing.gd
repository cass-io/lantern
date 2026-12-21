class_name CityDressing
extends Node3D
## Extra visual dressing for Lantern's walls, yards, and stations.
## Collision stays on the existing boxes; this node adds trim, props,
## and readable silhouettes so the district no longer reads as white cubes.

const PLASTER := preload("res://assets/materials/plaster_pbr.tres")
const STONE := preload("res://assets/materials/stone_dark.tres")
const LIMESTONE := preload("res://assets/materials/limestone.tres")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const ROOF := preload("res://assets/materials/roof_tiles.tres")
const BOX := preload("res://scenes/props/box_prop.tscn")
const CASTLE_WALL := preload("res://assets/models/kenney/castle/wall.glb")
const CASTLE_TOWER := preload("res://assets/models/kenney/castle/tower-square-mid.glb")
const CASTLE_TOP := preload("res://assets/models/kenney/castle/tower-square-top-roof.glb")
const CASTLE_GATE := preload("res://assets/models/kenney/castle/gate.glb")
const BARREL := preload("res://assets/models/quaternius/village/Barrel.glb")
const CRATE := preload("res://assets/models/quaternius/village/Crate.glb")
const STAND := preload("res://assets/models/quaternius/village/MarketStand_1.glb")
const BENCH := preload("res://assets/models/quaternius/village/Bench_1.glb")
const LANTERN := preload("res://assets/models/kenney/fantasy-town/lantern.glb")
const BANNER_R := preload("res://assets/models/kenney/fantasy-town/banner-red.glb")
const BANNER_G := preload("res://assets/models/kenney/fantasy-town/banner-green.glb")
const CART := preload("res://assets/models/kenney/fantasy-town/cart.glb")


func _ready() -> void:
	_dress_outer_walls()
	_dress_yards()
	_dress_piazza()
	call_deferred("_warm_existing_town")


func _dress_outer_walls() -> void:
	# Continuous limestone collision walls stay visible; castle kits only
	# add towers, gates, and cornices so the perimeter no longer reads as
	# stacked toy blocks.
	_cornice_box(Vector3(-58.0, 3.6, -10.0), Vector3(0.95, 0.18, 24.2))
	_cornice_box(Vector3(-58.0, 3.6, 20.0), Vector3(0.95, 0.18, 22.2))
	_cornice_box(Vector3(56.0, 3.6, -10.0), Vector3(0.95, 0.18, 24.2))
	_cornice_box(Vector3(56.0, 3.6, 20.0), Vector3(0.95, 0.18, 22.2))
	_cornice_box(Vector3(-30.0, 3.6, 49.0), Vector3(56.2, 0.18, 0.95))
	_cornice_box(Vector3(28.0, 3.6, 49.0), Vector3(56.2, 0.18, 0.95))
	_cornice_box(Vector3(-50.0, 3.6, -21.5), Vector3(16.2, 0.18, 0.95))
	_cornice_box(Vector3(-28.0, 3.6, -21.5), Vector3(16.2, 0.18, 0.95))
	_cornice_box(Vector3(26.0, 3.6, -21.5), Vector3(12.2, 0.18, 0.95))
	_cornice_box(Vector3(50.0, 3.6, -21.5), Vector3(12.2, 0.18, 0.95))
	for at in [
		Vector3(-58.0, 0.0, -1.2), Vector3(-58.0, 0.0, 9.2),
		Vector3(56.0, 0.0, -2.2), Vector3(56.0, 0.0, 8.2),
		Vector3(-6.2, 0.0, 49.0), Vector3(6.2, 0.0, 49.0),
		Vector3(32.4, 0.0, -21.5), Vector3(43.6, 0.0, -21.5),
		Vector3(-47.4, 0.0, -21.5), Vector3(-36.6, 0.0, -21.5),
	]:
		_tower(at)
	_gate(Vector3(38.0, 0.0, -21.5), 0.0)
	_gate(Vector3(-42.0, 0.0, -21.5), 0.0)
	_gate(Vector3(-58.0, 0.0, 4.0), 90.0)
	_gate(Vector3(56.0, 0.0, 3.0), 90.0)
	_gate(Vector3(0.0, 0.0, 49.0), 0.0)
	_mesh(BANNER_G, Vector3(32.4, 4.6, -21.5), 0.0, Vector3(2.2, 2.2, 2.2))
	_mesh(BANNER_R, Vector3(43.6, 4.6, -21.5), 0.0, Vector3(2.2, 2.2, 2.2))
	_lantern_at(Vector3(32.4, 0.0, -19.4))
	_lantern_at(Vector3(43.6, 0.0, -19.4))
	_lantern_at(Vector3(-47.4, 0.0, -19.4))
	_lantern_at(Vector3(-36.6, 0.0, -19.4))


func _dress_yards() -> void:
	_mesh(STAND, Vector3(-48.5, 0.0, 10.5), 20.0, Vector3(1.3, 1.3, 1.3))
	_mesh(BARREL, Vector3(-36.5, 0.0, 9.4), 0.0, Vector3(1.2, 1.2, 1.2))
	_mesh(BARREL, Vector3(-35.6, 0.0, 10.1), 25.0, Vector3(1.1, 1.1, 1.1))
	_mesh(CRATE, Vector3(-47.2, 0.0, -10.4), 12.0, Vector3(1.2, 1.2, 1.2))
	_mesh(CART, Vector3(-33.5, 0.0, -8.0), -30.0, Vector3(1.5, 1.5, 1.5))
	_mesh(BANNER_G, Vector3(-56.2, 1.6, 4.0), 90.0, Vector3(2.4, 2.4, 2.4))
	_mesh(BANNER_R, Vector3(54.4, 1.6, 3.0), -90.0, Vector3(2.4, 2.4, 2.4))
	_mesh(STAND, Vector3(46.5, 0.0, 10.8), -15.0, Vector3(1.25, 1.25, 1.25))
	_mesh(CRATE, Vector3(32.4, 0.0, 12.5), 8.0, Vector3(1.15, 1.15, 1.15))
	_mesh(BARREL, Vector3(44.8, 0.0, -12.2), 0.0, Vector3(1.15, 1.15, 1.15))
	_mesh(BENCH, Vector3(-8.5, 0.0, 32.0), 90.0, Vector3(1.3, 1.3, 1.3))
	_mesh(CRATE, Vector3(8.8, 0.0, 40.5), -18.0, Vector3(1.2, 1.2, 1.2))
	_lantern_at(Vector3(-50.0, 0.0, -12.5))
	_lantern_at(Vector3(-34.0, 0.0, 12.5))
	_lantern_at(Vector3(48.0, 0.0, 14.0))
	_lantern_at(Vector3(28.0, 0.0, -14.0))
	_cornice_box(Vector3(-42.0, 3.0, -10.2), Vector3(30.0, 0.22, 0.7))
	_cornice_box(Vector3(-42.0, 3.0, 18.2), Vector3(30.0, 0.22, 0.7))
	_cornice_box(Vector3(38.0, 2.8, -13.5), Vector3(32.0, 0.22, 0.7))
	_timber_band(Vector3(-42.0, 1.5, -10.15), Vector3(29.4, 0.12, 0.12))
	_timber_band(Vector3(38.0, 1.4, 19.45), Vector3(31.4, 0.12, 0.12))
	_timber_band(Vector3(-42.0, 2.4, -13.9), Vector3(29.4, 0.14, 0.14))
	_window_row(Vector3(-48.0, 1.7, -13.85))
	_window_row(Vector3(-36.0, 1.7, -13.85))
	_window_row(Vector3(32.0, 1.6, 16.15))
	_window_row(Vector3(44.0, 1.6, 16.15))


func _dress_piazza() -> void:
	_mesh(BENCH, Vector3(4.8, 0.0, 6.4), 10.0, Vector3(1.2, 1.2, 1.2))
	_mesh(CRATE, Vector3(-6.8, 0.0, 8.2), 16.0, Vector3(1.05, 1.05, 1.05))
	_mesh(CRATE, Vector3(6.3, 0.0, 2.5), 8.0, Vector3(1.15, 1.05, 1.15))
	_mesh(CRATE, Vector3(9.7, 0.0, 2.3), -12.0, Vector3(1.2, 1.2, 1.2))
	_mesh(CRATE, Vector3(-11.0, 2.76, -7.0), 18.0, Vector3(1.05, 1.05, 1.05))
	_mesh(BARREL, Vector3(10.4, 0.0, -2.2), 0.0, Vector3(1.1, 1.1, 1.1))
	_mesh(BANNER_R, Vector3(-16.8, 2.2, -8.0), 90.0, Vector3(2.2, 2.2, 2.2))
	_mesh(BANNER_G, Vector3(16.8, 2.2, -6.0), -90.0, Vector3(2.2, 2.2, 2.2))
	_lantern_at(Vector3(-12.5, 0.0, 8.5))
	_lantern_at(Vector3(12.5, 0.0, 8.5))


func _wall_run(at: Vector3, length: float, yaw: float) -> void:
	var pieces := maxi(1, int(round(length / 2.4)))
	for i in pieces:
		var t := (float(i) + 0.5) / float(pieces) - 0.5
		var offset := Vector3(t * length, 0.0, 0.0) if yaw == 0.0 else Vector3(0.0, 0.0, t * length)
		_mesh(CASTLE_WALL, at + offset, yaw, Vector3(2.3, 2.15, 2.3))
	_cornice_box(at + Vector3(0.0, 3.55, 0.0), Vector3(length if yaw == 0.0 else 0.85, 0.18, 0.85 if yaw == 0.0 else length))


func _tower(at: Vector3) -> void:
	var tower := MeshInstance3D.new()
	tower.mesh = MeshForge.gate_tower()
	tower.material_override = LIMESTONE
	tower.position = at
	add_child(tower)


func _gate(at: Vector3, yaw: float) -> void:
	var gate := MeshInstance3D.new()
	gate.mesh = MeshForge.city_gate()
	gate.material_override = LIMESTONE
	gate.position = at
	gate.rotation_degrees.y = yaw
	add_child(gate)


func _cornice_box(at: Vector3, size: Vector3) -> void:
	var box := BOX.instantiate() as BoxProp
	box.position = at
	box.size = size
	box.box_material = LIMESTONE
	add_child(box)


func _timber_band(at: Vector3, size: Vector3) -> void:
	var box := BOX.instantiate() as BoxProp
	box.position = at
	box.size = size
	box.box_material = WOOD
	add_child(box)


func _lantern_at(at: Vector3) -> void:
	_mesh(LANTERN, at, 0.0, Vector3(1.5, 1.5, 1.5))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.74, 0.38)
	light.light_energy = 1.35
	light.omni_range = 6.5
	light.position = at + Vector3(0.0, 2.1, 0.0)
	add_child(light)


func _window_row(at: Vector3) -> void:
	var pane := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.9, 0.08)
	pane.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.16, 0.14)
	mat.roughness = 0.35
	pane.material_override = mat
	pane.position = at
	add_child(pane)
	var glow := MeshInstance3D.new()
	var glass := BoxMesh.new()
	glass.size = Vector3(0.52, 0.7, 0.04)
	glow.mesh = glass
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.78, 0.42)
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.7, 0.32)
	gmat.emission_energy_multiplier = 1.6
	glow.material_override = gmat
	glow.position = at + Vector3(0.0, 0.0, 0.03)
	add_child(glow)


func _mesh(packed: PackedScene, at: Vector3, yaw: float, scale: Vector3) -> void:
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = scale
	add_child(node)
	if packed.resource_path.contains("/castle/"):
		_tint_meshes(node, STONE)
	elif packed.resource_path.contains("lantern"):
		pass


func _tint_meshes(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_tint_meshes(child, material)


func _warm_existing_town() -> void:
	var level := get_parent().get_parent() if get_parent() != null else null
	if level == null:
		return
	_dress_back_square_walls(level)
	_stone_arches(level)
	_warm_columns(level)


func _warm_columns(root: Node) -> void:
	if root == null:
		return
	for node in root.find_children("*", "StaticBody3D", true, false):
		if String(node.name).begins_with("Column") or node.name == "Column" or String(node.name).begins_with("LoggiaColumn"):
			_tint_meshes(node, STONE)
		elif node.name == "Archway" or String(node.name).contains("Arch"):
			_tint_meshes(node, STONE)


func _warm_node(root: Node, wall_mat: Material, roof_mat: Material) -> void:
	if root == null:
		return
	_warm_walk(root, wall_mat, roof_mat, "")


func _warm_walk(node: Node, wall_mat: Material, roof_mat: Material, trail: String) -> void:
	var path := (trail + "/" + String(node.name)).to_lower()
	if node is MeshInstance3D:
		if path.contains("roof"):
			(node as MeshInstance3D).material_override = roof_mat
		elif path.contains("banner") or path.contains("hedge") or path.contains("stall") or path.contains("cart") or path.contains("rock") or path.contains("plank"):
			pass
		else:
			(node as MeshInstance3D).material_override = wall_mat
	for child in node.get_children():
		_warm_walk(child, wall_mat, roof_mat, path)


func _darken_kit(root: Node, tint: Color) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var src := mi.get_active_material(0)
		if src is StandardMaterial3D:
			var copy := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
			copy.albedo_color = copy.albedo_color * tint
			mi.material_override = copy
	for child in root.get_children():
		_darken_kit(child, tint)


func _stone_arches(level: Node) -> void:
	if level == null:
		return
	for node in level.find_children("*", "Node3D", true, false):
		if node.name == "Arch" or node.name == "Archway":
			_tint_meshes(node, STONE)


func _dress_back_square_walls(level: Node) -> void:
	var square := level.get_node_or_null("District/BackSquare")
	if square == null:
		return
	for child in square.get_children():
		if child is BoxProp and String(child.name).begins_with("SquareWall"):
			(child as BoxProp).box_material = PLASTER
	_cornice_box(Vector3(-16.0, 3.05, 35.0), Vector3(0.7, 0.2, 24.0))
	_cornice_box(Vector3(16.0, 3.05, 35.0), Vector3(0.7, 0.2, 24.0))
	_timber_band(Vector3(-15.7, 1.5, 35.0), Vector3(0.12, 0.14, 23.4))
	_timber_band(Vector3(15.7, 1.5, 35.0), Vector3(0.12, 0.14, 23.4))
