class_name AlchemyUi
extends Control
## Two-reagent brew panel. Closed, every control ignores the mouse.

static var instance: AlchemyUi

var _open := false
var _pick_a: StringName = &"canal_moss"
var _pick_b: StringName = &"kiln_ash"
var _preview: Label
var _status: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	instance = self
	name = "Alchemy"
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
		if event.is_action_pressed("open_alchemy") and Satchel.bench_discovered and not DialogueManager.blocks_gameplay():
			open()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_alchemy"):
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
	panel.offset_left = -340.0
	panel.offset_right = 340.0
	panel.offset_top = -230.0
	panel.offset_bottom = 230.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.06, 0.96)
	style.border_color = Color(0.55, 0.82, 0.62, 0.75)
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
	title.text = "Alchemist's Bench"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.75, 0.95, 0.78))
	rows.add_child(title)

	var hint := Label.new()
	hint.text = "Pick any two reagents. Every pair makes a useful flask.  Esc closes."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
	rows.add_child(hint)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 15)
	rows.add_child(_status)

	var picks := HBoxContainer.new()
	picks.add_theme_constant_override("separation", 16)
	rows.add_child(picks)
	picks.add_child(_reagent_column(true))
	picks.add_child(_reagent_column(false))

	_preview = Label.new()
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview.custom_minimum_size = Vector2(620, 70)
	_preview.add_theme_font_size_override("font_size", 18)
	_preview.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	rows.add_child(_preview)

	var brew := Button.new()
	brew.text = "Brew flask"
	brew.focus_mode = Control.FOCUS_NONE
	brew.pressed.connect(_on_brew)
	rows.add_child(brew)
	_buttons.append(brew)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	rows.add_child(close_btn)
	_buttons.append(close_btn)


func _reagent_column(first: bool) -> VBoxContainer:
	var col := VBoxContainer.new()
	var label := Label.new()
	label.text = "First reagent" if first else "Second reagent"
	col.add_child(label)
	for id in Satchel.REAGENTS.keys():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_pick.bind(first, id))
		col.add_child(button)
		_buttons.append(button)
		button.set_meta("reagent", id)
		button.set_meta("first", first)
	return col


func _pick(first: bool, id: StringName) -> void:
	if first:
		_pick_a = id
	else:
		_pick_b = id
	_refresh()


func _on_brew() -> void:
	Satchel.brew(_pick_a, _pick_b)
	_refresh()


func _refresh() -> void:
	if _status == null:
		return
	var bits := PackedStringArray()
	for id in Satchel.REAGENTS.keys():
		bits.append("%s %d" % [Satchel.reagent_name(id), Satchel.reagent_count(id)])
	_status.text = "Satchel:  " + "   ".join(bits)
	for button in _buttons:
		if button.has_meta("reagent"):
			var id: StringName = button.get_meta("reagent")
			var chosen: StringName = _pick_a if button.get_meta("first") else _pick_b
			var mark := "▸ " if id == chosen else ""
			button.text = "%s%s  (%d)" % [mark, Satchel.reagent_name(id), Satchel.reagent_count(id)]
	var recipe := Satchel.preview(_pick_a, _pick_b)
	if recipe.is_empty():
		_preview.text = "Choose two different reagents to see the flask."
	else:
		var extra := ""
		if FactionManager.has_perk(&"veil_guild"):
			extra = "\nVeil perk: extra flask charge."
		_preview.text = "%s\n%s\n%s%s" % [recipe["name"], recipe["effect"], recipe["twist"], extra]


func _set_filters(filter: Control.MouseFilter) -> void:
	_apply(self, filter)


func _apply(node: Node, filter: Control.MouseFilter) -> void:
	if node is Control:
		(node as Control).mouse_filter = filter
	for child in node.get_children():
		_apply(child, filter)
