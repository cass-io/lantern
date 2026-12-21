extends Node
## Headless check for movement, combat, mana, factions, dialogue, the conduit gig, and interaction.
##
##   godot --headless --path . --scene res://tests/smoke_test.tscn
##
## Not part of the game. The process exits 0 only when every check passes.


var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_run()


func _run() -> void:
	# Headless boots a 64×64 surface. Dialogue is anchored to a real window,
	# so give the test the same viewport the game uses or the choices sit off-screen.
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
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

	for action in ["move_forward", "jump", "sprint", "attack", "cast", "interact", "toggle_standings", "toggle_journal", "block", "aim", "shoulder_swap", "dodge", "recall", "imbuement_1", "imbuement_next", "toggle_speed", "use_flask", "cycle_flask", "open_alchemy", "open_enchant"]:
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
	await _check_gig(level, player, enemy, enemy_stats, melee)
	await _check_district_and_archetypes(level, player)
	await _check_alchemy_enchant_and_gig(level, player)
	await _check_woodland(level, player)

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
	Input.action_release("attack")
	for _i in 30:
		if (player.get_node("Melee") as MeleeAttack).can_attack():
			break
		await get_tree().physics_frame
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

	await _check_respawn_persistence(level, player)

	var saw_defeat := [false]
	player.defeated.connect(func() -> void: saw_defeat[0] = true)
	player_stats.take_damage(10000.0)
	await get_tree().process_frame
	_check(saw_defeat[0], "Losing all health should defeat the player (the piazza then reloads).")
	_check((level.get_node("HUD/DeathLabel") as Label).visible, "The HUD should show the defeat line.")
	_check((level.get_node("HUD/DeathLabel") as Label).text.contains("fountain"), "Death should promise a fountain respawn, not a full reset.")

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


