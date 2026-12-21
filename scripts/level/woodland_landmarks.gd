class_name WoodlandLandmarks
extends Node3D
## Amberpine Lodge, the old sawmill, the Heartwood Shrine, and the ridge.
##
## Collision stays on the same BoxProp the district already walks on.
## Visible meshes are timber, stone, and CC0 props so the landmarks read
## as built places rather than untextured blocks.

const BOX := preload("res://scenes/props/box_prop.tscn")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const BARK := preload("res://assets/materials/redwood_bark.tres")
const STONE := preload("res://assets/materials/stone_dark.tres")
const ROCK := preload("res://assets/materials/ridge_rock.tres")
const MOSS := preload("res://assets/materials/forest_moss.tres")
const ROOF := preload("res://assets/materials/roof_tiles.tres")
const LIMESTONE := preload("res://assets/materials/limestone.tres")
const BANNER_G := preload("res://assets/models/kenney/fantasy-town/banner-green.glb")
const PLANKS := preload("res://assets/models/kenney/fantasy-town/planks.glb")
const CART := preload("res://assets/models/kenney/fantasy-town/cart.glb")
const CHIMNEY := preload("res://assets/models/kenney/fantasy-town/chimney.glb")
const LANTERN := preload("res://assets/models/kenney/fantasy-town/lantern.glb")
const LOG_STACK := preload("res://assets/models/kenney/nature/log_stackLarge.glb")
const CAMPFIRE := preload("res://assets/models/kenney/nature/campfire_logs.glb")
const SAWMILL := preload("res://assets/models/quaternius/village/Sawmill.glb")
const FENCE := preload("res://assets/models/quaternius/village/Fence.glb")
const WORKBENCH := preload("res://assets/models/kenney/survival/workbench.glb")
const ROCK_MOSS := preload("res://assets/models/quaternius/nature/Rock_Moss_3.glb")

var _world: OpenWorld
var shrine_light: OmniLight3D
var lodge_light: OmniLight3D
var lodge_banner: Node3D
var mill_light: OmniLight3D


func build(world: OpenWorld) -> void:
	_world = world
	_build_lodge()
	_build_sawmill()
	_build_shrine()
	_build_ridge()
	if not QuestManager.flag_changed.is_connected(_on_flag):
		QuestManager.flag_changed.connect(_on_flag)
	_apply_outcome()


