class_name Npc
extends Interactable
## A person in the square. Press E to start their [Dialogue].
##
## While the conversation is open they turn to face the player, then settle
## back to [member home_yaw_degrees]. Idle clips, when the animator has
## them, play on the visual. The talk volume is this area; a static body
## child keeps the player from walking through them.

@export var speaker_name: String = "Someone"
@export var dialogue: Dialogue
@export var visual_path: NodePath
@export var prompt: String = "Talk"
@export var home_yaw_degrees: float = 0.0

var _visual: Node3D
var _home_yaw := 0.0
var _talking := false


func _ready() -> void:
	super()
	add_to_group("npc")
	_visual = get_node_or_null(visual_path) as Node3D
	if _visual != null:
		_visual.rotation.y = deg_to_rad(home_yaw_degrees)
		_home_yaw = _visual.rotation.y
	if not DialogueManager.ended.is_connected(_on_dialogue_ended):
		DialogueManager.ended.connect(_on_dialogue_ended)


func get_prompt() -> String:
	return prompt


func _on_interact(_by: Node) -> void:
	if DialogueManager.is_open():
		return
	var talk := dialogue
	var follow := KilnDialogues.for_speaker(speaker_name)
	if follow != null:
		talk = follow
	var woodland := HeartwoodDialogues.for_speaker(speaker_name)
	if woodland != null:
		talk = woodland
	if talk == null:
		return
	_talking = true
	if not DialogueManager.start(talk):
		_talking = false


func _physics_process(delta: float) -> void:
	if _visual == null:
		return
	if _talking:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player == null:
			return
		var to_player := player.global_position - global_position
		Facing.rotate_toward(_visual, to_player, 10.0, delta)
		return
	var weight := 1.0 - exp(-6.0 * delta)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, _home_yaw, weight)


func _on_dialogue_ended(_dialogue_id: StringName) -> void:
	_talking = false
