class_name HitFlash
extends Node
## Paints one mesh for a moment when this fighter is hit.
## Connect [signal Hurtbox.hit_received] to [method flash].

## Every mesh under [member target] flashes. Characters are several meshes now;
## a single body mesh was enough when the fighter was one capsule.
@export var target: Node
@export var flash_color := Color(1.0, 0.9, 0.88)
@export var duration: float = 0.09

var _remaining := 0.0
var _material: StandardMaterial3D
var _saved: Dictionary = {}


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = flash_color
	_material.emission_enabled = true
	_material.emission = flash_color
	_material.emission_energy_multiplier = 0.7
	_material.roughness = 0.35


func flash(_amount: float = 0.0, _source: Node = null) -> void:
	if target == null:
		return
	_restore()
	_remaining = duration
	var meshes: Array[MeshInstance3D] = []
	if target is MeshInstance3D:
		meshes.append(target)
	for child in target.find_children("*", "MeshInstance3D", true):
		meshes.append(child as MeshInstance3D)
	for mesh in meshes:
		_saved[mesh] = mesh.material_override
		mesh.material_override = _material


func _process(delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_restore()


func _restore() -> void:
	for mesh in _saved.keys():
		if is_instance_valid(mesh):
			mesh.material_override = _saved[mesh]
	_saved.clear()
