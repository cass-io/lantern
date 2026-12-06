extends Node3D
## The sandbox piazza.
##
## Geometry lives under Props. Player, Homunculus, and HUD are instanced
## beside it. Reputation is reset here on purpose: FactionManager is an
## autoload and would otherwise remember a previous run across the death
## reload. A real save file should stop calling reset_reputation().


func _ready() -> void:
	FactionManager.reset_reputation()
