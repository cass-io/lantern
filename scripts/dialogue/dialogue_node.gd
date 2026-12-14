class_name DialogueNode
extends Resource
## One thing someone says.
##
## If [member choices] has nothing the player can pick, the line is a
## continue: the UI offers a single advance, and [member next_id] is where
## it goes (or the talk ends). [member conditions] gate this node when it
## is used as an entry.

@export var id: StringName = &""
@export var speaker: String = ""
@export_multiline var text: String = ""
@export var choices: Array[DialogueChoice] = []
@export var next_id: StringName = &""
@export var conditions: Array[DialogueCondition] = []


func conditions_met() -> bool:
	return DialogueCondition.all_met(conditions)


func available_choices() -> Array[DialogueChoice]:
	var visible: Array[DialogueChoice] = []
	for choice in choices:
		if choice != null and choice.is_available():
			visible.append(choice)
	return visible
