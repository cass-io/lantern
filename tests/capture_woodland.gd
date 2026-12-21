extends Node
## Windowed capture of the open world and the redwood woodland.
## Not part of the game.
##
##   godot --path . --scene res://tests/capture_woodland.tscn


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.size = Vector2i(1280, 720)
	var level := (load("res://scenes/levels/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	for _i in 32:
		await get_tree().process_frame

	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var world := level.get_node("OpenWorld") as OpenWorld
	if player != null:
		player.global_position = world.stand_at(20.0, -70.0, 0.5)
	for _i in 12:
		await get_tree().process_frame

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.current = true
	add_child(cam)

	await _shot(cam, Vector3(38.0, 5.6, -7.8), Vector3(38.0, 2.3, -34.0), "/opt/cursor/artifacts/city_gate_redwoods.png")
	await _shot(cam, world.stand_at(16.5, -64.0, 3.4), world.stand_at(8.0, -78.0, 2.2), "/opt/cursor/artifacts/amberpine_lodge.png")
	await _shot(cam, world.stand_at(-6.5, -118.5, 3.6), world.stand_at(-18.0, -128.0, 2.1), "/opt/cursor/artifacts/heartwood_shrine.png")
	await _shot(cam, world.stand_at(42.0, -158.0, 6.2), Vector3(8.0, 3.2, -78.0), "/opt/cursor/artifacts/high_ridge.png")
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
