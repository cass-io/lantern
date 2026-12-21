class_name MeleeAttack
extends Node
## Timing for one melee swing.
##
## Damage comes from the [Hitbox], which is only monitoring during [member active_time].
## The blade pivot is the procedural swing: it yaws from the rest angle through
## the swing angle and back. If a later art pass assigns [member animation_player_path]
## and [member swing_animation], that clip plays instead and this node does not
## fight it with a tween. Either way a generated arc is shown in front of the
## fighter, so a swing reads even when the body is still a placeholder mesh.

signal attack_started
signal attack_finished

@export var attacker: Node3D
@export var hitbox: Hitbox
@export var weapon_pivot: Node3D
## Optional. Leave empty until a rigged model lands. The path is resolved on
## the fighter, so the art scene can point at its AnimationPlayer without
## this script knowing the mesh.
@export var animation_player_path: NodePath
@export var swing_animation: StringName = &""
@export var damage: float = 25.0
@export var cooldown: float = 0.45
@export var windup: float = 0.08
@export var active_time: float = 0.15
@export var recover: float = 0.16
@export var rest_angle_degrees: float = -25.0
@export var swing_angle_degrees: float = 80.0
@export var swing_color: Color = Color(0.95, 0.92, 0.82, 0.62)
@export var arc_inner: float = 0.08
@export var arc_outer: float = 0.92
@export var arc_sweep_degrees: float = 110.0

var _busy := false
var _cooldown_left := 0.0
var _tween: Tween
var _arc: MeshInstance3D


func _ready() -> void:
	_build_swing_arc()
	_aim(rest_angle_degrees, 0.0)


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)


func can_attack() -> bool:
	return not _busy and _cooldown_left <= 0.0 and hitbox != null


func is_attacking() -> bool:
	return _busy


func try_attack() -> bool:
	if not can_attack():
		return false
	# Set busy before the first await so a second press on this frame is ignored.
	_busy = true
	_play()
	return true


func _play() -> void:
	attack_started.emit()
	hitbox.damage = damage
	_show_arc(true)
	var animated := _play_clip()
	if not animated:
		_aim(swing_angle_degrees, maxf(windup, 0.01))
	if not await _wait(windup):
		_abort()
		return
	hitbox.activate(attacker)
	if not await _wait(active_time):
		_abort()
		return
	hitbox.deactivate()
	if not animated:
		_aim(rest_angle_degrees, maxf(recover, 0.01))
	if not await _wait(recover):
		_abort()
		return
	_show_arc(false)
	_busy = false
	_cooldown_left = cooldown
	attack_finished.emit()


func _abort() -> void:
	if hitbox != null:
		hitbox.deactivate()
	_show_arc(false)
	_busy = false


func _wait(seconds: float) -> bool:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	return is_inside_tree()


func _aim(angle_degrees: float, duration: float) -> void:
	if weapon_pivot == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if duration <= 0.0:
		weapon_pivot.rotation.y = deg_to_rad(angle_degrees)
		return
	_tween = create_tween()
	_tween.tween_property(weapon_pivot, "rotation:y", deg_to_rad(angle_degrees), duration)


func _play_clip() -> bool:
	if animation_player_path == NodePath() or swing_animation == StringName():
		return false
	var root := attacker if attacker != null else get_parent()
	if root == null:
		return false
	var player := root.get_node_or_null(animation_player_path) as AnimationPlayer
	if player == null or not player.has_animation(swing_animation):
		return false
	player.play(swing_animation)
	return true


func _show_arc(show_arc: bool) -> void:
	if _arc != null:
		_arc.visible = show_arc


func _build_swing_arc() -> void:
	if hitbox == null:
		return
	var mesh := ImmediateMesh.new()
	var inner := arc_inner
	var outer := arc_outer
	var segments := 8
	var sweep := deg_to_rad(arc_sweep_degrees)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := -sweep * 0.5 + sweep * (float(i) / float(segments))
		var a1 := -sweep * 0.5 + sweep * (float(i + 1) / float(segments))
		var d0 := Vector3(sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(sin(a1), 0.0, -cos(a1))
		var inner0 := d0 * inner + Vector3(0.0, -0.22, 0.0)
		var outer0 := d0 * outer + Vector3(0.0, 0.18, 0.0)
		var outer1 := d1 * outer + Vector3(0.0, 0.18, 0.0)
		var inner1 := d1 * inner + Vector3(0.0, -0.22, 0.0)
		mesh.surface_add_vertex(inner0)
		mesh.surface_add_vertex(outer0)
		mesh.surface_add_vertex(outer1)
		mesh.surface_add_vertex(inner0)
		mesh.surface_add_vertex(outer1)
		mesh.surface_add_vertex(inner1)
	mesh.surface_end()

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = swing_color
	material.emission_enabled = true
	material.emission = Color(swing_color.r, swing_color.g, swing_color.b)
	material.emission_energy_multiplier = 1.6

	_arc = MeshInstance3D.new()
	_arc.name = "SwingArc"
	_arc.mesh = mesh
	_arc.material_override = material
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.visible = false
	hitbox.add_child(_arc)
