class_name Runeforge
extends Interactable
## Masons' yard altar. Press E to bind sword and cloak runes.

func _ready() -> void:
	super()
	add_to_group("runeforge")
	_build_prop()


func get_prompt() -> String:
	return "Use the Runeforge"


func _on_interact(_by: Node) -> void:
	Satchel.discover_forge()
	EnchantUi.open_panel()


func _build_prop() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.7
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)

	var stone := load("res://assets/materials/stone_dark.tres") as Material
	var wood := load("res://assets/materials/wood_pbr.tres") as Material
	var limestone := load("res://assets/materials/limestone.tres") as Material
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.78
	cyl.bottom_radius = 0.95
	cyl.height = 0.55
	base.mesh = cyl
	base.position = Vector3(0.0, 0.28, 0.0)
	base.material_override = limestone
	add_child(base)
	var plinth := MeshInstance3D.new()
	var slab := CylinderMesh.new()
	slab.top_radius = 1.12
	slab.bottom_radius = 1.22
	slab.height = 0.16
	plinth.mesh = slab
	plinth.position = Vector3(0.0, 0.08, 0.0)
	plinth.material_override = stone
	add_child(plinth)
	var hearth := MeshInstance3D.new()
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.42
	bowl.bottom_radius = 0.5
	bowl.height = 0.28
	hearth.mesh = bowl
	hearth.position = Vector3(0.0, 0.62, 0.0)
	hearth.material_override = stone
	add_child(hearth)
	for x in [-0.55, 0.55]:
		var post := MeshInstance3D.new()
		var beam := BoxMesh.new()
		beam.size = Vector3(0.12, 1.15, 0.12)
		post.mesh = beam
		post.position = Vector3(x, 0.85, 0.0)
		post.material_override = wood
		add_child(post)
	var lintel := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(1.3, 0.12, 0.16)
	lintel.mesh = bar
	lintel.position = Vector3(0.0, 1.42, 0.0)
	lintel.material_override = wood
	add_child(lintel)

	var crystal := MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.16
	gem.height = 0.38
	crystal.mesh = gem
	crystal.position = Vector3(0.0, 0.92, 0.0)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.95, 0.78, 0.32)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.72, 0.28)
	glow.emission_energy_multiplier = 3.2
	crystal.material_override = glow
	add_child(crystal)
	var ember := MeshInstance3D.new()
	var coal := SphereMesh.new()
	coal.radius = 0.22
	coal.height = 0.16
	ember.mesh = coal
	ember.position = Vector3(0.0, 0.74, 0.0)
	var heat := StandardMaterial3D.new()
	heat.albedo_color = Color(1.0, 0.38, 0.08)
	heat.emission_enabled = true
	heat.emission = Color(1.0, 0.32, 0.05)
	heat.emission_energy_multiplier = 2.8
	ember.material_override = heat
	add_child(ember)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.35)
	light.light_energy = 1.8
	light.omni_range = 4.0
	light.shadow_enabled = false
	light.position = Vector3(0.0, 1.1, 0.0)
	add_child(light)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	var col := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = 0.8
	cyl_shape.height = 0.8
	col.shape = cyl_shape
	col.position = Vector3(0.0, 0.4, 0.0)
	body.add_child(col)
	add_child(body)
