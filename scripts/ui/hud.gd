extends CanvasLayer
## Player-facing bars. Finds the player through the "player" group and
## the interactor through "player_interactor", then listens. It does not
## reach into the movement code.

@onready var health_label: Label = $Margin/Rows/HealthBlock/HealthLabel
@onready var health_bar: ProgressBar = $Margin/Rows/HealthBlock/HealthBar
@onready var mana_label: Label = $Margin/Rows/HealthBlock/ManaLabel
@onready var mana_bar: ProgressBar = $Margin/Rows/HealthBlock/ManaBar
@onready var prompt_label: Label = $Prompt
@onready var notice_label: Label = $Notice
@onready var death_label: Label = $DeathLabel

var _health_fill: StyleBoxFlat
var _target: Interactable
var _notice_time := 0.0

const _HEALTHY := Color(0.42, 0.72, 0.4)
const _HURT := Color(0.82, 0.32, 0.26)


func _ready() -> void:
	_health_fill = (health_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	health_bar.add_theme_stylebox_override("fill", _health_fill)
	prompt_label.visible = false
	notice_label.visible = false
	death_label.visible = false
	_bind_player()


func _process(delta: float) -> void:
	if _notice_time <= 0.0:
		return
	_notice_time -= delta
	if _notice_time <= 0.0:
		notice_label.visible = false


func _bind_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("HUD could not find a node in group 'player'.")
		return
	var stats := player.get_node_or_null("Stats") as StatsComponent
	if stats != null:
		stats.health_changed.connect(_on_health_changed)
		stats.mana_changed.connect(_on_mana_changed)
		_on_health_changed(stats.current_health, stats.max_health)
		_on_mana_changed(stats.current_mana, stats.max_mana)
	if player.has_signal("defeated"):
		player.defeated.connect(_on_player_defeated)
	var caster := player.get_node_or_null("SpellCaster") as SpellCaster
	if caster != null and caster.has_signal("cast_failed"):
		caster.cast_failed.connect(_on_cast_failed)
	var interactor := get_tree().get_first_node_in_group("player_interactor") as Interactor
	if interactor != null:
		interactor.target_changed.connect(_on_target_changed)
		_on_target_changed(interactor.get_target())


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maxf(maximum, 1.0)
	health_bar.value = current
	health_label.text = "Health  %d / %d" % [roundi(current), roundi(maximum)]
	var ratio := current / maximum if maximum > 0.0 else 0.0
	_health_fill.bg_color = _HURT if ratio <= 0.3 else _HEALTHY


func _on_mana_changed(current: float, maximum: float) -> void:
	mana_bar.max_value = maxf(maximum, 1.0)
	mana_bar.value = current
	mana_label.text = "Mana  %d / %d" % [roundi(current), roundi(maximum)]


func _on_player_defeated() -> void:
	death_label.visible = true
	death_label.text = "Defeated\nThe piazza resets."


func _on_cast_failed(reason: String) -> void:
	notice_label.text = reason
	notice_label.visible = true
	_notice_time = 1.2


func _on_target_changed(target: Interactable) -> void:
	if _target != null and is_instance_valid(_target) and _target.prompt_changed.is_connected(_on_prompt_changed):
		_target.prompt_changed.disconnect(_on_prompt_changed)
	_target = target
	if target == null:
		prompt_label.visible = false
		return
	target.prompt_changed.connect(_on_prompt_changed)
	_on_prompt_changed(target.get_prompt())


func _on_prompt_changed(text: String) -> void:
	prompt_label.text = "Press E  —  %s" % text
	prompt_label.visible = true
