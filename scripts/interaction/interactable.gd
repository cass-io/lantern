class_name Interactable
extends Area3D
## Base for anything the player can use with the interact key.
##
## The player's [Interactor] finds areas on the interactable physics layer
## and calls [method interact]. Override [method _on_interact] for the effect
## and [method get_prompt] for the "Press E" line.
##
## A door and a crystal lamp are the two examples in this piazza. A shopkeeper,
## a guild book, or a transit crystal can be the same component later.

signal interacted(by: Node)
signal prompt_changed(text: String)

@export var enabled: bool = true


func _ready() -> void:
	add_to_group("interactable")
	monitoring = false
	monitorable = true


func get_prompt() -> String:
	return "Interact"


func interact(by: Node) -> void:
	if not enabled:
		return
	_on_interact(by)
	interacted.emit(by)


## Subclasses do their work here. The base still emits [signal interacted] afterwards.
func _on_interact(_by: Node) -> void:
	pass
