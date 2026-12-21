class_name RecallImbuement
extends Imbuement
## Throw the sword along the aim. Call it back through whatever is in the way.
## With the blade out, the swing is a short punch.

@export var throw_damage: float = 16.0
@export var throw_speed: float = 20.0
@export var throw_range: float = 16.0
@export var recall_damage: float = 12.0
@export var punch_scale: float = 0.28


func handles_secondary() -> bool:
	return true


func melee_damage_scale(user: Node) -> float:
	var kit := _kit(user)
	if kit != null and not kit.sword_in_hand:
		return punch_scale
	return 1.0


func on_secondary(user: Node) -> bool:
	var kit := _kit(user)
	if kit == null:
		return true
	if not kit.sword_in_hand:
		kit.recall_sword()
		return true
	var stats := user.get_node_or_null("Stats") as StatsComponent
	if stats == null or not stats.spend_mana(secondary_mana_cost):
		kit.announce("Not enough mana")
		return true
	var direction: Vector3 = user.call("direction_from_muzzle", throw_range)
	var origin: Vector3 = user.call("muzzle_position")
	var sword := ThrownSword.new()
	var host := user.get_tree().current_scene
	if host == null:
		host = user.get_tree().root
	host.add_child(sword)
	sword.launch(origin, direction, throw_damage, throw_speed, throw_range, user, tint)
	sword.recall_damage = recall_damage
	if Satchel.has_rune(&"returning_edge"):
		sword.recall_damage *= 1.45
		sword.recall_pull = 1.6
		sword.refund_mana = 5.0
	Sfx.play(&"swing")
	CombatJuice.spark(origin)
	sword.caught.connect(kit.notify_sword_caught)
	kit.note_thrown(sword)
	return true


func _kit(user: Node) -> ImbuementController:
	return user.get_node_or_null("Imbuements") as ImbuementController