## Two endings of The Cracked Conduit, the dialogue UI, and a click to attack afterwards.
func _check_gig(level: Node, player: CharacterBody3D, enemy: CharacterBody3D, enemy_stats: StatsComponent, melee: MeleeAttack) -> void:
	Input.action_release("block")
	Input.action_release("move_forward")
	Input.action_release("aim")
	var interactor := player.get_node("Visual/Interactor") as Interactor
	var mason := level.get_node("NPCs/MasonKeeper") as Npc
	var veil := level.get_node("NPCs/VeilInformant") as Npc
	var watch := level.get_node("NPCs/WatchOfficer") as Npc
	var conduit := level.get_node("Conduit") as Conduit
	var dialogue := level.get_node("HUD/Dialogue")
	FactionManager.reset_reputation()
	QuestManager.reset()
	for _i in 5:
		await get_tree().physics_frame

	_check(get_tree().get_nodes_in_group("npc").size() >= 3, "The piazza should have three talkable contacts.")
	for npc in [mason, veil, watch]:
		var anim := npc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_check(anim != null and anim.is_playing() and str(anim.current_animation).contains("Idle"), "%s should be playing an idle clip." % npc.name)

	await _stand_at(player, mason)
	_check(interactor.get_target() == mason, "Standing at the conduit keeper should offer that conversation.")
	var home_visual := mason.get_node("Visual") as Node3D
	var home_yaw := home_visual.rotation.y
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.is_open(), "Talking to the keeper should open dialogue.")
	_check(DialogueManager.cursor_released(), "Dialogue should free the mouse.")
	_check(DialogueManager.speaker() == "Serla Vetch", "The keeper should speak as Serla Vetch.")
	_check(DialogueManager.choice_count() == 3, "The trusted-guild reply should stay hidden at neutral standing.")
	var offered := ""
	for index in DialogueManager.choice_count():
		offered += DialogueManager.choice_text(index)
	_check(not offered.contains("counts me"), "A standing-gated choice should not be listed yet.")
	for _i in 24:
		await get_tree().physics_frame
	var facing := mason.get_node("Visual") as Node3D
	var want := Facing.yaw_toward(player.global_position - mason.global_position)
	var turned := absf(wrapf(facing.rotation.y - want, -PI, PI))
	_check(turned < 0.4, "The keeper should face the player while talking.")
	_check(absf(wrapf(facing.rotation.y - home_yaw, -PI, PI)) > 0.4, "Facing the player should turn them off their idle yaw.")

	await _until_ready(melee, player.get_node("SpellCaster") as SpellCaster)
	var held := player.global_position
	Input.action_press("move_forward")
	for _i in 20:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(player.global_position.distance_to(held) < 0.2, "Movement should pause while dialogue is open.")
	await _press_action(&"attack")
	await get_tree().physics_frame
	_check(not melee.is_attacking(), "Combat input should pause while dialogue is open.")

	await _tap_key(KEY_1)
	_check(QuestManager.state_name(&"cracked_conduit") == "active", "Accepting the gig should start it.")
	_check(DialogueManager.line().contains("Decide once"), "The keeper should name the three endings.")
	var objective := level.get_node("HUD/Objective") as Label
	_check(objective.visible and objective.text.contains("Decide the cracked conduit"), "The tracker should show the gig objective.")
	_check(objective.mouse_filter == Control.MOUSE_FILTER_IGNORE, "The objective tracker must ignore the mouse.")
	await _press_action(&"interact")
	_check(not DialogueManager.is_open(), "Continue should close the keeper's last line.")
	_check(not DialogueManager.cursor_released(), "Closing dialogue should capture the mouse again.")

	await _stand_at(player, veil)
	_check(interactor.get_target() == veil, "Standing at the informant should offer that conversation.")
	interactor.try_interact()
	await get_tree().process_frame
	for _i in 3:
		await get_tree().process_frame
	_check(DialogueManager.is_open() and DialogueManager.line().contains("Siphon"), "An active gig should open the Veil's pitch.")
	_check(DialogueManager.choice_count() == 2, "The informant should offer a siphon or a delay.")
	var clicked := await _click_choice(dialogue, 1)
	_check(clicked, "A dialogue choice should have a clickable rect.")
	_check(not DialogueManager.is_open(), "Clicking a reply should dismiss the informant.")
	_check(QuestManager.state_name(&"cracked_conduit") == "active", "Leaving the decision for the stone should keep the gig active.")

	await _stand_at(player, mason)
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.line().contains("Brace it"), "The keeper should still be waiting on the brace.")
	await _tap_key(KEY_1)
	_check(DialogueManager.line().contains("Warm gold"), "Bracing from the conversation should describe the gold.")
	await _press_action(&"interact")
	_check(not DialogueManager.is_open(), "The brace line should close.")
	_check(QuestManager.state_name(&"cracked_conduit") == "completed", "Bracing should complete the gig.")
	_check(QuestManager.outcome_id(&"cracked_conduit") == "stabilized", "The outcome should be recorded as stabilized.")
	_check(QuestManager.get_flag(&"conduit_outcome") == "stabilized", "The world flag should record the brace.")
	_check(is_equal_approx(FactionManager.get_reputation(&"masons"), 16.0), "Bracing should raise the Masons.")
	_check(is_equal_approx(FactionManager.get_reputation(&"city_watch"), 6.0), "Bracing should nudge the Watch.")
	_check(is_equal_approx(FactionManager.get_reputation(&"veil_guild"), -6.0), "Bracing should cost Veil standing.")
	_check(conduit.outcome() == "stabilized", "The conduit should wear the stabilized state.")
	_check(not conduit.is_flickering() and not conduit.cracks_visible(), "A brace should steady the light and close the cracks.")
	_check(conduit.get_node("Inlay").visible and not conduit.get_node("Cap").visible, "The brace should show the gold inlay, not the Watch cap.")
	var gold := (conduit.get_node("Light") as OmniLight3D).light_color
	_check(gold.r > 0.9 and gold.g > 0.6 and gold.b < 0.5, "Stabilized light should be warm gold.")

	await _stand_at(player, mason)
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.line().contains("Warm gold") and DialogueManager.line().contains("standing"), "The keeper should react to the brace and the new standing.")
	await _press_action(&"interact")

	await _press_action(&"toggle_journal")
	var journal := level.get_node("HUD/Standings")
	var journal_text := (journal.get_node("Readout") as Label).text
	_check(journal.visible, "J should open the journal.")
	_check(DialogueManager.cursor_released(), "The journal should free the mouse.")
	_check(journal_text.contains("The Cracked Conduit") and journal_text.contains("Braced for the Masons"), "The journal should record the gig and its outcome.")
	_check(journal_text.contains("Masons' Guild") and journal_text.contains("+16"), "The journal should list standings.")
	await _press_action(&"toggle_journal")
	_check(not journal.visible, "J should close the journal.")
	await _press_action(&"toggle_standings")
	_check(journal.visible, "F1 should open the same journal.")
	await _press_action(&"toggle_standings")
	_check(not journal.visible and not DialogueManager.cursor_released(), "Closing the journal should capture the mouse.")
	for _i in 2:
		await get_tree().process_frame
	_check_ignores_mouse(level.get_node("HUD"))

	await _until_ready(melee, player.get_node("SpellCaster") as SpellCaster)
	enemy_stats.heal(1000.0)
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.4, 6.0)
	var rig := player.get_node("CameraRig") as Node3D
	var forward := -rig.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	player.get_node("Visual").rotation.y = Facing.yaw_toward(forward)
	enemy.global_position = player.global_position + forward * 1.15
	enemy.velocity = Vector3.ZERO
	for _i in 4:
		await get_tree().physics_frame
	var before_click := enemy_stats.current_health
	await _click_attack()
	for _i in 22:
		await get_tree().physics_frame
	_check(before_click - enemy_stats.current_health > 2.0, "Left click should still attack after dialogue closes.")

	FactionManager.reset_reputation()
	QuestManager.reset()
	for _i in 3:
		await get_tree().process_frame
	_check(QuestManager.get_flag(&"conduit_outcome") == "", "Reset should clear the conduit flag.")
	_check(conduit.outcome() == "" and conduit.is_flickering() and conduit.cracks_visible(), "Reset should return the conduit to the cracked flicker.")

	await _stand_at(player, mason)
	interactor.try_interact()
	await get_tree().process_frame
	await _tap_key(KEY_1)
	await _press_action(&"interact")
	_check(QuestManager.state_name(&"cracked_conduit") == "active", "The gig should be offerable again after a reset.")

	await _stand_at(player, conduit)
	_check(interactor.get_target() == conduit, "Standing at the conduit should offer the working.")
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.choice_count() == 3, "The conduit should offer three workings.")
	_check(DialogueManager.choice_text(1).contains("Siphon"), "The second working should be the Veil's siphon.")
	await _tap_joy(JOY_BUTTON_DPAD_DOWN)
	await _tap_joy(JOY_BUTTON_A)
	_check(DialogueManager.line().contains("Violet"), "Gamepad confirm should siphon the conduit.")
	await _press_action(&"interact")
	_check(not DialogueManager.is_open(), "The siphon line should close.")
	_check(QuestManager.get_flag(&"conduit_outcome") == "siphoned", "The world flag should record the siphon.")
	_check(QuestManager.outcome_id(&"cracked_conduit") == "siphoned", "The journal outcome should be the siphon.")
	_check(is_equal_approx(FactionManager.get_reputation(&"veil_guild"), 16.0), "Siphoning should raise the Veil.")
	_check(is_equal_approx(FactionManager.get_reputation(&"city_watch"), -12.0), "Siphoning should anger the Watch.")
	_check(is_equal_approx(FactionManager.get_reputation(&"masons"), -8.0), "Siphoning should cost the Masons.")
	_check(conduit.is_flickering() and conduit.cracks_visible(), "A siphon should leave the crack flickering.")
	var violet := (conduit.get_node("Light") as OmniLight3D).light_color
	_check(violet.b > violet.r and violet.b > 0.7, "Siphoned light should be violet.")

	await _talk_and_expect(player, interactor, veil, "workshops")
	await _talk_and_expect(player, interactor, mason, "still cracked")
	await _talk_and_expect(player, interactor, watch, "unlicensed")

	FactionManager.reset_reputation()
	QuestManager.reset()
	for _i in 2:
		await get_tree().process_frame
	_check(is_equal_approx(FactionManager.get_reputation(&"masons"), 0.0), "Standings should be clear again before the defeat check.")
	_check(is_equal_approx(FactionManager.get_reputation(&"city_watch"), 0.0), "The Watch should be neutral again before the defeat check.")
	_check(is_equal_approx(FactionManager.get_reputation(&"veil_guild"), 0.0), "The Veil should be neutral again before the defeat check.")


