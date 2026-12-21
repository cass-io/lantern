extends Node
## Autoload. Plays a [Dialogue] resource: picks the entry, shows the line,
## runs the choice's effects, and frees or captures the mouse with the UI.
##
## Gameplay input (move, look, combat) asks [method blocks_gameplay]. The
## journal shares that gate so a click in the ledger is not a sword swing.

signal started(dialogue_id: StringName)
signal line_shown(speaker: String, body: String, choices: PackedStringArray)
signal ended(dialogue_id: StringName)

var journal_open := false
var overlay_open := false
## Logical cursor, separate from the display server. A headless run cannot
## capture the OS cursor, but combat still needs to know the click is a swing.
var _cursor_released := false

var _active := false
var _dialogue: Dialogue
var _node: DialogueNode
var _choices: Array[DialogueChoice] = []


func is_open() -> bool:
	return _active


func cursor_released() -> bool:
	return _cursor_released


func release_cursor() -> void:
	_cursor_released = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func capture_cursor() -> void:
	_cursor_released = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func blocks_gameplay() -> bool:
	return _active or journal_open or overlay_open


func set_overlay_open(is_open: bool) -> void:
	overlay_open = is_open
	_apply_cursor()


func speaker() -> String:
	if _node == null:
		return ""
	return _node.speaker


func line() -> String:
	if _node == null:
		return ""
	return _node.text


func choice_count() -> int:
	return _choices.size()


func choice_text(index: int) -> String:
	if index < 0 or index >= _choices.size():
		return ""
	return _choices[index].text


func set_journal_open(is_open: bool) -> void:
	journal_open = is_open
	_apply_cursor()


func start(dialogue: Dialogue) -> bool:
	if dialogue == null or _active:
		return false
	var node := dialogue.opening()
	if node == null:
		return false
	_dialogue = dialogue
	_active = true
	_apply_cursor()
	started.emit(dialogue.id)
	_show(node)
	return true


## [param index] picks a visible choice. With no choices, any index continues.
func choose(index: int) -> void:
	if not _active or _node == null:
		return
	if _choices.is_empty():
		_follow(_node.next_id)
		return
	if index < 0 or index >= _choices.size():
		return
	var choice := _choices[index]
	for effect in choice.effects:
		if effect != null:
			effect.apply()
	_follow(choice.next_id)


func dismiss() -> void:
	if _active:
		_close()


func _follow(next_id: StringName) -> void:
	if _dialogue == null or next_id == &"":
		_close()
		return
	var nxt := _dialogue.get_node_by_id(next_id)
	if nxt == null:
		_close()
		return
	_show(nxt)


func _show(node: DialogueNode) -> void:
	_node = node
	_choices = node.available_choices()
	var labels := PackedStringArray()
	for choice in _choices:
		labels.append(choice.text)
	line_shown.emit(node.speaker, node.text, labels)


func _close() -> void:
	var dialogue_id := &""
	if _dialogue != null:
		dialogue_id = _dialogue.id
	_active = false
	_dialogue = null
	_node = null
	_choices.clear()
	_apply_cursor()
	ended.emit(dialogue_id)


func _apply_cursor() -> void:
	if blocks_gameplay():
		release_cursor()
	else:
		capture_cursor()
