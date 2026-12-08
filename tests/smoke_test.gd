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

	for action in ["move_forward", "jump", "sprint", "attack", "cast", "interact", "toggle_standings", "block", "aim", "shoulder_swap", "dodge", "recall", "imbuement_1", "imbuement_next", "toggle_speed"]:
		_check(InputMap.has_action(action), "InputMap is missing '%s'." % action)

	var camera := player.get_node_or_null("CameraRig/SpringArm3D/Camera3D") as Camera3D
	_check(camera != null and camera.current, "Orbit camera should be the current camera.")
	var spring := player.get_node("CameraRig/SpringArm3D") as SpringArm3D
	_check(spring.position.x > 0.2, "The camera should sit on the right shoulder.")
	var fov_before := camera.fov
	Input.action_press("aim")
	for _i in 20:
		await get_tree().process_frame
	_check(camera.fov < fov_before - 4.0, "Holding aim should zoom the shoulder camera.")
	Input.action_release("aim")
	await _press_action(&"shoulder_swap")
	for _i in 24:
		await get_tree().process_frame
	_check(spring.position.x < -0.15, "Shoulder swap should move the camera to the other side.")
	await _press_action(&"shoulder_swap")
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
	await _check_air_strafe(player)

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

	var kit := player.get_node("Imbuements") as ImbuementController
	_check(kit.select_id(&"abjuration"), "Abjuration should be selectable so the bolt test is still a bolt.")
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

	await _check_combat_input(level, player, enemy, enemy_stats, melee, forward)
	await _check_imbuements(level, player, enemy, enemy_stats, melee, forward)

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

	var saw_defeat := [false]
	player.defeated.connect(func() -> void: saw_defeat[0] = true)
	player_stats.take_damage(10000.0)
	await get_tree().process_frame
	_check(saw_defeat[0], "Losing all health should defeat the player (the piazza then reloads).")
	_check((level.get_node("HUD/DeathLabel") as Label).visible, "The HUD should show the defeat line.")

	_finish()


## Clicks, the attack/cast actions, mana, and the homunculus hitting back.
## The direct calls above prove the volumes. This section proves the input
## path the player actually uses, including a gamepad button.
func _check_combat_input(level: Node, player: CharacterBody3D, enemy: CharacterBody3D, enemy_stats: StatsComponent, melee: MeleeAttack, forward: Vector3) -> void:
	var hud := level.get_node("HUD")
	_check_ignores_mouse(hud)
	_check(hud.get_node_or_null("Crosshair") != null, "HUD should draw a center crosshair.")

	var player_stats := player.get_node("Stats") as StatsComponent
	var caster := player.get_node("SpellCaster") as SpellCaster
	enemy_stats.heal(1000.0)
	player_stats.current_mana = player_stats.max_mana
	await _until_ready(melee, caster)

	enemy.global_position = player.global_position + forward * 1.15
	enemy.velocity = Vector3.ZERO
	player.velocity = Vector3.ZERO
	for _i in 3:
		await get_tree().physics_frame
	var input_before := enemy_stats.current_health
	await _press_action(&"attack")
	for _i in 20:
		await get_tree().physics_frame
	_check(is_equal_approx(input_before - enemy_stats.current_health, melee.damage), "The attack action should damage the enemy once.")
	_check(enemy.velocity.length() > 1.0, "A melee hit should knock the homunculus back.")
	_check(get_tree().get_nodes_in_group("damage_number").size() >= 1, "A hit should show a floating damage number.")

	var bolt_scene := (caster.spell.projectile_scene as PackedScene)
	var short := bolt_scene.instantiate() as Projectile
	var far := bolt_scene.instantiate() as Projectile
	level.add_child(short)
	level.add_child(far)
	short.launch(Vector3(0.0, 8.0, 0.0), Vector3.UP, 1.0, 20.0, 2.0, null)
	far.launch(Vector3(1.0, 8.0, 0.0), Vector3.UP, 1.0, 20.0, 80.0, null)
	for _i in 18:
		await get_tree().physics_frame
	_check(not is_instance_valid(short), "A bolt should despawn once it passes its range.")
	_check(is_instance_valid(far), "A bolt still inside its range should keep flying.")
	if is_instance_valid(far):
		far.queue_free()

	enemy.global_position = player.global_position + forward * 3.0
	enemy.velocity = Vector3.ZERO
	await _until_ready(melee, caster)
	var mana_pre := player_stats.current_mana
	var hp_pre := enemy_stats.current_health
	await _press_action(&"cast")
	for _i in 25:
		await get_tree().physics_frame
	_check(hp_pre - enemy_stats.current_health > 10.0, "The cast action should launch a mana bolt that hits.")
	_check(player_stats.current_mana < mana_pre - 8.0, "The cast action should spend mana.")

	player_stats.current_mana = 1.0
	for _i in 40:
		await get_tree().physics_frame
	_check(player_stats.current_mana < caster.spell.mana_cost, "A short wait should not refill a whole bolt.")
	var hp_hold := enemy_stats.current_health
	var mana_hold := player_stats.current_mana
	await _press_action(&"cast")
	for _i in 8:
		await get_tree().physics_frame
	_check(is_equal_approx(enemy_stats.current_health, hp_hold), "A cast without enough mana should not deal damage.")
	_check(player_stats.current_mana >= mana_hold, "A refused cast should not spend mana.")

	var regen_from := player_stats.current_mana
	for _i in 45:
		await get_tree().physics_frame
	_check(player_stats.current_mana > regen_from + 2.0, "Mana should regenerate over time.")

	player_stats.restore_mana(player_stats.max_mana)
	enemy.global_position = player.global_position + forward * 1.15
	enemy.velocity = Vector3.ZERO
	await _until_ready(melee, caster)
	var pad_before := enemy_stats.current_health
	await _press_joy(JOY_BUTTON_X)
	for _i in 20:
		await get_tree().physics_frame
	_check(is_equal_approx(pad_before - enemy_stats.current_health, melee.damage), "Gamepad attack (face button) should damage the enemy.")

	var hurt_before := player_stats.current_health
	var enemy_melee := enemy.get_node("Melee") as MeleeAttack
	player.global_position = enemy.global_position + forward * 1.05
	player.velocity = Vector3.ZERO
	enemy.get_node("Visual").rotation.y = Facing.yaw_toward(player.global_position - enemy.global_position)
	for _i in 3:
		await get_tree().physics_frame
	for _i in 80:
		if enemy_melee.can_attack():
			break
		await get_tree().physics_frame
	_check(enemy_melee.try_attack(), "The homunculus should be able to swing.")
	for _i in 30:
		await get_tree().physics_frame
	_check(player_stats.current_health < hurt_before, "The homunculus should damage the player.")

	var health_bar := hud.get_node("Margin/Rows/HealthBlock/HealthBar") as ProgressBar
	var mana_bar := hud.get_node("Margin/Rows/HealthBlock/ManaBar") as ProgressBar
	_check(is_equal_approx(health_bar.value, player_stats.current_health), "The health bar should track the player's health.")
	_check(is_equal_approx(mana_bar.value, player_stats.current_mana), "The mana bar should track the player's mana.")


