class_name CrystalLamp
extends Interactable
## A street lamp powered by a mana crystal, the way a real city here lights a square.
##
## Draining it darkens that corner and gives the player mana. Relighting it
## spends mana. The lamp stays how you left it: the piazza remembers the choice
## for the rest of the scene. A save system would write this down later.

@export var crystal: MeshInstance3D
@export var light: OmniLight3D
@export var lit_material: Material
@export var spent_material: Material
@export var drain_amount: float = 30.0
@export var relight_cost: float = 10.0

var _lit := true


func get_prompt() -> String:
	if _lit:
		return "Drain crystal"
	return "Relight (%d mana)" % int(relight_cost)


func _on_interact(by: Node) -> void:
	var stats := by.get_node_or_null("Stats") as StatsComponent
	if _lit:
		_set_lit(false)
		if stats != null:
			stats.restore_mana(drain_amount)
		prompt_changed.emit(get_prompt())
		return
	if stats == null or not stats.spend_mana(relight_cost):
		prompt_changed.emit("Not enough mana")
		return
	_set_lit(true)
	prompt_changed.emit(get_prompt())


func _set_lit(lit: bool) -> void:
	_lit = lit
	if crystal != null:
		crystal.material_override = lit_material if lit else spent_material
	if light != null:
		light.visible = lit
