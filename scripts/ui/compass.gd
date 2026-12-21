class_name CompassHud
extends Control
## Top-of-screen wayfinder. Cardinal letters follow the camera yaw, and
## nearby landmarks sit on the same strip. The whole control ignores the
## mouse so combat clicks still land.

const LANDMARKS := [
	{"name": "Piazza", "at": Vector3(0.0, 0.0, 2.0)},
	{"name": "Masons", "at": Vector3(-42.0, 0.0, 4.0)},
	{"name": "Canal", "at": Vector3(38.0, 0.0, 3.0)},
	{"name": "Back Sq.", "at": Vector3(0.0, 0.0, 35.0)},
	{"name": "N. Gate", "at": Vector3(38.0, 0.0, -22.0)},
	{"name": "Lodge", "at": Vector3(8.0, 0.0, -78.0)},
	{"name": "Sawmill", "at": Vector3(52.0, 0.0, -68.0)},
	{"name": "Shrine", "at": Vector3(-18.0, 0.0, -128.0)},
	{"name": "Ridge", "at": Vector3(42.0, 0.0, -158.0)},
]

var _yaw := 0.0
var _marks: Array[Dictionary] = []


func _ready() -> void:
	name = "Compass"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -280.0
	offset_right = 280.0
	offset_top = 8.0
	offset_bottom = 52.0
	set_process(true)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var rig := player.get_node_or_null("CameraRig") as Node3D
	if rig == null:
		return
	_yaw = rig.global_rotation.y
	_marks.clear()
	var origin := player.global_position
	for item in LANDMARKS:
		var at: Vector3 = item["at"]
		var flat := Vector3(at.x - origin.x, 0.0, at.z - origin.z)
		var dist := flat.length()
		if dist < 4.0 or dist > 95.0:
			continue
		_marks.append({"name": item["name"], "dir": flat.normalized(), "dist": dist})
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.06, 0.05, 0.04, 0.45), true)
	var mid := size.x * 0.5
	draw_line(Vector2(mid, 4.0), Vector2(mid, size.y - 4.0), Color(0.98, 0.86, 0.5, 0.9), 2.0)
	_draw_cardinal("N", Vector3(0, 0, -1), mid)
	_draw_cardinal("E", Vector3(1, 0, 0), mid)
	_draw_cardinal("S", Vector3(0, 0, 1), mid)
	_draw_cardinal("W", Vector3(-1, 0, 0), mid)
	for mark in _marks:
		_draw_mark(mark, mid)


func _draw_cardinal(letter: String, world_dir: Vector3, mid: float) -> void:
	var x := _screen_x(world_dir, mid)
	if x < 8.0 or x > size.x - 8.0:
		return
	draw_string(ThemeDB.fallback_font, Vector2(x - 6.0, 18.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.98, 0.93, 0.78))


func _draw_mark(mark: Dictionary, mid: float) -> void:
	var x := _screen_x(mark["dir"], mid)
	if x < 12.0 or x > size.x - 12.0:
		return
	var dist := float(mark["dist"])
	var label := "%s %dm" % [mark["name"], int(dist)]
	draw_string(ThemeDB.fallback_font, Vector2(x - 18.0, 40.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.86, 0.92, 0.7))


func _screen_x(world_dir: Vector3, mid: float) -> float:
	var cam_forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var cam_right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var ahead := world_dir.dot(cam_forward)
	var side := world_dir.dot(cam_right)
	if ahead < -0.15:
		return -100.0
	return mid + side * 240.0
