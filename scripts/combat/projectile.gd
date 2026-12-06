class_name Projectile
extends Area3D
## A straight-flying hurt volume. Spells share this scene; the [Spell]
## resource fills in damage and speed when it is launched.
##
## Movement is a short ray each physics frame, so a fast bolt still hits
## a thin hurtbox or stops on a wall instead of tunneling through it.

@export var lifetime: float = 2.5

var _damage := 0.0
var _speed := 0.0
var _direction := Vector3.FORWARD
var _attacker: Node
var _age := 0.0
var _spent := false


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func launch(origin: Vector3, direction: Vector3, damage: float, speed: float, attacker: Node) -> void:
	global_position = origin
	_direction = Vector3(direction.x, 0.0, direction.z)
	if _direction.length_squared() < 0.0001:
		_direction = Vector3.FORWARD
	_direction = _direction.normalized()
	_damage = damage
	_speed = speed
	_attacker = attacker
	look_at(global_position + _direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _spent:
		return
	var step := _direction * _speed * delta
	var to := global_position + step
	var query := PhysicsRayQueryParameters3D.create(
		global_position,
		to,
		PhysicsLayers.WORLD | PhysicsLayers.ENEMY_HURT
	)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if _attacker is CollisionObject3D:
		query.exclude = [_attacker]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_impact(hit.collider)
		return
	global_position = to
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_area_entered(area: Area3D) -> void:
	_impact(area)


func _impact(collider: Object) -> void:
	if _spent:
		return
	if collider is Hurtbox:
		var hurt := collider as Hurtbox
		if hurt.get_body() == _attacker:
			return
		_spent = true
		hurt.receive_hit(_damage, _attacker)
		queue_free()
		return
	# Anything else the ray found is the piazza: a wall, a column, the fountain.
	if collider is CollisionObject3D:
		_spent = true
		queue_free()
