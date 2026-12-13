class_name Quest
extends Resource
## A gig: who offers it, what you are doing, and what each ending means.
##
## [member outcome_summaries] is keyed by outcome id ("stabilized",
## "siphoned", "sealed"). The journal prints the matching sentence.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var summary: String = ""
@export var giver: String = ""
@export var faction_id: StringName = &""
@export var objectives: Array[QuestObjective] = []
@export var outcome_summaries: Dictionary = {}
