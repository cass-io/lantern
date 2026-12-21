extends Node3D
## Builds the streets and yards that open off the central piazza.
##
## The piazza itself stays in the level scene. This node adds the west
## Masons' yard, the east canal walk, and the south underpass square,
## plus the collision that keeps those pockets walkable. Landmarks —
## the fountain, the north facade, the cypress trees — stay visible
## from the connecting streets.

const BOX := preload("res://scenes/props/box_prop.tscn")
const COLUMN := preload("res://scenes/props/column.tscn")
const ARCH := preload("res://scenes/props/archway.tscn")
const LAMP := preload("res://scenes/props/crystal_lamp.tscn")
const TREE := preload("res://scenes/props/cypress.tscn")

const PAVING := preload("res://assets/materials/paving_pbr.tres")
const PLASTER := preload("res://assets/materials/plaster_pbr.tres")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const STONE := preload("res://assets/materials/stone_dark.tres")
const WATER := preload("res://assets/materials/canal_water.tres")
const UNDER := preload("res://assets/materials/underpass_stone.tres")

const STAIRS := preload("res://assets/models/kenney/fantasy-town/stairs-wide-stone.glb")
const CART := preload("res://assets/models/kenney/fantasy-town/cart.glb")
const MILL := preload("res://assets/models/kenney/fantasy-town/watermill.glb")
const ROCK := preload("res://assets/models/kenney/fantasy-town/rock-large.glb")
const BANNER_G := preload("res://assets/models/kenney/fantasy-town/banner-green.glb")
const BANNER_R := preload("res://assets/models/kenney/fantasy-town/banner-red.glb")
const STALL := preload("res://assets/models/kenney/fantasy-town/stall-green.glb")
const FENCE := preload("res://assets/models/kenney/fantasy-town/fence.glb")
const PLANKS := preload("res://assets/models/kenney/fantasy-town/planks.glb")
const HEDGE := preload("res://assets/models/kenney/fantasy-town/hedge.glb")


func _ready() -> void:
	_build_shell()
	_build_west_street()
	_build_masons_yard()
	_build_east_street()
	_build_canal()
	_build_south_street()
	_build_back_square()


func _build_shell() -> void:
	# Extra paving beyond the original 42 m square, still with the top at y = 0.
	_box("GroundWest", Vector3(-39.0, -1.0, 4.0), Vector3(40.0, 1.0, 52.0), PAVING)
	_box("GroundEast", Vector3(38.0, -1.0, 4.0), Vector3(38.0, 1.0, 52.0), PAVING)
	_box("GroundSouth", Vector3(0.0, -1.0, 34.0), Vector3(44.0, 1.0, 32.0), PAVING)

	_build_gated_walls()
	_build_gate_roads()


func _build_gated_walls() -> void:
	# Wide stone gates replace the old sealed perimeter. The city still
	# reads as walled, but every road now walks out into the country.
	_box("OuterWestN", Vector3(-58.0, 0.0, -10.0), Vector3(0.7, 3.6, 24.0), PLASTER)
	_box("OuterWestS", Vector3(-58.0, 0.0, 20.0), Vector3(0.7, 3.6, 22.0), PLASTER)
	_box("OuterEastN", Vector3(56.0, 0.0, -10.0), Vector3(0.7, 3.6, 24.0), PLASTER)
	_box("OuterEastS", Vector3(56.0, 0.0, 20.0), Vector3(0.7, 3.6, 22.0), PLASTER)
	_box("OuterSouthW", Vector3(-30.0, 0.0, 49.0), Vector3(56.0, 3.6, 0.7), PLASTER)
	_box("OuterSouthE", Vector3(28.0, 0.0, 49.0), Vector3(56.0, 3.6, 0.7), PLASTER)
	_box("OuterNorthWestA", Vector3(-50.0, 0.0, -21.5), Vector3(16.0, 3.6, 0.7), PLASTER)
	_box("OuterNorthWestB", Vector3(-28.0, 0.0, -21.5), Vector3(16.0, 3.6, 0.7), PLASTER)
	_box("OuterNorthEastA", Vector3(26.0, 0.0, -21.5), Vector3(12.0, 3.6, 0.7), PLASTER)
	_box("OuterNorthEastB", Vector3(50.0, 0.0, -21.5), Vector3(12.0, 3.6, 0.7), PLASTER)
	_gate_tower(Vector3(-58.0, 0.0, -1.2))
	_gate_tower(Vector3(-58.0, 0.0, 9.2))
	_gate_tower(Vector3(56.0, 0.0, -2.2))
	_gate_tower(Vector3(56.0, 0.0, 8.2))
	_gate_tower(Vector3(-6.2, 0.0, 49.0))
	_gate_tower(Vector3(6.2, 0.0, 49.0))
	_gate_tower(Vector3(32.4, 0.0, -21.5))
	_gate_tower(Vector3(43.6, 0.0, -21.5))
	_gate_tower(Vector3(-47.4, 0.0, -21.5))
	_gate_tower(Vector3(-36.6, 0.0, -21.5))
	_arch_at(Vector3(-58.0, 0.0, 4.0), 90.0)
	_arch_at(Vector3(56.0, 0.0, 3.0), -90.0)
	_arch_at(Vector3(0.0, 0.0, 49.0), 0.0)
	_arch_at(Vector3(38.0, 0.0, -21.5), 0.0)
	_arch_at(Vector3(-42.0, 0.0, -21.5), 0.0)


