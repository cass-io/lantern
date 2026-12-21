class_name WoodlandLandmarks
extends Node3D
## Amberpine Lodge, the old sawmill, the Heartwood Shrine, and the ridge.
##
## Built from boxes and simple meshes so the woodland stays in the same
## stylized language as the piazza. Collision is the same BoxProp the
## district already walks on.

const BOX := preload("res://scenes/props/box_prop.tscn")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const BARK := preload("res://assets/materials/redwood_bark.tres")
const STONE := preload("res://assets/materials/stone_dark.tres")
const ROCK := preload("res://assets/materials/ridge_rock.tres")
const MOSS := preload("res://assets/materials/forest_moss.tres")
const PLASTER := preload("res://assets/materials/plaster_pbr.tres")
const BANNER_G := preload("res://assets/models/kenney/fantasy-town/banner-green.glb")
const BANNER_R := preload("res://assets/models/kenney/fantasy-town/banner-red.glb")
const MILL := preload("res://assets/models/kenney/fantasy-town/watermill.glb")
const PLANKS := preload("res://assets/models/kenney/fantasy-town/planks.glb")
const CART := preload("res://assets/models/kenney/fantasy-town/cart.glb")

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
	_box_on(lodge, "LodgeFloor", Vector3(0.0, 0.0, 0.0), Vector3(9.4, 0.22, 7.2), WOOD)
	_box_on(lodge, "LodgeWallN", Vector3(0.0, 0.22, -3.4), Vector3(9.4, 3.1, 0.28), WOOD)
	_box_on(lodge, "LodgeWallS", Vector3(-2.4, 0.22, 3.4), Vector3(4.4, 3.1, 0.28), WOOD)
	_box_on(lodge, "LodgeWallS2", Vector3(3.2, 0.22, 3.4), Vector3(2.8, 3.1, 0.28), WOOD)
	_box_on(lodge, "LodgeWallW", Vector3(-4.55, 0.22, 0.0), Vector3(0.28, 3.1, 7.0), WOOD)
	_box_on(lodge, "LodgeWallE", Vector3(4.55, 0.22, 0.0), Vector3(0.28, 3.1, 7.0), WOOD)
	var roof_l := _box_on(lodge, "LodgeRoofL", Vector3(-2.3, 3.15, 0.0), Vector3(5.6, 0.22, 8.2), BARK)
	roof_l.rotation_degrees.z = 22.0
	roof_l.origin_at_base = false
	var roof_r := _box_on(lodge, "LodgeRoofR", Vector3(2.3, 3.15, 0.0), Vector3(5.6, 0.22, 8.2), BARK)
	roof_r.rotation_degrees.z = -22.0
	roof_r.origin_at_base = false
	_box_on(lodge, "LodgePorch", Vector3(0.6, 0.0, 4.6), Vector3(4.2, 0.18, 2.2), WOOD)
	_box_on(lodge, "Chimney", Vector3(-3.2, 3.2, -2.2), Vector3(0.7, 1.8, 0.7), STONE)
	_box_on(lodge, "Workbench", Vector3(-2.6, 0.22, -1.6), Vector3(2.2, 0.85, 0.8), WOOD)
	_box_on(lodge, "BenchA", Vector3(2.4, 0.22, 1.4), Vector3(1.8, 0.42, 0.5), WOOD)
	_box_on(lodge, "BenchB", Vector3(2.4, 0.22, 2.3), Vector3(1.8, 0.42, 0.5), WOOD)
	_campfire(lodge, Vector3(2.2, 0.22, -1.8))
	lodge_light = _lantern(lodge, Vector3(-3.6, 2.4, 3.5), Color(1.0, 0.72, 0.32))
	_lantern(lodge, Vector3(3.6, 2.4, 3.5), Color(1.0, 0.72, 0.32))
	_lantern(lodge, Vector3(0.4, 2.6, 4.8), Color(1.0, 0.78, 0.4))
	_smoke(lodge, Vector3(-3.2, 5.1, -2.2))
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
	_box_on(mill, "MillPostA", Vector3(-3.4, 0.2, -2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_box_on(mill, "MillPostB", Vector3(3.4, 0.2, -2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_box_on(mill, "MillPostC", Vector3(-3.4, 0.2, 2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_box_on(mill, "MillPostD", Vector3(3.4, 0.2, 2.6), Vector3(0.28, 3.4, 0.28), BARK)
	_box_on(mill, "MillRoof", Vector3(0.0, 3.5, 0.0), Vector3(8.6, 0.22, 7.0), WOOD)
	_box_on(mill, "LogStackA", Vector3(-5.4, 0.0, 1.2), Vector3(1.4, 1.3, 3.6), BARK)
	_box_on(mill, "LogStackB", Vector3(-5.6, 1.3, 1.2), Vector3(1.2, 0.9, 3.2), BARK)
	_box_on(mill, "LogStackC", Vector3(5.2, 0.0, -1.4), Vector3(1.5, 1.1, 3.4), BARK)
	_box_on(mill, "SawDeck", Vector3(0.0, 0.2, 0.0), Vector3(2.4, 0.7, 1.6), STONE)
	_mesh_on(mill, MILL, Vector3(6.4, 0.0, 3.8), -90.0, Vector3(2.8, 2.8, 2.8))
	_mesh_on(mill, PLANKS, Vector3(1.8, 0.22, 2.4), 20.0, Vector3(2.4, 1.0, 2.0))
	_mesh_on(mill, CART, Vector3(-2.2, 0.2, 3.6), 30.0, Vector3(1.5, 1.5, 1.5))
	mill_light = _lantern(mill, Vector3(0.0, 3.2, 3.2), Color(1.0, 0.7, 0.3))
	_sign(mill, "Timber Crossing")


func _build_shrine() -> void:
	var at := _world.stand_at(-18.0, -128.0, 0.0)
	var shrine := _marker("HeartwoodShrine", at)
	_box_on(shrine, "ShrineDais", Vector3(0.0, 0.0, 0.0), Vector3(7.2, 0.35, 7.2), ROCK)
	for i in 6:
		var ang := float(i) / 6.0 * TAU
		var stone := _box_on(shrine, "StandingStone_%d" % i, Vector3(cos(ang) * 3.4, 0.35, sin(ang) * 3.4), Vector3(0.7, 2.6 + float(i % 3) * 0.35, 0.55), ROCK)
		stone.rotation_degrees.y = rad_to_deg(ang)
	_box_on(shrine, "HeartwoodCore", Vector3(0.0, 0.35, 0.0), Vector3(1.1, 2.2, 1.1), MOSS)
	shrine_light = OmniLight3D.new()
	shrine_light.name = "ShrineLight"
	shrine_light.light_color = Color(0.55, 0.85, 0.42)
	shrine_light.light_energy = 2.2
	shrine_light.omni_range = 9.0
	shrine_light.shadow_enabled = false
	shrine_light.position = Vector3(0.0, 2.4, 0.0)
	shrine.add_child(shrine_light)
	var rune := MeshInstance3D.new()
	rune.name = "ShrineRune"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.3
	torus.outer_radius = 1.55
	rune.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.9, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.85, 0.4)
	mat.emission_energy_multiplier = 2.4
	rune.material_override = mat
	rune.position = Vector3(0.0, 0.42, 0.0)
	shrine.add_child(rune)
	_sign(shrine, "Heartwood Shrine")


func _build_ridge() -> void:
	var at := _world.stand_at(42.0, -158.0, 0.0)
	var ridge := _marker("HighRidge", at)
	_box_on(ridge, "RidgeDeck", Vector3(0.0, 0.0, 0.0), Vector3(8.0, 0.28, 6.0), ROCK)
	_box_on(ridge, "RidgeRailN", Vector3(0.0, 0.28, -2.8), Vector3(8.0, 0.7, 0.18), STONE)
	_box_on(ridge, "RidgeCairn", Vector3(-2.6, 0.28, 1.4), Vector3(0.8, 1.3, 0.8), ROCK)
	_lantern(ridge, Vector3(2.8, 1.4, 1.6), Color(1.0, 0.8, 0.45))
	_sign(ridge, "High Ridge Overlook")
	# A short ramp so the climb onto the deck is hoppable.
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
				shrine_light.light_color = Color(0.55, 0.85, 0.42)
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


func _mesh_on(parent: Node, packed: PackedScene, at: Vector3, yaw: float, scale: Vector3) -> void:
	var node := packed.instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = scale
	parent.add_child(node)


func _lantern(parent: Node, at: Vector3, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 7.0
	light.shadow_enabled = false
	light.position = at
	parent.add_child(light)
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	bulb.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	bulb.material_override = mat
	bulb.position = at
	parent.add_child(bulb)
	return light


func _campfire(parent: Node, at: Vector3) -> void:
	_box_on(parent, "FireRing", at, Vector3(1.3, 0.18, 1.3), STONE)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.18)
	fire.light_energy = 2.4
	fire.omni_range = 6.5
	fire.position = at + Vector3(0.0, 0.6, 0.0)
	parent.add_child(fire)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.28
	cone.height = 0.7
	flame.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.5, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.45, 0.1)
	mat.emission_energy_multiplier = 3.2
	flame.material_override = mat
	flame.position = at + Vector3(0.0, 0.5, 0.0)
	parent.add_child(flame)


func _smoke(parent: Node, at: Vector3) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "ChimneySmoke"
	particles.amount = 18
	particles.lifetime = 3.4
	particles.position = at
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.15, 1.0, 0.05)
	mat.spread = 12.0
	mat.initial_velocity_min = 0.35
	mat.initial_velocity_max = 0.7
	mat.gravity = Vector3(0.05, 0.15, 0.0)
	mat.scale_min = 0.18
	mat.scale_max = 0.42
	mat.color = Color(0.72, 0.68, 0.62, 0.35)
	particles.process_material = mat
	var draw := SphereMesh.new()
	draw.radius = 0.16
	draw.height = 0.32
	particles.draw_pass_1 = draw
	parent.add_child(particles)


func _sign(parent: Node, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 42
	label.modulate = Color(0.98, 0.9, 0.7)
	label.outline_modulate = Color(0.1, 0.07, 0.04)
	label.outline_size = 8
	label.position = Vector3(0.0, 3.8, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
