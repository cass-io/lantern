class_name FlameImbuement
extends Imbuement
## The slash throws a crescent of fire. The swing itself still connects;
## the arc is the part that spends mana.

@export var arc_damage: float = 14.0
@export var arc_speed: float = 13.0
@export var arc_range: float = 10.0
@export var burn_damage_per_second: float = 5.0
@export var burn_duration: float = 2.4


func on_primary(user: Node) -> void:
	var kit := user.get_node_or_null("Imbuements") as ImbuementController
	var stats := user.get_node_or_null("Stats") as StatsComponent
	if stats == null or not stats.spend_mana(primary_mana_cost):
		if kit != null:
			kit.announce("Not enough mana")
		return
	var direction: Vector3 = user.call("direction_from_muzzle", arc_range)
	var origin: Vector3 = user.call("muzzle_position")
	var arc := FireArc.new()
	var host := user.get_tree().current_scene
	if host == null:
		host = user.get_tree().root
	host.add_child(arc)
	var damage := arc_damage
	var dps := burn_damage_per_second
	if Satchel.buff_left(&"ember_oil") > 0.0:
		damage *= 1.25
		dps *= 1.3
	if Satchel.has_rune(&"cinderwake"):
		arc.leave_embers = true
		dps *= 1.15
	arc.launch(origin, direction, damage, arc_speed, arc_range, user, dps, burn_duration, tint)
	CombatJuice.ember(origin)
	Sfx.play(&"bolt")
