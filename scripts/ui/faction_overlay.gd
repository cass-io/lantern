extends PanelContainer
## Journal for gigs and the faction board. J or F1 toggles it.
## The panel ignores the mouse even while it is open: it is a readout, and
## a control that caught clicks would swallow them the way the old HUD spacer did.
## Opening it still frees the cursor and pauses movement and combat.

@onready var readout: Label = $Readout

var _shown := false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not FactionManager.reputation_changed.is_connected(_on_reputation_changed):
		FactionManager.reputation_changed.connect(_on_reputation_changed)
	if not QuestManager.quest_changed.is_connected(_on_quest_changed):
		QuestManager.quest_changed.connect(_on_quest_changed)
	if not Satchel.changed.is_connected(_on_quest_changed):
		Satchel.changed.connect(_rebuild)
	_rebuild()


func is_open() -> bool:
	return _shown


func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager.is_open():
		return
	var toggle := event.is_action_pressed("toggle_standings") or event.is_action_pressed("toggle_journal")
	if not toggle:
		return
	_shown = not _shown
	visible = _shown
	DialogueManager.set_journal_open(_shown)
	if _shown:
		_rebuild()
	get_viewport().set_input_as_handled()


func _on_reputation_changed(_faction_id: StringName, _value: float) -> void:
	_rebuild()


func _on_quest_changed(_quest_id: StringName) -> void:
	_rebuild()


func _rebuild() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Journal    (J or F1)")
	lines.append("")
	lines.append("Gigs")
	var tracked := QuestManager.tracked_quests()
	if tracked.is_empty():
		lines.append("No gigs yet. Talk to someone in the square.")
	else:
		for quest in tracked:
			var state := QuestManager.state_name(quest.id)
			lines.append("%s    %s" % [quest.title, state])
			if state == "active":
				var objective := QuestManager.objective_text(quest.id)
				if objective != "":
					lines.append("  %s" % objective)
			elif state == "completed":
				var outcome := QuestManager.outcome_text(quest.id)
				if outcome != "":
					lines.append("  %s" % outcome)
				elif QuestManager.outcome_id(quest.id) != "":
					lines.append("  Outcome: %s" % QuestManager.outcome_id(quest.id))
			elif state == "failed":
				lines.append("  Failed.")
	lines.append("")
	lines.append("Standings")
	for faction in FactionManager.all_factions():
		var value := FactionManager.get_reputation(faction.id)
		var attitude := FactionManager.standing_tier(faction.id)
		lines.append("%s    %+d    %s" % [faction.display_name, int(round(value)), attitude])
		if FactionManager.has_perk(faction.id):
			lines.append("  Perk: %s" % FactionManager.perk_text(faction.id))
	lines.append("")
	lines.append("Satchel")
	for id in Satchel.REAGENTS.keys():
		lines.append("  %s  %d" % [Satchel.reagent_name(id), Satchel.reagent_count(id)])
	var flask := Satchel.active()
	if flask.is_empty():
		lines.append("  Flask  none")
	else:
		lines.append("  Flask  %s" % flask.get("name", ""))
	lines.append("  Sword rune  %s" % (Satchel.RUNES[Satchel.sword_rune]["name"] if Satchel.sword_rune != &"" else "none"))
	lines.append("  Cloak rune  %s" % (Satchel.RUNES[Satchel.cloak_rune]["name"] if Satchel.cloak_rune != &"" else "none"))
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
