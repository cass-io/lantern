extends Node
## Windowed capture of combat juice, alchemy, enchanting, and The Kiln Tithe.
## Not part of the game.
##
##   godot --path . --scene res://tests/capture_slice.tscn


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.size = Vector2i(1280, 720)
	var level := (load("res://scenes/levels/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	for _i in 40:
		await get_tree().process_frame

	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	var enemy := get_tree().get_first_node_in_group("enemy") as CharacterBody3D
	for fighter in get_tree().get_nodes_in_group("enemy"):
		fighter.set_physics_process(false)

	if player != null and enemy != null:
		player.global_position = Vector3(0.2, 0.4, 5.0)
		enemy.global_position = Vector3(0.3, 0.3, 3.3)
		enemy.set_physics_process(false)
		var kit := player.get_node("Imbuements") as ImbuementController
		kit.select_id(&"flame")
		var melee := player.get_node("Melee") as MeleeAttack
		melee.try_attack()
		CombatJuice.burst(enemy.global_position + Vector3(0.0, 1.05, 0.0), Color(1.0, 0.5, 0.15), 16, 3.6)
		CombatJuice.ember(enemy.global_position + Vector3(0.0, 1.15, 0.0))
		var fight_cam := Camera3D.new()
		fight_cam.fov = 58.0
		fight_cam.current = true
		add_child(fight_cam)
		fight_cam.global_position = Vector3(3.4, 2.1, 6.4)
		fight_cam.look_at(Vector3(0.2, 1.0, 3.6), Vector3.UP)
		for _i in 10:
			await get_tree().process_frame
		await _save("/opt/cursor/artifacts/combat_vfx.png")
		fight_cam.current = false

	Satchel.discover_bench()
	Satchel.add_reagent(&"canal_moss", 2)
	Satchel.add_reagent(&"conduit_shard", 2)
	Satchel.add_reagent(&"kiln_ash", 2)
	Satchel.add_reagent(&"veil_nectar", 2)
	AlchemyUi.open_panel()
	for _i in 12:
		await get_tree().process_frame
	await _save("/opt/cursor/artifacts/alchemy_bench.png")
	AlchemyUi.close_panel()

	Satchel.discover_forge()
	FactionManager.add_reputation(&"masons", 16.0)
	EnchantUi.open_panel()
	for _i in 12:
		await get_tree().process_frame
	await _save("/opt/cursor/artifacts/runeforge.png")
	EnchantUi.close_panel()

	QuestManager.start_quest(&"cracked_conduit")
	QuestManager.complete_quest(&"cracked_conduit", &"stabilized")
	QuestManager.set_flag(&"conduit_outcome", "stabilized")
	QuestManager.start_quest(&"kiln_tithe")
	QuestManager.set_objective(&"kiln_tithe", &"canal")
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.current = true
	add_child(cam)
	cam.global_position = Vector3(-39.8, 2.6, 5.4)
	cam.look_at(Vector3(-44.5, 0.9, 1.2), Vector3.UP)
	for _i in 16:
		await get_tree().process_frame
	await _save("/opt/cursor/artifacts/kiln_tithe.png")
	get_tree().quit(0)


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
	image.save_png(path.replace("/opt/cursor/artifacts/", "/agent/repos/lantern/docs/"))
	print("CAPTURE ", path, " ", image.get_width(), "x", image.get_height())
