extends CharacterBody3D
## Third-person body.
##
## WASD is relative to the camera rig's yaw. On the ground that is a normal
## run: accelerate up to walk or sprint speed, friction when you let go.
## In the air, Source-style acceleration lets a strafe-turn build speed, and
## landing with jump held or buffered skips friction so a chain of hops
## keeps that speed. A soft cap bleeds only the extra above the limit.
##
## The body faces the camera while attacking, casting, blocking, or aiming,
## and faces movement the rest of the time. Shots and throws use the camera
## ray, then leave from the muzzle toward that point.
##
## This scene is in the "player" group. The HUD and enemies find it there.

signal defeated

@export var move_speed: float = 5.4
@export var sprint_speed: float = 8.6
@export var ground_acceleration: float = 32.0
@export var ground_friction: float = 6.0
@export var stop_speed: float = 1.6
@export var air_acceleration: float = 20.0
@export var air_wish_speed: float = 2.3
@export var jump_velocity: float = 5.6
@export var jump_buffer_time: float = 0.12
@export var soft_speed_cap: float = 13.0
@export var soft_cap_brake: float = 1.1
@export var rotation_speed: float = 12.0
@export var attack_move_scale: float = 0.7
@export var block_move_scale: float = 0.55
@export var dodge_speed: float = 11.0
@export var dodge_drop: float = 7.0
@export var dodge_cooldown: float = 0.85
@export var wavedash_window: float = 0.3
@export var slide_time: float = 0.45
@export var slide_friction: float = 0.35
@export var slide_speed: float = 10.5

const FALL_LIMIT := -12.0

@onready var visual: Node3D = $Visual
@onready var camera_rig: Node3D = $CameraRig
@onready var stats: StatsComponent = $Stats
@onready var melee: MeleeAttack = $Melee
@onready var spells: SpellCaster = $SpellCaster
@onready var interactor: Interactor = $Visual/Interactor
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_flash: HitFlash = $HitFlash

var _imbuements: ImbuementController
var _alive := true
var _dying := false
var _hitstun := 0.0
var _blocking := false
var _jump_buffer := 0.0
var _dodge_left := 0.0
var _wavedash_left := 0.0
var _slide_left := 0.0
var _base_melee_damage := 25.0


func _ready() -> void:
	add_to_group("player")
	_imbuements = _ensure_imbuements()
	_base_melee_damage = melee.damage
	stats.died.connect(_on_died)
	hurtbox.hit_received.connect(hit_flash.flash)


func _ensure_imbuements() -> ImbuementController:
	var existing := get_node_or_null("Imbuements") as ImbuementController
	if existing != null:
		return existing
	var kit := ImbuementController.new()
	kit.name = "Imbuements"
	add_child(kit)
	return kit


