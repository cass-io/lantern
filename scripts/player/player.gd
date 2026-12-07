extends CharacterBody3D
## Third-person body.
##
## WASD is relative to [member camera_rig], which only yaws, so the stick
## matches the screen even when the spring arm is pitched up or down.
## The Visual node turns toward the move direction; the camera does not,
## which is what keeps the orbit independent of the character's feet.
##
## This scene is in the "player" group. The HUD and enemies find it there
## instead of holding a hard reference.

signal defeated

@export var move_speed: float = 5.4
@export var sprint_speed: float = 8.6
@export var ground_acceleration: float = 32.0
@export var air_acceleration: float = 10.0
@export var jump_velocity: float = 5.6
@export var rotation_speed: float = 12.0
@export var attack_move_scale: float = 0.7

const FALL_LIMIT := -12.0

@onready var visual: Node3D = $Visual
@onready var camera_rig: Node3D = $CameraRig
@onready var stats: StatsComponent = $Stats
@onready var melee: MeleeAttack = $Melee
@onready var spells: SpellCaster = $SpellCaster
@onready var interactor: Interactor = $Visual/Interactor
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_flash: HitFlash = $HitFlash

var _alive := true
var _dying := false
var _hitstun := 0.0


func _ready() -> void:
	add_to_group("player")
	stats.died.connect(_on_died)
	hurtbox.hit_received.connect(hit_flash.flash)


func _unhandled_input(event: InputEvent) -> void:
	if not _alive:
		return
	if event.is_action_pressed("interact"):
		interactor.try_interact()
		return
	# Mouse clicks while the cursor is released are handled by the camera rig
	# (it recaptures). Gamepad attack and cast still arrive here.
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("attack"):
		# Snap onto the camera yaw before the windup, so the hitbox (a child
		# of Visual) is in front of where the crosshair is looking.
		_face_camera_yaw()
		melee.try_attack()
	elif event.is_action_pressed("cast"):
		_cast()


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	if global_position.y < FALL_LIMIT:
		stats.take_damage(stats.current_health)
		return

	if _hitstun > 0.0:
		_hitstun = maxf(0.0, _hitstun - delta)

	var direction := _wish_direction()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else move_speed
	if melee.is_attacking():
		speed *= attack_move_scale

	var accel := ground_acceleration if is_on_floor() else air_acceleration
	# A fresh hit should actually shove. Full steering would erase it
	# on the same physics frame.
	if _hitstun > 0.0:
		accel = minf(accel, 6.0)
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if melee.is_attacking():
		var aim_flat := _camera_flat_forward()
		Facing.rotate_toward(visual, aim_flat, rotation_speed, delta)
	elif direction != Vector3.ZERO:
		Facing.rotate_toward(visual, direction, rotation_speed, delta)

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	move_and_slide()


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
	if not _alive:
		return
	# Turn the body so the muzzle and the crosshair agree, then fire along
	# the camera ray. Pitch is kept: looking down shoots down.
	_face_camera_yaw()
	spells.try_cast(_aim_direction())


## Shove from a hurtbox. [param impulse] is horizontal.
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


## Direction from the muzzle toward whatever the center of the screen is on.
func _aim_direction() -> Vector3:
	var camera := camera_rig.get_node_or_null("SpringArm3D/Camera3D") as Camera3D
	var fallback := -camera_rig.global_transform.basis.z
	if fallback.length_squared() < 0.0001:
		fallback = Vector3.FORWARD
	else:
		fallback = fallback.normalized()
	if camera == null:
		return fallback
	var center := get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var dir := camera.project_ray_normal(center)
	if dir.length_squared() < 0.0001:
		return fallback
	dir = dir.normalized()
	var reach := 40.0
	if spells.spell != null and spells.spell.max_range > 0.0:
		reach = spells.spell.max_range
	var muzzle_pos := spells.muzzle.global_position if spells.muzzle != null else global_position + Vector3(0.0, 1.2, 0.0)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + dir * reach,
		PhysicsLayers.WORLD | PhysicsLayers.ENEMY | PhysicsLayers.ENEMY_HURT
	)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [self]
	var hit := space.intersect_ray(query)
	var aim_point: Vector3 = hit.position if not hit.is_empty() else origin + dir * reach
	var aim := aim_point - muzzle_pos
	# A target behind the muzzle (the camera ray clipped a wall between
	# the lens and the character) would shoot the player. Use the camera
	# ray itself in that case.
	if aim.length_squared() < 0.25 or aim.dot(dir) < 0.2:
		return dir
	return aim.normalized()


func _on_died() -> void:
	# take_damage can run inside the physics step (a hitbox overlap),
	# so the reload is deferred to the next idle frame.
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
