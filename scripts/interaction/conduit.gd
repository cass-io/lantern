class_name Conduit
extends Interactable
## The cracked mana conduit in the piazza.
##
## Talking to it opens a [Dialogue]. The resolution is not hardcoded here:
## the chosen line writes the world flag [code]conduit_outcome[/code], and
## this node only wears that flag. Cracked and siphoned flicker. A mason's
## brace is steady warm gold. A Watch seal is steady cool blue-white.

const FLAG := &"conduit_outcome"

@export var dialogue: Dialogue
@export var crystal: MeshInstance3D
@export var shard: MeshInstance3D
@export var cracks: Node3D
@export var cap: Node3D
@export var inlay: Node3D
@export var pad: MeshInstance3D
@export var light: OmniLight3D
@export var wash: OmniLight3D

var _outcome := ""
var _flicker := true
var _time := 0.0
var _light_energy := 2.6
var _wash_energy := 1.35


func _ready() -> void:
	super()
	if not QuestManager.flag_changed.is_connected(_on_flag):
		QuestManager.flag_changed.connect(_on_flag)
	_apply(QuestManager.get_flag(FLAG))


func outcome() -> String:
	return _outcome


func is_flickering() -> bool:
	return _flicker


func cracks_visible() -> bool:
	return cracks != null and cracks.visible


func get_prompt() -> String:
	if QuestManager.state_name(&"cracked_conduit") == "active" and _outcome == "":
		return "Work the conduit"
	return "Inspect the conduit"


func _on_interact(_by: Node) -> void:
	if dialogue == null or DialogueManager.is_open():
		return
	DialogueManager.start(dialogue)


func _process(delta: float) -> void:
	_time += delta
	if light == null:
		return
	if not _flicker:
		light.light_energy = _light_energy
		if wash != null:
			wash.light_energy = _wash_energy
		return
	var speed := 7.5 if _outcome == "siphoned" else 3.4
	var pulse := 0.42 + 0.58 * absf(sin(_time * speed))
	light.light_energy = _light_energy * pulse
	if wash != null:
		wash.light_energy = _wash_energy * (0.65 + 0.35 * pulse)


func _on_flag(flag_id: StringName, value: String) -> void:
	if flag_id != FLAG:
		return
	_apply(value)


func _apply(value: String) -> void:
	_outcome = value
	var crystal_color := Color(1.0, 0.32, 0.08)
	var wash_color := Color(1.0, 0.38, 0.12)
	var pad_color := Color(0.32, 0.16, 0.1)
	_flicker = true
	_light_energy = 2.8
	_wash_energy = 1.15
	var show_cracks := true
	var show_shard := true
	var show_cap := false
	var show_inlay := false
	var crystal_scale := Vector3(1.0, 1.0, 1.0)
	match value:
		"stabilized":
			crystal_color = Color(1.0, 0.74, 0.28)
			wash_color = Color(1.0, 0.72, 0.38)
			pad_color = Color(0.55, 0.4, 0.22)
			_flicker = false
			_light_energy = 2.4
			_wash_energy = 1.7
			show_cracks = false
			show_shard = false
			show_inlay = true
			crystal_scale = Vector3(1.05, 1.15, 1.05)
		"siphoned":
			crystal_color = Color(0.58, 0.18, 0.98)
			wash_color = Color(0.48, 0.16, 0.85)
			pad_color = Color(0.22, 0.1, 0.28)
			_flicker = true
			_light_energy = 3.1
			_wash_energy = 1.45
			show_cracks = true
			show_shard = true
			crystal_scale = Vector3(0.72, 1.25, 0.72)
		"sealed":
			crystal_color = Color(0.72, 0.86, 1.0)
			wash_color = Color(0.62, 0.78, 1.0)
			pad_color = Color(0.45, 0.5, 0.58)
			_flicker = false
			_light_energy = 1.55
			_wash_energy = 1.25
			show_cracks = false
			show_shard = false
			show_cap = true
			crystal_scale = Vector3(0.7, 0.55, 0.7)
		_:
			pass
	_paint(crystal, crystal_color, 2.8 if value != "sealed" else 1.3)
	_paint(shard, crystal_color, 2.2)
	if crystal != null:
		crystal.scale = crystal_scale
	if cracks != null:
		cracks.visible = show_cracks
	if shard != null:
		shard.visible = show_shard
	if cap != null:
		cap.visible = show_cap
	if inlay != null:
		inlay.visible = show_inlay
		if inlay is MeshInstance3D:
			_paint(inlay as MeshInstance3D, Color(1.0, 0.74, 0.28), 2.2)
	_paint_pad(pad_color)
	if light != null:
		light.light_color = crystal_color
		light.light_energy = _light_energy
	if wash != null:
		wash.light_color = wash_color
		wash.light_energy = _wash_energy
	prompt_changed.emit(get_prompt())


func _paint(mesh: MeshInstance3D, color: Color, energy: float) -> void:
	if mesh == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = 0.18
	mesh.material_override = material


func _paint_pad(color: Color) -> void:
	if pad == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	pad.material_override = material
