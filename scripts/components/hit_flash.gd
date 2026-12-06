class_name HitFlash
extends Node
## Paints one mesh for a moment when this fighter is hit.
## Connect [signal Hurtbox.hit_received] to [method flash].

@export var mesh: MeshInstance3D
@export var flash_color := Color(1.0, 0.9, 0.88)
@export var duration: float = 0.09

var _remaining := 0.0
var _material: StandardMaterial3D


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = flash_color
	_material.emission_enabled = true
	_material.emission = flash_color
	_material.emission_energy_multiplier = 0.7
	_material.roughness = 0.35


func flash(_amount: float = 0.0, _source: Node = null) -> void:
	if mesh == null:
		return
	_remaining = duration
	mesh.material_override = _material


func _process(delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining -= delta
	if _remaining <= 0.0 and mesh != null:
		mesh.material_override = null