## New district pockets, the three extra archetypes, and leash so fights stay
## out of the piazza dialogue square.
func _check_district_and_archetypes(level: Node, player: CharacterBody3D) -> void:
	_check(level.get_node_or_null("District/MasonsYard") != null, "The Masons' yard should be connected west of the piazza.")
	_check(level.get_node_or_null("District/CanalWalk") != null, "The canal walk should be connected east of the piazza.")
	_check(level.get_node_or_null("District/BackSquare") != null, "The back square should be connected south of the piazza.")
	_check(level.get_node_or_null("District/WestStreet") != null, "A west street should join the piazza to the yard.")
	_check(level.get_node_or_null("District/EastStreet") != null, "An east street should join the piazza to the canal.")
	_check(level.get_node_or_null("District/SouthStreet") != null, "A south street should join the piazza to the underpass.")
	_check(level.get_node_or_null("NPCs/MasonKeeper") != null and level.get_node_or_null("NPCs/VeilInformant") != null and level.get_node_or_null("NPCs/WatchOfficer") != null, "District expansion should leave the three piazza contacts in place.")
	_check(get_tree().get_nodes_in_group("enemy_alchemist").size() >= 1, "An alchemist caster should be in the district.")
	_check(get_tree().get_nodes_in_group("enemy_enforcer").size() >= 1, "A kiln warden enforcer should be in the district.")
	_check(get_tree().get_nodes_in_group("enemy_skirmisher").size() >= 2, "A skirmisher pair should hold the back square.")

	player.global_position = Vector3(-22.0, 0.45, 4.5)
	player.velocity = Vector3.ZERO
	for _i in 8:
		await get_tree().physics_frame
	_check(player.global_position.y > -0.2, "The west street should stay walkable.")
	player.global_position = Vector3(22.0, 0.45, 3.0)
	for _i in 8:
		await get_tree().physics_frame
	_check(player.global_position.y > -0.2, "The east street should stay walkable.")
	player.global_position = Vector3(0.0, 0.45, 21.0)
	for _i in 8:
		await get_tree().physics_frame
	_check(player.global_position.y > -0.2, "The south underpass should stay walkable.")

	var warden := level.get_node("Encounters/KilnWarden") as CharacterBody3D
	var caster := level.get_node("Encounters/CanalAlchemist") as CharacterBody3D
	var flanker := level.get_node("Encounters/SkirmisherA") as CharacterBody3D

	# Pull the canal caster toward the piazza, then confirm the home leash
	# walks it back instead of letting it idle in the dialogue square.
	var home: Vector3 = caster.home_position()
	# East opening is a clear lane; the stall and crates sit farther west.
	caster.global_position = Vector3(16.0, 0.4, 3.0)
	caster.set_physics_process(true)
	player.global_position = Vector3(0.0, 0.4, 8.0)
	player.velocity = Vector3.ZERO
	var start_home := Vector3(16.0 - home.x, 0.0, 3.0 - home.z).length()
	for _i in 180:
		await get_tree().physics_frame
	_check(is_instance_valid(caster), "The canal caster should still exist during the leash check.")
	if is_instance_valid(caster):
		var home_flat := Vector3(caster.global_position.x - home.x, 0.0, caster.global_position.z - home.z)
		_check(caster.is_leashing() or home_flat.length() < start_home - 1.0, "A leashed caster should return toward its canal post, not the piazza.")
		_check(caster.global_position.x > 17.5, "The canal caster should walk back out of the piazza.")

	if is_instance_valid(caster):
		caster.global_position = home
		caster.velocity = Vector3.ZERO
	await _check_archetype_fight(level, player, warden, false)
	await _check_archetype_fight(level, player, caster, true)
	await _check_archetype_fight(level, player, flanker, false)

	FactionManager.reset_reputation()
	QuestManager.reset()


