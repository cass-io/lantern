class_name MeleeAttack
extends Node
## Timing for one melee swing. The blade pivot is cosmetic.
## Damage comes from the [Hitbox], which is only monitoring during [member active_time].
##
## Place this node directly under the fighter and point [member attacker] at that body.

signal attack_started
signal attack_finished

@export var attacker: Node3D
@export var hitbox: Hitbox
@export var weapon_pivot: Node3D
@export var damage: float = 25.0
@export var cooldown: float = 0.45
@export var windup: float = 0.08
@export var active_time: float = 0.15
@export var recover: float = 0.16
@export var rest_angle_degrees: float = -25.0
@export var swing_angle_degrees: float = 80.0

var _busy := false
var _cooldown_left := 0.0
var _tween: Tween


func _ready() -> void:
	_aim(rest_angle_degrees, 0.0)


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)


func can_attack() -> bool:
	return not _busy and _cooldown_left <= 0.0 and hitbox != null


func is_attacking() -> bool:
	return _busy


func try_attack() -> bool:
	if not can_attack():
		return false
	# Set busy before the first await so a second press on this frame is ignored.
	_busy = true
	_play()
	return true


func _play() -> void:
	attack_started.emit()
	hitbox.damage = damage
	_aim(swing_angle_degrees, maxf(windup, 0.01))
	if not await _wait(windup):
		return
	hitbox.activate(attacker)
	if not await _wait(active_time):
		return
	hitbox.deactivate()
	_aim(rest_angle_degrees, maxf(recover, 0.01))
	if not await _wait(recover):
		return
	_busy = false
	_cooldown_left = cooldown
	attack_finished.emit()


func _wait(seconds: float) -> bool:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	return is_inside_tree()


func _aim(angle_degrees: float, duration: float) -> void:
	if weapon_pivot == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if duration <= 0.0:
		weapon_pivot.rotation.y = deg_to_rad(angle_degrees)
		return
	_tween = create_tween()
	_tween.tween_property(weapon_pivot, "rotation:y", deg_to_rad(angle_degrees), duration)
