class_name HumanoidAnimator
extends Node
## Plays a KayKit humanoid clip from movement and combat, without root motion.
##
## The character scene and the animation files share bone names but not node
## paths, so clips are copied onto this model's skeleton at runtime.
## An AnimationTree state machine crossfades idle, walk, run, and air, and
## oneshots (attack, cast, land, death) hold until the clip ends.
## Gameplay timing stays on MeleeAttack and SpellCaster. These clips are cosmetic.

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
@export var land_clip := "Jump_Land"
@export var attack_clip := "Melee_1H_Attack_Slice_Horizontal"
@export var cast_clip := "Ranged_Magic_Shoot"
@export var death_clip := "Death_A"
@export var run_speed := 7.0

@export var hand_bone := "handslot.r"
@export var weapon_scene: PackedScene
@export var weapon_position := Vector3.ZERO
@export var weapon_rotation_degrees := Vector3.ZERO
@export var weapon_scale := Vector3.ONE

@export var show_crystal := false
@export var chest_bone := "chest"
@export var crystal_material: Material
@export var crystal_offset := Vector3(0.0, 0.02, 0.12)
@export var crystal_radius := 0.1

@export var clay_shader: Shader

var _model: Node3D
var _body: CharacterBody3D
var _anim: AnimationPlayer
var _tree: AnimationTree
var _playback: AnimationNodeStateMachinePlayback
var _clips: Dictionary = {}
var _state := ""
var _locked := ""
var _lock_left := 0.0
var _dead := false
var _was_airborne := false


func _ready() -> void:
	_model = get_node_or_null(model_path) as Node3D
	_body = _fighter()
	if _model == null or _body == null:
		push_warning("HumanoidAnimator is missing its model or body.")
		return
	_apply_clay(_model)
	var skeleton := _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		push_warning("HumanoidAnimator found no skeleton on %s." % _model.name)
		return
	_anim = _adopt_animations(skeleton)
	_attach_weapon(skeleton)
	_attach_crystal(skeleton)
	_build_tree()
	var melee := _body.get_node_or_null("Melee") as MeleeAttack
	if melee != null:
		melee.attack_started.connect(_on_attack)
	var spells := _body.get_node_or_null("SpellCaster") as SpellCaster
	if spells != null and cast_clip != "":
		spells.cast_succeeded.connect(_on_cast)
	var stats := _body.get_node_or_null("Stats") as StatsComponent
	if stats != null:
		stats.died.connect(play_death)


func _physics_process(delta: float) -> void:
	if _dead or _body == null or _playback == null:
		return
	if _locked != "":
		_lock_left -= delta
		if _lock_left > 0.0:
			return
		_locked = ""
	var airborne := not _body.is_on_floor()
	if airborne:
		_was_airborne = true
		_go("air")
		return
	if _was_airborne:
		_was_airborne = false
		if _has("land"):
			_lock("land")
			return
	var speed := Vector2(_body.velocity.x, _body.velocity.z).length()
	if speed >= run_speed:
		_go("run")
	elif speed > 0.35:
		_go("walk")
	else:
		_go("idle")


func play_death() -> void:
	if _dead:
		return
	_dead = true
	_locked = "death"
	_lock_left = 100.0
	_go("death", true)


func _on_attack() -> void:
	if _dead or not _has("attack"):
		return
	_lock("attack")


func _on_cast(_spell: Spell) -> void:
	if _dead or not _has("cast"):
		return
	_lock("cast")


func _lock(state: String) -> void:
	_locked = state
	_lock_left = _clip_length(state)
	_go(state, true)


func _go(state: String, restart: bool = false) -> void:
	if _playback == null or not _has(state):
		return
	if not restart and _state == state:
		return
	_state = state
	if restart:
		_playback.start(state)
	else:
		_playback.travel(state)


func _has(state: String) -> bool:
	return _clips.has(_clip_key(state))


func _clip_key(state: String) -> String:
	match state:
		"idle":
			return idle_clip
		"walk":
			return walk_clip
		"run":
			return run_clip
		"air":
			return air_clip
		"land":
			return land_clip
		"attack":
			return attack_clip
		"cast":
			return cast_clip
		"death":
			return death_clip
	return ""


func _clip_length(state: String) -> float:
	var full: String = _clips.get(_clip_key(state), "")
	if full == "" or _anim == null or not _anim.has_animation(full):
		return 0.35
	return maxf(_anim.get_animation(full).length, 0.15)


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
	# glTF clips are relative to the AnimationPlayer's parent, which is root_node.
	player.root_node = NodePath("..")
	_model.add_child(player)
	var target := _track_root_path(player, skeleton)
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
		var library := AnimationLibrary.new()
		for anim_name in src.get_animation_list():
			var copied: Animation = src.get_animation(anim_name).duplicate(true)
			_retarget(copied, source_path, target)
			if copied.get_track_count() == 0:
				continue
			if anim_name in _LOOP_CLIPS:
				copied.loop_mode = Animation.LOOP_LINEAR
			else:
				copied.loop_mode = Animation.LOOP_NONE
			library.add_animation(anim_name, copied)
			_clips[anim_name] = anim_name
		var lib_name := "clips%d" % player.get_animation_library_list().size()
		if library.get_animation_list().size() > 0:
			player.add_animation_library(lib_name, library)
			for anim_name in library.get_animation_list():
				_clips[anim_name] = "%s/%s" % [lib_name, anim_name]
		inst.queue_free()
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


func _build_tree() -> void:
	var machine := AnimationNodeStateMachine.new()
	var states: PackedStringArray = ["idle", "walk", "run", "air", "land", "attack", "cast", "death"]
	for state in states:
		if not _has(state):
			continue
		var node := AnimationNodeAnimation.new()
		node.animation = StringName(_clips[_clip_key(state)])
		machine.add_node(state, node)
	for from_state in states:
		if not machine.has_node(from_state):
			continue
		for to_state in states:
			if from_state == to_state or not machine.has_node(to_state):
				continue
			var transition := AnimationNodeStateMachineTransition.new()
			transition.xfade_time = 0.08 if from_state in ["attack", "cast", "land", "death"] else 0.16
			transition.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			machine.add_transition(from_state, to_state, transition)
	if machine.has_node("idle"):
		var into := AnimationNodeStateMachineTransition.new()
		into.xfade_time = 0.0
		machine.add_transition("Start", "idle", into)
	_tree = AnimationTree.new()
	_tree.name = "AnimationTree"
	_model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_anim)
	_tree.tree_root = machine
	_tree.active = true
	# Playback exists only after the tree is in the scene and active.
	call_deferred("_start_idle")


func _start_idle() -> void:
	if _tree == null:
		return
	_playback = _tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if _playback != null and not _dead:
		_go("idle", true)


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
