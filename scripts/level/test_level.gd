extends Node3D
## The sandbox piazza.
##
## Geometry lives under Props. Player, Homunculus, the three contacts, the
## conduit, and the HUD are instanced beside it. Reputation, quests, and
## world flags are reset here on purpose: the autoloads would otherwise
## remember a previous run across the death reload. A real save file should
## stop calling these resets.


func _ready() -> void:
	FactionManager.reset_reputation()
	QuestManager.reset()
