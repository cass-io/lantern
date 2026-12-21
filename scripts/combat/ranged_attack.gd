class_name RangedAttack
extends Node
## Timing for one hostile shot.
##
## The windup is the telegraph: a charge orb grows at the muzzle, then the
## bolt leaves. An optional AnimationPlayer clip can play through
## [member animation_player_path], the same hook [MeleeAttack] uses, so the
## shot does not depend on a particular mesh.

signal attack_started
signal attack_finished
signal shot_fired(projectile: Projectile)

@export var attacker: Node3D
@export var muzzle: Node3D
@export var projectile_scene: PackedScene
@export var animation_player_path: NodePath
@export var cast_animation: StringName = &""
@export var damage: float = 11.0
@export var speed: float = 14.0
@export var max_range: float = 18.0
@export var cooldown: float = 1.55
@export var windup: float = 0.62
@export var recover: float = 0.28
@export var bolt_tint: Color = Color(0.95, 0.55, 0.22, 1.0)
@export var hit_mask: int = 0

var _busy := false
var _cooldown_left := 0.0
var _charge: MeshInstance3D
var _charge_mat: StandardMaterial3D


func _ready() -> void:
	if hit_mask == 0:
		hit_mask = PhysicsLayers.WORLD | PhysicsLayers.SHIELD | PhysicsLayers.PLAYER_HURT
	_build_charge()


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)


func can_attack() -> bool:
	return not _busy and _cooldown_left <= 0.0 and projectile_scene != null


func is_attacking() -> bool:
	return _busy


func try_attack() -> bool:
	if not can_attack():
		return false
	_busy = true
	_play()
	return true


func _play() -> void:
	attack_started.emit()
	_play_clip()
	_show_charge(true)
	var elapsed := 0.0
	while elapsed < windup:
		if not is_inside_tree():
			_abort()
			return
		elapsed += get_process_delta_time()
		_pulse_charge(clampf(elapsed / maxf(windup, 0.01), 0.0, 1.0))
		await get_tree().process_frame
	_show_charge(false)
	_fire()
	if recover > 0.0:
		await get_tree().create_timer(recover).timeout
	if not is_inside_tree():
		_abort()
		return
	_busy = false
	_cooldown_left = cooldown
	attack_finished.emit()


func _fire() -> void:
	if projectile_scene == null or attacker == null:
		return
	var bolt := projectile_scene.instantiate() as Projectile
	if bolt == null:
		return
	var host := get_tree().current_scene
	if host == null:
		host = get_tree().root
	host.add_child(bolt)
	var origin := attacker.global_position + Vector3(0.0, 1.15, 0.0)
	if muzzle != null:
		origin = muzzle.global_position
	var aim := -attacker.global_transform.basis.z
	var visual := attacker.get_node_or_null("Visual") as Node3D
	if visual != null:
		aim = -visual.global_transform.basis.z
	aim.y = 0.0
	if aim.length_squared() < 0.0001:
		aim = Vector3.FORWARD
	aim = aim.normalized()
	var target := _find_player()
	if target != null:
		var to_target := (target.global_position + Vector3(0.0, 1.05, 0.0)) - origin
		if to_target.length_squared() > 0.0001:
			aim = to_target.normalized()
	bolt.launch(origin + aim * 0.2, aim, damage, speed, max_range, attacker, hit_mask)
	if bolt.has_method("tint"):
		bolt.tint(bolt_tint)
	shot_fired.emit(bolt)


func _find_player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _abort() -> void:
	_show_charge(false)
	_busy = false


func _play_clip() -> bool:
	if animation_player_path == NodePath() or cast_animation == StringName():
		return false
	var root := attacker if attacker != null else get_parent()
	if root == null:
		return false
	var player := root.get_node_or_null(animation_player_path) as AnimationPlayer
	if player == null or not player.has_animation(cast_animation):
		return false
	player.play(cast_animation)
	return true


func _build_charge() -> void:
	_charge = MeshInstance3D.new()
	_charge.name = "ChargeOrb"
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	sphere.radial_segments = 10
	sphere.rings = 6
	_charge.mesh = sphere
	_charge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charge_mat = StandardMaterial3D.new()
	_charge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_charge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_charge_mat.albedo_color = Color(bolt_tint.r, bolt_tint.g, bolt_tint.b, 0.85)
	_charge_mat.emission_enabled = true
	_charge_mat.emission = bolt_tint
	_charge_mat.emission_energy_multiplier = 2.8
	_charge.material_override = _charge_mat
	_charge.visible = false
	var host := muzzle if muzzle != null else attacker
	if host != null:
		host.add_child(_charge)
	else:
		add_child(_charge)


func _show_charge(show_charge: bool) -> void:
	if _charge != null:
		_charge.visible = show_charge
		_charge.scale = Vector3.ONE


func _pulse_charge(t: float) -> void:
	if _charge == null:
		return
	var s := 0.7 + t * 1.6
	_charge.scale = Vector3(s, s, s)
	if _charge_mat != null:
		_charge_mat.emission_energy_multiplier = 1.6 + t * 3.2
