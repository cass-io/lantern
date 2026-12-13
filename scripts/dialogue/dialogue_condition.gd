class_name DialogueCondition
extends Resource
## A gate on a dialogue node or choice.
##
## Empty conditions always pass. Several conditions on one node all have to
## pass. [member invert] flips the result, which is how a line can require
## that a quest is not finished or a flag is unset.

enum Kind { QUEST_STATE, FACTION_STANDING, WORLD_FLAG }
enum Compare { AT_LEAST, AT_MOST }

@export var kind: Kind = Kind.QUEST_STATE
@export var quest_id: StringName = &""
## not_started, active, completed, or failed. Compared to QuestManager.state_name.
@export var quest_state: StringName = &"active"
@export var faction_id: StringName = &""
@export var compare: Compare = Compare.AT_LEAST
@export var standing: float = 0.0
@export var flag_id: StringName = &""
@export var flag_value: String = ""
@export var invert: bool = false


func is_met() -> bool:
	var passed := false
	match kind:
		Kind.QUEST_STATE:
			passed = QuestManager.state_name(quest_id) == String(quest_state)
		Kind.FACTION_STANDING:
			var value := FactionManager.get_reputation(faction_id)
			if compare == Compare.AT_MOST:
				passed = value <= standing
			else:
				passed = value >= standing
		Kind.WORLD_FLAG:
			passed = QuestManager.get_flag(flag_id) == flag_value
	if invert:
		return not passed
	return passed


static func all_met(conditions: Array) -> bool:
	for condition in conditions:
		if condition is DialogueCondition and not (condition as DialogueCondition).is_met():
			return false
	return true
