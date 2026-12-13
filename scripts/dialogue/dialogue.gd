class_name Dialogue
extends Resource
## A whole conversation.
##
## [member entries] is checked in order. The first node whose conditions
## pass is the opening line, so the same person can react to a finished
## gig, a faction threshold, or the offer they have not made yet.

@export var id: StringName = &""
@export var entries: Array[StringName] = []
@export var nodes: Array[DialogueNode] = []


func get_node_by_id(node_id: StringName) -> DialogueNode:
	for node in nodes:
		if node != null and node.id == node_id:
			return node
	return null


func opening() -> DialogueNode:
	for entry_id in entries:
		var node := get_node_by_id(entry_id)
		if node != null and node.conditions_met():
			return node
	return null