func _unhandled_input(event: InputEvent) -> void:
	if _gameplay_blocked() or not _alive:
		return
	if event.is_action_pressed("interact"):
		interactor.try_interact()
		return
	if event.is_action_pressed("imbuement_1"):
		_imbuements.select(0)
		return
	if event.is_action_pressed("imbuement_2"):
		_imbuements.select(1)
		return
	if event.is_action_pressed("imbuement_3"):
		_imbuements.select(2)
		return
	if event.is_action_pressed("imbuement_next"):
		_imbuements.cycle(1)
		return
	if event.is_action_pressed("imbuement_prev"):
		_imbuements.cycle(-1)
		return
	if event.is_action_pressed("recall"):
		_imbuements.recall_sword()
		return
	if event.is_action_pressed("dodge"):
		_try_dodge()
		return
	# Mouse clicks while the cursor is released are handled by the camera rig
	# (it recaptures). Gamepad attack and cast still arrive here.
	if event is InputEventMouseButton and DialogueManager.cursor_released():
		return
	if Input.is_action_pressed("block"):
		return
	if event.is_action_pressed("attack"):
		_try_player_attack()
	elif event.is_action_pressed("cast"):
		_cast()


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	if global_position.y < FALL_LIMIT:
		stats.take_damage(stats.current_health)
		return

	if _gameplay_blocked():
		_tick_blocked(delta)
		return

	_tick_block(delta)
	_tick_timers(delta)
	if _hitstun > 0.0:
		_hitstun = maxf(0.0, _hitstun - delta)

	var wish := _wish_direction()
	var wishspeed := sprint_speed if Input.is_action_pressed("sprint") else move_speed
	if melee.is_attacking():
		wishspeed *= attack_move_scale
	if _blocking:
		wishspeed *= block_move_scale
	if _hitstun > 0.0:
		wishspeed *= 0.35

	var grounded := is_on_floor()
	var hopping := false
	if grounded:
		var want_jump := Input.is_action_pressed("jump") or _jump_buffer > 0.0
		if want_jump:
			hopping = true
			_jump_buffer = 0.0
			velocity.y = jump_velocity
		if hopping:
			pass
		elif _slide_left > 0.0:
			velocity = SourceMove.apply_friction(velocity, delta, slide_friction, stop_speed)
		else:
			velocity = SourceMove.apply_friction(velocity, delta, ground_friction, stop_speed)
		var accel := ground_acceleration if _hitstun <= 0.0 else ground_acceleration * 0.25
		velocity = SourceMove.accelerate(velocity, wish, wishspeed, accel, delta)
	else:
		velocity = SourceMove.air_accelerate(velocity, wish, wishspeed, air_wish_speed, air_acceleration, delta)
		velocity += get_gravity() * delta

	velocity = SourceMove.soft_cap(velocity, soft_speed_cap, soft_cap_brake, delta)

	var lock_facing := melee.is_attacking() or _blocking or _camera_is_aiming()
	if lock_facing:
		_face_camera_yaw()
	elif wish != Vector3.ZERO:
		Facing.rotate_toward(visual, wish, rotation_speed, delta)

	move_and_slide()
	if is_on_floor() and not grounded and _wavedash_left > 0.0:
		_begin_slide()


func _gameplay_blocked() -> bool:
	return DialogueManager.blocks_gameplay()


