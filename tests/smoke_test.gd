extends Node
## Headless check for movement, combat, mana, factions, and interaction.
##
##   godot --headless --path . --scene res://tests/smoke_test.tscn
##
## Not part of the game. The process exits 0 only when every check passes.


var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_run()


func _run() -> void:
	var level := (load("res://scenes/levels/test_level.tscn") as PackedScene).instantiate()
	add_child(level)
	for _i in 20:
		await get_tree().physics_frame

	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	var enemy := get_tree().get_first_node_in_group("enemy") as CharacterBody3D
	if player == null or enemy == null:
		_fail("Player or homunculus missing from the piazza.")
		_finish()
		return

	for action in ["move_forward", "jump", "sprint", "attack", "cast", "interact", "toggle_standings"]:
		_check(InputMap.has_action(action), "InputMap is missing '%s'." % action)

	var camera := player.get_node_or_null("CameraRig/SpringArm3D/Camera3D") as Camera3D
	_check(camera != null and camera.current, "Orbit camera should be the current camera.")
	_check(FactionManager.all_factions().size() == 3, "Expected three factions.")
	_check(FactionManager.relation_between(&"city_watch", &"veil_guild") == "hostile", "Watch and Veil should be hostile to each other.")
	_check(FactionManager.relation_between(&"masons", &"city_watch") == "allied", "Masons and the Watch should be allied.")

	var origin := player.global_position
	Input.action_press("move_forward")
	for _i in 45:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(origin.z - player.global_position.z > 1.0, "WASD should move the player in the camera's forward direction.")

	player.velocity = Vector3.ZERO
	for _i in 10:
		await get_tree().physics_frame
	var grounded := player.global_position.y
	Input.action_press("jump")
	var peak := grounded
	for _i in 20:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
	Input.action_release("jump")
	_check(peak > grounded + 0.45, "Jump should lift the player off the paving.")

	# Open paving, clear of the fountain, for the fight checks.
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.35, 6.0)
	enemy.global_position = player.global_position + Vector3(4.0, 0.0, -1.2)
	var chase_from := enemy.global_position
	for _i in 70:
		await get_tree().physics_frame
	_check(enemy.global_position.distance_to(chase_from) > 0.45, "Homunculus should chase once the player is close.")

	enemy.set_physics_process(false)
	enemy.velocity = Vector3.ZERO
	player.velocity = Vector3.ZERO
	var rig := player.get_node("CameraRig") as Node3D
	var forward := -rig.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	player.get_node("Visual").rotation.y = Facing.yaw_toward(forward)
	enemy.global_position = player.global_position + forward * 1.15
	for _i in 3:
		await get_tree().physics_frame

	var enemy_stats := enemy.get_node("Stats") as StatsComponent
	var melee := player.get_node("Melee") as MeleeAttack
	var health_before := enemy_stats.current_health
	_check(melee.try_attack(), "Melee should start when it is ready.")
	_check(not melee.try_attack(), "A second swing in the same moment should be on cooldown.")
	for _i in 25:
		await get_tree().physics_frame
	var melee_dealt := health_before - enemy_stats.current_health
	_check(absf(melee_dealt - melee.damage) < 0.1, "One swing should land exactly once.")

	enemy.global_position = player.global_position + forward * 3.0
	var mana_before := (player.get_node("Stats") as StatsComponent).current_mana
	var health_mid := enemy_stats.current_health
	player._cast()
	for _i in 25:
		await get_tree().physics_frame
	var bolt_dealt := health_mid - enemy_stats.current_health
	var mana_after := (player.get_node("Stats") as StatsComponent).current_mana
	_check(bolt_dealt > 10.0, "Mana bolt should damage the homunculus.")
	_check(mana_after < mana_before - 8.0, "Casting should spend mana.")

	var loss: float = enemy.standing_loss_on_defeat
	var gain: float = enemy.rival_gain_on_defeat
	var faction_id: StringName = enemy.faction_id
	var veil_before := FactionManager.get_reputation(faction_id)
	enemy_stats.take_damage(1000.0)
	await get_tree().physics_frame
	_check(is_equal_approx(FactionManager.get_reputation(faction_id), veil_before + loss), "Defeat should lower the homunculus's faction.")
	_check(is_equal_approx(FactionManager.get_reputation(&"city_watch"), gain), "A rival faction should gain standing.")
	_check(is_equal_approx(FactionManager.get_reputation(&"masons"), 0.0), "A neutral faction should be unchanged.")
	_check(FactionManager.attitude_toward_player(faction_id) == "hostile", "The Veil should read as hostile after the defeat.")

	var door := level.get_node("Props/Door") as Door
	var interactor := player.get_node("Visual/Interactor") as Interactor
	player.global_position = door.global_position + Vector3(0.65, 0.3, 1.8)
	player.velocity = Vector3.ZERO
	player.get_node("Visual").rotation.y = Facing.yaw_toward(Vector3(0, 0, -1))
	for _i in 8:
		await get_tree().physics_frame
	_check(interactor.get_target() == door, "Standing at the door should offer it as the interact target.")
	_check(door.hinge != null, "Door hinge export should be assigned.")
	if door.hinge != null:
		var yaw_before := door.hinge.rotation.y
		interactor.try_interact()
		for _i in 30:
			await get_tree().physics_frame
		_check(absf(door.hinge.rotation.y - yaw_before) > 0.5, "The door should swing open.")

	var lamp := level.get_node("Props/LampEast") as CrystalLamp
	var player_stats := player.get_node("Stats") as StatsComponent
	player.global_position = lamp.global_position + Vector3(0.0, 0.3, 1.45)
	player.velocity = Vector3.ZERO
	player.get_node("Visual").rotation.y = Facing.yaw_toward(Vector3(0, 0, -1))
	player_stats.current_mana = 10.0
	for _i in 8:
		await get_tree().physics_frame
	_check(interactor.get_target() == lamp, "Standing at a lamp should offer the crystal.")
	interactor.try_interact()
	_check(lamp.light != null and not lamp.light.visible, "Draining a lamp should put the light out.")
	_check(player_stats.current_mana > 25.0, "Draining a lamp should restore mana.")
	interactor.try_interact()
	_check(lamp.light != null and lamp.light.visible, "Spending mana should relight the lamp.")

	_finish()


func _check(ok: bool, message: String) -> void:
	if ok:
		return
	_failures.append(message)
	push_error(message)


func _fail(message: String) -> void:
	_failures.append(message)
	push_error(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SMOKE_OK")
		get_tree().quit(0)
		return
	print("SMOKE_FAIL %d" % _failures.size())
	for line in _failures:
		print(" - ", line)
	get_tree().quit(1)