func _build_gate_roads() -> void:
	_box("RoadWest", Vector3(-70.0, -1.0, 4.0), Vector3(24.0, 1.0, 10.0), PAVING)
	_box("RoadEast", Vector3(68.0, -1.0, 3.0), Vector3(24.0, 1.0, 10.0), PAVING)
	_box("RoadSouth", Vector3(0.0, -1.0, 60.0), Vector3(10.0, 1.0, 22.0), PAVING)
	_box("RoadNorthEast", Vector3(38.0, -1.0, -30.0), Vector3(10.0, 1.0, 18.0), PAVING)
	_box("RoadNorthWest", Vector3(-42.0, -1.0, -28.0), Vector3(10.0, 1.0, 14.0), PAVING)
	_lamp(self, Vector3(-62.0, 0.0, 1.2))
	_lamp(self, Vector3(60.0, 0.0, 0.4))
	_lamp(self, Vector3(34.5, 0.0, -24.5))
	_lamp(self, Vector3(41.5, 0.0, -24.5))


func _gate_tower(at: Vector3) -> void:
	_box("GateTower", at, Vector3(2.2, 6.4, 2.2), STONE)
	_box("GateCap", at + Vector3(0.0, 6.4, 0.0), Vector3(2.6, 0.4, 2.6), STONE)


func _arch_at(at: Vector3, yaw_degrees: float) -> void:
	_arch(self, at, yaw_degrees)


func _build_west_street() -> void:
	var street := _marker("WestStreet", Vector3(-24.0, 0.0, 4.5))
	_arch(street, Vector3(6.0, 0.0, 0.0), 90.0)
	_box_on(street, "StreetWallN", Vector3(-6.0, 0.0, -5.2), Vector3(14.0, 1.7, 0.5), PLASTER)
	_box_on(street, "StreetWallS", Vector3(-6.0, 0.0, 5.2), Vector3(14.0, 1.7, 0.5), PLASTER)
	_lamp(street, Vector3(-2.0, 0.0, -2.4))
	_lamp(street, Vector3(-8.5, 0.0, 2.4))