func _tick_blocked(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func horizontal_speed() -> float:
	return SourceMove.horizontal_speed(velocity)


func _tick_block(delta: float) -> void:
	var held := Input.is_action_pressed("block")
	if held and not _blocking:
		_imbuements.block_pressed(self)
		_face_camera_yaw()
	if held:
		_imbuements.block_held(self, delta)
	elif _blocking:
		_imbuements.block_released(self)
	_blocking = held


func _tick_timers(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_dodge_left = maxf(0.0, _dodge_left - delta)
	if not is_on_floor() and _wavedash_left > 0.0:
		_wavedash_left = maxf(0.0, _wavedash_left - delta)
	if is_on_floor() and _slide_left > 0.0:
		_slide_left = maxf(0.0, _slide_left - delta)


func _try_dodge() -> void:
	if _dodge_left > 0.0 or not _alive:
		return
	if is_on_floor() and _slide_left <= 0.0:
		return
	var direction := _wish_direction()
	if direction == Vector3.ZERO:
		direction = _camera_flat_forward()
	velocity.x = direction.x * dodge_speed
	velocity.z = direction.z * dodge_speed
	velocity.y = -dodge_drop
	_dodge_left = dodge_cooldown
	_wavedash_left = wavedash_window


func _begin_slide() -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	if speed < 0.2:
		_wavedash_left = 0.0
		return
	if speed < slide_speed:
		flat = flat.normalized() * slide_speed
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y = 0.0
	_slide_left = slide_time
	_wavedash_left = 0.0


func _try_player_attack() -> void:
	if Input.is_action_pressed("block"):
		return
	_face_camera_yaw()
	melee.damage = _base_melee_damage * _imbuements.melee_scale(self)
	if melee.try_attack():
		_imbuements.on_primary(self)


func _wish_direction() -> Vector3:
	# get_vector's Y is positive when move_back wins, so screen-forward is -Y.
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_2d == Vector2.ZERO:
		return Vector3.ZERO
	var basis := camera_rig.global_transform.basis
	var forward := Vector3(-basis.z.x, 0.0, -basis.z.z)
	var right := Vector3(basis.x.x, 0.0, basis.x.z)
	if forward.length_squared() < 0.0001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var direction := right * input_2d.x + forward * -input_2d.y
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()


func _cast() -> void:
	if not _alive or Input.is_action_pressed("block"):
		return
	_face_camera_yaw()
	if _imbuements.try_secondary(self):
		return
	var reach := 40.0
	if spells.spell != null and spells.spell.max_range > 0.0:
		reach = spells.spell.max_range
	spells.try_cast(direction_from_muzzle(reach))


func muzzle_position() -> Vector3:
	if spells != null and spells.muzzle != null:
		return spells.muzzle.global_position
	return global_position + Vector3(0.0, 1.2, 0.0)


## Direction from the muzzle toward the point under the crosshair.
func direction_from_muzzle(reach: float) -> Vector3:
	var origin := muzzle_position()
	var aim := camera_aim_point(reach) - origin
	var camera_dir := _camera_ray_direction()
	if aim.length_squared() < 0.25 or aim.dot(camera_dir) < 0.2:
		return camera_dir
	return aim.normalized()


func camera_aim_point(reach: float) -> Vector3:
	var camera := _camera()
	var dir := _camera_ray_direction()
	if camera == null:
		return muzzle_position() + dir * reach
	var center := get_viewport().get_visible_rect().size * 0.5
	var ray_origin := camera.project_ray_origin(center)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_origin + dir * reach,
		PhysicsLayers.WORLD | PhysicsLayers.ENEMY | PhysicsLayers.ENEMY_HURT
	)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [self]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return ray_origin + dir * reach
	return hit.position


## A shield, parry, or guard can shrink this to zero.
func filter_incoming_hit(amount: float, source: Node, at: Vector3) -> float:
	if _imbuements == null:
		return amount
	return _imbuements.filter_hit(self, amount, source, at)


func apply_hit_reaction(impulse: Vector3) -> void:
	if not _alive:
		return
	velocity.x += impulse.x
	velocity.z += impulse.z
	velocity.y = maxf(velocity.y, 1.4)
	_hitstun = 0.22


func _face_camera_yaw() -> void:
	var forward := _camera_flat_forward()
	if forward.length_squared() < 0.0001:
		return
	visual.rotation.y = Facing.yaw_toward(forward)


func _camera_flat_forward() -> Vector3:
	var forward := -camera_rig.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3.FORWARD
	return forward.normalized()


func _camera_ray_direction() -> Vector3:
	var camera := _camera()
	if camera == null:
		var fallback := -camera_rig.global_transform.basis.z
		if fallback.length_squared() < 0.0001:
			return Vector3.FORWARD
		return fallback.normalized()
	var center := get_viewport().get_visible_rect().size * 0.5
	var dir := camera.project_ray_normal(center)
	if dir.length_squared() < 0.0001:
		return Vector3.FORWARD
	return dir.normalized()


func _camera() -> Camera3D:
	return camera_rig.get_node_or_null("SpringArm3D/Camera3D") as Camera3D


func _camera_is_aiming() -> bool:
	return camera_rig.has_method("is_aiming") and camera_rig.call("is_aiming")


func _on_died() -> void:
	if _dying:
		return
	_dying = true
	_alive = false
	call_deferred("_begin_defeat")


func _begin_defeat() -> void:
	set_physics_process(false)
	velocity = Vector3.ZERO
	defeated.emit()
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	# Respawn is a reload of the scene this body was placed in. A test that
	# instances the piazza under its own scene must not have that scene restarted.
	var running := get_tree().current_scene
	if running != null and get_parent() == running:
		get_tree().reload_current_scene()