func _check_archetype_fight(level: Node, player: CharacterBody3D, enemy: CharacterBody3D, ranged: bool) -> void:
	_check(enemy != null, "Expected district enemy is missing.")
	if enemy == null:
		return
	var stats := enemy.get_node("Stats") as StatsComponent
	var bar := enemy.get_node_or_null("HealthBar") as HealthBar3D
	_check(bar != null, "%s should carry a health bar." % enemy.name)
	enemy.set_physics_process(false)
	enemy.velocity = Vector3.ZERO
	var stand := enemy.global_position
	player.global_position = stand + Vector3(0.0, 0.15, 2.4)
	player.velocity = Vector3.ZERO
	var before := stats.current_health
	stats.take_damage(9.0)
	await get_tree().physics_frame
	_check(stats.current_health < before, "%s should take damage." % enemy.name)
	_check(bar != null and bar.visible, "%s health bar should show after a hit." % enemy.name)

	var player_stats := player.get_node("Stats") as StatsComponent
	player_stats.heal(1000.0)
	if ranged:
		var shot := enemy.get_node("Ranged") as RangedAttack
		_check(shot != null and shot.try_attack(), "%s should be able to fire." % enemy.name)
		var saw_bolt := false
		for _i in 80:
			await get_tree().physics_frame
			if _scene_has_projectile():
				saw_bolt = true
			if saw_bolt or player_stats.current_health < player_stats.max_health - 0.5:
				break
		_check(saw_bolt or player_stats.current_health < player_stats.max_health - 0.5, "%s should launch a projectile or hit the player." % enemy.name)
	else:
		var melee := enemy.get_node("Melee") as MeleeAttack
		player.global_position = enemy.global_position + Vector3(0.0, 0.15, 1.2)
		enemy.get_node("Visual").rotation.y = Facing.yaw_toward(player.global_position - enemy.global_position)
		for _i in 4:
			await get_tree().physics_frame
		_check(melee.try_attack(), "%s should be able to swing." % enemy.name)
		var windup_frames := 70 if enemy.get("role") == 2 else 28
		for _i in windup_frames:
			await get_tree().physics_frame
		_check(player_stats.current_health < player_stats.max_health - 0.5, "%s should damage the player." % enemy.name)

	stats.take_damage(1000.0)
	await get_tree().physics_frame
	_check(stats.is_dead(), "%s should die when health is gone." % enemy.name)
	for _i in 4:
		await get_tree().physics_frame


func _scene_has_projectile() -> bool:
	var host := get_tree().current_scene
	if host == null:
		host = get_tree().root
	for node in host.find_children("*", "Area3D", true):
		if node is Projectile:
			return true
	return false


func _talk_and_expect(player: CharacterBody3D, interactor: Interactor, npc: Node3D, fragment: String) -> void:
	await _stand_at(player, npc)
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.is_open() and DialogueManager.line().to_lower().contains(fragment.to_lower()), "%s should react with '%s'." % [npc.name, fragment])
	await _press_action(&"interact")
	_check(not DialogueManager.is_open(), "%s's reaction should close." % npc.name)


