class_name StatsComponent
extends Node
## Shared vitals for the player, enemies, and anything else that can be hurt
## or spend mana. Combat and UI listen to the signals; they don't need to know
## whether the owner is a person, a homunculus, or a crate.
##
## The player scene names this node "Stats". The HUD looks it up that way.

signal health_changed(current: float, maximum: float)
signal mana_changed(current: float, maximum: float)
signal died

@export var max_health: float = 100.0
@export var max_mana: float = 0.0
## Mana restored per second while alive and not already full. Enemies leave this at 0.
@export var mana_regen_per_second: float = 0.0
## Health restored per second while alive. Enemies leave this at 0.
@export var health_regen_per_second: float = 0.0

var current_health: float = 0.0
var current_mana: float = 0.0
var bonus_mana_regen: float = 0.0
var bonus_health_regen: float = 0.0

var _dead := false


func _ready() -> void:
	current_health = max_health
	current_mana = max_mana
	health_changed.emit(current_health, max_health)
	mana_changed.emit(current_mana, max_mana)


func _process(delta: float) -> void:
	if _dead:
		return
	var mana_rate := mana_regen_per_second + bonus_mana_regen
	if mana_rate > 0.0:
		restore_mana(mana_rate * delta)
	var health_rate := health_regen_per_second + bonus_health_regen
	if health_rate > 0.0:
		heal(health_rate * delta)


func revive() -> void:
	_dead = false
	current_health = max_health
	current_mana = max_mana
	health_changed.emit(current_health, max_health)
	mana_changed.emit(current_mana, max_mana)


func is_dead() -> bool:
	return _dead


func take_damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		_dead = true
		died.emit()


func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)


## Returns false when there isn't enough mana. Callers decide what that means.
func spend_mana(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if current_mana < amount:
		return false
	current_mana -= amount
	mana_changed.emit(current_mana, max_mana)
	return true


## Spends what it can. Returns true when mana is still left afterwards.
func drain_mana(amount: float) -> bool:
	if _dead or amount <= 0.0:
		return current_mana > 0.0
	current_mana = maxf(0.0, current_mana - amount)
	mana_changed.emit(current_mana, max_mana)
	return current_mana > 0.0


func restore_mana(amount: float) -> void:
	if _dead or amount <= 0.0 or current_mana >= max_mana:
		return
	current_mana = minf(max_mana, current_mana + amount)
	mana_changed.emit(current_mana, max_mana)
