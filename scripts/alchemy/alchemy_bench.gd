class_name AlchemyBench
extends Interactable
## Piazza workbench. Press E to open the alchemy panel.

func _ready() -> void:
	super()
	add_to_group("alchemy_bench")
	_build_prop()


func get_prompt() -> String:
	return "Use the Alchemist's Bench"


func _on_interact(_by: Node) -> void:
	Satchel.discover_bench()
	AlchemyUi.open_panel()


func _build_prop() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.6
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)

	var wood := load("res://assets/materials/wood_pbr.tres") as Material
	var bench := (load("res://assets/models/kenney/survival/workbench.glb") as PackedScene).instantiate() as Node3D
	bench.position = Vector3(0.0, 0.0, 0.0)
	bench.scale = Vector3(5.6, 5.4, 5.6)
	add_child(bench)
	_paint(bench, wood)

	_flask(Vector3(-0.35, 1.38, 0.08), Color(0.35, 0.85, 0.62))
	_flask(Vector3(0.05, 1.42, -0.1), Color(0.85, 0.45, 0.28))
	_flask(Vector3(0.38, 1.36, 0.12), Color(0.45, 0.55, 0.95))
	var alembic := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.16
	bulb.height = 0.3
	alembic.mesh = bulb
	alembic.position = Vector3(-0.05, 1.52, 0.18)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.55, 0.85, 0.9, 0.55)
	glass.emission_enabled = true
	glass.emission = Color(0.35, 0.75, 0.85)
	glass.emission_energy_multiplier = 1.4
	alembic.material_override = glass
	add_child(alembic)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.45, 0.85, 0.7)
	glow.light_energy = 1.1
	glow.omni_range = 3.2
	glow.position = Vector3(0.0, 1.15, 0.0)
	add_child(glow)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.6, 0.9, 0.85)
	col.shape = box_shape
	col.position = Vector3(0.0, 0.45, 0.0)
	body.add_child(col)
	add_child(body)


func _paint(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_paint(child, material)


func _flask(at: Vector3, tint: Color) -> void:
	var flask := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.08
	bulb.height = 0.18
	flask.mesh = bulb
	flask.position = at
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(tint.r, tint.g, tint.b, 0.88)
	glass.emission_enabled = true
	glass.emission = tint
	glass.emission_energy_multiplier = 1.8
	flask.material_override = glass
	add_child(flask)
