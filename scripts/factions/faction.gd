class_name Faction
extends Resource
## One political body the player can please, anger, or ignore.
##
## [member allied_ids] and [member hostile_ids] describe how this faction
## feels about the others, not about the player. The player's reputation
## is a number on [FactionManager]. Anyone not listed here is neutral.

@export var id: StringName
@export var display_name: String = "Faction"
@export_multiline var summary: String = ""
@export var allied_ids: Array[StringName] = []
@export var hostile_ids: Array[StringName] = []