func _check_air_strafe(player: CharacterBody3D) -> void:
	var rig := player.get_node("CameraRig") as Node3D
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 8.0, 4.0)
	# Leave the floor snap, then take a known speed along the camera's forward.
	for _i in 3:
		await get_tree().physics_frame
	var ahead := -rig.global_transform.basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	player.velocity = ahead * 7.0 + Vector3(0.0, 3.0, 0.0)
	var start: float = player.horizontal_speed()
	Input.action_press("move_right")
	for _i in 36:
		rig.rotate_y(-deg_to_rad(3.0))
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	Input.action_release("move_right")
	var gained: float = player.horizontal_speed() - start
	_check(gained > 0.6, "Air strafing should build speed (gained %.2f from %.2f)." % [gained, start])
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.5, 6.0)


func _check_imbuements(level: Node, player: CharacterBody3D, enemy: CharacterBody3D, enemy_stats: StatsComponent, melee: MeleeAttack, forward: Vector3) -> void:
	var kit := player.get_node("Imbuements") as ImbuementController
	var player_stats := player.get_node("Stats") as StatsComponent
	var hud := level.get_node("HUD")
	# Combat checks above can leave the body against a wall. Throw and the
	# fire arc need open paving and a forward that matches the camera now.
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.45, 5.0)
	var aim_rig := player.get_node("CameraRig") as Node3D
	var aim_flat := -aim_rig.global_transform.basis.z
	aim_flat.y = 0.0
	if aim_flat.length_squared() > 0.0001:
		forward = aim_flat.normalized()
	enemy_stats.heal(1000.0)
	player_stats.heal(1000.0)
	player_stats.restore_mana(player_stats.max_mana)
	await _press_action(&"toggle_speed")
	await get_tree().process_frame
	var speed_label := hud.get_node("SpeedReadout") as Label
	_check(speed_label.visible and speed_label.text.contains("m/s"), "The speed readout should toggle on.")

	_check(kit.select_id(&"recall"), "Recall should be an imbuement.")
	await get_tree().process_frame
	var imb_label := hud.get_node("Margin/Rows/HealthBlock/ImbuementLabel") as Label
	_check(imb_label.text.contains("Recall"), "The HUD should name the active imbuement.")

	enemy.global_position = player.global_position + forward * 3.2
	enemy.velocity = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.get_node("Visual").rotation.y = Facing.yaw_toward(forward)
	var before_throw := enemy_stats.current_health
	await _press_action(&"cast")
	for _i in 30:
		await get_tree().physics_frame
	_check(not kit.sword_in_hand, "Throwing should take the sword out of the hand.")
	_check(before_throw - enemy_stats.current_health > 8.0, "The thrown sword should damage the homunculus.")
	_check(melee.weapon_pivot != null and not melee.weapon_pivot.visible, "The held blade should hide while it is in the air.")

	enemy.global_position = player.global_position + forward * 1.15
	for _i in 40:
		if melee.can_attack():
			break
		await get_tree().physics_frame
	var before_punch := enemy_stats.current_health
	await _press_action(&"attack")
	for _i in 20:
		await get_tree().physics_frame
	var punched := before_punch - enemy_stats.current_health
	_check(punched > 2.0 and punched < _base_or(melee, 25.0) * 0.6, "A punch without the sword should be weaker than a real swing (dealt %.1f)." % punched)

	var before_recall := enemy_stats.current_health
	await _press_action(&"recall")
	var caught := false
	for _i in 50:
		await get_tree().physics_frame
		if kit.sword_in_hand:
			caught = true
			break
	_check(caught, "Recall should return the sword to the hand.")
	_check(melee.weapon_pivot.visible, "Catching the sword should show the blade again.")
	_check(before_recall - enemy_stats.current_health > 4.0, "The returning sword should cut what it passes through.")

	_check(kit.select_id(&"flame"), "Flame should be an imbuement.")
	enemy_stats.heal(1000.0)
	player_stats.restore_mana(player_stats.max_mana)
	enemy.global_position = player.global_position + forward * 2.8
	enemy.velocity = Vector3.ZERO
	for _i in 40:
		if melee.can_attack():
			break
		await get_tree().physics_frame
	var before_arc := enemy_stats.current_health
	await _press_action(&"attack")
	for _i in 28:
		await get_tree().physics_frame
	var arc_dealt := before_arc - enemy_stats.current_health
	_check(arc_dealt > 8.0, "The fire crescent should damage along its path (dealt %.1f)." % arc_dealt)
	var after_arc := enemy_stats.current_health
	for _i in 30:
		await get_tree().physics_frame
	_check(enemy_stats.current_health < after_arc - 0.5, "Flame should keep burning after the crescent passes.")

	_check(kit.select_id(&"abjuration"), "Abjuration should be an imbuement.")
	player_stats.heal(1000.0)
	player_stats.restore_mana(player_stats.max_mana)
	var mana_at_block := player_stats.current_mana
	var health_at_block := player_stats.current_health
	enemy.global_position = player.global_position + forward * 1.05
	enemy.velocity = Vector3.ZERO
	enemy.get_node("Visual").rotation.y = Facing.yaw_toward(player.global_position - enemy.global_position)
	Input.action_press("block")
	for _i in 4:
		await get_tree().physics_frame
	_check(get_tree().get_nodes_in_group("shield").size() > 0, "Blocking with abjuration should raise the dome.")
	var enemy_melee := enemy.get_node("Melee") as MeleeAttack
	for _i in 80:
		if enemy_melee.can_attack():
			break
		await get_tree().physics_frame
	_check(enemy_melee.try_attack(), "The homunculus should swing at the shield.")
	for _i in 30:
		await get_tree().physics_frame
	_check(is_equal_approx(player_stats.current_health, health_at_block), "The dome should block the homunculus's hit.")
	_check(player_stats.current_mana < mana_at_block - 2.0, "The dome should spend mana while it is held.")

	var bolt_scene := (player.get_node("SpellCaster") as SpellCaster).spell.projectile_scene
	var hostile := bolt_scene.instantiate() as Projectile
	level.add_child(hostile)
	var from := player.global_position + forward * 3.0 + Vector3(0.0, 1.2, 0.0)
	hostile.launch(from, -forward, 30.0, 18.0, 8.0, enemy, PhysicsLayers.WORLD | PhysicsLayers.SHIELD | PhysicsLayers.PLAYER_HURT)
	var health_vs_bolt := player_stats.current_health
	for _i in 20:
		await get_tree().physics_frame
	_check(is_equal_approx(player_stats.current_health, health_vs_bolt), "The dome should stop a hostile projectile.")
	_check(not is_instance_valid(hostile), "A blocked bolt should despawn on the shield.")
	Input.action_release("block")
	for _i in 6:
		await get_tree().physics_frame


func _base_or(melee: MeleeAttack, fallback: float) -> float:
	return melee.damage if melee.damage > fallback else fallback


func _until_ready(melee: MeleeAttack, caster: SpellCaster) -> void:
	for _i in 90:
		if melee.can_attack() and caster.can_cast():
			return
		await get_tree().physics_frame


func _press_action(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame


func _press_joy(button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame


func _check_ignores_mouse(node: Node) -> void:
	if node is Control:
		_check(
			(node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"HUD control '%s' must ignore the mouse so clicks reach combat." % node.name
		)
	for child in node.get_children():
		_check_ignores_mouse(child)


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
