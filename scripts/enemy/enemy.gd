extends CharacterBody3D
## A small state machine shared by melee and ranged fighters.
##
## Idle until the player walks into [member aggro_range], then fight until
## the player leaves [member leash_range] or the fighter is pulled farther
## than [member home_leash_range] from its spawn. Leashing walks the body
## home so encounter pockets stay out of the central piazza.
##
## [member role] picks the tactics: a bruiser closes and swings, a caster
## holds range and shoots, an enforcer telegraphs a wide slow swing, and a
## skirmisher circles. Combat still goes through [MeleeAttack] or
## [RangedAttack], which can play an optional AnimationPlayer clip.
##
## There is no navigation mesh yet: they walk in a straight line and can get
## stuck on a fountain or a crate. Pathfinding is a later system.
##
## On death the faction board is told. The scene's [member faction_id] decides
## who loses standing and which rivals are pleased.

enum State { IDLE, CHASE, ATTACK, STAGGER, RETURN, DEAD }
enum Role { BRUISER, CASTER, ENFORCER, SKIRMISHER }

@export var role: Role = Role.BRUISER
@export var archetype: StringName = &"bruiser"
@export var move_speed: float = 3.2
@export var acceleration: float = 18.0
@export var rotation_speed: float = 10.0
@export var aggro_range: float = 8.0
@export var leash_range: float = 16.0
@export var home_leash_range: float = 14.0
@export var attack_range: float = 1.5
@export var preferred_range: float = 9.0
@export var retreat_range: float = 4.2
@export var stagger_time: float = 0.34
@export var knockback_scale: float = 1.0
@export var damage_taken_scale: float = 1.0
@export var faction_id: StringName = &"veil_guild"
@export var standing_loss_on_defeat: float = -15.0
@export var rival_gain_on_defeat: float = 5.0
@export var strafe_sign: float = 1.0

@onready var visual: Node3D = $Visual
@onready var stats: StatsComponent = $Stats
@onready var melee: MeleeAttack = get_node_or_null("Melee") as MeleeAttack
@onready var ranged: RangedAttack = get_node_or_null("Ranged") as RangedAttack
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_flash: HitFlash = $HitFlash
@onready var body_shape: CollisionShape3D = $CollisionShape3D

var _state: State = State.IDLE
var _stagger_left := 0.0
var _player: Node3D
var _home := Vector3.ZERO
var _strafe_flip := 1.0
var _health_bar: HealthBar3D
var _telegraph: MeshInstance3D


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("enemy_%s" % String(archetype))
	if role == Role.SKIRMISHER:
		add_to_group("skirmisher")
	_home = global_position
	stats.died.connect(_on_died)
	hurtbox.hit_received.connect(hit_flash.flash)
	hurtbox.hit_received.connect(_on_hurt)
	if melee != null:
		melee.attack_finished.connect(_on_attack_finished)
		melee.attack_started.connect(_on_melee_started)
	if ranged != null:
		ranged.attack_finished.connect(_on_attack_finished)
		ranged.attack_started.connect(_on_ranged_started)
	_ensure_health_bar()
	_build_telegraph()
	if absf(strafe_sign) < 0.01:
		_strafe_flip = 1.0 if (get_instance_id() % 2 == 0) else -1.0
	else:
		_strafe_flip = signf(strafe_sign)


func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	var player := _find_player()
	var to_player := Vector3.ZERO
	var distance := INF
	if player != null:
		to_player = player.global_position - global_position
		to_player.y = 0.0
		distance = to_player.length()

	match _state:
		State.IDLE:
			_tick_idle(delta, distance)
		State.CHASE:
			_tick_chase(delta, player, to_player, distance)
		State.ATTACK:
			_tick_attack(delta, to_player)
		State.STAGGER:
			_tick_stagger(delta)
		State.RETURN:
			_tick_return(delta)

	move_and_slide()
	_tick_telegraph()


func home_position() -> Vector3:
	return _home


func is_leashing() -> bool:
	return _state == State.RETURN


func filter_incoming_hit(amount: float, _source: Node, _at: Vector3) -> float:
	return amount * damage_taken_scale


func _tick_idle(delta: float, distance: float) -> void:
	_brake(delta)
	var home_flat := Vector3(global_position.x - _home.x, 0.0, global_position.z - _home.z)
	if home_flat.length() > 0.6:
		_begin_return()
		return
	if _should_aggro(distance):
		_state = State.CHASE
		if _health_bar != null:
			_health_bar.reveal()


func _tick_chase(delta: float, player: Node3D, to_player: Vector3, distance: float) -> void:
	if player == null or _should_leash(distance):
		_begin_return()
		_brake(delta)
		return
	match role:
		Role.CASTER:
			_tick_caster_chase(delta, to_player, distance)
		Role.SKIRMISHER:
			_tick_skirmisher_chase(delta, to_player, distance)
		_:
			_tick_melee_chase(delta, to_player, distance)


