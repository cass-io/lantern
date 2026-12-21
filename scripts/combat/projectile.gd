class_name Projectile
extends Area3D
## A straight-flying hurt volume. Spells share this scene; the [Spell]
## resource fills in damage, speed, and range when it is launched.
##
## Movement is a short ray each physics frame, so a fast bolt still hits
## a thin hurtbox or stops on a wall instead of tunneling through it.
## It also checks areas it already overlaps, so a bolt that spawns inside
## a hurtbox (a point-blank cast) still connects.

@export var lifetime: float = 2.5

var _damage := 0.0
var _speed := 0.0
var _max_range := 20.0
var _direction := Vector3.FORWARD
var _attacker: Node
var _age := 0.0
var _traveled := 0.0
var _spent := false
var _hit_mask := 0


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func launch(origin: Vector3, direction: Vector3, damage: float, speed: float, max_range: float, attacker: Node, hit_mask: int = -1) -> void:
	global_position = origin
	_direction = direction
	if _direction.length_squared() < 0.0001:
		_direction = Vector3.FORWARD
	_direction = _direction.normalized()
	_damage = damage
	_speed = speed
	_max_range = max_range if max_range > 0.0 else 20.0
	_attacker = attacker
	_hit_mask = hit_mask if hit_mask >= 0 else (PhysicsLayers.WORLD | PhysicsLayers.ENEMY_HURT)
	collision_mask = _hit_mask
	_face(_direction)


func tint(color: Color) -> void:
	var mesh := get_node_or_null("Mesh") as MeshInstance3D
	if mesh != null:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 3.2
		material.roughness = 0.14
		mesh.material_override = material
	var light := get_node_or_null("Light") as OmniLight3D
	if light != null:
		light.light_color = color


func _physics_process(delta: float) -> void:
	if _spent:
		return
	for area in get_overlapping_areas():
		_impact(area)
		if _spent:
			return

	var remaining := _max_range - _traveled
	if remaining <= 0.0:
		queue_free()
		return
	var step := _direction * minf(_speed * delta, remaining)
	var to := global_position + step
	var query := PhysicsRayQueryParameters3D.create(global_position, to, _hit_mask)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if is_instance_valid(_attacker) and _attacker is CollisionObject3D:
		query.exclude = [_attacker]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_impact(hit.collider)
		return
	global_position = to
	_traveled += step.length()
	_age += delta
	if _traveled >= _max_range or _age >= lifetime:
		queue_free()


func _on_area_entered(area: Area3D) -> void:
	_impact(area)


func _impact(collider: Object) -> void:
	if _spent:
		return
	var shield := collider as ShieldDome
	if shield == null and collider is Node:
		shield = (collider as Node).get_parent() as ShieldDome
	if shield != null:
		if shield.owner_body == _attacker:
			return
		_spent = true
		shield.ripple_at(global_position)
		CombatJuice.hex_ripple(global_position, Color(0.75, 0.88, 1.0))
		CombatJuice.hitstop(0.05)
		CombatJuice.shake(0.18)
		Sfx.play(&"parry")
		if Satchel.has_rune(&"refractive_ward") and _attacker != null and shield.owner_body != null:
			_reflect_at_caster(shield)
			return
		_spark(global_position)
		queue_free()
		return
	if collider is Hurtbox:
		var hurt := collider as Hurtbox
		if hurt.get_body() == _attacker:
			return
		_spent = true
		hurt.receive_hit(_damage, _attacker)
		_spark(global_position)
		CombatJuice.shake(0.14)
		Sfx.play(&"impact")
		queue_free()
		return
	# Anything else the ray found is the piazza: a wall, a column, the fountain.
	if collider is CollisionObject3D:
		_spent = true
		_spark(global_position)
		queue_free()


func _face(direction: Vector3) -> void:
	var up := Vector3.UP
	if absf(direction.dot(Vector3.UP)) > 0.98:
		up = Vector3.FORWARD
	look_at(global_position + direction, up)


func _reflect_at_caster(shield: ShieldDome) -> void:
	var caster := _attacker as Node3D
	if caster == null:
		queue_free()
		return
	var origin := global_position
	var aim := (caster.global_position + Vector3(0.0, 1.1, 0.0) - origin)
	if aim.length_squared() < 0.0001:
		aim = -_direction
	# Reuse this bolt: retarget it at the original caster.
	_spent = false
	_attacker = shield.owner_body
	_direction = aim.normalized()
	_hit_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMY_HURT
	collision_mask = _hit_mask
	_traveled = 0.0
	global_position = origin + _direction * 0.35
	_face(_direction)
	tint(Color(0.75, 0.9, 1.0))
	CombatJuice.spark(origin)


func _spark(at: Vector3) -> void:
	var host := get_tree().current_scene
	if host == null:
		return
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	mesh.mesh = sphere
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.75, 0.92, 1.0, 0.9)
	material.emission_enabled = true
	material.emission = Color(0.55, 0.85, 1.0)
	material.emission_energy_multiplier = 2.4
	mesh.material_override = material
	host.add_child(mesh)
	mesh.global_position = at
	var tween := mesh.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh, "scale", Vector3(2.4, 2.4, 2.4), 0.12)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.12)
	tween.chain().tween_callback(mesh.queue_free)
