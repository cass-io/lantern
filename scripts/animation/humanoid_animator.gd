class_name HumanoidAnimator
extends Node
## Plays KayKit clips on this fighter from movement, and leaves the swing to MeleeAttack.
##
## Clips are copied onto the model's skeleton because the animation files and the
## character file do not share node paths. [MeleeAttack] then plays the attack
## through its animation_player_path / swing_animation hook, so the procedural
## blade tween stays off. Idle, run, jump, and cast are driven here and yield
## while that hook is playing. The held sword follows the hand, and it hides
## when the weapon pivot hides, which is how a throw and a recall take the blade.

const _LOOP_CLIPS: PackedStringArray = [
	"Idle_A", "Idle_B", "Walking_A", "Walking_B", "Walking_C",
	"Running_A", "Running_B", "Jump_Idle",
]

@export var model_path: NodePath
@export var animation_scenes: Array[PackedScene] = []
@export var idle_clip := "Idle_A"
@export var walk_clip := "Walking_A"
@export var run_clip := "Running_A"
@export var air_clip := "Jump_Idle"
@export var cast_clip := "Ranged_Magic_Shoot"
@export var attack_clip := "Melee_1H_Attack_Slice_Horizontal"
@export var death_clip := "Death_A"
## Horizontal speed at which locomotion uses [member run_clip] instead of [member walk_clip].
@export var run_speed := 7.0

@export var hand_bone := "handslot.r"
@export var weapon_scene: PackedScene
@export var weapon_position := Vector3.ZERO
@export var weapon_rotation_degrees := Vector3.ZERO
@export var weapon_scale := Vector3.ONE

@export var show_crystal := false
@export var chest_bone := "chest"
@export var crystal_material: Material
@export var crystal_offset := Vector3(0.0, 0.08, -0.24)
@export var crystal_radius := 0.1

@export var clay_shader: Shader
@export var clay_dark := Color(0.42, 0.26, 0.16)
@export var clay_light := Color(0.80, 0.55, 0.38)

var _model: Node3D
var _body: CharacterBody3D
var _anim: AnimationPlayer
var _clips: Dictionary = {}
var _weapon: Node3D
var _pivot: Node3D
var _dead := false
var _cast_left := 0.0
var _current := ""


func _ready() -> void:
	_model = get_node_or_null(model_path) as Node3D
	_body = _fighter()
	if _model == null:
		push_warning("HumanoidAnimator is missing its model.")
		return
	_apply_clay(_model)
	var skeleton := _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		push_warning("HumanoidAnimator found no skeleton on %s." % _model.name)
		return
	_anim = _adopt_animations(skeleton)
	_attach_weapon(skeleton)
	_attach_crystal(skeleton)
	if _body != null:
		_bind_melee()
		_pivot = _body.get_node_or_null("Visual/WeaponPivot") as Node3D
		var spells := _body.get_node_or_null("SpellCaster") as SpellCaster
		if spells != null and cast_clip != "":
			spells.cast_succeeded.connect(_on_cast)
		var stats := _body.get_node_or_null("Stats") as StatsComponent
		if stats != null:
			stats.died.connect(play_death)
	_play(idle_clip, 0.0)


func _physics_process(delta: float) -> void:
	_sync_weapon()
	if _dead or _anim == null:
		return
	if _body == null:
		_play(idle_clip, 0.2)
		return
	var melee := _body.get_node_or_null("Melee") as MeleeAttack
	if melee != null and melee.is_attacking():
		_cast_left = 0.0
		_current = ""
		return
	var ranged := _body.get_node_or_null("Ranged")
	if ranged != null and ranged.has_method("is_attacking") and ranged.is_attacking():
		_cast_left = 0.0
		_current = ""
		return
	if _cast_left > 0.0:
		_cast_left = maxf(0.0, _cast_left - delta)
		return
	if not _body.is_on_floor():
		_play(air_clip, 0.12)
		return
	var speed := Vector2(_body.velocity.x, _body.velocity.z).length()
	if speed >= run_speed:
		_play(run_clip, 0.16)
	elif speed > 0.35:
		_play(walk_clip, 0.16)
	else:
		_play(idle_clip, 0.18)


func play_death() -> void:
	if _dead or _anim == null:
		return
	_dead = true
	_cast_left = 0.0
	_play(death_clip, 0.05)


func _on_cast(_spell: Spell) -> void:
	if _dead:
		return
	var full := _full(cast_clip)
	if full == "":
		return
	_current = ""
	_anim.play(full, 0.06)
	_current = cast_clip
	_cast_left = _anim.get_animation(full).length


func _bind_melee() -> void:
	if _anim == null:
		return
	var melee := _body.get_node_or_null("Melee") as MeleeAttack
	if melee != null:
		melee.animation_player_path = _body.get_path_to(_anim)
		var full := _full(attack_clip)
		if full != "":
			melee.swing_animation = StringName(full)
	var ranged := _body.get_node_or_null("Ranged") as RangedAttack
	if ranged != null:
		ranged.animation_player_path = _body.get_path_to(_anim)
		var cast_full := _full(cast_clip if cast_clip != "" else attack_clip)
		if cast_full != "":
			ranged.cast_animation = StringName(cast_full)