func _build_masons_yard() -> void:
	var yard := _marker("MasonsYard", Vector3(-42.0, 0.0, 4.0))
	_box_on(yard, "YardWallN_W", Vector3(-9.0, 0.0, -14.2), Vector3(12.0, 3.0, 0.55), PLASTER)
	_box_on(yard, "YardWallN_E", Vector3(9.0, 0.0, -14.2), Vector3(12.0, 3.0, 0.55), PLASTER)
	_box_on(yard, "YardWallS", Vector3(0.0, 0.0, 14.2), Vector3(30.0, 3.0, 0.55), PLASTER)
	_box_on(yard, "YardWallW", Vector3(-14.6, 0.0, 0.0), Vector3(0.55, 3.0, 28.6), PLASTER)

	# Loading dock: a raised slab with a ramp the slide can ride down.
	_box_on(yard, "Dock", Vector3(-8.4, 0.0, -8.2), Vector3(10.5, 1.55, 7.2), PAVING)
	_ramp_on(yard, "DockRamp", Vector3(-2.2, 0.78, -8.2), Vector3(4.6, 0.28, 3.4), -18.0)
	_mesh_on(yard, STAIRS, Vector3(-2.4, 0.0, -8.2), 90.0, Vector3(2.4, 1.55, 2.6))

	_box_on(yard, "StoneA", Vector3(4.5, 0.0, -6.5), Vector3(1.6, 1.2, 1.6), STONE)
	_box_on(yard, "StoneB", Vector3(6.3, 0.0, -5.4), Vector3(1.3, 0.85, 1.8), STONE)
	_box_on(yard, "CrateA", Vector3(5.2, 0.0, 7.4), Vector3(1.2, 1.1, 1.2), WOOD)
	_box_on(yard, "CrateB", Vector3(6.5, 0.0, 8.2), Vector3(1.0, 0.7, 1.0), WOOD)
	_box_on(yard, "Scaffold", Vector3(-10.5, 0.0, 8.5), Vector3(0.28, 3.4, 0.28), WOOD)
	_box_on(yard, "ScaffoldB", Vector3(-8.2, 0.0, 8.5), Vector3(0.28, 3.4, 0.28), WOOD)
	_box_on(yard, "ScaffoldDeck", Vector3(-9.35, 2.3, 8.5), Vector3(2.8, 0.16, 1.4), WOOD)

	_column(yard, Vector3(8.5, 0.0, 2.0))
	_column(yard, Vector3(8.5, 0.0, -2.0))
	_column(yard, Vector3(-3.0, 0.0, 9.5))
	_mesh_on(yard, CART, Vector3(2.0, 0.0, 10.2), 20.0, Vector3(1.6, 1.6, 1.6))
	_mesh_on(yard, BANNER_G, Vector3(-14.1, 1.4, -4.0), 90.0, Vector3(2.2, 2.2, 2.2))
	_mesh_on(yard, BANNER_G, Vector3(-14.1, 1.4, 4.0), 90.0, Vector3(2.2, 2.2, 2.2))
	_mesh_on(yard, ROCK, Vector3(-11.5, 0.0, -11.0), 30.0, Vector3(1.3, 1.3, 1.3))
	_lamp(yard, Vector3(3.5, 0.0, 1.5))
	_lamp(yard, Vector3(-6.0, 0.0, 6.5))
	_tree(yard, Vector3(-12.5, 0.0, 11.5))


func _build_east_street() -> void:
	var street := _marker("EastStreet", Vector3(24.0, 0.0, 3.0))
	_arch(street, Vector3(-6.0, 0.0, 0.0), -90.0)
	_box_on(street, "StreetWallN", Vector3(5.5, 0.0, -5.4), Vector3(13.0, 1.7, 0.5), PLASTER)
	_box_on(street, "StreetWallS", Vector3(5.5, 0.0, 5.4), Vector3(13.0, 1.7, 0.5), PLASTER)
	_lamp(street, Vector3(1.5, 0.0, -2.3))


