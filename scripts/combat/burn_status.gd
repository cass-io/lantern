class_name BurnStatus
extends Node
## Damage over time. A second application refreshes the clock instead of stacking.

var dps := 4.0
var time_left := 2.0

var _stats: StatsComponent
var _light: OmniLight3D


func setup(stats: StatsComponent, damage_per_second: float, duration: float) -> void:
	_stats = stats
	dps = damage_per_second
	time_left = duration


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.light_energy = 0.6
	_light.omni_range = 2.2
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	if _stats == null or _stats.is_dead():
		queue_free()
		return
	time_left -= delta
	_stats.take_damage(dps * delta)
	if _light != null:
		_light.light_energy = 0.35 + 0.4 * absf(sin(time_left * 18.0))
	if time_left <= 0.0:
		queue_free()
