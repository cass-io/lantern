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
		melee.try_attack()
	elif event.is_action_pressed("cast"):
		_cast()


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	if global_position.y < FALL_LIMIT:
		stats.take_damage(stats.current_health)
		return

	var direction := _wish_direction()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else move_speed
	if melee.is_attacking():
		speed *= attack_move_scale

	var accel := ground_acceleration if is_on_floor() else air_acceleration
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if direction != Vector3.ZERO:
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
	# Spells aim with the camera, then the body snaps to match so the
	# muzzle (a child of Visual) and the character agree. Melee stays soft.
	var forward := -camera_rig.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.0001:
		visual.rotation.y = Facing.yaw_toward(forward)
	spells.try_cast(forward)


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
	if is_inside_tree():
		get_tree().reload_current_scene()
