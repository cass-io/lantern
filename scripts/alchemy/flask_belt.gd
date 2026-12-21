class_name FlaskBelt
extends Node
## Uses the active flask on the player. F drinks or throws; Tab / 4 cycles.

var _player: Node3D


func _ready() -> void:
	_player = get_parent() as Node3D


func try_use() -> bool:
	if _player == null:
		return false
	var flask := Satchel.consume_active()
	if flask.is_empty():
		return false
	_apply(StringName(flask.get("id", "")))
	Sfx.play(&"flask")
	Satchel.toast.emit("Used %s" % flask.get("name", "flask"))
	return true


func _apply(id: StringName) -> void:
	var stats := _player.get_node_or_null("Stats") as StatsComponent
	var potency := 1.25 if FactionManager.has_perk(&"veil_guild") else 1.0
	match String(id):
		"sunleaf_tonic":
			if stats != null:
				stats.heal(28.0 * potency)
			Satchel.set_buff(&"regen", 4.0, potency)
		"quicksilver_draught":
			Satchel.set_buff(&"quicksilver", 5.0, potency)
		"ember_oil":
			Satchel.set_buff(&"ember_oil", 8.0, potency)
		"aether_surge":
			if stats != null:
				stats.restore_mana(28.0 * potency)
			Satchel.set_buff(&"aether", 5.0, potency)
		"refractive_draught":
			Satchel.set_buff(&"refractive", 7.0, potency)
		"volatile_vial":
			_blast(18.0 * potency)
		"heartwood_draught":
			if stats != null:
				stats.heal(34.0 * potency)
			Satchel.set_buff(&"regen", 6.0, potency)
		"grove_balm":
			if stats != null:
				stats.heal(22.0 * potency)
			Satchel.set_buff(&"barkskin", 6.0, potency)
		"ember_resin", "kindling_oil":
			Satchel.set_buff(&"ember_oil", 8.0, potency)
		"amber_ward":
			Satchel.set_buff(&"refractive", 7.0, potency)
			Satchel.set_buff(&"barkskin", 5.0, potency)
		"sap_surge":
			if stats != null:
				stats.restore_mana(30.0 * potency)
			Satchel.set_buff(&"aether", 5.0, potency)
		"pinewind_draught":
			Satchel.set_buff(&"quicksilver", 5.5, potency)
		"sunpine_tonic":
			if stats != null:
				stats.heal(26.0 * potency)
			Satchel.set_buff(&"regen", 4.0, potency)
		"needle_draught":
			_blast(16.0 * potency)
		_:
			pass
	CombatJuice.burst(_player.global_position + Vector3(0.0, 1.0, 0.0), Color(0.7, 0.9, 0.6), 8, 2.2)


func _blast(damage: float) -> void:
	var origin := _player.global_position
	for node in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(node) or not node is Node3D:
			continue
		var enemy := node as Node3D
		if enemy.global_position.distance_to(origin) > 4.2:
			continue
		var hurt := enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hurt != null:
			hurt.receive_hit(damage, _player)
	CombatJuice.burst(origin + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.45, 0.15), 16, 4.5)
	CombatJuice.shake(0.35)
	CombatJuice.hitstop(0.06)
