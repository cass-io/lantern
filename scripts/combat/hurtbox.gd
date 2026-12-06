class_name Hurtbox
extends Area3D
## The volume that can receive a hit. It does not scan for attackers;
## a [Hitbox] or a projectile finds it and calls [method receive_hit].
## Wire [member stats] in the inspector to the fighter's Stats node.

signal hit_received(amount: float, source: Node)

@export var stats: StatsComponent
@export var enabled: bool = true


func _ready() -> void:
	# A hurtbox is detected by other areas and raycasts. It doesn't need to
	# scan the world itself, so monitoring stays off.
	monitoring = false
	monitorable = true


func get_body() -> PhysicsBody3D:
	var current: Node = get_parent()
	while current != null:
		if current is PhysicsBody3D:
			return current as PhysicsBody3D
		current = current.get_parent()
	return null


func receive_hit(amount: float, source: Node) -> void:
	if not enabled or stats == null or stats.is_dead():
		return
	stats.take_damage(amount)
	hit_received.emit(amount, source)
