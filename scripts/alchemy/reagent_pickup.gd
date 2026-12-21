class_name ReagentPickup
extends Area3D
## Glowing reagent that auto-collects when the player walks over it.

@export var reagent_id: StringName = &"canal_moss"
@export var amount: int = 1

var _taken := false


func _ready() -> void:
	add_to_group("reagent_pickup")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = PhysicsLayers.PLAYER
	body_entered.connect(_on_body)
	_build()


static func spawn(at: Vector3, id: StringName, host: Node) -> ReagentPickup:
	var drop := ReagentPickup.new()
	drop.reagent_id = id
	host.add_child(drop)
	drop.global_position = at + Vector3(0.0, 0.35, 0.0)
	return drop


func _physics_process(_delta: float) -> void:
	rotate_y(0.04)
	position.y += sin(Time.get_ticks_msec() * 0.006) * 0.002


func _on_body(body: Node) -> void:
	if _taken:
		return
	if body == null or not body.is_in_group("player"):
		return
	_taken = true
	Satchel.add_reagent(reagent_id, amount)
	queue_free()


func _build() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.7
	shape.shape = sphere
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.16
	gem.height = 0.32
	mesh.mesh = gem
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint := Color(0.8, 0.8, 0.5)
	if Satchel.REAGENTS.has(reagent_id):
		tint = Satchel.REAGENTS[reagent_id]["tint"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 2.8
	mesh.material_override = mat
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 1.4
	light.omni_range = 2.4
	light.shadow_enabled = false
	add_child(light)
