extends Node
## Autoload. Hitstop, camera shake, and short-lived world VFX.
##
## Combat scripts call these helpers. Headless still runs the freeze and
## the particles; only audio is skipped.

var _hitstop_until_msec := 0
var _shake := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if Engine.time_scale < 0.99 and Time.get_ticks_msec() >= _hitstop_until_msec:
		Engine.time_scale = 1.0
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.5)


func hitstop(seconds: float = 0.055) -> void:
	_hitstop_until_msec = maxi(_hitstop_until_msec, Time.get_ticks_msec() + int(seconds * 1000.0))
	Engine.time_scale = 0.08


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func shake_amount() -> float:
	return _shake


func burst(at: Vector3, color: Color, count: int = 10, speed: float = 3.4) -> void:
	var host := _host()
	if host == null:
		return
	for i in count:
		var bit := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = randf_range(0.04, 0.09)
		mesh.height = mesh.radius * 2.0
		bit.mesh = mesh
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.6
		bit.material_override = mat
		host.add_child(bit)
		bit.global_position = at
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.2), randf_range(-1.0, 1.0)).normalized()
		var tween := bit.create_tween()
		tween.set_parallel(true)
		tween.tween_property(bit, "global_position", at + dir * speed * randf_range(0.25, 0.55), 0.28)
		tween.tween_property(mat, "albedo_color:a", 0.0, 0.28)
		tween.chain().tween_callback(bit.queue_free)


func dust(at: Vector3, color: Color = Color(0.72, 0.66, 0.52)) -> void:
	burst(at + Vector3(0.0, 0.08, 0.0), color, 7, 1.8)


func trail_puff(at: Vector3, color: Color) -> void:
	var host := _host()
	if host == null:
		return
	var puff := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	puff.mesh = mesh
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.45)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	puff.material_override = mat
	host.add_child(puff)
	puff.global_position = at
	var tween := puff.create_tween()
	tween.set_parallel(true)
	tween.tween_property(puff, "scale", Vector3(1.8, 0.4, 1.8), 0.22)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.chain().tween_callback(puff.queue_free)


func hex_ripple(at: Vector3, color: Color) -> void:
	var host := _host()
	if host == null:
		return
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.18
	torus.outer_radius = 0.28
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.8)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	ring.material_override = mat
	host.add_child(ring)
	ring.global_position = at
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(3.2, 3.2, 3.2), 0.22)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.chain().tween_callback(ring.queue_free)


func ember(at: Vector3) -> void:
	burst(at, Color(1.0, 0.45, 0.12), 4, 1.6)


func spark(at: Vector3) -> void:
	burst(at, Color(0.55, 0.85, 1.0), 5, 2.4)


func _host() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	if tree.current_scene != null:
		return tree.current_scene
	return tree.root
