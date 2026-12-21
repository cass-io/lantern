class_name AbjurationImbuement
extends Imbuement
## Holding block raises a hex shield. It drinks mana and shatters when the
## pool runs dry. Hits that reach the body are swallowed while the dome stands.

@export var shield_radius: float = 1.65


func on_block_pressed(user: Node) -> void:
	var kit := user.get_node_or_null("Imbuements") as ImbuementController
	if kit == null:
		return
	var stats := user.get_node_or_null("Stats") as StatsComponent
	if stats == null or stats.current_mana <= 0.5:
		kit.announce("Not enough mana")
		return
	var radius := shield_radius
	if Satchel.buff_left(&"refractive") > 0.0:
		radius *= 1.18
	kit.raise_shield(user, radius, tint)


func on_block_held(user: Node, delta: float) -> void:
	var kit := user.get_node_or_null("Imbuements") as ImbuementController
	if kit == null or not kit.shield_is_up():
		return
	var stats := user.get_node_or_null("Stats") as StatsComponent
	if stats == null:
		return
	if not stats.drain_mana(block_mana_per_second * delta):
		kit.shatter_shield()


func on_block_released(user: Node) -> void:
	var kit := user.get_node_or_null("Imbuements") as ImbuementController
	if kit != null:
		kit.dismiss_shield()


func filter_incoming(user: Node, amount: float, _source: Node, at: Vector3) -> float:
	var kit := user.get_node_or_null("Imbuements") as ImbuementController
	if kit != null and kit.shield_is_up():
		kit.ripple_shield(at)
		return 0.0
	return amount