func _build_canal() -> void:
	var canal := _marker("CanalWalk", Vector3(38.0, 0.0, 3.0))
	_box_on(canal, "CanalWallN_W", Vector3(-10.0, 0.0, -16.5), Vector3(12.0, 2.8, 0.55), PLASTER)
	_box_on(canal, "CanalWallN_E", Vector3(10.0, 0.0, -16.5), Vector3(12.0, 2.8, 0.55), PLASTER)
	_box_on(canal, "CanalWallS", Vector3(0.0, 0.0, 16.5), Vector3(32.0, 2.8, 0.55), PLASTER)

	# Water sits just above the paving so the channel reads without cutting the ground.
	_water(canal, Vector3(0.0, 0.04, 0.0), Vector3(4.8, 0.08, 29.4))
	_box_on(canal, "CurbWest", Vector3(-2.85, 0.0, 0.0), Vector3(0.38, 0.85, 30.0), STONE)
	_box_on(canal, "CurbEast", Vector3(2.85, 0.0, 0.0), Vector3(0.38, 0.85, 30.0), STONE)

	# Bridge with short ramps so a run can carry onto the far walk.
	_box_on(canal, "Bridge", Vector3(0.0, 0.55, 3.0), Vector3(6.6, 0.28, 3.2), WOOD)
	_ramp_on(canal, "BridgeRampW", Vector3(-4.3, 0.28, 3.0), Vector3(2.4, 0.22, 3.0), 14.0)
	_ramp_on(canal, "BridgeRampE", Vector3(4.3, 0.28, 3.0), Vector3(2.4, 0.22, 3.0), -14.0)
	_mesh_on(canal, PLANKS, Vector3(0.0, 0.7, 3.0), 0.0, Vector3(6.2, 1.0, 3.0))

	# Aqueduct deck: a long raised lane for bhop, reached by a ramp from the street.
	_box_on(canal, "Aqueduct", Vector3(-8.4, 0.0, -6.5), Vector3(3.2, 2.35, 16.0), PAVING)
	_ramp_on(canal, "AqueductRamp", Vector3(-8.4, 1.15, 3.4), Vector3(3.0, 0.26, 5.2), 22.0)
	_box_on(canal, "AqueductRailN", Vector3(-9.85, 2.35, -6.5), Vector3(0.18, 0.7, 16.0), STONE)
	_column(canal, Vector3(-8.4, 0.0, -12.5))
	_column(canal, Vector3(-8.4, 0.0, -1.0))

	_mesh_on(canal, MILL, Vector3(10.5, 0.0, -10.0), -90.0, Vector3(3.4, 3.4, 3.4))
	_box_on(canal, "CoverCrate", Vector3(8.2, 0.0, 8.5), Vector3(1.3, 1.15, 1.3), WOOD)
	_box_on(canal, "CoverCrateB", Vector3(-6.5, 0.0, 10.0), Vector3(1.2, 1.0, 1.2), WOOD)
	_column(canal, Vector3(8.0, 0.0, 1.0))
	_column(canal, Vector3(8.0, 0.0, 6.5))
	_mesh_on(canal, FENCE, Vector3(12.5, 0.0, 12.0), 0.0, Vector3(2.0, 2.0, 2.0))
	_lamp(canal, Vector3(-6.0, 0.0, 8.0))
	_lamp(canal, Vector3(8.5, 0.0, -4.0))
	_tree(canal, Vector3(13.0, 0.0, -14.0))


func _build_south_street() -> void:
	var street := _marker("SouthStreet", Vector3(0.0, 0.0, 21.0))
	_arch(street, Vector3(0.0, 0.0, -4.0), 0.0)
	# Open colonnade: walls sit wide enough for the shoulder camera, and the
	# lintel is high so the spring arm does not bury itself in a ceiling.
	_box_on(street, "StreetWallW", Vector3(-6.2, 0.0, 0.0), Vector3(0.5, 3.4, 8.0), UNDER)
	_box_on(street, "StreetWallE", Vector3(6.2, 0.0, 0.0), Vector3(0.5, 3.4, 8.0), UNDER)
	_box_on(street, "UnderpassLintel", Vector3(0.0, 5.35, 0.0), Vector3(12.6, 0.28, 1.2), UNDER)
	_column(street, Vector3(-5.2, 0.0, -2.6))
	_column(street, Vector3(5.2, 0.0, -2.6))
	_column(street, Vector3(-5.2, 0.0, 2.6))
	_column(street, Vector3(5.2, 0.0, 2.6))
	_lamp(street, Vector3(-3.4, 0.0, 0.0))
	_lamp(street, Vector3(3.4, 0.0, 0.0))


