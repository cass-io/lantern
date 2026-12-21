extends Node3D
## The sandbox piazza and the district around it.
##
## A fresh load clears reputation, quests, and the satchel so a new run
## starts clean. Death does not reload this scene: the player respawns at
## the fountain and encounters reset, while gigs, standings, reagents,
## flasks, and runes stay.

const HOMUNCULUS := preload("res://scenes/enemy/homunculus.tscn")
const ALCHEMIST := preload("res://scenes/enemy/alchemist.tscn")
const ENFORCER := preload("res://scenes/enemy/enforcer.tscn")
const SKIRMISHER := preload("res://scenes/enemy/skirmisher.tscn")

var _spawns: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("piazza_level")
	FactionManager.reset_reputation()
	QuestManager.reset()
	Satchel.reset()
	_record_spawns()
	_place_stations()
	_place_harvest()


func reset_encounters() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy):
			enemy.queue_free()
	await get_tree().process_frame
	for spawn in _spawns:
		_spawn_enemy(spawn)


func _record_spawns() -> void:
	_spawns.clear()
	var homunculus := get_node_or_null("Homunculus") as Node3D
	if homunculus != null:
		_spawns.append({"scene": HOMUNCULUS, "parent": self, "name": "Homunculus", "xform": homunculus.transform})
	var encounters := get_node_or_null("Encounters")
	if encounters == null:
		return
	var mapping := {
		"KilnWarden": ENFORCER,
		"YardAlchemist": ALCHEMIST,
		"CanalAlchemist": ALCHEMIST,
		"SkirmisherA": SKIRMISHER,
		"SkirmisherB": SKIRMISHER,
	}
	for child_name in mapping.keys():
		var node := encounters.get_node_or_null(child_name) as Node3D
		if node == null:
			continue
		var record := {
			"scene": mapping[child_name],
			"parent": encounters,
			"name": child_name,
			"xform": node.transform,
		}
		if "strafe_sign" in node:
			record["strafe_sign"] = node.get("strafe_sign")
		_spawns.append(record)


func _spawn_enemy(spawn: Dictionary) -> void:
	var packed: PackedScene = spawn["scene"]
	var enemy := packed.instantiate() as Node3D
	enemy.name = String(spawn["name"])
	var parent: Node = spawn["parent"]
	parent.add_child(enemy)
	enemy.transform = spawn["xform"]
	if spawn.has("strafe_sign"):
		enemy.set("strafe_sign", spawn["strafe_sign"])


func _place_stations() -> void:
	var bench := AlchemyBench.new()
	bench.name = "AlchemyBench"
	bench.collision_layer = PhysicsLayers.INTERACTABLE
	bench.collision_mask = 0
	bench.position = Vector3(7.4, 0.0, 3.4)
	add_child(bench)

	var forge := Runeforge.new()
	forge.name = "Runeforge"
	forge.collision_layer = PhysicsLayers.INTERACTABLE
	forge.collision_mask = 0
	forge.position = Vector3(-38.5, 0.0, 8.6)
	add_child(forge)

	_station("KilnNotice", KilnTithe.Station.KILN, Vector3(-44.5, 0.0, 1.2))
	_station("CanalLock", KilnTithe.Station.CANAL, Vector3(42.5, 0.0, 8.8))
	_station("BackStash", KilnTithe.Station.STASH, Vector3(-10.5, 0.0, 38.5))


func _station(node_name: String, station: KilnTithe.Station, at: Vector3) -> void:
	var node := KilnTithe.new()
	node.name = node_name
	node.station = station
	node.collision_layer = PhysicsLayers.INTERACTABLE
	node.collision_mask = 0
	node.position = at
	add_child(node)


func _place_harvest() -> void:
	_harvest("MossCanal", &"canal_moss", Vector3(36.5, 0.0, -8.5))
	_harvest("MossCanalB", &"canal_moss", Vector3(41.0, 0.0, 12.0))
	_harvest("AshYard", &"kiln_ash", Vector3(-47.5, 0.0, -6.0))
	_harvest("AshYardB", &"kiln_ash", Vector3(-36.0, 0.0, 10.5))
	_harvest("ShardPiazza", &"conduit_shard", Vector3(-4.8, 0.0, 1.4))
	_harvest("ShardBack", &"conduit_shard", Vector3(8.5, 0.0, 36.0))
	_harvest("NectarBack", &"veil_nectar", Vector3(11.0, 0.0, 32.5))
	_harvest("NectarPiazza", &"veil_nectar", Vector3(12.2, 0.0, 4.2))


func _harvest(node_name: String, reagent_id: StringName, at: Vector3) -> void:
	var node := HarvestNode.new()
	node.name = node_name
	node.reagent_id = reagent_id
	node.position = at
	add_child(node)
