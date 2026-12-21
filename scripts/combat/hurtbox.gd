class_name Hurtbox
extends Area3D
## The volume that can receive a hit. It does not scan for attackers;
## a [Hitbox] or a projectile finds it and calls [method receive_hit].
## Wire [member stats] in the inspector to the fighter's Stats node.
##
## Knockback is handed to the body when it implements [method apply_hit_reaction],
## so the player and the homunculus can each decide how a shove feels.

signal hit_received(amount: float, source: Node)

@export var stats: StatsComponent
@export var enabled: bool = true
@export var knockback_strength: float = 4.5
@export var show_damage_numbers: bool = true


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
	var body := get_body()
	if body != null and body.has_method("filter_incoming_hit"):
		amount = body.call("filter_incoming_hit", amount, source, global_position)
	if amount <= 0.0:
		return
	stats.take_damage(amount)
	hit_received.emit(amount, source)
	_apply_knockback(source)
	_show_number(amount)
	if amount >= 18.0:
		CombatJuice.hitstop(0.045)
		CombatJuice.shake(0.2)


func _apply_knockback(source: Node) -> void:
	if knockback_strength <= 0.0:
		return
	var body := get_body()
	if body == null or not body.has_method("apply_hit_reaction"):
		return
	var origin := body.global_position
	if source is Node3D:
		origin = (source as Node3D).global_position
	var away := body.global_position - origin
	away.y = 0.0
	if away.length_squared() < 0.0001:
		away = -body.global_transform.basis.z
		away.y = 0.0
	if away.length_squared() < 0.0001:
		away = Vector3.FORWARD
	body.call("apply_hit_reaction", away.normalized() * knockback_strength)


func _show_number(amount: float) -> void:
	if not show_damage_numbers or amount <= 0.0:
		return
	var host := get_tree().current_scene
	if host == null:
		host = get_tree().root
	DamageNumber.spawn(global_position + Vector3(0.0, 1.35, 0.0), amount, host)
