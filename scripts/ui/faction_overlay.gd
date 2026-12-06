extends PanelContainer
## Debug view of the faction board. Toggle with the toggle_standings action (F1).
## This is a developer overlay, not the in-world reputation UI a contact would use.

@onready var readout: Label = $Readout

var _shown := false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not FactionManager.reputation_changed.is_connected(_on_reputation_changed):
		FactionManager.reputation_changed.connect(_on_reputation_changed)
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("toggle_standings"):
		return
	_shown = not _shown
	visible = _shown
	if _shown:
		_rebuild()
	get_viewport().set_input_as_handled()


func _on_reputation_changed(_faction_id: StringName, _value: float) -> void:
	_rebuild()


func _rebuild() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Standings  (F1)")
	for faction in FactionManager.all_factions():
		var value := FactionManager.get_reputation(faction.id)
		var attitude := FactionManager.attitude_toward_player(faction.id)
		lines.append("%s    %+d    %s" % [faction.display_name, int(round(value)), attitude])
	lines.append("")
	lines.append("Between factions")
	var factions := FactionManager.all_factions()
	for i in factions.size():
		for j in range(i + 1, factions.size()):
			var a: Faction = factions[i]
			var b: Faction = factions[j]
			var relation := FactionManager.relation_between(a.id, b.id)
			lines.append("%s / %s: %s" % [a.display_name, b.display_name, relation])
	readout.text = "\n".join(lines)
