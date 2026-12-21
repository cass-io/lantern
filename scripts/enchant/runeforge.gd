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

	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = 0.85
	cyl.height = 0.7
	base.mesh = cyl
	base.position = Vector3(0.0, 0.35, 0.0)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.38, 0.34, 0.3)
	stone.roughness = 0.7
	base.material_override = stone
	add_child(base)

	var crystal := MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.18
	gem.height = 0.42
	crystal.mesh = gem
	crystal.position = Vector3(0.0, 0.92, 0.0)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.95, 0.78, 0.32)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.72, 0.28)
	glow.emission_energy_multiplier = 2.6
	crystal.material_override = glow
	add_child(crystal)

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
