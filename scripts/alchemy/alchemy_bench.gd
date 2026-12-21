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

	var table := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 0.12, 0.8)
	table.mesh = box
	table.position = Vector3(0.0, 0.82, 0.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.28, 0.16)
	wood.roughness = 0.78
	table.material_override = wood
	add_child(table)

	for x in [-0.65, 0.65]:
		var leg := MeshInstance3D.new()
		var post := BoxMesh.new()
		post.size = Vector3(0.1, 0.82, 0.1)
		leg.mesh = post
		leg.position = Vector3(x, 0.41, 0.28)
		leg.material_override = wood
		add_child(leg)
		var leg2 := leg.duplicate() as MeshInstance3D
		leg2.position.z = -0.28
		add_child(leg2)

	var flask := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.1
	bulb.height = 0.22
	flask.mesh = bulb
	flask.position = Vector3(0.2, 1.0, 0.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.45, 0.85, 0.7, 0.85)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.8, 0.55)
	glass.emission_energy_multiplier = 1.6
	flask.material_override = glass
	add_child(flask)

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
