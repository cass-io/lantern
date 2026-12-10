extends CharacterBody3D
## A small state machine shared by any melee fighter.
##
## Idle until the player walks into [member aggro_range], chase until they
## are in [member attack_range], then swing. [member leash_range] is a little
## larger than aggro so the fighter doesn't flicker at the boundary.
## There is no navigation mesh yet: they walk in a straight line and can get
## stuck on the fountain. Pathfinding is a later system, not a missing line here.
##
## On death the faction board is told. The scene's [member faction_id] decides
## who loses standing and which rivals are pleased.

enum State { IDLE, CHASE, ATTACK, STAGGER, DEAD }

@export var move_speed: float = 3.2
@export var acceleration: float = 18.0
@export var rotation_speed: float = 10.0
@export var aggro_range: float = 8.0
@export var leash_range: float = 16.0
@export var attack_range: float = 1.5
@export var stagger_time: float = 0.34
@export var faction_id: StringName = &"veil_guild"
@export var standing_loss_on_defeat: float = -15.0
@export var rival_gain_on_defeat: float = 5.0

@onready var visual: Node3D = $Visual
@onready var stats: StatsComponent = $Stats
@onready var melee: MeleeAttack = $Melee
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_flash: HitFlash = $HitFlash
@onready var body_shape: CollisionShape3D = $CollisionShape3D

var _state: State = State.IDLE
var _stagger_left := 0.0
var _player: Node3D


func _ready() -> void:
	add_to_group("enemy")
	stats.died.connect(_on_died)
	hurtbox.hit_received.connect(hit_flash.flash)
	melee.attack_finished.connect(_on_attack_finished)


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

	move_and_slide()


func _tick_idle(delta: float, distance: float) -> void:
	_brake(delta)
	if distance <= aggro_range:
		_state = State.CHASE


func _tick_chase(delta: float, player: Node3D, to_player: Vector3, distance: float) -> void:
	if player == null or distance > leash_range:
		_state = State.IDLE
		_brake(delta)
		return
	if distance <= attack_range:
		_brake(delta)
		Facing.rotate_toward(visual, to_player, rotation_speed, delta)
		if melee.can_attack():
			_state = State.ATTACK
			melee.try_attack()
		return
	var direction := to_player / distance
	_steer(direction, move_speed, delta)
	Facing.rotate_toward(visual, direction, rotation_speed, delta)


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


## Called by the hurtbox. The shove is horizontal; a small hop sells the hit.
func apply_hit_reaction(impulse: Vector3) -> void:
	velocity.x += impulse.x
	velocity.z += impulse.z
	if _state == State.DEAD:
		return
	velocity.y = maxf(velocity.y, 2.0)
	_stagger_left = stagger_time
	_state = State.STAGGER


func _on_attack_finished() -> void:
	if _state != State.ATTACK:
		return
	var player := _find_player()
	if player == null:
		_state = State.IDLE
		return
	var flat := player.global_position - global_position
	flat.y = 0.0
	_state = State.CHASE if flat.length() <= leash_range else State.IDLE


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


func _on_died() -> void:
	if _state == State.DEAD:
		return
	_state = State.DEAD
	set_physics_process(false)
	if faction_id != StringName():
		FactionManager.note_defeat(faction_id, standing_loss_on_defeat, rival_gain_on_defeat)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	body_shape.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	if melee.hitbox != null:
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
