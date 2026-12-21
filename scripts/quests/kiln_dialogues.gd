class_name KilnDialogues
extends RefCounted
## Follow-up lines for the three contacts once The Kiln Tithe is underway.
## Built in code so the first gig's .tres conversations stay untouched.


static func for_speaker(speaker_name: String) -> Dialogue:
	var state := QuestManager.state_name(&"kiln_tithe")
	if state == "not_started":
		return null
	match speaker_name:
		"Serla Vetch":
			return _mason(state)
		"Ivo Quill":
			return _veil(state)
		"Captain Renn":
			return _watch(state)
		_:
			return null


static func _mason(state: String) -> Dialogue:
	if state == "completed":
		match QuestManager.get_flag(&"kiln_outcome"):
			"restored":
				return _line("mason_k", "Serla Vetch", "The kiln is lit. You brought the tithe home, and the guild will cut your runes cheaper for it.")
			"catalyzed":
				return _line("mason_k", "Serla Vetch", "You sold our ash to the Veil. The yard is cold, and I will not pretend otherwise.")
			_:
				return _line("mason_k", "Serla Vetch", "The Watch holds the tithe. Lawful, maybe. The kiln is still waiting on a proper fire.")
	return _line("mason_k", "Serla Vetch", "The tithe walked out of this yard. Canal lockbox, then the back square. Bring me proof, or bring me the ash.")


static func _veil(state: String) -> Dialogue:
	if state == "completed":
		match QuestManager.get_flag(&"kiln_outcome"):
			"catalyzed":
				return _line("veil_k", "Ivo Quill", "A proper catalyst. The workshops will remember the flasks you brew with our blessing.")
			"restored":
				return _line("veil_k", "Ivo Quill", "You fed the kiln instead of a workshop. Predictable. The nectar is still for sale.")
			_:
				return _line("veil_k", "Ivo Quill", "The Watch locked a perfectly good catalyst in a box. Waste dressed up as order.")
	var extra := ""
	if QuestManager.get_flag(&"conduit_outcome") == "siphoned":
		extra = " You already siphoned the conduit. Finish the set."
	return _line("veil_k", "Ivo Quill", "Kiln ash plus canal moss is a catalyst, not a brick.%s Bring it to me if you want the Veil's cut." % extra)


static func _watch(state: String) -> Dialogue:
	if state == "completed":
		match QuestManager.get_flag(&"kiln_outcome"):
			"surrendered":
				return _line("watch_k", "Captain Renn", "The tithe is in custody. The piazza lamps will recover faster while the Watch counts you a friend.")
			"catalyzed":
				return _line("watch_k", "Captain Renn", "You sold civic ash to an unlicensed guild. The Watch saw that.")
			_:
				return _line("watch_k", "Captain Renn", "The masons have their fire back. Keep the next tithe on the books.")
	var extra := ""
	if FactionManager.has_perk(&"city_watch"):
		extra = " Trusted hands get a Watch bonus if the tithe comes to us."
	return _line("watch_k", "Captain Renn", "Stolen kiln tithe is a public theft.%s Recover it, then decide whether this quarter still has laws." % extra)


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
