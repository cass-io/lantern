extends Node3D
## Pulls one named mesh out of an instanced model.
##
## Kenney's door is a frame and a panel in one file. The panel has to swing
## on its own, so this keeps that mesh and drops the frame.

@export var source: PackedScene
@export var part_name := "door"
@export var surface_material: Material


func _ready() -> void:
	if source == null:
		return
	var inst := source.instantiate()
	var part := inst.find_child(part_name, true, false) as Node3D
	if part == null:
		push_warning("extract_part found no '%s'." % part_name)
		inst.queue_free()
		return
	var kept := part.transform
	# The imported scene owns this mesh. Clear that before moving it, or
	# Godot warns that the old owner no longer matches the tree.
	part.owner = null
	part.reparent(self, false)
	part.transform = kept
	if surface_material != null and part is MeshInstance3D:
		part.material_override = surface_material
	inst.free()
