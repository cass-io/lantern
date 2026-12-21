class_name HeartwoodClaim
extends Interactable
## Stations of The Heartwood Claim: the lodge board, the sawmill, the
## river crossing, and the shrine. Visiting the three woodland marks
## unlocks the choice back at the lodge.

enum Station { LODGE, MILL, RIVER, SHRINE }

@export var station: Station = Station.LODGE

var _mesh: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	super()
	add_to_group("heartwood_claim")
	collision_layer = PhysicsLayers.INTERACTABLE
	collision_mask = 0
	_build_prop()
	if not QuestManager.quest_changed.is_connected(_on_quest):
		QuestManager.quest_changed.connect(_on_quest)
	if not QuestManager.flag_changed.is_connected(_on_flag):
		QuestManager.flag_changed.connect(_on_flag)
	_refresh()


func get_prompt() -> String:
	match station:
		Station.MILL:
			if QuestManager.get_flag(&"heartwood_mill") == "found":
				return "The mill ledger is marked"
			return "Inspect the sawmill"
		Station.RIVER:
			if QuestManager.get_flag(&"heartwood_river") == "found":
				return "The crossing is marked"
			return "Inspect the river crossing"
		Station.SHRINE:
			if QuestManager.get_flag(&"heartwood_shrine") == "found":
				return "The shrine has been read"
			return "Read the Heartwood Shrine"
		_:
			var state := QuestManager.state_name(&"heartwood_claim")
			if state == "completed":
				return "Inspect the lodge board"
			if state == "active" and _marks_ready():
				return "Settle the Heartwood Claim"
			if state == "active":
				return "Read the lodge board"
			return "Read the lodge board"


func _on_interact(_by: Node) -> void:
	if DialogueManager.is_open():
		return
	match station:
		Station.MILL:
			_take_mark(&"heartwood_mill", "The mill still holds cut heartwood. Someone means to float it downriver.")
		Station.RIVER:
			_take_mark(&"heartwood_river", "Fresh resin on the timber bridge. The claim runs with the water.")
		Station.SHRINE:
			_take_mark(&"heartwood_shrine", "The standing stones hum. The heartwood is awake, and it is watching the clearing.")
		_:
			_use_lodge()


func _use_lodge() -> void:
	var state := QuestManager.state_name(&"heartwood_claim")
	if state == "not_started":
		DialogueManager.start(_offer())
		return
	if state == "completed":
		DialogueManager.start(_after())
		return
	if _marks_ready():
		DialogueManager.start(_decide())
		return
	DialogueManager.start(_progress())


func _take_mark(flag_id: StringName, line: String) -> void:
	if QuestManager.state_name(&"heartwood_claim") != "active":
		DialogueManager.start(_plain("A quiet woodland mark. Someone else's trouble, for now."))
		return
	if QuestManager.get_flag(flag_id) == "found":
		DialogueManager.start(_plain("Already noted."))
		return
	QuestManager.set_flag(flag_id, "found")
	_advance_objective()
	if station == Station.SHRINE:
		Satchel.add_reagent(&"heartwood_resin", 1)
	else:
		Satchel.add_reagent(&"amber_pine", 1)
	DialogueManager.start(_plain(line))
	_refresh()


func _advance_objective() -> void:
	if _marks_ready():
		QuestManager.set_objective(&"heartwood_claim", &"decide")
	elif QuestManager.get_flag(&"heartwood_mill") != "found":
		QuestManager.set_objective(&"heartwood_claim", &"mill")
	elif QuestManager.get_flag(&"heartwood_river") != "found":
		QuestManager.set_objective(&"heartwood_claim", &"river")
	else:
		QuestManager.set_objective(&"heartwood_claim", &"shrine")


func _marks_ready() -> bool:
	return (
		QuestManager.get_flag(&"heartwood_mill") == "found"
		and QuestManager.get_flag(&"heartwood_river") == "found"
		and QuestManager.get_flag(&"heartwood_shrine") == "found"
	)


func _on_quest(_id: StringName) -> void:
	_refresh()


func _on_flag(_id: StringName, _value: String) -> void:
	_refresh()


func _refresh() -> void:
	prompt_changed.emit(get_prompt())
	var color := Color(0.72, 0.5, 0.22)
	var outcome := QuestManager.get_flag(&"heartwood_outcome")
	match outcome:
		"harvested":
			color = Color(1.0, 0.74, 0.28)
		"bound":
			color = Color(0.62, 0.28, 0.95)
		"warded":
			color = Color(0.7, 0.84, 1.0)
	if station == Station.MILL and QuestManager.get_flag(&"heartwood_mill") == "found" and outcome == "":
		color = Color(0.4, 0.36, 0.28)
	if station == Station.RIVER and QuestManager.get_flag(&"heartwood_river") == "found" and outcome == "":
		color = Color(0.35, 0.42, 0.4)
	if station == Station.SHRINE and outcome == "":
		color = Color(0.5, 0.82, 0.4)
	_paint(color)


func _paint(color: Color) -> void:
	if _mesh == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.95
	_mesh.material_override = mat
	if _light != null:
		_light.light_color = color


