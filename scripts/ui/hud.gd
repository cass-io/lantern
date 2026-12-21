extends CanvasLayer
## Player-facing bars. Finds the player through the "player" group and
## the interactor through "player_interactor", then listens. It does not
## reach into the movement code.
##
## Every control ignores the mouse. Container nodes default to PASS and a
## bare Control defaults to STOP. The layout spacer fills the middle of
## the window, which is exactly where a captured cursor sits, so those
## clicks were consumed as GUI input and never reached the player's
## attack / cast handler. This HUD is not a set of buttons.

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
var _imbuement_label: Label
var _speed_label: Label
var _objective_label: Label
var _crosshair: Control
var _show_speed := false
var _prompt_hidden_for_ui := false
var _player: Node

const _HEALTHY := Color(0.42, 0.72, 0.4)
const _HURT := Color(0.82, 0.32, 0.26)


func _ready() -> void:
	_health_fill = (health_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	health_bar.add_theme_stylebox_override("fill", _health_fill)
	prompt_label.visible = false
	notice_label.visible = false
	death_label.visible = false
	add_to_group("hud")
	_build_crosshair()
	_build_imbuement_label()
	_build_speed_label()
	_build_objective()
	_build_belt()
	_build_runes()
	_build_toast()
	_build_compass()
	_attach_panels()
	_dress_hud()
	_ignore_pointer(self)
	_bind_player()
	if not QuestManager.quest_changed.is_connected(_on_quest_changed):
		QuestManager.quest_changed.connect(_on_quest_changed)
	if not Satchel.changed.is_connected(_refresh_progress):
		Satchel.changed.connect(_refresh_progress)
	if not Satchel.toast.is_connected(_on_toast):
		Satchel.toast.connect(_on_toast)
	if not FactionManager.reputation_changed.is_connected(_on_rep):
		FactionManager.reputation_changed.connect(_on_rep)
	_on_quest_changed(&"")
	_refresh_progress()


func _dress_hud() -> void:
	_backing_behind($Margin/Rows/HealthBlock, Vector2(-10, -8), Vector2(18, 14))
	_backing_behind($Margin/Rows/Hints, Vector2(-10, -6), Vector2(16, 10))
	_backing_behind(get_node_or_null("FlaskBelt") as Control, Vector2(-10, -6), Vector2(16, 10))
	_backing_behind(get_node_or_null("RuneReadout") as Control, Vector2(-10, -6), Vector2(16, 10))
	_backing_behind(_objective_label, Vector2(-12, -6), Vector2(24, 12))
	var hints := get_node_or_null("Margin/Rows/Hints") as Label
	if hints != null:
		hints.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84, 1.0))
	if _imbuement_label != null:
		_imbuement_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		_imbuement_label.add_theme_constant_override("shadow_offset_x", 1)
		_imbuement_label.add_theme_constant_override("shadow_offset_y", 1)


func _backing_behind(target: Control, pad_pos: Vector2, pad_size: Vector2) -> void:
	if target == null:
		return
	if target is Label:
		(target as Label).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		(target as Label).add_theme_constant_override("shadow_offset_x", 1)
		(target as Label).add_theme_constant_override("shadow_offset_y", 1)
	var panel := Panel.new()
	panel.name = "%sBacking" % target.name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.04, 0.74)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.82, 0.72, 0.5, 0.28)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	panel.add_theme_stylebox_override("panel", style)
	if target.get_parent() == self:
		panel.anchor_left = target.anchor_left
		panel.anchor_top = target.anchor_top
		panel.anchor_right = target.anchor_right
		panel.anchor_bottom = target.anchor_bottom
		panel.offset_left = target.offset_left + pad_pos.x
		panel.offset_top = target.offset_top + pad_pos.y
		panel.offset_right = target.offset_right + pad_pos.x + pad_size.x
		panel.offset_bottom = target.offset_bottom + pad_pos.y + pad_size.y
		add_child(panel)
		move_child(panel, target.get_index())
	else:
		panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.offset_left = pad_pos.x
		panel.offset_top = pad_pos.y
		panel.offset_right = pad_size.x
		panel.offset_bottom = pad_size.y
		target.add_child(panel)
		target.move_child(panel, 0)
		panel.show_behind_parent = true