func _build_lodge() -> void:
	var at := _world.stand_at(8.0, -78.0, 0.0)
	var lodge := _marker("AmberpineLodge", at)
	_hidden_box(lodge, "LodgeFloor", Vector3(0.0, 0.0, 0.0), Vector3(9.4, 0.22, 7.2), WOOD)
	_hidden_box(lodge, "LodgeWallN", Vector3(0.0, 0.22, -3.4), Vector3(9.4, 3.1, 0.28), WOOD)
	_hidden_box(lodge, "LodgeWallS", Vector3(-2.4, 0.22, 3.4), Vector3(4.4, 3.1, 0.28), WOOD)
	_hidden_box(lodge, "LodgeWallS2", Vector3(3.2, 0.22, 3.4), Vector3(2.8, 3.1, 0.28), WOOD)
	_hidden_box(lodge, "LodgeWallW", Vector3(-4.55, 0.22, 0.0), Vector3(0.28, 3.1, 7.0), WOOD)
	_hidden_box(lodge, "LodgeWallE", Vector3(4.55, 0.22, 0.0), Vector3(0.28, 3.1, 7.0), WOOD)
	_box_on(lodge, "Foundation", Vector3(0.0, 0.0, 0.0), Vector3(10.0, 0.38, 7.8), LIMESTONE)
	_log_wall(lodge, Vector3(0.0, 0.38, -3.45), 9.6, 90.0)
	_log_wall(lodge, Vector3(-2.5, 0.38, 3.45), 4.6, 90.0)
	_log_wall(lodge, Vector3(3.3, 0.38, 3.45), 2.8, 90.0)
	_log_wall(lodge, Vector3(-4.6, 0.38, 0.0), 7.1, 0.0)
	_log_wall(lodge, Vector3(4.6, 0.38, 0.0), 7.1, 0.0)
	_window(lodge, Vector3(-2.2, 1.7, 3.52))
	_window(lodge, Vector3(2.6, 1.7, 3.52))
	_window(lodge, Vector3(-4.68, 1.7, -1.2), 90.0)
	var roof_l := _box_on(lodge, "LodgeRoofL", Vector3(-2.55, 3.35, 0.0), Vector3(6.6, 0.28, 9.6), ROOF)
	roof_l.rotation_degrees.z = 34.0
	roof_l.origin_at_base = false
	var roof_r := _box_on(lodge, "LodgeRoofR", Vector3(2.55, 3.35, 0.0), Vector3(6.6, 0.28, 9.6), ROOF)
	roof_r.rotation_degrees.z = -34.0
	roof_r.origin_at_base = false
	_box_on(lodge, "RidgeBeam", Vector3(0.0, 4.92, 0.0), Vector3(0.28, 0.22, 9.4), WOOD)
	_gable(lodge, Vector3(0.0, 3.28, 3.42), 9.3, 1.7, 0.18)
	_gable(lodge, Vector3(0.0, 3.28, -3.42), 9.3, 1.7, 0.18)
	_box_on(lodge, "EaveFront", Vector3(0.0, 3.05, 4.35), Vector3(10.6, 0.14, 0.7), WOOD)
	_box_on(lodge, "EaveBack", Vector3(0.0, 3.05, -4.35), Vector3(10.6, 0.14, 0.7), WOOD)
	_box_on(lodge, "FasciaL", Vector3(-4.85, 3.18, 0.0), Vector3(0.12, 0.18, 9.6), WOOD)
	_box_on(lodge, "FasciaR", Vector3(4.85, 3.18, 0.0), Vector3(0.12, 0.18, 9.6), WOOD)
	_box_on(lodge, "LodgePorch", Vector3(0.6, 0.0, 4.7), Vector3(4.6, 0.18, 2.4), WOOD)
	_box_on(lodge, "PorchPostL", Vector3(-1.3, 0.18, 5.6), Vector3(0.16, 2.5, 0.16), WOOD)
	_box_on(lodge, "PorchPostR", Vector3(2.4, 0.18, 5.6), Vector3(0.16, 2.5, 0.16), WOOD)
	var porch_roof := _box_on(lodge, "PorchRoof", Vector3(0.55, 2.72, 5.15), Vector3(4.8, 0.12, 2.3), ROOF)
	porch_roof.rotation_degrees.x = 12.0
	porch_roof.origin_at_base = false
	_box_on(lodge, "ChimneyStack", Vector3(-3.4, 2.6, -2.4), Vector3(1.25, 3.3, 1.25), LIMESTONE)
	_box_on(lodge, "ChimneyCap", Vector3(-3.4, 5.9, -2.4), Vector3(1.55, 0.2, 1.55), STONE)
	_hidden_box(lodge, "Chimney", Vector3(-3.2, 3.2, -2.2), Vector3(0.7, 1.8, 0.7), STONE)
	_mesh_on(lodge, WORKBENCH, Vector3(-2.6, 0.38, -1.6), 10.0, Vector3(1.4, 1.4, 1.4))
	_hidden_box(lodge, "Workbench", Vector3(-2.6, 0.22, -1.6), Vector3(2.2, 0.85, 0.8), WOOD)
	_box_on(lodge, "BenchA", Vector3(2.4, 0.22, 1.4), Vector3(1.8, 0.42, 0.5), WOOD)
	_box_on(lodge, "BenchB", Vector3(2.4, 0.22, 2.3), Vector3(1.8, 0.42, 0.5), WOOD)
	_mesh_on(lodge, CAMPFIRE, Vector3(2.2, 0.22, -1.8), 0.0, Vector3(1.6, 1.6, 1.6))
	_campfire_light(lodge, Vector3(2.2, 0.22, -1.8))
	_mesh_on(lodge, LOG_STACK, Vector3(5.6, 0.0, -1.4), 18.0, Vector3(1.5, 1.5, 1.5))
	lodge_light = _lantern(lodge, Vector3(-3.6, 2.4, 3.5), Color(1.0, 0.72, 0.32))
	_lantern(lodge, Vector3(3.6, 2.4, 3.5), Color(1.0, 0.72, 0.32))
	_lantern(lodge, Vector3(0.4, 2.6, 4.8), Color(1.0, 0.78, 0.4))
	_smoke(lodge, Vector3(-3.4, 6.15, -2.4))
	lodge_banner = BANNER_G.instantiate() as Node3D
	lodge_banner.name = "LodgeBanner"
	lodge_banner.position = Vector3(4.7, 1.6, 2.2)
	lodge_banner.scale = Vector3(2.0, 2.0, 2.0)
	lodge.add_child(lodge_banner)
	_sign(lodge, "Amberpine Lodge")


