class_name EnchantUi
extends Control
## Runeforge panel. Closed, every control ignores the mouse.

static var instance: EnchantUi

var _open := false
var _body: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	instance = self
	name = "Enchant"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_set_filters(Control.MOUSE_FILTER_IGNORE)
	if not Satchel.changed.is_connected(_refresh):
		Satchel.changed.connect(_refresh)


static func open_panel() -> void:
	if instance != null:
		instance.open()


static func close_panel() -> void:
	if instance != null:
		instance.close()


static func is_panel_open() -> bool:
	return instance != null and instance._open


func open() -> void:
	_open = true
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	DialogueManager.set_overlay_open(true)
	_set_filters(Control.MOUSE_FILTER_STOP)
	_refresh()


func close() -> void:
	_open = false
	visible = false
	_set_filters(Control.MOUSE_FILTER_IGNORE)
	DialogueManager.set_overlay_open(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		if event.is_action_pressed("open_enchant") and Satchel.forge_discovered and not DialogueManager.blocks_gameplay():
			open()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_enchant"):
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.04, 0.03, 0.025, 0.5)
	add_child(dimmer)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -360.0
	panel.offset_right = 360.0
	panel.offset_top = -250.0
	panel.offset_bottom = 250.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.06, 0.96)
	style.border_color = Color(0.9, 0.74, 0.38, 0.75)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)

	var title := Label.new()
	title.text = "Runeforge"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.5))
	rows.add_child(title)

	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 15)
	rows.add_child(_body)

	for rune_id in Satchel.RUNES.keys():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_craft.bind(rune_id))
		button.set_meta("rune", rune_id)
		rows.add_child(button)
		_buttons.append(button)

	var clear_sword := Button.new()
	clear_sword.text = "Clear sword rune"
	clear_sword.focus_mode = Control.FOCUS_NONE
	clear_sword.pressed.connect(func() -> void: Satchel.clear_rune("sword"))
	rows.add_child(clear_sword)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	rows.add_child(close_btn)


func _craft(rune_id: StringName) -> void:
	Satchel.craft_rune(rune_id)
	_refresh()


func _refresh() -> void:
	if _body == null:
		return
	var perk := "Masons perk inactive."
	if FactionManager.has_perk(&"masons"):
		perk = "Masons perk: cheaper rune costs."
	_body.text = "Sword: %s\nCloak: %s\n%s" % [
		_rune_name(Satchel.sword_rune),
		_rune_name(Satchel.cloak_rune),
		perk,
	]
	for button in _buttons:
		var rune_id: StringName = button.get_meta("rune")
		var info: Dictionary = Satchel.RUNES[rune_id]
		var cost := Satchel.rune_cost(rune_id)
		var bits := PackedStringArray()
		for key in cost.keys():
			bits.append("%s x%d" % [Satchel.reagent_name(key), int(cost[key])])
		var ready := "Bind" if Satchel.can_craft_rune(rune_id) else "Need"
		button.text = "%s  %s  [%s]  %s" % [ready, info["name"], info["slot"], ", ".join(bits)]
		button.disabled = not Satchel.can_craft_rune(rune_id)


func _rune_name(rune_id: StringName) -> String:
	if rune_id == &"" or not Satchel.RUNES.has(rune_id):
		return "none"
	return String(Satchel.RUNES[rune_id]["name"])


func _set_filters(filter: Control.MouseFilter) -> void:
	_apply(self, filter)


func _apply(node: Node, filter: Control.MouseFilter) -> void:
	if node is Control:
		(node as Control).mouse_filter = filter
	for child in node.get_children():
		_apply(child, filter)
