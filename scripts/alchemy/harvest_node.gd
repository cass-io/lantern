class_name HarvestNode
extends Area3D
## A glowing harvestable cluster. Walk over it to gather, then it dims
## and returns after a short rest.

@export var reagent_id: StringName = &"canal_moss"
@export var respawn_time: float = 18.0

var _ready_harvest := true
var _mesh: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("harvest_node")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = PhysicsLayers.PLAYER
	body_entered.connect(_on_body)
	_build()


func _on_body(body: Node) -> void:
	if not _ready_harvest:
		return
	if body == null or not body.is_in_group("player"):
		return
	_ready_harvest = false
	Satchel.add_reagent(reagent_id, 1)
	_set_lit(false)
	await get_tree().create_timer(respawn_time).timeout
	if is_inside_tree():
		_ready_harvest = true
		_set_lit(true)


func _set_lit(lit: bool) -> void:
	if _mesh != null:
		_mesh.visible = lit
	if _light != null:
		_light.visible = lit


func _build() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	shape.shape = sphere
	add_child(shape)
	_mesh = MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.2
	gem.height = 0.42
	_mesh.mesh = gem
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint := Color(0.7, 0.8, 0.4)
	if Satchel.REAGENTS.has(reagent_id):
		tint = Satchel.REAGENTS[reagent_id]["tint"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 2.4
	_mesh.material_override = mat
	_mesh.position = Vector3(0.0, 0.35, 0.0)
	add_child(_mesh)
	_light = OmniLight3D.new()
	_light.light_color = tint
	_light.light_energy = 1.2
	_light.omni_range = 2.6
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 0.4, 0.0)
	add_child(_light)