func _stand_at(player: CharacterBody3D, target: Node3D) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = target.global_position + Vector3(0.0, 0.35, 1.7)
	player.get_node("Visual").rotation.y = Facing.yaw_toward(Vector3(0, 0, -1))
	for _i in 8:
		await get_tree().physics_frame


func _tap_key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = code
	ev.physical_keycode = code
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.pressed = false
	up.keycode = code
	up.physical_keycode = code
	Input.parse_input_event(up)
	await get_tree().process_frame


func _tap_joy(button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var up := InputEventJoypadButton.new()
	up.button_index = button
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _click_choice(dialogue: Node, index: int) -> bool:
	if not dialogue.has_method("choice_rect"):
		return false
	var rect: Rect2 = dialogue.call("choice_rect", index)
	if rect.size.x < 8.0 or rect.size.y < 8.0:
		return false
	var center := rect.position + rect.size * 0.5
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = center
	ev.global_position = center
	get_viewport().push_input(ev)
	await get_tree().process_frame
	return true


func _click_attack() -> void:
	var center := get_viewport().get_visible_rect().size * 0.5
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = center
	ev.global_position = center
	get_viewport().push_input(ev)
	await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = center
	up.global_position = center
	get_viewport().push_input(up)
	await get_tree().process_frame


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


func _check_alchemy_enchant_and_gig(level: Node, player: CharacterBody3D) -> void:
	_check(level.get_node_or_null("AlchemyBench") != null, "The piazza should have an Alchemist's Bench.")
	_check(level.get_node_or_null("Runeforge") != null, "The Masons' yard should have a Runeforge.")
	_check(level.get_node_or_null("KilnNotice") != null, "The kiln tithe notice should stand in the yard.")
	_check(level.get_node_or_null("CanalLock") != null, "The canal lockbox should be on the canal walk.")
	_check(level.get_node_or_null("BackStash") != null, "The back-square stash should be placed.")
	_check(get_tree().get_nodes_in_group("harvest_node").size() >= 4, "Harvest nodes should dot the district.")

	Satchel.reset()
	Satchel.add_reagent(&"canal_moss", 2)
	Satchel.add_reagent(&"conduit_shard", 2)
	Satchel.add_reagent(&"kiln_ash", 2)
	Satchel.add_reagent(&"veil_nectar", 2)
	var preview := Satchel.preview(&"canal_moss", &"conduit_shard")
	_check(str(preview.get("name", "")) == "Sunleaf Tonic", "Moss and shard should preview Sunleaf Tonic.")
	var flask := Satchel.brew(&"canal_moss", &"conduit_shard")
	_check(not flask.is_empty() and Satchel.flasks.size() == 1, "Brewing should produce a flask.")
	var stats := player.get_node("Stats") as StatsComponent
	stats.take_damage(40.0)
	var hurt := stats.current_health
	player.get_node("FlaskBelt").call("try_use")
	_check(stats.current_health > hurt + 10.0, "Drinking Sunleaf Tonic should heal.")

	_check(Satchel.craft_rune(&"siphon_strike"), "Siphon Strike should bind when reagents remain.")
	_check(Satchel.has_rune(&"siphon_strike"), "The sword rune should stay equipped.")
	stats.current_mana = 10.0
	var dummy := get_tree().get_first_node_in_group("enemy") as CharacterBody3D
	if dummy != null:
		var hurtbox := dummy.get_node("Hurtbox") as Hurtbox
		player._on_melee_hit(25.0, hurtbox)
		_check(stats.current_mana > 14.0, "Siphon Strike should restore mana on a melee hit.")

	# Faction perk: brace-level mason standing cheapens a two-ash rune.
	FactionManager.reset_reputation()
	var cost_before := Satchel.rune_cost(&"cinderwake")
	FactionManager.add_reputation(&"masons", 16.0)
	_check(FactionManager.standing_tier(&"masons") == "trusted", "Masons at +16 should read as Trusted.")
	_check(FactionManager.has_perk(&"masons"), "Trusted Masons should unlock the Runeforge perk.")
	var cost_after := Satchel.rune_cost(&"cinderwake")
	_check(int(cost_after.get(&"kiln_ash", 0)) < int(cost_before.get(&"kiln_ash", 2)), "The Masons perk should cheapen rune costs.")

	FactionManager.add_reputation(&"veil_guild", 16.0)
	_check(FactionManager.has_perk(&"veil_guild"), "Trusted Veil should unlock the catalyst perk.")
	FactionManager.add_reputation(&"city_watch", 16.0)
	_check(FactionManager.has_perk(&"city_watch"), "Trusted Watch should unlock the lantern perk.")
	player.global_position = Vector3(0.0, 0.4, 6.0)
	stats.current_health = 40.0
	stats.current_mana = 10.0
	for _i in 30:
		await get_tree().physics_frame
	_check(stats.current_health > 40.5, "Watch perk should speed health recovery in the piazza.")

	# Second gig: settle the conduit, recover clues, pick a mason ending.
	QuestManager.reset()
	QuestManager.start_quest(&"cracked_conduit")
	QuestManager.complete_quest(&"cracked_conduit", &"stabilized")
	QuestManager.set_flag(&"conduit_outcome", "stabilized")
	var kiln := level.get_node("KilnNotice") as KilnTithe
	await _stand_at(player, kiln)
	var interactor := player.get_node("Visual/Interactor") as Interactor
	_check(interactor.get_target() == kiln, "Standing at the kiln should offer the tithe notice.")
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.is_open(), "The kiln notice should open.")
	await _tap_key(KEY_1)
	_check(QuestManager.state_name(&"kiln_tithe") == "active", "Taking the notice should start The Kiln Tithe.")
	await _press_action(&"interact")

	var canal := level.get_node("CanalLock") as KilnTithe
	await _stand_at(player, canal)
	interactor.try_interact()
	await get_tree().process_frame
	_check(QuestManager.get_flag(&"kiln_canal") == "found", "The canal lockbox should count as found.")
	await _press_action(&"interact")

	var stash := level.get_node("BackStash") as KilnTithe
	await _stand_at(player, stash)
	interactor.try_interact()
	await get_tree().process_frame
	_check(QuestManager.get_flag(&"kiln_stash") == "found", "The back-square stash should count as found.")
	await _press_action(&"interact")

	await _stand_at(player, kiln)
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.choice_count() == 3, "The kiln should offer three endings.")
	await _tap_key(KEY_1)
	_check(QuestManager.state_name(&"kiln_tithe") == "completed", "Restoring the tithe should complete the gig.")
	_check(QuestManager.get_flag(&"kiln_outcome") == "restored", "The mason ending should write the restored flag.")
	if DialogueManager.is_open():
		DialogueManager.dismiss()
	await get_tree().process_frame

	await _press_action(&"toggle_journal")
	var journal_text := (level.get_node("HUD/Standings/Readout") as Label).text
	_check(journal_text.contains("The Kiln Tithe") and (journal_text.contains("Trusted") or journal_text.contains("allied") or journal_text.contains("Allied")), "The journal should show the new gig and standing tiers.")
	_check(journal_text.contains("Perk:"), "The journal should list active faction perks.")
	await _press_action(&"toggle_journal")

	# Panels must release combat clicks after they close.
	Satchel.discover_bench()
	AlchemyUi.open_panel()
	await get_tree().process_frame
	_check(AlchemyUi.is_panel_open(), "The alchemy panel should open.")
	AlchemyUi.close_panel()
	await get_tree().process_frame
	_check(not DialogueManager.cursor_released(), "Closing alchemy should recapture the mouse.")
	_check_ignores_mouse(level.get_node("HUD/Alchemy"))
	Satchel.discover_forge()
	EnchantUi.open_panel()
	await get_tree().process_frame
	EnchantUi.close_panel()
	await get_tree().process_frame
	_check(not DialogueManager.cursor_released(), "Closing the Runeforge should recapture the mouse.")
	_check_ignores_mouse(level.get_node("HUD/Enchant"))

	var melee := player.get_node("Melee") as MeleeAttack
	var enemy := get_tree().get_first_node_in_group("enemy") as CharacterBody3D
	if enemy != null:
		var enemy_stats := enemy.get_node("Stats") as StatsComponent
		enemy_stats.heal(1000.0)
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(0.0, 0.4, 6.0)
		var rig := player.get_node("CameraRig") as Node3D
		var forward := -rig.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		player.get_node("Visual").rotation.y = Facing.yaw_toward(forward)
		enemy.set_physics_process(false)
		enemy.global_position = player.global_position + forward * 1.15
		enemy.velocity = Vector3.ZERO
		await _until_ready(melee, player.get_node("SpellCaster") as SpellCaster)
		for _i in 4:
			await get_tree().physics_frame
		var before := enemy_stats.current_health
		await _click_attack()
		for _i in 22:
			await get_tree().physics_frame
		_check(before - enemy_stats.current_health > 2.0, "Left click should still attack after alchemy and enchanting panels close.")
		Input.action_release("attack")
		await _until_ready(melee, player.get_node("SpellCaster") as SpellCaster)
	FactionManager.reset_reputation()
	QuestManager.reset()
	Satchel.reset()