func _build_back_square() -> void:
	var square := _marker("BackSquare", Vector3(0.0, 0.0, 35.0))
	_box_on(square, "SquareWallW", Vector3(-16.0, 0.0, 0.0), Vector3(0.55, 3.0, 24.0), UNDER)
	_box_on(square, "SquareWallE", Vector3(16.0, 0.0, 0.0), Vector3(0.55, 3.0, 24.0), UNDER)
	_box_on(square, "SquareWallN_W", Vector3(-11.0, 0.0, -12.0), Vector3(10.0, 3.0, 0.55), UNDER)
	_box_on(square, "SquareWallN_E", Vector3(11.0, 0.0, -12.0), Vector3(10.0, 3.0, 0.55), UNDER)

	# Colonnade and crates give ranged cover and a lane for a slide.
	for i in 5:
		var z := -8.0 + float(i) * 4.0
		_column(square, Vector3(-7.5, 0.0, z))
		_column(square, Vector3(7.5, 0.0, z))
	_box_on(square, "CoverA", Vector3(-3.5, 0.0, 2.0), Vector3(1.4, 1.2, 1.4), WOOD)
	_box_on(square, "CoverB", Vector3(4.0, 0.0, -1.5), Vector3(1.3, 1.05, 1.6), WOOD)
	_box_on(square, "LowWall", Vector3(0.0, 0.0, 8.5), Vector3(6.5, 0.85, 0.45), STONE)
	_mesh_on(square, STALL, Vector3(-11.5, 0.0, 6.0), 90.0, Vector3(2.2, 2.2, 2.2))
	_mesh_on(square, BANNER_R, Vector3(-15.5, 1.5, -4.0), 90.0, Vector3(2.2, 2.2, 2.2))
	_mesh_on(square, HEDGE, Vector3(12.0, 0.0, 9.0), 0.0, Vector3(2.4, 2.4, 2.4))
	_mesh_on(square, ROCK, Vector3(11.5, 0.0, -8.5), -15.0, Vector3(1.2, 1.2, 1.2))
	_lamp(square, Vector3(-4.5, 0.0, -6.0))
	_lamp(square, Vector3(4.5, 0.0, 4.0))
	_tree(square, Vector3(-13.0, 0.0, 9.5))
	_tree(square, Vector3(13.0, 0.0, -9.0))

	# A short stair up to a lookout that still sees the piazza fountain.
	_box_on(square, "Lookout", Vector3(0.0, 0.0, 11.2), Vector3(7.0, 1.45, 3.4), PAVING)
	_ramp_on(square, "LookoutRamp", Vector3(0.0, 0.72, 8.6), Vector3(3.2, 0.24, 3.6), 20.0)
	_mesh_on(square, STAIRS, Vector3(0.0, 0.0, 8.8), 180.0, Vector3(2.6, 1.45, 2.4))


func _marker(node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	add_child(node)
	return node


func _box(node_name: String, at: Vector3, size: Vector3, material: Material) -> BoxProp:
	return _box_on(self, node_name, at, size, material)


func _box_on(parent: Node, node_name: String, at: Vector3, size: Vector3, material: Material) -> BoxProp:
	var box := BOX.instantiate() as BoxProp
	box.name = node_name
	box.position = at
	box.size = size
	box.box_material = material
	parent.add_child(box)
	return box


func _ramp_on(parent: Node, node_name: String, at: Vector3, size: Vector3, pitch_degrees: float) -> BoxProp:
	var box := BOX.instantiate() as BoxProp
	box.name = node_name
	box.position = at
	box.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	box.size = size
	box.origin_at_base = false
	box.box_material = PAVING
	parent.add_child(box)
	return box


func _water(parent: Node, at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "CanalWater"
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = WATER
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func _column(parent: Node, at: Vector3) -> void:
	var column := COLUMN.instantiate() as Node3D
	column.position = at
	parent.add_child(column)


func _arch(parent: Node, at: Vector3, yaw_degrees: float) -> void:
	var arch := ARCH.instantiate() as Node3D
	arch.position = at
	arch.rotation_degrees.y = yaw_degrees
	parent.add_child(arch)


func _lamp(parent: Node, at: Vector3) -> void:
	var lamp := LAMP.instantiate() as Node3D
	lamp.position = at
	parent.add_child(lamp)


func _tree(parent: Node, at: Vector3) -> void:
	var tree := TREE.instantiate() as Node3D
	tree.position = at
	parent.add_child(tree)


func _mesh_on(parent: Node, packed: PackedScene, at: Vector3, yaw_degrees: float, scale: Vector3) -> void:
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw_degrees
	node.scale = scale
	parent.add_child(node)
