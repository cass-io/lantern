class_name ShieldDome
extends Area3D
## Abjuration's shell. A generated sphere with the pearlescent hex shader.
## Ripples are four world-space impacts the shader draws as expanding rings.

var owner_body: Node

var _material: ShaderMaterial
var _ages := [-1.0, -1.0, -1.0, -1.0]
var _centers: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _shattering := false
var _follow: Node3D
var _height := 0.9


func _ready() -> void:
	add_to_group("shield")
	monitoring = false
	monitorable = true
	collision_layer = PhysicsLayers.SHIELD
	collision_mask = 0


func manifest(body: Node3D, radius: float, tint: Color) -> void:
	owner_body = body
	_follow = body
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	add_child(shape)

	var mesh_node := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = radius
	sphere_mesh.height = radius * 2.0
	sphere_mesh.radial_segments = 48
	sphere_mesh.rings = 24
	mesh_node.mesh = sphere_mesh
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_node.name = "Dome"
	add_child(mesh_node)

	var shader := load("res://assets/shaders/abjuration_shield.gdshader") as Shader
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b, 0.4))
	mesh_node.material_override = _material
	_push_ripples()
	global_position = body.global_position + Vector3(0.0, _height, 0.0)


func is_up() -> bool:
	return not _shattering and is_inside_tree()


func ripple_at(world_point: Vector3) -> void:
	if _shattering or _material == null:
		return
	var slot := 0
	var oldest: float = _ages[0]
	for i in 4:
		if _ages[i] < 0.0:
			slot = i
			break
		if _ages[i] > oldest:
			oldest = _ages[i]
			slot = i
	_ages[slot] = 0.0
	_centers[slot] = world_point
	_push_ripples()


func shatter() -> void:
	if _shattering:
		return
	_shattering = true
	monitorable = false
	collision_layer = 0
	if _material == null:
		queue_free()
		return
	var tween := create_tween()
	tween.tween_method(_set_shatter, 0.0, 1.0, 0.38)
	tween.tween_callback(queue_free)


func dismiss() -> void:
	if _shattering:
		return
	_shattering = true
	monitorable = false
	collision_layer = 0
	if _material == null:
		queue_free()
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.08, 1.08, 1.08), 0.18)
	tween.parallel().tween_method(_set_shatter, 0.0, 1.0, 0.18)
	tween.chain().tween_callback(queue_free)


func _set_shatter(value: float) -> void:
	if _material != null:
		_material.set_shader_parameter("shatter", value)


func _process(delta: float) -> void:
	if _follow != null and is_instance_valid(_follow):
		global_position = _follow.global_position + Vector3(0.0, _height, 0.0)
	var dirty := false
	for i in 4:
		if _ages[i] < 0.0:
			continue
		_ages[i] += delta
		if _ages[i] > 0.7:
			_ages[i] = -1.0
		dirty = true
	if dirty:
		_push_ripples()


func _push_ripples() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("ripple0", _centers[0])
	_material.set_shader_parameter("ripple1", _centers[1])
	_material.set_shader_parameter("ripple2", _centers[2])
	_material.set_shader_parameter("ripple3", _centers[3])
	_material.set_shader_parameter("ripple_age", Vector4(_ages[0], _ages[1], _ages[2], _ages[3]))
