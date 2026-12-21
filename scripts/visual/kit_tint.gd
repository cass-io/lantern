extends Node
## Dresses Kenney kit pieces with the project's PBR stone, plaster, and roof
## so cream colormaps and repeating brick grids no longer read as programmer art.

@export var tint: Color = Color(0.72, 0.64, 0.52)
@export var wall_material: Material
@export var roof_material: Material

const PLASTER := preload("res://assets/materials/plaster_pbr.tres")
const LIMESTONE := preload("res://assets/materials/limestone.tres")
const STONE := preload("res://assets/materials/stone_dark.tres")
const ROOF := preload("res://assets/materials/roof_tiles.tres")
const WOOD := preload("res://assets/materials/wood_pbr.tres")
const ROCK := preload("res://assets/materials/ridge_rock.tres")


func _ready() -> void:
	if wall_material == null:
		wall_material = PLASTER
	if roof_material == null:
		roof_material = ROOF
	_walk(self, String(name).to_lower())


func _walk(node: Node, trail: String) -> void:
	var path := (trail + "/" + String(node.name)).to_lower()
	if node is MeshInstance3D:
		_dress(node as MeshInstance3D, path)
	for child in node.get_children():
		_walk(child, path)


func _dress(mi: MeshInstance3D, path: String) -> void:
	var mesh_path := ""
	if mi.mesh != null:
		mesh_path = mi.mesh.resource_path.to_lower() + " " + mi.mesh.resource_name.to_lower()
	var key := path + " " + mesh_path
	if key.contains("water") or key.contains("ignore"):
		return
	if _keeps_kit(key):
		_tint_mesh(mi)
		return
	if key.contains("roof"):
		mi.material_override = roof_material
		return
	if key.contains("rock"):
		mi.material_override = ROCK
		return
	if key.contains("plank") or key.contains("cart") or key.contains("bench") or key.contains("stall"):
		_tint_mesh(mi)
		return
	if key.contains("pillar") or key.contains("column") or key.contains("fountain") or key.contains("arch") or key.contains("doorway"):
		mi.material_override = STONE
		return
	if _is_wall(key):
		mi.material_override = wall_material
		return
	_tint_mesh(mi)


func _is_wall(path: String) -> bool:
	return (
		path.contains("wall")
		or path.contains("front_")
		or path.contains("south_")
		or path.contains("east_")
		or path.contains("west_")
		or path.contains("room")
		or path.contains("corner")
		or path.contains("facade")
	)


func _keeps_kit(path: String) -> bool:
	return (
		path.contains("banner")
		or path.contains("hedge")
		or path.contains("window")
		or path.contains("shutter")
		or path.contains("glass")
		or path.contains("tree")
		or path.contains("lantern")
		or path.contains("crystal")
	)


func _tint_mesh(mi: MeshInstance3D) -> void:
	var src := mi.material_override if mi.material_override != null else mi.get_active_material(0)
	if src is StandardMaterial3D:
		var copy := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
		copy.albedo_color = copy.albedo_color * tint
		mi.material_override = copy
	elif mi.mesh != null and mi.material_override == null:
		mi.material_override = LIMESTONE
