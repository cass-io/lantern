extends Node3D
## Over-the-shoulder camera.
##
## This node only yaws, and it sits at shoulder height on the body. The
## spring arm is shifted onto one shoulder, then pitches and reaches back,
## so the lens orbits that shoulder the way it does in a third-person shooter.
## A wall shortens the arm instead of letting the camera pass through it.
##
## Movement reads THIS node's yaw, not the pitched camera, so looking up
## does not point "forward" at the sky. The crosshair stays at the center
## of the screen; shots solve the target from the camera ray.

@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025
@export_range(0.4, 6.0, 0.1) var gamepad_look_speed: float = 2.2
@export_range(-85.0, -10.0, 1.0) var min_pitch_degrees: float = -50.0
@export_range(5.0, 70.0, 1.0) var max_pitch_degrees: float = 30.0
@export var invert_y: bool = false
@export var shoulder_offset: float = 0.95
@export var shoulder_swap_speed: float = 8.0
@export var aim_fov: float = 50.0
@export var aim_distance_scale: float = 0.7
@export var aim_zoom_speed: float = 10.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _pitch := 0.0
var _min_pitch := 0.0
var _max_pitch := 0.0
var _side := 1.0
var _side_current := 1.0
var _aiming := false
var _rest_fov := 68.0
var _rest_length := 4.0


func _ready() -> void:
	_min_pitch = deg_to_rad(minf(min_pitch_degrees, max_pitch_degrees))
	_max_pitch = deg_to_rad(maxf(min_pitch_degrees, max_pitch_degrees))
	_pitch = clampf(spring_arm.rotation.x, _min_pitch, _max_pitch)
	spring_arm.rotation.x = _pitch
	_rest_length = spring_arm.spring_length
	if camera != null:
		_rest_fov = camera.fov
	_apply_shoulder(1.0)
	# Headless cannot capture a cursor. The flag still starts "captured" so
	# clicks are attacks, which is what a freshly started game does.
	DialogueManager.capture_cursor()


func is_aiming() -> bool:
	return _aiming


func swap_shoulder() -> void:
	_side = -_side


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		DialogueManager.release_cursor()


func _process(delta: float) -> void:
	if DialogueManager.blocks_gameplay():
		return
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length_squared() > 0.0001:
		_add_look(look.x * gamepad_look_speed * delta, look.y * gamepad_look_speed * delta)
	_aiming = Input.is_action_pressed("aim")
	var side_weight := 1.0 - exp(-shoulder_swap_speed * delta)
	_side_current = lerpf(_side_current, _side, side_weight)
	_apply_shoulder(_side_current)
	if camera == null:
		return
	var zoom := 1.0 - exp(-aim_zoom_speed * delta)
	var target_fov := aim_fov if _aiming else _rest_fov
	if not _aiming:
		var body := get_parent()
		if body != null and body.has_method("horizontal_speed"):
			var speed: float = body.call("horizontal_speed")
			target_fov += clampf((speed - 6.0) * 0.85, 0.0, 8.0)
	var shake := CombatJuice.shake_amount()
	if shake > 0.0:
		camera.h_offset = randf_range(-shake, shake) * 0.12
		camera.v_offset = randf_range(-shake, shake) * 0.08
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	var target_length := _rest_length * aim_distance_scale if _aiming else _rest_length
	camera.fov = lerpf(camera.fov, target_fov, zoom)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, target_length, zoom)


func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager.blocks_gameplay():
		return
	if event.is_action_pressed("shoulder_swap"):
		swap_shoulder()


func _input(event: InputEvent) -> void:
	# Dialogue and the journal own the cursor. A click there is a choice,
	# not a recapture, and it must not be marked handled before the UI sees it.
	if DialogueManager.blocks_gameplay():
		return
	if event.is_action_pressed("ui_cancel"):
		DialogueManager.release_cursor()
		get_viewport().set_input_as_handled()
		return
	# A click while the cursor is free recaptures it and is not an attack.
	if event is InputEventMouseButton and event.pressed and DialogueManager.cursor_released():
		DialogueManager.capture_cursor()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and not DialogueManager.cursor_released():
		_add_look(event.relative.x * mouse_sensitivity, event.relative.y * mouse_sensitivity)


func _add_look(yaw_delta: float, pitch_delta: float) -> void:
	rotate_y(-yaw_delta)
	var y_sign := -1.0 if invert_y else 1.0
	_pitch = clampf(_pitch - pitch_delta * y_sign, _min_pitch, _max_pitch)
	spring_arm.rotation.x = _pitch


func _apply_shoulder(side: float) -> void:
	spring_arm.position.x = shoulder_offset * side
