class_name Door
extends Interactable
## A hinged door. The panel and its collision live under [member hinge],
## so the swing is a tween on that pivot.
##
## The collision body is an AnimatableBody3D. A plain StaticBody3D teleports
## when you move it and can leave the player stuck inside the wood; an
## animatable body tells the physics server the door is supposed to move.

@export var hinge: Node3D
@export var open_angle_degrees: float = -100.0
@export var swing_time: float = 0.45

var _open := false
var _tween: Tween


func get_prompt() -> String:
	return "Close" if _open else "Open"


func _on_interact(_by: Node) -> void:
	_open = not _open
	if hinge == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var target := deg_to_rad(open_angle_degrees if _open else 0.0)
	_tween = create_tween()
	_tween.tween_property(hinge, "rotation:y", target, swing_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	prompt_changed.emit(get_prompt())