func _check_woodland(level: Node, player: CharacterBody3D) -> void:
	_check(level.get_node_or_null("OpenWorld") != null, "The open world should sit beyond the city walls.")
	_check(level.get_node_or_null("OpenWorld/Landmarks/AmberpineLodge") != null, "Amberpine Lodge should stand in the redwoods.")
	_check(level.get_node_or_null("OpenWorld/Landmarks/OldSawmill") != null, "The old sawmill should stand by the river.")
	_check(level.get_node_or_null("OpenWorld/Landmarks/HeartwoodShrine") != null, "The Heartwood Shrine should stand deeper in the forest.")
	_check(level.get_node_or_null("OpenWorld/Landmarks/HighRidge") != null, "The high ridge overlook should be reachable.")
	_check(level.get_node_or_null("District/RoadNorthEast") != null, "A north-east road should leave the city gate.")
	_check(level.get_node_or_null("HUD/Compass") != null, "The compass wayfinder should be on the HUD.")
	_check((level.get_node("HUD/Compass") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "The compass must ignore the mouse.")
	_check(level.get_node_or_null("NPCs/Forester") != null, "Lira Thorn should keep Amberpine Lodge.")
	_check(level.get_node_or_null("NPCs/TimberFactor") != null, "Bram Oakcut should stand at the lodge.")
	_check(level.get_node_or_null("NPCs/VeilScout") != null, "Nessa Reed should watch the sawmill.")
	_check(get_tree().get_nodes_in_group("enemy_golem").size() >= 1, "A mossbark golem should guard the shrine.")
	_check(get_tree().get_nodes_in_group("enemy_stalker").size() >= 2, "Timber stalkers should hold the mill and creek.")
	_check(get_tree().get_nodes_in_group("enemy_druid").size() >= 1, "A bramble caster should hold the deep woods.")

	var world := level.get_node("OpenWorld") as OpenWorld
	player.global_position = Vector3(38.0, 0.45, -24.0)
	player.velocity = Vector3.ZERO
	for _i in 10:
		await get_tree().physics_frame
	_check(player.global_position.y > -0.4, "The north-east gate road should stay walkable.")
	player.global_position = world.stand_at(38.0, -32.0, 0.45)
	for _i in 10:
		await get_tree().physics_frame
	_check(player.global_position.y > -0.6, "The woodland trail beyond the gate should stay walkable.")
	player.global_position = world.stand_at(8.0, -78.0, 0.5)
	for _i in 10:
		await get_tree().physics_frame
	_check(player.global_position.distance_to(world.stand_at(8.0, -78.0, 0.5)) < 3.0, "The player should be able to stand at Amberpine Lodge.")

	var golem := level.get_node("Encounters/MossbarkGolem") as CharacterBody3D
	var stalker := level.get_node("Encounters/TimberStalkerA") as CharacterBody3D
	var druid := level.get_node("Encounters/BrambleCaster") as CharacterBody3D

	var home: Vector3 = stalker.home_position()
	stalker.global_position = world.stand_at(20.0, -50.0, 0.4)
	stalker.set_physics_process(true)
	player.global_position = world.stand_at(8.0, -78.0, 0.45)
	player.velocity = Vector3.ZERO
	var start_home := Vector3(stalker.global_position.x - home.x, 0.0, stalker.global_position.z - home.z).length()
	for _i in 180:
		await get_tree().physics_frame
	_check(is_instance_valid(stalker), "The timber stalker should still exist during the leash check.")
	if is_instance_valid(stalker):
		var home_flat := Vector3(stalker.global_position.x - home.x, 0.0, stalker.global_position.z - home.z)
		_check(stalker.is_leashing() or home_flat.length() < start_home - 1.0, "A leashed stalker should return toward the mill, not the lodge.")
		stalker.global_position = home
		stalker.velocity = Vector3.ZERO

	await _check_archetype_fight(level, player, golem, false)
	await _check_archetype_fight(level, player, stalker, false)
	await _check_archetype_fight(level, player, druid, true)

	_check(level.get_node_or_null("ResinShrine") != null, "Heartwood resin should grow near the shrine.")
	_check(level.get_node_or_null("PineMill") != null, "Amber pine should grow near the sawmill.")
	Satchel.reset()
	Satchel.add_reagent(&"heartwood_resin", 2)
	Satchel.add_reagent(&"amber_pine", 2)
	var preview := Satchel.preview(&"heartwood_resin", &"amber_pine")
	_check(str(preview.get("name", "")) == "Heartwood Draught", "Resin and pine should preview Heartwood Draught.")
	var flask := Satchel.brew(&"heartwood_resin", &"amber_pine")
	_check(not flask.is_empty(), "Woodland reagents should brew a flask.")
	_check(Satchel.craft_rune(&"sylvan_stride") or Satchel.can_craft_rune(&"heartwood_ward"), "Woodland runes should be bindable from forest reagents.")
	Satchel.add_reagent(&"amber_pine", 2)
	Satchel.add_reagent(&"heartwood_resin", 1)
	_check(Satchel.craft_rune(&"heartwood_ward"), "Heartwood Ward should bind.")
	_check(Satchel.has_rune(&"heartwood_ward"), "The heartwood sword rune should stay equipped.")

	QuestManager.reset()
	var lodge := level.get_node("LodgeBoard") as HeartwoodClaim
	await _stand_at(player, lodge)
	var interactor := player.get_node("Visual/Interactor") as Interactor
	_check(interactor.get_target() == lodge, "Standing at the lodge board should offer the claim.")
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.is_open(), "The lodge board should open.")
	await _tap_key(KEY_1)
	_check(QuestManager.state_name(&"heartwood_claim") == "active", "Taking the claim should start The Heartwood Claim.")
	await _press_action(&"interact")

	var mill := level.get_node("SawmillMark") as HeartwoodClaim
	await _stand_at(player, mill)
	interactor.try_interact()
	await get_tree().process_frame
	_check(QuestManager.get_flag(&"heartwood_mill") == "found", "The sawmill should count as marked.")
	await _press_action(&"interact")

	var river := level.get_node("RiverMark") as HeartwoodClaim
	await _stand_at(player, river)
	interactor.try_interact()
	await get_tree().process_frame
	_check(QuestManager.get_flag(&"heartwood_river") == "found", "The river crossing should count as marked.")
	await _press_action(&"interact")

	var shrine := level.get_node("ShrineMark") as HeartwoodClaim
	await _stand_at(player, shrine)
	interactor.try_interact()
	await get_tree().process_frame
	_check(QuestManager.get_flag(&"heartwood_shrine") == "found", "The shrine should count as marked.")
	await _press_action(&"interact")

	await _stand_at(player, lodge)
	interactor.try_interact()
	await get_tree().process_frame
	_check(DialogueManager.choice_count() == 3, "The lodge should offer three Heartwood endings.")
	await _tap_key(KEY_1)
	_check(QuestManager.state_name(&"heartwood_claim") == "completed", "Harvesting the claim should complete the gig.")
	_check(QuestManager.get_flag(&"heartwood_outcome") == "harvested", "The mason ending should write the harvested flag.")
	if DialogueManager.is_open():
		DialogueManager.dismiss()
	await get_tree().process_frame

	await _press_action(&"toggle_journal")
	var journal_text := (level.get_node("HUD/Standings/Readout") as Label).text
	_check(journal_text.contains("The Heartwood Claim"), "The journal should record the woodland gig.")
	await _press_action(&"toggle_journal")
	_check_ignores_mouse(level.get_node("HUD"))
	FactionManager.reset_reputation()
	QuestManager.reset()
	Satchel.reset()


