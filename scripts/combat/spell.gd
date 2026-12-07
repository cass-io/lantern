class_name Spell
extends Resource
## One castable spell, stored as data.
##
## An enchantment later can duplicate this resource and change the cost,
## the damage, or the projectile scene without editing [SpellCaster].
## Alchemy recipes and staves should hand the caster a Spell, not a pile of numbers.

@export var spell_name: String = "Mana Bolt"
@export_multiline var description: String = "A small bolt of practical mana. Street lamps run on the same stuff."
@export var mana_cost: float = 15.0
@export var damage: float = 18.0
@export var cooldown: float = 0.4
@export var speed: float = 22.0
## Meters the projectile travels before it fades, even if it hits nothing.
@export var max_range: float = 20.0
@export var projectile_scene: PackedScene