func _build_sawmill() -> void:
	var at := _world.stand_at(52.0, -68.0, 0.0)
	var mill := _marker("OldSawmill", at)
	_box_on(mill, "MillFloor", Vector3(0.0, 0.0, 0.0), Vector3(8.0, 0.2, 6.4), WOOD)
	_hidden_box(mill, "MillPostA", Vector3(-3.4, 0.2, -2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_hidden_box(mill, "MillPostB", Vector3(3.4, 0.2, -2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_hidden_box(mill, "MillPostC", Vector3(-3.4, 0.2, 2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_hidden_box(mill, "MillPostD", Vector3(3.4, 0.2, 2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_hidden_box(mill, "MillRoof", Vector3(0.0, 3.5, 0.0), Vector3(8.6, 0.22, 7.0), WOOD)
	_mesh_on(mill, SAWMILL, Vector3(0.0, 0.0, 0.0), 180.0, Vector3(1.35, 1.35, 1.35))
	_mesh_on(mill, LOG_STACK, Vector3(-5.4, 0.0, 1.2), 8.0, Vector3(1.7, 1.7, 1.7))
	_mesh_on(mill, LOG_STACK, Vector3(5.2, 0.0, -1.4), -12.0, Vector3(1.6, 1.6, 1.6))
	_hidden_box(mill, "LogStackA", Vector3(-5.4, 0.0, 1.2), Vector3(1.4, 1.3, 3.6), BARK)
	_hidden_box(mill, "LogStackB", Vector3(-5.6, 1.3, 1.2), Vector3(1.2, 0.9, 3.2), BARK)
	_hidden_box(mill, "LogStackC", Vector3(5.2, 0.0, -1.4), Vector3(1.5, 1.1, 3.4), BARK)
	_box_on(mill, "SawDeck", Vector3(0.0, 0.2, 0.0), Vector3(2.4, 0.7, 1.6), STONE)
	_mesh_on(mill, PLANKS, Vector3(1.8, 0.22, 2.4), 20.0, Vector3(2.4, 1.0, 2.0))
	_mesh_on(mill, CART, Vector3(-2.2, 0.2, 3.6), 30.0, Vector3(1.5, 1.5, 1.5))
	_mesh_on(mill, FENCE, Vector3(0.0, 0.0, 4.4), 0.0, Vector3(1.4, 1.4, 1.4))
	mill_light = _lantern(mill, Vector3(0.0, 3.2, 3.2), Color(1.0, 0.7, 0.3))
	_sign(mill, "Timber Crossing")


func _build_shrine() -> void:
	var at := _world.stand_at(-18.0, -128.0, 0.0)
	var shrine := _marker("HeartwoodShrine", at)
	_hidden_box(shrine, "ShrineDais", Vector3(0.0, 0.0, 0.0), Vector3(7.2, 0.28, 7.2), ROCK)
	_hidden_box(shrine, "ShrineStep", Vector3(0.0, 0.28, 0.0), Vector3(5.4, 0.22, 5.4), LIMESTONE)
	_dais_ring(shrine, 3.7, 0.28, ROCK)
	_dais_ring(shrine, 2.7, 0.5, LIMESTONE)
	_mesh_on(shrine, ROCK_MOSS, Vector3(1.8, 0.08, -1.4), 8.0, Vector3(1.6, 0.42, 1.5))
	_mesh_on(shrine, preload("res://assets/models/quaternius/nature/Rock_Moss_1.glb"), Vector3(1.6, 0.12, -1.2), 40.0, Vector3(1.5, 0.4, 1.5))
	_mesh_on(shrine, preload("res://assets/models/quaternius/nature/Rock_Moss_4.glb"), Vector3(-1.5, 0.12, 1.3), -25.0, Vector3(1.4, 0.38, 1.45))
	for i in 6:
		var ang := float(i) / 6.0 * TAU
		var stone := MeshInstance3D.new()
		stone.name = "StandingStone_%d" % i
		stone.mesh = MeshForge.standing_stone(3 + i)
		var stone_mat := ROCK.duplicate() as StandardMaterial3D
		stone_mat.albedo_color = Color(0.82, 0.78, 0.68)
		stone.material_override = stone_mat
		stone.position = Vector3(cos(ang) * 3.6, 0.5, sin(ang) * 3.6)
		stone.rotation_degrees.y = rad_to_deg(ang) + 12.0
		stone.rotation_degrees.z = float((i % 3) - 1) * 4.0
		stone.scale = Vector3(1.85, 3.15 + float(i % 3) * 0.35, 1.2)
		_mesh_on(shrine, ROCK_MOSS, Vector3(cos(ang) * 3.55, 0.22, sin(ang) * 3.55), rad_to_deg(ang), Vector3(0.85, 0.32, 0.8))
		shrine.add_child(stone)
		_hidden_box(shrine, "StoneCol_%d" % i, Vector3(cos(ang) * 3.4, 0.35, sin(ang) * 3.4), Vector3(0.7, 2.6 + float(i % 3) * 0.35, 0.55), ROCK)
		var rune := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3(0.28, 0.7, 0.04)
		rune.mesh = plate
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.9, 0.45)
		mat.emission_enabled = true
		mat.emission = Color(0.45, 0.85, 0.4)
		mat.emission_energy_multiplier = 2.8
		rune.material_override = mat
		rune.position = Vector3(cos(ang) * 3.05, 1.7, sin(ang) * 3.05)
		rune.rotation_degrees.y = rad_to_deg(ang)
		shrine.add_child(rune)
	_mesh_on(shrine, ROCK_MOSS, Vector3(0.7, 0.38, 0.45), 20.0, Vector3(1.1, 0.45, 1.1))
	var heart := MeshInstance3D.new()
	heart.name = "HeartwoodBole"
	heart.mesh = MeshForge.heartwood_bole(9)
	var bole_mat := BARK.duplicate() as StandardMaterial3D
	bole_mat.albedo_color = Color(1.05, 0.62, 0.4)
	heart.material_override = bole_mat
	heart.position = Vector3(0.0, 0.52, 0.0)
	heart.scale = Vector3(1.35, 1.15, 1.35)
	shrine.add_child(heart)
	var core := MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.28
	gem.height = 0.56
	core.mesh = gem
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.55, 0.9, 0.45)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.45, 0.85, 0.4)
	core_mat.emission_energy_multiplier = 3.8
	core.material_override = core_mat
	core.position = Vector3(0.0, 2.15, 0.0)
	shrine.add_child(core)
	_hidden_box(shrine, "HeartwoodCore", Vector3(0.0, 0.35, 0.0), Vector3(1.1, 2.2, 1.1), MOSS)
	shrine_light = OmniLight3D.new()
	shrine_light.name = "ShrineLight"
	shrine_light.light_color = Color(0.72, 0.86, 0.48)
	shrine_light.light_energy = 2.4
	shrine_light.omni_range = 12.0
	shrine_light.shadow_enabled = false
	shrine_light.position = Vector3(0.0, 2.4, 0.0)
	shrine.add_child(shrine_light)
	var rune_ring := MeshInstance3D.new()
	rune_ring.name = "ShrineRune"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.3
	torus.outer_radius = 1.55
	rune_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.9, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.85, 0.4)
	mat.emission_energy_multiplier = 2.4
	rune_ring.material_override = mat
	rune_ring.position = Vector3(0.0, 0.56, 0.0)
	shrine.add_child(rune_ring)
	_motes(shrine, Vector3(0.0, 1.6, 0.0))
	_sign(shrine, "Heartwood Shrine")


func _build_ridge() -> void:
	var at := _world.stand_at(42.0, -158.0, 0.0)
	var ridge := _marker("HighRidge", at)
	_box_on(ridge, "RidgeDeck", Vector3(0.0, 0.0, 0.0), Vector3(8.0, 0.28, 6.0), WOOD)
	_box_on(ridge, "RidgeRailN", Vector3(0.0, 0.28, -2.8), Vector3(8.0, 0.7, 0.18), WOOD)
	_box_on(ridge, "RidgeRailW", Vector3(-3.9, 0.28, 0.0), Vector3(0.18, 0.7, 6.0), WOOD)
	_box_on(ridge, "RidgeRailE", Vector3(3.9, 0.28, 0.0), Vector3(0.18, 0.7, 6.0), WOOD)
	_mesh_on(ridge, ROCK_MOSS, Vector3(-2.6, 0.28, 1.4), 12.0, Vector3(1.3, 1.5, 1.3))
	_hidden_box(ridge, "RidgeCairn", Vector3(-2.6, 0.28, 1.4), Vector3(0.8, 1.3, 0.8), ROCK)
	_lantern(ridge, Vector3(2.8, 1.4, 1.6), Color(1.0, 0.8, 0.45))
	_sign(ridge, "High Ridge Overlook")
	var ramp := BOX.instantiate() as BoxProp
	ramp.name = "RidgeRamp"
	ramp.position = at + Vector3(0.0, 0.2, 4.2)
	ramp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	ramp.size = Vector3(3.2, 0.22, 4.4)
	ramp.origin_at_base = false
	ramp.box_material = ROCK
	add_child(ramp)


func _on_flag(_id: StringName, _value: String) -> void:
	_apply_outcome()


func _apply_outcome() -> void:
	var outcome := QuestManager.get_flag(&"heartwood_outcome")
	if shrine_light != null:
		match outcome:
			"harvested":
				shrine_light.light_color = Color(1.0, 0.74, 0.28)
			"bound":
				shrine_light.light_color = Color(0.62, 0.28, 0.95)
			"warded":
				shrine_light.light_color = Color(0.7, 0.84, 1.0)
			_:
				shrine_light.light_color = Color(0.72, 0.86, 0.48)
	if lodge_light != null:
		match outcome:
			"harvested":
				lodge_light.light_color = Color(1.0, 0.78, 0.32)
				lodge_light.light_energy = 2.4
			"bound":
				lodge_light.light_color = Color(0.7, 0.4, 0.95)
			"warded":
				lodge_light.light_color = Color(0.72, 0.84, 1.0)
			_:
				lodge_light.light_color = Color(1.0, 0.72, 0.32)
				lodge_light.light_energy = 1.6
	if lodge_banner != null:
		lodge_banner.visible = outcome != ""
	if mill_light != null and outcome == "harvested":
		mill_light.light_energy = 2.6


func _marker(node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	add_child(node)
	node.add_to_group("landmark")
	node.set_meta("landmark_name", node_name)
	return node


func _box_on(parent: Node, node_name: String, at: Vector3, size: Vector3, material: Material) -> BoxProp:
	var box := BOX.instantiate() as BoxProp
	box.name = node_name
	box.position = at
	box.size = size
	box.box_material = material
	parent.add_child(box)
	return box


func _hidden_box(parent: Node, node_name: String, at: Vector3, size: Vector3, material: Material) -> BoxProp:
	var box := _box_on(parent, node_name, at, size, material)
	box.show_mesh = false
	return box


func _hide(box: BoxProp) -> void:
	box.show_mesh = false


func _mesh_on(parent: Node, packed: PackedScene, at: Vector3, yaw: float, scale: Vector3) -> void:
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = scale
	parent.add_child(node)


func _dais_ring(parent: Node, radius: float, height: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius + 0.12
	cyl.height = height
	cyl.radial_segments = 18
	mesh.mesh = cyl
	mesh.material_override = material
	mesh.position = Vector3(0.0, height * 0.5, 0.0)
	parent.add_child(mesh)


func _gable(parent: Node, at: Vector3, width: float, height: float, depth: float) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = MeshForge.gable(width, height, depth)
	mesh.material_override = BARK
	mesh.position = at
	parent.add_child(mesh)


func _log_wall(parent: Node, at: Vector3, length: float, yaw: float) -> void:
	var rows := 7
	for row in rows:
		var log := MeshInstance3D.new()
		log.mesh = MeshForge.log_mesh(length, 0.26)
		log.material_override = BARK
		log.position = at + Vector3(0.0, 0.22 + float(row) * 0.38, 0.0)
		log.rotation_degrees.y = yaw
		parent.add_child(log)


func _window(parent: Node, at: Vector3, yaw: float = 0.0) -> void:
	var pane := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.85, 0.7, 0.06)
	pane.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.32)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.62, 0.22)
	mat.emission_energy_multiplier = 2.6
	pane.material_override = mat
	pane.position = at
	pane.rotation_degrees.y = yaw
	parent.add_child(pane)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.32)
	glow.light_energy = 1.1
	glow.omni_range = 4.5
	glow.position = at
	parent.add_child(glow)


func _lantern(parent: Node, at: Vector3, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 7.0
	light.shadow_enabled = false
	light.position = at
	parent.add_child(light)
	_mesh_on(parent, LANTERN, at + Vector3(0.0, -0.35, 0.0), 0.0, Vector3(1.3, 1.3, 1.3))
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	bulb.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.4
	bulb.material_override = mat
	bulb.position = at
	parent.add_child(bulb)
	return light


func _campfire_light(parent: Node, at: Vector3) -> void:
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.18)
	fire.light_energy = 2.4
	fire.omni_range = 6.5
	fire.position = at + Vector3(0.0, 0.6, 0.0)
	parent.add_child(fire)


func _smoke(parent: Node, at: Vector3) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "ChimneySmoke"
	particles.amount = 22
	particles.lifetime = 3.6
	particles.position = at
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.15, 1.0, 0.05)
	mat.spread = 12.0
	mat.initial_velocity_min = 0.35
	mat.initial_velocity_max = 0.7
	mat.gravity = Vector3(0.05, 0.15, 0.0)
	mat.scale_min = 0.18
	mat.scale_max = 0.48
	mat.color = Color(0.72, 0.68, 0.62, 0.35)
	particles.process_material = mat
	var draw := SphereMesh.new()
	draw.radius = 0.16
	draw.height = 0.32
	var draw_mat := StandardMaterial3D.new()
	draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw_mat.albedo_color = Color(0.75, 0.72, 0.66, 0.28)
	draw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.material = draw_mat
	particles.draw_pass_1 = draw
	parent.add_child(particles)


func _motes(parent: Node, at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var particles := GPUParticles3D.new()
	particles.name = "ShrineMotes"
	particles.amount = 28
	particles.lifetime = 4.5
	particles.position = at
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 2.4
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 30.0
	mat.initial_velocity_min = 0.08
	mat.initial_velocity_max = 0.22
	mat.gravity = Vector3(0.0, 0.04, 0.0)
	mat.scale_min = 0.04
	mat.scale_max = 0.08
	mat.color = Color(1.0, 0.86, 0.45, 0.7)
	particles.process_material = mat
	var draw := SphereMesh.new()
	draw.radius = 0.04
	draw.height = 0.08
	particles.draw_pass_1 = draw
	parent.add_child(particles)


func _sign(parent: Node, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 42
	label.modulate = Color(0.98, 0.9, 0.7)
	label.outline_modulate = Color(0.1, 0.07, 0.04)
	label.outline_size = 8
	label.position = Vector3(0.0, 4.4, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
