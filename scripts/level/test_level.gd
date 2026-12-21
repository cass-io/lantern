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
const GOLEM := preload("res://scenes/enemy/mossbark_golem.tscn")
const STALKER := preload("res://scenes/enemy/timber_stalker.tscn")
const DRUID := preload("res://scenes/enemy/bramble_caster.tscn")
const FORESTER := preload("res://scenes/npc/forester.tscn")
const TIMBER_FACTOR := preload("res://scenes/npc/timber_factor.tscn")
const VEIL_SCOUT := preload("res://scenes/npc/veil_scout.tscn")

var _spawns: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("piazza_level")
	FactionManager.reset_reputation()
	QuestManager.reset()
	Satchel.reset()
	_place_woodland_folk()
	_record_spawns()
	_place_stations()
	_place_harvest()
	_place_woodland()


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
		"MossbarkGolem": GOLEM,
		"TimberStalkerA": STALKER,
		"TimberStalkerB": STALKER,
		"BrambleCaster": DRUID,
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


func _place_woodland_folk() -> void:
	var world := get_node_or_null("OpenWorld") as OpenWorld
	var npcs := get_node_or_null("NPCs")
	if npcs == null:
		return
	_npc(npcs, FORESTER, "Forester", _stand(world, 6.2, -74.6))
	_npc(npcs, TIMBER_FACTOR, "TimberFactor", _stand(world, 10.4, -75.2))
	_npc(npcs, VEIL_SCOUT, "VeilScout", _stand(world, 49.4, -64.8))
	var encounters := get_node_or_null("Encounters")
	if encounters == null:
		return
	_enemy(encounters, GOLEM, "MossbarkGolem", _stand(world, -18.0, -124.5, 0.4), 1.0)
	_enemy(encounters, STALKER, "TimberStalkerA", _stand(world, 48.5, -72.5, 0.35), 1.0)
	_enemy(encounters, STALKER, "TimberStalkerB", _stand(world, 44.0, -90.0, 0.35), -1.0)
	_enemy(encounters, DRUID, "BrambleCaster", _stand(world, -12.5, -132.0, 0.4), 1.0)


func _place_woodland() -> void:
	var world := get_node_or_null("OpenWorld") as OpenWorld
	_claim("LodgeBoard", HeartwoodClaim.Station.LODGE, _stand(world, 8.0, -73.2, 0.0))
	_claim("SawmillMark", HeartwoodClaim.Station.MILL, _stand(world, 52.0, -64.6, 0.0))
	_claim("RiverMark", HeartwoodClaim.Station.RIVER, _stand(world, 30.0, -56.4, 0.0))
	_claim("ShrineMark", HeartwoodClaim.Station.SHRINE, _stand(world, -18.0, -124.8, 0.0))
	_harvest("ResinLodge", &"heartwood_resin", _stand(world, 2.4, -82.0, 0.0))
	_harvest("ResinShrine", &"heartwood_resin", _stand(world, -22.5, -131.5, 0.0))
	_harvest("ResinRidge", &"heartwood_resin", _stand(world, 38.0, -154.0, 0.0))
	_harvest("PineGate", &"amber_pine", _stand(world, 34.0, -36.0, 0.0))
	_harvest("PineMill", &"amber_pine", _stand(world, 56.5, -70.5, 0.0))
	_harvest("PineTrail", &"amber_pine", _stand(world, 16.0, -100.0, 0.0))


func _stand(world: OpenWorld, x: float, z: float, lift: float = 0.0) -> Vector3:
	if world == null:
		return Vector3(x, lift, z)
	return world.stand_at(x, z, lift)


func _npc(parent: Node, packed: PackedScene, node_name: String, at: Vector3) -> void:
	var npc := packed.instantiate() as Node3D
	npc.name = node_name
	parent.add_child(npc)
	npc.global_position = at


func _enemy(parent: Node, packed: PackedScene, node_name: String, at: Vector3, strafe: float) -> void:
	var enemy := packed.instantiate() as Node3D
	enemy.name = node_name
	parent.add_child(enemy)
	enemy.global_position = at
	if "strafe_sign" in enemy:
		enemy.set("strafe_sign", strafe)


func _claim(node_name: String, station: HeartwoodClaim.Station, at: Vector3) -> void:
	var node := HeartwoodClaim.new()
	node.name = node_name
	node.station = station
	node.position = at
	add_child(node)


func _harvest(node_name: String, reagent_id: StringName, at: Vector3) -> void:
	var node := HarvestNode.new()
	node.name = node_name
	node.reagent_id = reagent_id
	node.position = at
	add_child(node)
