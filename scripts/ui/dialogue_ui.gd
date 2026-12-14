extends Control
## The conversation panel. Hidden controls ignore the mouse so a closed
## dialogue cannot eat the clicks combat is waiting for. While a line is
## up, the panel and its choices take the mouse, and keys 1-4, E, and the
## gamepad (D-pad plus A) pick a reply.

var _speaker: Label
var _body: Label
var _choices: VBoxContainer
var _hint: Label
var _buttons: Array[Button] = []
var _highlight := 0


func _ready() -> void:
	name = "Dialogue"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()
	_set_filters(Control.MOUSE_FILTER_IGNORE)
	if not DialogueManager.line_shown.is_connected(_on_line):
		DialogueManager.line_shown.connect(_on_line)
	if not DialogueManager.ended.is_connected(_on_ended):
		DialogueManager.ended.connect(_on_ended)


func choice_rect(index: int) -> Rect2:
	if index < 0 or index >= _buttons.size():
		return Rect2()
	return _buttons[index].get_global_rect()


func _input(event: InputEvent) -> void:
	if not DialogueManager.is_open() or not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		return
	if event.is_action_pressed("ui_cancel") or _joy_pressed(event, JOY_BUTTON_B):
		DialogueManager.dismiss()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		var key_code := key.physical_keycode
		if key_code >= KEY_1 and key_code <= KEY_4:
			_activate(int(key_code - KEY_1))
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_up") or _joy_pressed(event, JOY_BUTTON_DPAD_UP):
		_move_highlight(-1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_down") or _joy_pressed(event, JOY_BUTTON_DPAD_DOWN):
		_move_highlight(1)
		get_viewport().set_input_as_handled()
		return
	# Face button A confirms. This project's ui_accept is not bound to it,
	# and A is also jump, which gameplay input ignores while a line is open.
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or _joy_pressed(event, JOY_BUTTON_A):
		_activate(_highlight)
		get_viewport().set_input_as_handled()


func _joy_pressed(event: InputEvent, button: JoyButton) -> bool:
	if not event is InputEventJoypadButton or not event.pressed:
		return false
	return (event as InputEventJoypadButton).button_index == button


func _build() -> void:
	var dimmer := ColorRect.new()
	dimmer.name = "Dimmer"
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.04, 0.03, 0.025, 0.42)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -430.0
	panel.offset_right = 430.0
	panel.offset_top = -318.0
	panel.offset_bottom = -28.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)

	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)

	_speaker = Label.new()
	_speaker.name = "Speaker"
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_theme_font_size_override("font_size", 14)
	_speaker.add_theme_color_override("font_color", Color(0.93, 0.76, 0.42))
	rows.add_child(_speaker)

	_body = Label.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(760, 0)
	_body.add_theme_font_size_override("font_size", 22)
	_body.add_theme_color_override("font_color", Color(0.97, 0.94, 0.88))
	rows.add_child(_body)

	_choices = VBoxContainer.new()
	_choices.name = "Choices"
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override("separation", 2)
	rows.add_child(_choices)

	_hint = Label.new()
	_hint.name = "Hint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.78, 0.74, 0.64, 0.9))
	rows.add_child(_hint)


func _on_line(speaker: String, body: String, choices: PackedStringArray) -> void:
	visible = true
	_speaker.text = speaker.to_upper()
	_body.text = body
	_highlight = 0
	_clear_buttons()
	if choices.is_empty():
		_add_button("Continue", 0)
		_hint.text = "Click, E, or A to continue    Esc leaves"
	else:
		for index in choices.size():
			_add_button("%d     %s" % [index + 1, choices[index]], index)
		_hint.text = "1–4 or click    E or A confirms the highlighted line    Esc leaves"
	_set_filters(Control.MOUSE_FILTER_STOP)
	_mark_highlight()


func _on_ended(_dialogue_id: StringName) -> void:
	visible = false
	_clear_buttons()
	_set_filters(Control.MOUSE_FILTER_IGNORE)


func _add_button(text: String, index: int) -> void:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.78))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.7))
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0, 0, 0, 0)
	flat.content_margin_left = 6
	flat.content_margin_top = 4
	flat.content_margin_bottom = 4
	var hover := flat.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.95, 0.8, 0.42, 0.16)
	button.add_theme_stylebox_override("normal", flat)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", flat)
	button.pressed.connect(_on_button.bind(index))
	button.mouse_entered.connect(_set_highlight.bind(index))
	_choices.add_child(button)
	_buttons.append(button)


func _on_button(index: int) -> void:
	_highlight = index
	_activate(index)


func _activate(index: int) -> void:
	if not DialogueManager.is_open():
		return
	if _buttons.is_empty():
		return
	if DialogueManager.choice_count() == 0:
		DialogueManager.choose(0)
		return
	if index < 0 or index >= DialogueManager.choice_count():
		return
	_highlight = index
	DialogueManager.choose(index)


func _move_highlight(delta: int) -> void:
	if _buttons.is_empty():
		return
	_highlight = wrapi(_highlight + delta, 0, _buttons.size())
	_mark_highlight()


func _set_highlight(index: int) -> void:
	_highlight = index
	_mark_highlight()


func _mark_highlight() -> void:
	for index in _buttons.size():
		var button := _buttons[index]
		if index == _highlight:
			button.modulate = Color(1.0, 0.93, 0.72)
		else:
			button.modulate = Color(0.82, 0.8, 0.74)


func _clear_buttons() -> void:
	for button in _buttons:
		if is_instance_valid(button):
			button.queue_free()
	_buttons.clear()


func _set_filters(filter: Control.MouseFilter) -> void:
	_apply_filter(self, filter)


func _apply_filter(node: Node, filter: Control.MouseFilter) -> void:
	if node is Control:
		(node as Control).mouse_filter = filter
	for child in node.get_children():
		_apply_filter(child, filter)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.06, 0.94)
	style.border_color = Color(0.85, 0.72, 0.46, 0.7)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 22
	style.content_margin_top = 16
	style.content_margin_right = 22
	style.content_margin_bottom = 14
	return style