func _check_respawn_persistence(level: Node, player: CharacterBody3D) -> void:
	QuestManager.start_quest(&"cracked_conduit")
	QuestManager.complete_quest(&"cracked_conduit", &"siphoned")
	FactionManager.add_reputation(&"veil_guild", 8.0)
	Satchel.add_reagent(&"veil_nectar", 3)
	if Satchel.flasks.is_empty():
		Satchel.add_reagent(&"canal_moss", 1)
		Satchel.add_reagent(&"kiln_ash", 1)
		Satchel.brew(&"canal_moss", &"kiln_ash")
	if not Satchel.has_rune(&"gale_step"):
		Satchel.add_reagent(&"canal_moss", 2)
		Satchel.craft_rune(&"gale_step")
	var quest_before := QuestManager.state_name(&"cracked_conduit")
	var veil_before := FactionManager.get_reputation(&"veil_guild")
	var nectar_before := Satchel.reagent_count(&"veil_nectar")
	var flasks_before := Satchel.flasks.size()
	var rune_before := Satchel.cloak_rune
	var stats := player.get_node("Stats") as StatsComponent
	stats.take_damage(10000.0)
	await get_tree().process_frame
	_check(stats.is_dead(), "The persistence check needs a real death.")
	if player.has_method("respawn_at_fountain"):
		player.call("respawn_at_fountain")
	for _i in 8:
		await get_tree().physics_frame
	_check(not stats.is_dead(), "Respawn should revive the player.")
	_check(is_equal_approx(stats.current_health, stats.max_health), "Respawn should restore full health.")
	_check(is_equal_approx(stats.current_mana, stats.max_mana), "Respawn should restore full mana.")
	_check(player.global_position.distance_to(Vector3(0.0, 0.35, 8.0)) < 1.2, "Respawn should return the player to the fountain.")
	_check(QuestManager.state_name(&"cracked_conduit") == quest_before, "Death should keep quest progress.")
	_check(is_equal_approx(FactionManager.get_reputation(&"veil_guild"), veil_before), "Death should keep faction standings.")
	_check(Satchel.reagent_count(&"veil_nectar") == nectar_before, "Death should keep reagents.")
	_check(Satchel.flasks.size() == flasks_before, "Death should keep brewed flasks.")
	_check(Satchel.cloak_rune == rune_before, "Death should keep enchantments.")
	_check(get_tree().get_nodes_in_group("enemy").size() >= 1, "Respawn should restore enemy encounters.")
	_check(level.get_node_or_null("Homunculus") != null, "The piazza homunculus should return after a respawn.")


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
