class_name DialogueChoice
extends Resource
## One reply the player can give.
##
## [member next_id] is the node to show after [member effects] run. An empty
## id ends the conversation. Choices whose [member conditions] fail are hidden.

@export var text: String = ""
@export var next_id: StringName = &""
@export var conditions: Array[DialogueCondition] = []
@export var effects: Array[DialogueEffect] = []


func is_available() -> bool:
	return DialogueCondition.all_met(conditions)
