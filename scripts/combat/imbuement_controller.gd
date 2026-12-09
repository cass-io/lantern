class_name ImbuementController
extends Node
## Which imbuement is in the hand, and where the sword is if it has been thrown.
## The player asks this node before it swings, casts, or takes a hit.

signal changed(current: Imbuement)
signal failed(reason: String)

@export var guard_mitigation: float = 0.6
@export var parry_window: float = 0.16
@export var unarmed_damage_scale: float = 0.28

var imbuements: Array[Imbuement] = []
var index := 0
var sword_in_hand := true
var blocking := false

var _thrown: ThrownSword
var _shield: ShieldDome
var _parry_left := 0.0
var _base_paths: PackedStringArray = PackedStringArray([
	"res://assets/data/imbuements/recall.tres",
	"res://assets/data/imbuements/flame.tres",
	"res://assets/data/imbuements/abjuration.tres",
])


func _ready() -> void:
	if imbuements.is_empty():
		for path in _base_paths:
			var loaded := load(path) as Imbuement
			if loaded != null:
				imbuements.append(loaded)
	if not imbuements.is_empty():
		changed.emit(current())


func current() -> Imbuement:
	if imbuements.is_empty():
		return null
	return imbuements[index]


func select(slot: int) -> void:
	if imbuements.is_empty():
		return
	var next := clampi(slot, 0, imbuements.size() - 1)
	if next == index:
		return
	index = next
	changed.emit(current())


func select_id(id: StringName) -> bool:
	for i in imbuements.size():
		if imbuements[i] != null and imbuements[i].id == id:
			select(i)
			return true
	return false


func cycle(step: int) -> void:
	if imbuements.is_empty():
		return
	var count := imbuements.size()
	index = posmod(index + step, count)
	changed.emit(current())


func melee_scale(user: Node) -> float:
	if not sword_in_hand:
		return unarmed_damage_scale
	var imb := current()
	if imb == null:
		return 1.0
	return imb.melee_damage_scale(user)


func on_primary(user: Node) -> void:
	var imb := current()
	if imb != null:
		imb.on_primary(user)


func try_secondary(user: Node) -> bool:
	var imb := current()
	if imb == null or not imb.handles_secondary():
		return false
	return imb.on_secondary(user)


func recall_sword() -> void:
	if sword_in_hand or _thrown == null or not is_instance_valid(_thrown):
		sword_in_hand = _thrown == null or not is_instance_valid(_thrown)
		return
	_thrown.recall_to_hand()


func note_thrown(sword: ThrownSword) -> void:
	_thrown = sword
	sword_in_hand = false
	_set_weapon_visible(false)


func notify_sword_caught() -> void:
	_thrown = null
	sword_in_hand = true
	_set_weapon_visible(true)


func block_pressed(user: Node) -> void:
	blocking = true
	_parry_left = parry_window
	var imb := current()
	if imb != null:
		imb.on_block_pressed(user)


func block_held(user: Node, delta: float) -> void:
	blocking = true
	_parry_left = maxf(0.0, _parry_left - delta)
	var imb := current()
	if imb != null:
		imb.on_block_held(user, delta)


func block_released(user: Node) -> void:
	blocking = false
	_parry_left = 0.0
	var imb := current()
	if imb != null:
		imb.on_block_released(user)


func filter_hit(user: Node, amount: float, source: Node, at: Vector3) -> float:
	var imb := current()
	var passed := amount
	if imb != null:
		passed = imb.filter_incoming(user, amount, source, at)
	if passed <= 0.0:
		return 0.0
	if not blocking:
		return passed
	if _parry_left > 0.0:
		return 0.0
	return passed * (1.0 - clampf(guard_mitigation, 0.0, 1.0))


func raise_shield(user: Node, radius: float, tint: Color) -> void:
	if shield_is_up():
		return
	var dome := ShieldDome.new()
	var host := user.get_tree().current_scene
	if host == null:
		host = user.get_tree().root
	host.add_child(dome)
	dome.manifest(user as Node3D, radius, tint)
	_shield = dome


func shield_is_up() -> bool:
	return _shield != null and is_instance_valid(_shield) and _shield.is_up()


func ripple_shield(at: Vector3) -> void:
	if shield_is_up():
		_shield.ripple_at(at)


func shatter_shield() -> void:
	if _shield != null and is_instance_valid(_shield):
		_shield.shatter()
	_shield = null


func dismiss_shield() -> void:
	if _shield != null and is_instance_valid(_shield):
		_shield.dismiss()
	_shield = null


func announce(reason: String) -> void:
	failed.emit(reason)


func _set_weapon_visible(show_weapon: bool) -> void:
	var user := get_parent()
	if user == null:
		return
	var melee := user.get_node_or_null("Melee") as MeleeAttack
	if melee != null and melee.weapon_pivot != null:
		melee.weapon_pivot.visible = show_weapon
