class_name DialogueEffect
extends Resource
## One consequence of picking a line.
##
## A choice can carry several of these. They run in order when the line is
## chosen: start or advance a quest, close it with an outcome, shift a
## faction's standing, or write a world flag the square can read.

enum Kind { START_QUEST, ADVANCE_QUEST, COMPLETE_QUEST, ADD_STANDING, SET_FLAG }

@export var kind: Kind = Kind.SET_FLAG
@export var quest_id: StringName = &""
@export var objective_id: StringName = &""
@export var outcome_id: StringName = &""
@export var faction_id: StringName = &""
@export var standing_delta: float = 0.0
@export var flag_id: StringName = &""
@export var flag_value: String = ""


func apply() -> void:
	match kind:
		Kind.START_QUEST:
			QuestManager.start_quest(quest_id)
		Kind.ADVANCE_QUEST:
			QuestManager.advance_quest(quest_id, objective_id)
		Kind.COMPLETE_QUEST:
			QuestManager.complete_quest(quest_id, outcome_id)
		Kind.ADD_STANDING:
			FactionManager.add_reputation(faction_id, standing_delta)
		Kind.SET_FLAG:
			QuestManager.set_flag(flag_id, flag_value)
