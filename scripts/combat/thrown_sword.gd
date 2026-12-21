class_name ThrownSword
extends Area3D
## The blade, once it has left the hand.
##
## It flies along the aim, sticks in the first wall or enemy, and can be
## called back along a straight path that cuts anything it passes through.
## The mesh is generated here so the art pass can swap the held weapon
## without this projectile caring.

signal caught
signal impacted

var damage := 16.0
var recall_damage := 12.0
var recall_pull := 0.0
var refund_mana := 0.0
var speed := 20.0
var recall_speed := 24.0
var max_range := 16.0

var _direction := Vector3.FORWARD
var _attacker: Node
var _traveled := 0.0
var _stuck := false
var _returning := false
var _spent_hit := false
var _lodged_in: Node
var _recall_hits: Dictionary = {}


func _ready() -> void:
	add_to_group("thrown_sword")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = PhysicsLayers.ENEMY_HURT
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.2, 0.2, 0.9)
	shape.shape = box
	add_child(shape)
	_build_blade()


func launch(origin: Vector3, direction: Vector3, blade_damage: float, blade_speed: float, blade_range: float, attacker: Node, tint: Color) -> void:
	global_position = origin
	_direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector3.FORWARD
	damage = blade_damage
	speed = blade_speed
	max_range = blade_range
	_attacker = attacker
	_tint(tint)
	_face(_direction)


func recall_to_hand() -> void:
	if _returning:
		return
	# Yanking the blade out of a body is itself a cut, even when the
	# flight home starts on the near side and would otherwise miss them.
	_hurt_lodged()
	_stuck = false
	_returning = true
	_recall_hits.clear()
	var parent_node := get_parent()
	if parent_node != null:
		var scene := get_tree().current_scene
		if scene != null and parent_node != scene:
			reparent(scene, true)


func _physics_process(delta: float) -> void:
	if _stuck:
		return
	var target := _hand_position()
	if _returning:
		var to_hand := target - global_position
		if to_hand.length() < 0.85:
			_catch()
			return
		_direction = to_hand.normalized()
		_move(_direction * recall_speed * delta, true)
		return
	if _traveled >= max_range:
		_stick(global_position, null)
		return
	_move(_direction * speed * delta, false)


func _move(step: Vector3, hurting_on_the_way: bool) -> void:
	var to := global_position + step
	var mask := PhysicsLayers.WORLD | PhysicsLayers.ENEMY_HURT
	var query := PhysicsRayQueryParameters3D.create(global_position, to, mask)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if is_instance_valid(_attacker) and _attacker is CollisionObject3D:
		query.exclude = [_attacker]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_on_ray_hit(hit.collider, hurting_on_the_way)
		if _stuck or not is_inside_tree():
			return
		if _returning:
			global_position = to
	else:
		global_position = to
	if not _returning:
		_traveled += step.length()
	_face(_direction)
	if hurting_on_the_way:
		for area in get_overlapping_areas():
			_damage_recall(area)


func _on_ray_hit(collider: Object, hurting_on_the_way: bool) -> void:
	if hurting_on_the_way:
		_damage_recall(collider)
		return
	if _spent_hit:
		return
	if collider is Hurtbox:
		var hurt := collider as Hurtbox
		if hurt.get_body() == _attacker:
			return
		_spent_hit = true
		hurt.receive_hit(damage, _attacker)
		_stick(global_position, hurt.get_body())
		return
	if collider is CollisionObject3D:
		_stick(global_position, null)


func _damage_recall(collider: Object) -> void:
	if not collider is Hurtbox:
		return
	var hurt := collider as Hurtbox
	if hurt.get_body() == _attacker or _recall_hits.has(hurt):
		return
	_recall_hits[hurt] = true
	hurt.receive_hit(recall_damage, _attacker)
	CombatJuice.spark(global_position)
	if recall_pull > 0.0:
		var body := hurt.get_body()
		if body is CharacterBody3D and _attacker is Node3D:
			var toward := (_attacker as Node3D).global_position - (body as Node3D).global_position
			toward.y = 0.0
			if toward.length_squared() > 0.0001:
				(body as CharacterBody3D).velocity += toward.normalized() * recall_pull
	if refund_mana > 0.0 and _attacker != null:
		var stats := _attacker.get_node_or_null("Stats") as StatsComponent
		if stats != null:
			stats.restore_mana(refund_mana)


func _hurt_lodged() -> void:
	if _lodged_in == null or not is_instance_valid(_lodged_in):
		return
	var hurt := _lodged_in.get_node_or_null("Hurtbox") as Hurtbox
	if hurt != null:
		_damage_recall(hurt)
	_lodged_in = null


func _stick(at: Vector3, body: Node) -> void:
	_stuck = true
	_lodged_in = body
	global_position = at
	if body is Node3D and is_inside_tree():
		reparent(body, true)
	impacted.emit()


func _catch() -> void:
	caught.emit()
	queue_free()


func _hand_position() -> Vector3:
	if _attacker != null and is_instance_valid(_attacker):
		var muzzle := _attacker.get_node_or_null("Visual/Muzzle") as Node3D
		if muzzle != null:
			return muzzle.global_position
		return (_attacker as Node3D).global_position + Vector3(0.0, 1.2, 0.0)
	return global_position


func _face(direction: Vector3) -> void:
	if direction.length_squared() < 0.0001:
		return
	var up := Vector3.UP
	if absf(direction.normalized().dot(Vector3.UP)) > 0.98:
		up = Vector3.FORWARD
	look_at(global_position + direction, up)


func _build_blade() -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.16, 0.16, 1.15)
	mesh.mesh = box
	mesh.position = Vector3(0.0, 0.0, -0.2)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.name = "Blade"


func _tint(tint: Color) -> void:
	var mesh := get_node_or_null("Blade") as MeshInstance3D
	if mesh == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 2.4
	material.metallic = 0.45
	material.roughness = 0.2
	mesh.material_override = material
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = tint
	glow.light_energy = 1.6
	glow.omni_range = 3.2
	glow.shadow_enabled = false
	add_child(glow)