func _ignore_pointer(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_pointer(child)


func _build_crosshair() -> void:
	var layer := Control.new()
	layer.name = "Crosshair"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	_crosshair = layer
	var color := Color(0.97, 0.95, 0.88, 0.92)
	var arm := 8.0
	var gap := 5.0
	var thick := 2.0
	_add_mark(layer, Vector2(-gap - arm, -thick * 0.5), Vector2(arm, thick), color)
	_add_mark(layer, Vector2(gap, -thick * 0.5), Vector2(arm, thick), color)
	_add_mark(layer, Vector2(-thick * 0.5, -gap - arm), Vector2(thick, arm), color)
	_add_mark(layer, Vector2(-thick * 0.5, gap), Vector2(thick, arm), color)


func _add_mark(parent: Control, offset: Vector2, size: Vector2, color: Color) -> void:
	var mark := ColorRect.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.color = color
	mark.anchor_left = 0.5
	mark.anchor_top = 0.5
	mark.anchor_right = 0.5
	mark.anchor_bottom = 0.5
	mark.offset_left = offset.x
	mark.offset_top = offset.y
	mark.offset_right = offset.x + size.x
	mark.offset_bottom = offset.y + size.y
	parent.add_child(mark)


func _process(delta: float) -> void:
	if _notice_time > 0.0:
		_notice_time -= delta
		if _notice_time <= 0.0:
			notice_label.visible = false
			var toast := get_node_or_null("Toast") as Label
			if toast != null:
				toast.visible = false
	_refresh_speed()
	var talking := DialogueManager.blocks_gameplay()
	if _crosshair != null:
		_crosshair.visible = not talking
	if talking:
		if prompt_label.visible:
			prompt_label.visible = false
			_prompt_hidden_for_ui = true
	elif _prompt_hidden_for_ui:
		_prompt_hidden_for_ui = false
		if _target != null and is_instance_valid(_target):
			_on_prompt_changed(_target.get_prompt())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_speed"):
		_show_speed = not _show_speed
		if _speed_label != null:
			_speed_label.visible = _show_speed


func _build_imbuement_label() -> void:
	_imbuement_label = Label.new()
	_imbuement_label.name = "ImbuementLabel"
	_imbuement_label.text = "Imbuement"
	_imbuement_label.add_theme_font_size_override("font_size", 18)
	_imbuement_label.add_theme_color_override("font_color", Color(0.9, 0.86, 0.75))
	var block := get_node_or_null("Margin/Rows/HealthBlock")
	if block != null:
		block.add_child(_imbuement_label)


func _build_objective() -> void:
	_objective_label = Label.new()
	_objective_label.name = "Objective"
	_objective_label.visible = false
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_label.anchor_left = 0.5
	_objective_label.anchor_right = 0.5
	_objective_label.offset_left = -280.0
	_objective_label.offset_top = 22.0
	_objective_label.offset_right = 280.0
	_objective_label.offset_bottom = 96.0
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.add_theme_font_size_override("font_size", 18)
	_objective_label.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
	_objective_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_objective_label.add_theme_constant_override("shadow_offset_x", 1)
	_objective_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_objective_label)


func _on_quest_changed(quest_id: StringName) -> void:
	if _objective_label == null:
		return
	var lines := PackedStringArray()
	for quest in QuestManager.active_quests():
		lines.append(quest.title)
		var objective := QuestManager.objective_text(quest.id)
		if objective != "":
			lines.append(objective)
	_objective_label.text = "\n".join(lines)
	_objective_label.visible = not lines.is_empty()
	if quest_id != &"" and QuestManager.state_name(quest_id) == "completed":
		var note := QuestManager.outcome_text(quest_id)
		if note != "":
			notice_label.text = note
			notice_label.visible = true
			_notice_time = 3.5


func _build_speed_label() -> void:
	_speed_label = Label.new()
	_speed_label.name = "SpeedReadout"
	_speed_label.visible = false
	_speed_label.text = "Speed  0.0 m/s"
	_speed_label.anchor_left = 1.0
	_speed_label.anchor_right = 1.0
	_speed_label.offset_left = -280.0
	_speed_label.offset_top = 22.0
	_speed_label.offset_right = -28.0
	_speed_label.offset_bottom = 52.0
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.add_theme_font_size_override("font_size", 18)
	_speed_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.8))
	add_child(_speed_label)


