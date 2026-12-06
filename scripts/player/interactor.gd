class_name Interactor
extends Area3D
## Sits in front of the player and remembers the nearest [Interactable].
## The detection shape is a child of the character's Visual, so it turns
## when the character turns. The HUD joins the "player_interactor" group
## instead of hard-coding this path.

signal target_changed(target: Interactable)

@export var actor: Node

var _current: Interactable


func _ready() -> void:
	add_to_group("player_interactor")
	monitoring = true
	monitorable = false


func get_target() -> Interactable:
	return _current


func try_interact() -> bool:
	if _current == null or not is_instance_valid(_current) or not _current.enabled:
		return false
	_current.interact(actor if actor != null else get_parent())
	return true


func _physics_process(_delta: float) -> void:
	var best := _nearest()
	if best == _current:
		return
	_current = best
	target_changed.emit(_current)


func _nearest() -> Interactable:
	var best: Interactable = null
	var best_distance := INF
	for area in get_overlapping_areas():
		if not area is Interactable:
			continue
		var interactable := area as Interactable
		if not interactable.enabled:
			continue
		var distance := global_position.distance_squared_to(interactable.global_position)
		if distance < best_distance:
			best = interactable
			best_distance = distance
	return best