func _tick_melee_chase(delta: float, to_player: Vector3, distance: float) -> void:
	if distance <= attack_range:
		_brake(delta)
		Facing.rotate_toward(visual, to_player, rotation_speed, delta)
		if _can_strike():
			_state = State.ATTACK
			_try_strike()
		return
	var direction := to_player / distance
	_steer(direction, move_speed, delta)
	Facing.rotate_toward(visual, direction, rotation_speed, delta)


func _tick_caster_chase(delta: float, to_player: Vector3, distance: float) -> void:
	Facing.rotate_toward(visual, to_player, rotation_speed, delta)
	if distance < retreat_range:
		var away := -to_player / maxf(distance, 0.001)
		_steer(away, move_speed, delta)
		return
	if distance <= attack_range and distance >= retreat_range * 0.85:
		_brake(delta)
		if _can_strike():
			_state = State.ATTACK
			_try_strike()
		else:
			_strafe(delta, to_player, move_speed * 0.55)
		return
	if distance > preferred_range:
		var direction := to_player / distance
		_steer(direction, move_speed, delta)
		return
	_strafe(delta, to_player, move_speed * 0.7)


func _tick_skirmisher_chase(delta: float, to_player: Vector3, distance: float) -> void:
	var partner_busy := _partner_is_attacking()
	if distance <= attack_range and not partner_busy:
		_brake(delta)
		Facing.rotate_toward(visual, to_player, rotation_speed, delta)
		if _can_strike():
			_state = State.ATTACK
			_try_strike()
		return
	if distance > attack_range + 1.6:
		var direction := to_player / maxf(distance, 0.001)
		var tangent := Vector3(-direction.z, 0.0, direction.x) * _strafe_flip
		var mix := (direction * 0.72 + tangent * 0.55).normalized()
		_steer(mix, move_speed, delta)
		Facing.rotate_toward(visual, direction, rotation_speed, delta)
		return
	_strafe(delta, to_player, move_speed)
	Facing.rotate_toward(visual, to_player, rotation_speed, delta)


func _tick_attack(delta: float, to_player: Vector3) -> void:
	_brake(delta)
	if to_player.length_squared() > 0.0001:
		Facing.rotate_toward(visual, to_player, rotation_speed, delta)


func _tick_stagger(delta: float) -> void:
	_stagger_left -= delta
	velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
	if _stagger_left > 0.0:
		return
	_state = State.CHASE if _find_player() != null else State.IDLE


func _tick_return(delta: float) -> void:
	var to_home := _home - global_position
	to_home.y = 0.0
	var distance := to_home.length()
	if distance <= 0.45:
		global_position.x = _home.x
		global_position.z = _home.z
		_brake(delta)
		_state = State.IDLE
		return
	var direction := to_home / distance
	_steer(direction, move_speed, delta)
	Facing.rotate_toward(visual, direction, rotation_speed, delta)
	var player := _find_player()
	if player != null:
		var to_player := player.global_position - global_position
		to_player.y = 0.0
		if _should_aggro(to_player.length()) and not _should_leash(to_player.length()):
			_state = State.CHASE


## Called by the hurtbox. The shove is horizontal; a small hop sells the hit.
func apply_hit_reaction(impulse: Vector3) -> void:
	velocity.x += impulse.x * knockback_scale
	velocity.z += impulse.z * knockback_scale
	if _state == State.DEAD:
		return
	velocity.y = maxf(velocity.y, 2.0 * knockback_scale)
	_stagger_left = stagger_time
	_state = State.STAGGER
	CombatJuice.shake(0.12)
	if _health_bar != null:
		_health_bar.reveal()


func _drop_reagent() -> void:
	var host := get_tree().current_scene
	if host == null:
		host = get_parent()
	if host == null:
		return
	var id := &"veil_nectar"
	match String(archetype):
		"enforcer":
			id = &"kiln_ash"
		"alchemist":
			id = &"canal_moss"
		"skirmisher":
			id = &"conduit_shard"
		"golem":
			id = &"heartwood_resin"
		"stalker":
			id = &"amber_pine"
		"druid":
			id = &"heartwood_resin"
		_:
			id = &"veil_nectar"
	ReagentPickup.spawn(global_position, id, host)


func _on_attack_finished() -> void:
	if _state != State.ATTACK:
		return
	_hide_telegraph()
	var player := _find_player()
	if player == null:
		_begin_return()
		return
	var flat := player.global_position - global_position
	flat.y = 0.0
	if _should_leash(flat.length()):
		_begin_return()
	else:
		_state = State.CHASE


func _on_melee_started() -> void:
	_show_telegraph(true)


func _on_ranged_started() -> void:
	_show_telegraph(true)


func _on_hurt(_amount: float, _source: Node) -> void:
	if _health_bar != null:
		_health_bar.reveal()


func _can_strike() -> bool:
	if ranged != null:
		return ranged.can_attack()
	if melee != null:
		return melee.can_attack()
	return false


