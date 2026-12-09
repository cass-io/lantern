class_name Imbuement
extends Resource
## One way the sword can be prepared. Numbers live on the resource.
## Behavior lives on the script that extends this, so a new imbuement is
## a new resource plus a few hooks — the same shape as [Spell].
##
## [method on_primary] runs when a swing actually starts.
## [method on_secondary] may replace the mana bolt; return true when it does.
## Block is a hold: pressed, held, released. [method filter_incoming] can
## eat or shrink a hit that has already reached the body.

@export var id: StringName = &""
@export var display_name: String = "Imbuement"
@export_multiline var description: String = ""
@export var tint: Color = Color(0.9, 0.9, 0.85, 1)
@export var primary_mana_cost: float = 0.0
@export var secondary_mana_cost: float = 0.0
@export var block_mana_per_second: float = 0.0


## 1 keeps the normal sword swing. Lower values are a punch or a pommel.
func melee_damage_scale(_user: Node) -> float:
	return 1.0


func on_primary(_user: Node) -> void:
	pass


func handles_secondary() -> bool:
	return false


## Return true to swallow the cast (the mana bolt does not also fire).
func on_secondary(_user: Node) -> bool:
	return false


func on_block_pressed(_user: Node) -> void:
	pass


func on_block_held(_user: Node, _delta: float) -> void:
	pass


func on_block_released(_user: Node) -> void:
	pass


## Damage that should still land. 0 blocks the hit outright.
func filter_incoming(_user: Node, amount: float, _source: Node, _at: Vector3) -> float:
	return amount