func _play(short_name: String, blend: float) -> void:
	if short_name == _current:
		return
	var full := _full(short_name)
	if full == "":
		return
	_current = short_name
	_anim.play(full, blend)


func _full(short_name: String) -> String:
	return str(_clips.get(short_name, ""))


func _sync_weapon() -> void:
	if _weapon == null or _pivot == null:
		return
	_weapon.visible = _pivot.visible


func _fighter() -> CharacterBody3D:
	var node: Node = self
	while node != null:
		if node is CharacterBody3D:
			return node
		node = node.get_parent()
	return null


func _adopt_animations(skeleton: Skeleton3D) -> AnimationPlayer:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	# glTF clips are relative to the AnimationPlayer's parent.
	player.root_node = NodePath("..")
	_model.add_child(player)
	var target := _track_root_path(player, skeleton)
	var library := AnimationLibrary.new()
	for packed in animation_scenes:
		if packed == null:
			continue
		var inst := packed.instantiate()
		_model.add_child(inst)
		var src := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var src_skeleton := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		if src == null or src_skeleton == null:
			inst.queue_free()
			continue
		var source_path := _track_root_path(src, src_skeleton)
		for anim_name in src.get_animation_list():
			if library.has_animation(anim_name):
				continue
			var copied: Animation = src.get_animation(anim_name).duplicate(true)
			_retarget(copied, source_path, target)
			if copied.get_track_count() == 0:
				continue
			if anim_name in _LOOP_CLIPS:
				copied.loop_mode = Animation.LOOP_LINEAR
			else:
				copied.loop_mode = Animation.LOOP_NONE
			library.add_animation(anim_name, copied)
		inst.queue_free()
	if library.get_animation_list().size() > 0:
		player.add_animation_library("kay", library)
		for anim_name in library.get_animation_list():
			_clips[anim_name] = "kay/%s" % anim_name
	return player


func _track_root_path(player: AnimationPlayer, skeleton: Skeleton3D) -> String:
	var root := player.get_node_or_null(player.root_node)
	if root == null:
		root = player
	return str(root.get_path_to(skeleton))


func _retarget(anim: Animation, from_path: String, to_path: String) -> void:
	for index in range(anim.get_track_count() - 1, -1, -1):
		var path := str(anim.track_get_path(index))
		var colon := path.rfind(":")
		var node_path := path if colon < 0 else path.substr(0, colon)
		var suffix := "" if colon < 0 else path.substr(colon)
		if node_path == from_path or node_path.ends_with(from_path):
			anim.track_set_path(index, NodePath(to_path + suffix))
		else:
			anim.remove_track(index)


func _apply_clay(root: Node) -> void:
	if clay_shader == null:
		return
	for node in root.find_children("*", "MeshInstance3D", true):
		var mesh := node as MeshInstance3D
		var current: Material = mesh.get_active_material(0)
		var painted := ShaderMaterial.new()
		painted.shader = clay_shader
		if current is StandardMaterial3D and current.albedo_texture != null:
			painted.set_shader_parameter("albedo_tex", current.albedo_texture)
		painted.set_shader_parameter("clay_dark", Vector3(clay_dark.r, clay_dark.g, clay_dark.b))
		painted.set_shader_parameter("clay_light", Vector3(clay_light.r, clay_light.g, clay_light.b))
		mesh.material_override = painted


func _attach_weapon(skeleton: Skeleton3D) -> void:
	if weapon_scene == null or hand_bone == "" or skeleton.find_bone(hand_bone) < 0:
		return
	var attach := BoneAttachment3D.new()
	attach.name = "WeaponHold"
	attach.bone_name = hand_bone
	skeleton.add_child(attach)
	var weapon := weapon_scene.instantiate() as Node3D
	attach.add_child(weapon)
	weapon.position = weapon_position
	weapon.rotation_degrees = weapon_rotation_degrees
	weapon.scale = weapon_scale
	_weapon = weapon


func _attach_crystal(skeleton: Skeleton3D) -> void:
	if not show_crystal or skeleton.find_bone(chest_bone) < 0:
		return
	var attach := BoneAttachment3D.new()
	attach.name = "CoreHold"
	attach.bone_name = chest_bone
	skeleton.add_child(attach)
	var gem := MeshInstance3D.new()
	gem.name = "Core"
	var shape := SphereMesh.new()
	shape.radius = crystal_radius
	shape.height = crystal_radius * 2.0
	shape.radial_segments = 8
	shape.rings = 4
	gem.mesh = shape
	gem.material_override = crystal_material
	gem.position = crystal_offset
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	attach.add_child(gem)