func _refresh_speed() -> void:
	if _speed_label == null or not _show_speed or _player == null:
		return
	if not _player.has_method("horizontal_speed"):
		return
	var speed: float = _player.call("horizontal_speed")
	_speed_label.text = "Speed  %.1f m/s" % speed


func _bind_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("HUD could not find a node in group 'player'.")
		return
	_player = player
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
	var kit := player.get_node_or_null("Imbuements") as ImbuementController
	if kit != null:
		if not kit.changed.is_connected(_on_imbuement_changed):
			kit.changed.connect(_on_imbuement_changed)
		if not kit.failed.is_connected(_on_cast_failed):
			kit.failed.connect(_on_cast_failed)
		_on_imbuement_changed(kit.current())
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
	death_label.text = "Defeated\nYou wake at the fountain."


func clear_death() -> void:
	death_label.visible = false


func _on_imbuement_changed(current: Imbuement) -> void:
	if _imbuement_label == null:
		return
	if current == null:
		_imbuement_label.text = "No imbuement"
		return
	_imbuement_label.text = "Imbuement  %s" % current.display_name
	_imbuement_label.add_theme_color_override("font_color", current.tint)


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


func _build_belt() -> void:
	var label := Label.new()
	label.name = "FlaskBelt"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_left = 0.0
	label.anchor_top = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = 28.0
	label.offset_top = -78.0
	label.offset_right = 520.0
	label.offset_bottom = -48.0
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.85, 0.95, 0.8))
	add_child(label)


func _build_runes() -> void:
	var label := Label.new()
	label.name = "RuneReadout"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_left = 0.0
	label.offset_left = 28.0
	label.offset_top = 214.0
	label.offset_right = 520.0
	label.offset_bottom = 258.0
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.7))
	add_child(label)


func _build_toast() -> void:
	var label := Label.new()
	label.name = "Toast"
	label.visible = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.offset_left = -220.0
	label.offset_top = 108.0
	label.offset_right = 220.0
	label.offset_bottom = 140.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.7))
	add_child(label)


func _build_compass() -> void:
	var compass := CompassHud.new()
	add_child(compass)


func _attach_panels() -> void:
	var alchemy := AlchemyUi.new()
	add_child(alchemy)
	var enchant := EnchantUi.new()
	add_child(enchant)


func _refresh_progress() -> void:
	var belt := get_node_or_null("FlaskBelt") as Label
	if belt != null:
		var flask := Satchel.active()
		if flask.is_empty():
			belt.text = "Flask  —  none    F use   Tab cycle"
		else:
			belt.text = "Flask  %s  x%d    F use   Tab cycle" % [flask.get("name", ""), int(flask.get("charges", 1))]
	var runes := get_node_or_null("RuneReadout") as Label
	if runes != null:
		runes.text = "Sword rune  %s\nCloak rune  %s" % [_rune_label(Satchel.sword_rune), _rune_label(Satchel.cloak_rune)]
	_tint_sword()


func _rune_label(rune_id: StringName) -> String:
	if rune_id == &"" or not Satchel.RUNES.has(rune_id):
		return "none"
	return String(Satchel.RUNES[rune_id]["name"])


func _on_toast(text: String) -> void:
	var toast := get_node_or_null("Toast") as Label
	if toast == null:
		return
	toast.text = text
	toast.visible = true
	_notice_time = 2.2
	notice_label.visible = false


func _on_rep(_faction_id: StringName, _value: float) -> void:
	_refresh_progress()


func _tint_sword() -> void:
	if _player == null:
		return
	var tint := Satchel.sword_tint()
	var animator := _player.get_node_or_null("Visual/Animator")
	if animator == null:
		return
	var weapon := animator.get("_weapon") as Node3D
	if weapon == null:
		return
	for mesh in weapon.find_children("*", "MeshInstance3D", true):
		var inst := mesh as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.emission_enabled = Satchel.sword_rune != &""
		mat.emission = tint
		mat.emission_energy_multiplier = 1.6
		inst.material_override = mat

