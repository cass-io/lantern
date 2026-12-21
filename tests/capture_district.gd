extends Node
## Windowed capture of the expanded district. Not part of the game.
##
##   godot --path . --scene res://tests/capture_district.tscn


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.size = Vector2i(1280, 720)
	var level := (load("res://scenes/levels/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	for _i in 28:
		await get_tree().process_frame

	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.current = true
	add_child(cam)

	await _shot(cam, Vector3(0.0, 3.4, 12.5), Vector3(0.0, 1.1, 1.5), "/opt/cursor/artifacts/piazza.png")
	await _shot(cam, Vector3(-33.0, 3.2, 10.5), Vector3(-43.0, 1.2, 3.0), "/opt/cursor/artifacts/masons_yard.png")
	await _shot(cam, Vector3(33.8, 4.4, 11.2), Vector3(39.5, 0.8, 1.5), "/opt/cursor/artifacts/canal_walk.png")
	await _shot(cam, Vector3(0.0, 2.8, 20.5), Vector3(0.0, 1.2, 35.0), "/opt/cursor/artifacts/back_square.png")
	get_tree().quit(0)


func _shot(cam: Camera3D, at: Vector3, look: Vector3, path: String) -> void:
	cam.global_position = at
	cam.look_at(look, Vector3.UP)
	for _i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("CAPTURE ", path, " ", image.get_width(), "x", image.get_height(), " err=", err)
	image.save_png(path.replace("/opt/cursor/artifacts/", "/agent/repos/lantern/docs/"))
