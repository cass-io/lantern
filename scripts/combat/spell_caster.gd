class_name SpellCaster
extends Node
## Spawns whatever projectile the current [Spell] points at and pays its mana cost.
## The caster does not know about bolts specifically, so a new spell is mostly a new resource.

signal cast_succeeded(spell: Spell)
signal cast_failed(reason: String)

@export var stats: StatsComponent
@export var muzzle: Node3D
@export var spell: Spell

var _cooldown_left := 0.0


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)


func can_cast() -> bool:
	return spell != null and spell.projectile_scene != null and _cooldown_left <= 0.0 and stats != null and stats.current_mana >= spell.mana_cost


func try_cast(direction: Vector3) -> bool:
	if spell == null or spell.projectile_scene == null or muzzle == null:
		return false
	if _cooldown_left > 0.0:
		return false
	if stats == null or not stats.spend_mana(spell.mana_cost):
		cast_failed.emit("Not enough mana")
		return false
	_cooldown_left = spell.cooldown
	var projectile := spell.projectile_scene.instantiate() as Projectile
	if projectile == null:
		return false
	_host().add_child(projectile)
	var aim := Vector3(direction.x, 0.0, direction.z)
	if aim.length_squared() < 0.0001:
		aim = -muzzle.global_transform.basis.z
	projectile.launch(muzzle.global_position, aim, spell.damage, spell.speed, stats.get_parent())
	cast_succeeded.emit(spell)
	return true


func _host() -> Node:
	var scene := get_tree().current_scene
	if scene != null:
		return scene
	return get_tree().root