func _build_prop() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.6
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.8, 0.0)
	add_child(shape)
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.9, 0.18) if station == Station.LODGE else Vector3(0.55, 0.45, 0.55)
	_mesh.mesh = box
	_mesh.position = Vector3(0.0, 0.5, 0.0)
	add_child(_mesh)
	_light = OmniLight3D.new()
	_light.light_energy = 0.9
	_light.omni_range = 3.6
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 1.1, 0.0)
	add_child(_light)
	_refresh()


func _plain(text: String) -> Dialogue:
	return _dialogue("heartwood_plain", "Heartwood Claim", text)


func _offer() -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.id = &"heartwood_offer"
	var offer := DialogueNode.new()
	offer.id = &"offer"
	offer.speaker = "Lodge Board"
	offer.text = "Amberpine Lodge keeps a claim on the redwoods. Walk the sawmill, the river crossing, and the Heartwood Shrine, then decide who the heartwood belongs to."
	var take := DialogueChoice.new()
	take.text = "I'll walk the claim."
	take.next_id = &"taken"
	var start := DialogueEffect.new()
	start.kind = DialogueEffect.Kind.START_QUEST
	start.quest_id = &"heartwood_claim"
	var advance := DialogueEffect.new()
	advance.kind = DialogueEffect.Kind.ADVANCE_QUEST
	advance.quest_id = &"heartwood_claim"
	take.effects = [start, advance]
	var leave := DialogueChoice.new()
	leave.text = "Not yet."
	offer.choices = [take, leave]
	var taken := DialogueNode.new()
	taken.id = &"taken"
	taken.speaker = "Lodge Board"
	taken.text = "Sawmill first, then the river, then the shrine. The lodge will still be lit when you come back."
	dialogue.entries = [&"offer"]
	dialogue.nodes = [offer, taken]
	return dialogue


func _progress() -> Dialogue:
	var missing := PackedStringArray()
	if QuestManager.get_flag(&"heartwood_mill") != "found":
		missing.append("the sawmill")
	if QuestManager.get_flag(&"heartwood_river") != "found":
		missing.append("the river crossing")
	if QuestManager.get_flag(&"heartwood_shrine") != "found":
		missing.append("the Heartwood Shrine")
	return _dialogue("heartwood_progress", "Lodge Board", "The claim is still open. Still missing: %s." % " and ".join(missing))


func _decide() -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.id = &"heartwood_decide"
	var node := DialogueNode.new()
	node.id = &"decide"
	node.speaker = "Heartwood Claim"
	node.text = "Mill marks, river resin, and a humming shrine. The heartwood can feed the Masons, bind to the Veil, or stand under Watch ward."
	node.choices = [
		_ending_choice("Harvest it for the Masons.", "harvested", &"masons", 14.0, &"city_watch", 4.0, &"veil_guild", -8.0),
		_ending_choice("Bind the shrine for the Veil.", "bound", &"veil_guild", 14.0, &"city_watch", -10.0, &"masons", -6.0),
		_ending_choice("Ward the woods for the Watch.", "warded", &"city_watch", 14.0, &"masons", 6.0, &"veil_guild", -10.0),
	]
	dialogue.entries = [&"decide"]
	dialogue.nodes = [node]
	return dialogue


func _ending_choice(text: String, outcome: String, a: StringName, da: float, b: StringName, db: float, c: StringName, dc: float) -> DialogueChoice:
	var choice := DialogueChoice.new()
	choice.text = text
	choice.next_id = StringName("done_%s" % outcome)
	var flag := DialogueEffect.new()
	flag.kind = DialogueEffect.Kind.SET_FLAG
	flag.flag_id = &"heartwood_outcome"
	flag.flag_value = outcome
	var done := DialogueEffect.new()
	done.kind = DialogueEffect.Kind.COMPLETE_QUEST
	done.quest_id = &"heartwood_claim"
	done.outcome_id = StringName(outcome)
	choice.effects = [flag, done, _rep(a, da), _rep(b, db), _rep(c, dc)]
	return choice


func _after() -> Dialogue:
	match QuestManager.get_flag(&"heartwood_outcome"):
		"harvested":
			return _dialogue("heartwood_after", "Lodge Board", "Warm gold sits in the lodge lanterns. The Masons have their heartwood, and the mill smells of fresh pitch.")
		"bound":
			return _dialogue("heartwood_after", "Lodge Board", "Violet light holds the shrine. The Veil bound the heartwood, and the lodge lanterns took the same color.")
		"warded":
			return _dialogue("heartwood_after", "Lodge Board", "A Watch ward sits on the standing stones. The woods stay open, and the lodge keeps a cool lantern.")
		_:
			return _dialogue("heartwood_after", "Lodge Board", "The claim is settled.")


func _rep(faction_id: StringName, delta: float) -> DialogueEffect:
	var effect := DialogueEffect.new()
	effect.kind = DialogueEffect.Kind.ADD_STANDING
	effect.faction_id = faction_id
	effect.standing_delta = delta
	return effect


func _dialogue(id: String, speaker: String, text: String) -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.id = StringName(id)
	var node := DialogueNode.new()
	node.id = &"line"
	node.speaker = speaker
	node.text = text
	dialogue.entries = [&"line"]
	dialogue.nodes = [node]
	return dialogue
