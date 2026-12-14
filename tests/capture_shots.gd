extends Node
## One-shot windowed capture for the gig screenshots. Not part of the game.
##
##   godot --path . --scene res://tests/capture_shots.tscn


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.size = Vector2i(1280, 720)
	var level := (load("res://scenes/levels/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	for _i in 40:
		await get_tree().process_frame

	var player := get_tree().get_first_node_in_group("player") as Node3D
	var mason := level.get_node("NPCs/MasonKeeper") as Node3D
	var conduit := level.get_node("Conduit") as Node3D
	player.global_position = mason.global_position + Vector3(1.5, 0.35, 2.4)
	var rig := player.get_node("CameraRig") as Node3D
	var look := mason.global_position + Vector3(0.0, 1.15, 0.0) - (player.global_position + Vector3(0.0, 1.45, 0.0))
	rig.rotation.y = Facing.yaw_toward(look)
	DialogueManager.start(mason.get("dialogue"))
	for _i in 50:
		await get_tree().physics_frame
	for _i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("/agent/repos/lantern/docs/dialogue.png")

	DialogueManager.dismiss()
	QuestManager.set_flag(&"conduit_outcome", "stabilized")
	player.global_position = conduit.global_position + Vector3(2.2, 0.35, 3.4)
	var look_at := conduit.global_position + Vector3(0.0, 1.1, 0.0)
	rig.rotation.y = Facing.yaw_toward(look_at - (player.global_position + Vector3(0.0, 1.45, 0.0)))
	for _i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("/agent/repos/lantern/docs/conduit_stabilized.png")
	get_tree().quit(0)


func _save(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("CAPTURE ", path, " ", image.get_width(), "x", image.get_height(), " err=", err)
