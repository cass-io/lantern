@tool
class_name BoxProp
extends StaticBody3D
## A box whose mesh and collision follow [member size].
##
## The piazza is built from these: paving, walls, the ramp, crates.
## @tool redraws the box in the editor while you drag the size.
## Each instance gets its own mesh, so changing one crate does not resize the others.
##
## [member origin_at_base] puts the node's origin on the bottom face, which
## makes walls and crates easy to sit on the ground. Turn it off for the ramp
## so the origin stays at the center while the node is rotated.

@export var size: Vector3 = Vector3.ONE:
	set(value):
		size = value
		_apply()

@export var box_material: Material:
	set(value):
		box_material = value
		_apply()

@export var origin_at_base: bool = true:
	set(value):
		origin_at_base = value
		_apply()

## Collision stays when this is off, so a Kenney mesh can replace the box
## without moving the shapes the player already walks on.
@export var show_mesh: bool = true:
	set(value):
		show_mesh = value
		_apply()

var _owned_mesh: BoxMesh
var _owned_shape: BoxShape3D


func _ready() -> void:
	_apply()


func _apply() -> void:
	var mesh_instance := get_node_or_null("Mesh") as MeshInstance3D
	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if mesh_instance == null or shape_node == null:
		return
	# A mesh stored on the prototype scene would be shared by every copy.
	# Each prop keeps a private mesh and shape so one crate cannot resize another.
	if _owned_mesh == null:
		_owned_mesh = BoxMesh.new()
		mesh_instance.mesh = _owned_mesh
	if _owned_shape == null:
		_owned_shape = BoxShape3D.new()
		shape_node.shape = _owned_shape
	var safe := Vector3(maxf(size.x, 0.05), maxf(size.y, 0.05), maxf(size.z, 0.05))
	_owned_mesh.size = safe
	_owned_shape.size = safe
	var offset := Vector3(0.0, safe.y * 0.5, 0.0) if origin_at_base else Vector3.ZERO
	mesh_instance.position = offset
	shape_node.position = offset
	mesh_instance.material_override = box_material
	mesh_instance.visible = show_mesh
