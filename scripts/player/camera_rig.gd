extends Node3D
## Orbit camera. This node only yaws (mouse X / right stick X).
## The [SpringArm3D] child pitches, and it shortens itself when the arm
## would pass through the world layer, so the camera stays out of walls.
##
## Movement code reads THIS node's basis, not the pitched camera. Otherwise
## looking up would make "forward" point into the sky.

@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025
@export_range(0.4, 6.0, 0.1) var gamepad_look_speed: float = 2.2
@export_range(-85.0, -10.0, 1.0) var min_pitch_degrees: float = -50.0
@export_range(5.0, 70.0, 1.0) var max_pitch_degrees: float = 30.0
@export var invert_y: bool = false

@onready var spring_arm: SpringArm3D = $SpringArm3D

var _pitch := 0.0
var _min_pitch := 0.0
var _max_pitch := 0.0


func _ready() -> void:
	_min_pitch = deg_to_rad(minf(min_pitch_degrees, max_pitch_degrees))
	_max_pitch = deg_to_rad(maxf(min_pitch_degrees, max_pitch_degrees))
	# Start from whatever pitch was set on the spring arm in the editor.
	_pitch = clampf(spring_arm.rotation.x, _min_pitch, _max_pitch)
	spring_arm.rotation.x = _pitch
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length_squared() > 0.0001:
		_add_look(look.x * gamepad_look_speed * delta, look.y * gamepad_look_speed * delta)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
		return
	# A click while the cursor is free recaptures it and is not an attack.
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_add_look(event.relative.x * mouse_sensitivity, event.relative.y * mouse_sensitivity)


func _add_look(yaw_delta: float, pitch_delta: float) -> void:
	rotate_y(-yaw_delta)
	var y_sign := -1.0 if invert_y else 1.0
	_pitch = clampf(_pitch - pitch_delta * y_sign, _min_pitch, _max_pitch)
	spring_arm.rotation.x = _pitch