func _try_strike() -> void:
	if ranged != null:
		ranged.try_attack()
		return
	if melee != null:
		melee.try_attack()


func _should_aggro(distance: float) -> bool:
	if distance > aggro_range:
		return false
	var home_flat := Vector3(global_position.x - _home.x, 0.0, global_position.z - _home.z)
	return home_flat.length() <= home_leash_range + 0.5


func _should_leash(player_distance: float) -> bool:
	if player_distance > leash_range:
		return true
	var home_flat := Vector3(global_position.x - _home.x, 0.0, global_position.z - _home.z)
	return home_flat.length() > home_leash_range


func _begin_return() -> void:
	_hide_telegraph()
	_state = State.RETURN


func _strafe(delta: float, to_player: Vector3, speed: float) -> void:
	var distance := to_player.length()
	if distance < 0.001:
		_brake(delta)
		return
	var direction := to_player / distance
	var tangent := Vector3(-direction.z, 0.0, direction.x) * _strafe_flip
	_steer(tangent, speed, delta)


func _partner_is_attacking() -> bool:
	for node in get_tree().get_nodes_in_group("skirmisher"):
		if node == self or not is_instance_valid(node):
			continue
		if node.has_method("is_striking") and node.is_striking():
			return true
		var other_melee := node.get_node_or_null("Melee") as MeleeAttack
		if other_melee != null and other_melee.is_attacking():
			return true
	return false


func is_striking() -> bool:
	if melee != null and melee.is_attacking():
		return true
	if ranged != null and ranged.is_attacking():
		return true
	return false


func _steer(direction: Vector3, speed: float, delta: float) -> void:
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)


func _brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
	velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)


func _find_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		var existing := _player.get_node_or_null("Stats") as StatsComponent
		if existing != null and not existing.is_dead():
			return _player
		_player = null
	_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return null
	var stats_node := _player.get_node_or_null("Stats") as StatsComponent
	if stats_node != null and stats_node.is_dead():
		return null
	return _player


func _ensure_health_bar() -> void:
	_health_bar = get_node_or_null("HealthBar") as HealthBar3D
	if _health_bar != null:
		_health_bar.stats = stats
		return
	_health_bar = HealthBar3D.new()
	_health_bar.name = "HealthBar"
	_health_bar.stats = stats
	var height := 2.05
	if visual != null:
		height = 2.05 * maxf(visual.scale.y, 0.8)
	_health_bar.position = Vector3(0.0, height, 0.0)
	add_child(_health_bar)


func _build_telegraph() -> void:
	_telegraph = MeshInstance3D.new()
	_telegraph.name = "Telegraph"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.height = 0.04
	cylinder.radial_segments = 20
	_telegraph.mesh = cylinder
	_telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.35, 0.18, 0.38)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.4, 0.15)
	mat.emission_energy_multiplier = 1.4
	_telegraph.material_override = mat
	_telegraph.visible = false
	add_child(_telegraph)
	_telegraph.position = Vector3(0.0, 0.04, 0.0)


func _show_telegraph(show_ring: bool) -> void:
	if _telegraph == null:
		return
	_telegraph.visible = show_ring
	var radius := 1.15
	match role:
		Role.ENFORCER:
			radius = 1.85
		Role.CASTER:
			radius = 1.2
		Role.SKIRMISHER:
			radius = 0.9
	if String(archetype) == "golem":
		radius = 2.05
	elif String(archetype) == "stalker":
		radius = 0.95
	_telegraph.scale = Vector3(radius, 1.0, radius)


func _tick_telegraph() -> void:
	if _telegraph == null or not _telegraph.visible:
		return
	var pulse := 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.018)
	_telegraph.scale.x *= pulse / maxf(_telegraph.scale.x / maxf(_telegraph.scale.x, 0.01), 1.0)
	_telegraph.rotate_y(0.04)


func _hide_telegraph() -> void:
	if _telegraph != null:
		_telegraph.visible = false


func _on_died() -> void:
	if _state == State.DEAD:
		return
	_state = State.DEAD
	_hide_telegraph()
	set_physics_process(false)
	CombatJuice.burst(global_position + Vector3(0.0, 1.0, 0.0), Color(0.95, 0.55, 0.25), 14, 4.0)
	CombatJuice.hitstop(0.07)
	CombatJuice.shake(0.28)
	Sfx.play(&"heavy")
	_drop_reagent()
	if faction_id != StringName():
		FactionManager.note_defeat(faction_id, standing_loss_on_defeat, rival_gain_on_defeat)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	body_shape.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	if melee != null and melee.hitbox != null:
		melee.hitbox.deactivate()
	var animator := visual.get_node_or_null("Animator")
	if animator != null and animator.has_method("play_death"):
		animator.play_death()
		var hold := create_tween()
		hold.tween_interval(1.55)
		hold.tween_callback(queue_free)
		return
	var tween := create_tween()
	tween.tween_property(visual, "rotation:z", deg_to_rad(75.0), 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(1.1)
	tween.tween_callback(queue_free)
