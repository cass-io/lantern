class_name HeartwoodDialogues
extends RefCounted
## Lodge and sawmill conversations for The Heartwood Claim.
## Built in code so the piazza .tres contacts stay untouched.


static func for_speaker(speaker_name: String) -> Dialogue:
	match speaker_name:
		"Lira Thorn":
			return _lira()
		"Bram Oakcut":
			return _bram()
		"Nessa Reed":
			return _nessa()
		_:
			return null


static func _lira() -> Dialogue:
	var state := QuestManager.state_name(&"heartwood_claim")
	if state == "completed":
		match QuestManager.get_flag(&"heartwood_outcome"):
			"harvested":
				return _line("lira", "Lira Thorn", "The Masons have their timber. I will keep the trails open, even if the mill runs louder now.")
			"bound":
				return _line("lira", "Lira Thorn", "The shrine is bound. I can feel the Veil's working from the porch. Walk softly past the stones.")
			_:
				return _line("lira", "Lira Thorn", "The Watch ward holds. The redwoods stay a public wood, and the lodge keeps a cool lantern for that.")
	if state == "active":
		return _line("lira", "Lira Thorn", "Sawmill, river, shrine. Come back to the lodge board when you have all three marks.")
	return _offer()


static func _bram() -> Dialogue:
	var state := QuestManager.state_name(&"heartwood_claim")
	if state == "completed":
		match QuestManager.get_flag(&"heartwood_outcome"):
			"harvested":
				return _line("bram", "Bram Oakcut", "Heartwood for the guild. The yard will cut true, and I will remember who walked the claim.")
			"bound":
				return _line("bram", "Bram Oakcut", "You gave the shrine to the Veil. The Masons still need beams. Do not ask me to smile about it.")
			_:
				return _line("bram", "Bram Oakcut", "A Watch ward is tidy. The guild can still buy ordinary pine. The heartwood stays standing.")
	if state == "active":
		return _line("bram", "Bram Oakcut", "If the claim falls to the guild, the mill gets a proper crew. Mark the sawmill before you decide.")
	return _line("bram", "Bram Oakcut", "Bram Oakcut, timber factor. The Masons want a clean harvest. Lira wants the wood left breathing. Read the lodge board if you mean to choose.")


static func _nessa() -> Dialogue:
	var state := QuestManager.state_name(&"heartwood_claim")
	if state == "completed":
		match QuestManager.get_flag(&"heartwood_outcome"):
			"bound":
				return _line("nessa", "Nessa Reed", "A proper binding. The workshops will remember the resin you left humming.")
			"harvested":
				return _line("nessa", "Nessa Reed", "You fed the mill instead of a working. Predictable. The creek still runs.")
			_:
				return _line("nessa", "Nessa Reed", "The Watch sealed a living shrine. Lawful, maybe. The mana will sulk.")
	if state == "active":
		return _line("nessa", "Nessa Reed", "The shrine is the real claim. Anyone can count logs. Binding the heartwood is the Veil's offer.")
	return _line("nessa", "Nessa Reed", "Nessa Reed, watching the mill for the Veil. The saws woke something in the stones. If you walk the claim, do not pretend it is only timber.")


static func _offer() -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.id = &"lira_offer"
	var offer := DialogueNode.new()
	offer.id = &"offer"
	offer.speaker = "Lira Thorn"
	offer.text = "I keep Amberpine Lodge. The redwoods are claimed three ways: Masons for timber, Veil for the shrine, Watch for an open wood. Walk the sawmill, the river, and the Heartwood Shrine, then decide."
	var take := DialogueChoice.new()
	take.text = "I'll walk the Heartwood Claim."
	take.next_id = &"taken"
	var start := DialogueEffect.new()
	start.kind = DialogueEffect.Kind.START_QUEST
	start.quest_id = &"heartwood_claim"
	var advance := DialogueEffect.new()
	advance.kind = DialogueEffect.Kind.ADVANCE_QUEST
	advance.quest_id = &"heartwood_claim"
	take.effects = [start, advance]
	var leave := DialogueChoice.new()
	leave.text = "Just passing through."
	offer.choices = [take, leave]
	var taken := DialogueNode.new()
	taken.id = &"taken"
	taken.speaker = "Lira Thorn"
	taken.text = "The lodge stays lit. Fights stay in the clearings. Come back when the claim is marked."
	dialogue.entries = [&"offer"]
	dialogue.nodes = [offer, taken]
	return dialogue


static func _line(id: String, speaker: String, text: String) -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.id = StringName(id)
	var node := DialogueNode.new()
	node.id = &"line"
	node.speaker = speaker
	node.text = text
	dialogue.entries = [&"line"]
	dialogue.nodes = [node]
	return dialogue
