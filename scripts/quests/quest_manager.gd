extends Node
## Autoload. Quest state and world flags live here, so a scene reload does
## not forget them on its own. The piazza calls [method reset] on load for
## the same reason it clears reputation: this square is still a sandbox.
##
## State names used by dialogue conditions:
##   not_started, active, completed, failed
## Flags are strings. An empty string means the flag is unset.

signal quest_changed(quest_id: StringName)
signal flag_changed(flag_id: StringName, value: String)

const QUEST_DIR := "res://assets/data/quests"

enum Status { NOT_STARTED, ACTIVE, COMPLETED, FAILED }

var _quests: Dictionary = {}
var _status: Dictionary = {}
var _objective_index: Dictionary = {}
var _outcome: Dictionary = {}
var _flags: Dictionary = {}


func _ready() -> void:
	_load_quests()


func all_quests() -> Array[Quest]:
	var found: Array[Quest] = []
	for quest in _quests.values():
		found.append(quest)
	found.sort_custom(func(a: Quest, b: Quest) -> bool:
		return a.title < b.title
	)
	return found


func get_quest(quest_id: StringName) -> Quest:
	return _quests.get(quest_id) as Quest


func state_name(quest_id: StringName) -> String:
	match int(_status.get(quest_id, Status.NOT_STARTED)):
		Status.ACTIVE:
			return "active"
		Status.COMPLETED:
			return "completed"
		Status.FAILED:
			return "failed"
		_:
			return "not_started"


func outcome_id(quest_id: StringName) -> String:
	return String(_outcome.get(quest_id, &""))


func objective_text(quest_id: StringName) -> String:
	var quest := get_quest(quest_id)
	if quest == null or quest.objectives.is_empty():
		return ""
	var index := clampi(int(_objective_index.get(quest_id, 0)), 0, quest.objectives.size() - 1)
	var objective := quest.objectives[index]
	if objective == null:
		return ""
	return objective.text


func outcome_text(quest_id: StringName) -> String:
	var quest := get_quest(quest_id)
	if quest == null:
		return ""
	return str(quest.outcome_summaries.get(outcome_id(quest_id), ""))


func active_quests() -> Array[Quest]:
	var found: Array[Quest] = []
	for quest in all_quests():
		if state_name(quest.id) == "active":
			found.append(quest)
	return found


func tracked_quests() -> Array[Quest]:
	var found: Array[Quest] = []
	for quest in all_quests():
		if state_name(quest.id) != "not_started":
			found.append(quest)
	return found


func start_quest(quest_id: StringName) -> void:
	if not _quests.has(quest_id):
		push_warning("No quest registered as '%s'." % String(quest_id))
		return
	var status := int(_status.get(quest_id, Status.NOT_STARTED))
	if status == Status.ACTIVE or status == Status.COMPLETED:
		return
	_status[quest_id] = Status.ACTIVE
	_objective_index[quest_id] = 0
	quest_changed.emit(quest_id)


func set_objective(quest_id: StringName, objective_id: StringName) -> void:
	if state_name(quest_id) != "active":
		return
	var quest := get_quest(quest_id)
	if quest == null:
		return
	for i in quest.objectives.size():
		var objective := quest.objectives[i]
		if objective != null and objective.id == objective_id:
			_objective_index[quest_id] = i
			quest_changed.emit(quest_id)
			return


func advance_quest(quest_id: StringName, objective_id: StringName = &"") -> void:
	if state_name(quest_id) != "active":
		return
	var quest := get_quest(quest_id)
	if quest == null:
		return
	var index := int(_objective_index.get(quest_id, 0))
	if objective_id != &"":
		for i in quest.objectives.size():
			var objective := quest.objectives[i]
			if objective != null and objective.id == objective_id:
				index = i
				break
	_objective_index[quest_id] = mini(index + 1, maxi(quest.objectives.size() - 1, 0))
	quest_changed.emit(quest_id)


func complete_quest(quest_id: StringName, next_outcome: StringName) -> void:
	if not _quests.has(quest_id):
		push_warning("No quest registered as '%s'." % String(quest_id))
		return
	_status[quest_id] = Status.COMPLETED
	_outcome[quest_id] = next_outcome
	quest_changed.emit(quest_id)


func fail_quest(quest_id: StringName) -> void:
	if not _quests.has(quest_id):
		push_warning("No quest registered as '%s'." % String(quest_id))
		return
	_status[quest_id] = Status.FAILED
	quest_changed.emit(quest_id)


func get_flag(flag_id: StringName) -> String:
	return String(_flags.get(flag_id, ""))


func set_flag(flag_id: StringName, value: String) -> void:
	if flag_id == &"":
		return
	if get_flag(flag_id) == value:
		return
	if value == "":
		_flags.erase(flag_id)
	else:
		_flags[flag_id] = value
	flag_changed.emit(flag_id, value)


func reset() -> void:
	var flag_ids: Array = _flags.keys()
	_status.clear()
	_objective_index.clear()
	_outcome.clear()
	_flags.clear()
	for flag_id in flag_ids:
		flag_changed.emit(flag_id, "")
	quest_changed.emit(&"")


func _load_quests() -> void:
	var directory := DirAccess.open(QUEST_DIR)
	if directory == null:
		push_warning("Quest folder missing: %s" % QUEST_DIR)
		return
	for file_name in directory.get_files():
		if file_name.ends_with(".remap"):
			file_name = file_name.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var quest := load("%s/%s" % [QUEST_DIR, file_name]) as Quest
		if quest == null or quest.id == &"":
			push_warning("Skipped quest file %s" % file_name)
			continue
		_quests[quest.id] = quest
