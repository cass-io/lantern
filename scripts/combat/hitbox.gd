class_name Hitbox
extends Area3D
## A short-lived volume enabled only during the active frames of a swing.
## The red debug mesh is optional: clear [member debug_mesh] to hide it.
##
## collision_mask is chosen on the scene, not here. The player's swing
## listens for enemy hurtboxes; an enemy's swing listens for the player.
## One swing records what it already hit so a single overlap can't double-dip.

signal hit(amount: float, target: Hurtbox)

@export var damage: float = 10.0
@export var debug_mesh: MeshInstance3D

var _attacker: Node
var _already: Dictionary = {}
var _sweep_in := 0


func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)
	if debug_mesh != null:
		debug_mesh.visible = false


## [param attacker] is the body that owns the swing, so we can ignore our own hurtbox.
func activate(attacker: Node) -> void:
	_attacker = attacker
	_already.clear()
	monitoring = true
	# Overlaps that already exist don't emit area_entered. Check them once
	# physics has had a frame to notice the shape is on.
	_sweep_in = 2
	if debug_mesh != null:
		debug_mesh.visible = true


func deactivate() -> void:
	monitoring = false
	_sweep_in = 0
	if debug_mesh != null:
		debug_mesh.visible = false


func _physics_process(_delta: float) -> void:
	if _sweep_in <= 0:
		return
	_sweep_in -= 1
	if _sweep_in > 0 or not monitoring:
		return
	for area in get_overlapping_areas():
		_try_hit(area)


func _on_area_entered(area: Area3D) -> void:
	_try_hit(area)


func _try_hit(area: Area3D) -> void:
	if not monitoring or not area is Hurtbox:
		return
	var hurt := area as Hurtbox
	if _already.has(hurt):
		return
	var body := hurt.get_body()
	if body != null and body == _attacker:
		return
	_already[hurt] = true
	hurt.receive_hit(damage, _attacker)
	hit.emit(damage, hurt)
