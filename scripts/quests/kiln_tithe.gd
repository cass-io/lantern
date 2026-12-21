class_name KilnTithe
extends Interactable
## One station of The Kiln Tithe: the yard kiln, the canal lockbox,
## the back-square stash, or the kiln again when it is time to choose.

enum Station { KILN, CANAL, STASH }

@export var station: Station = Station.KILN

var _mesh: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	super()
	add_to_group("kiln_tithe")
	_build_prop()
	if not QuestManager.quest_changed.is_connected(_on_quest):
		QuestManager.quest_changed.connect(_on_quest)
	if not QuestManager.flag_changed.is_connected(_on_flag):
		QuestManager.flag_changed.connect(_on_flag)
	_refresh()


func get_prompt() -> String:
	match station:
		Station.CANAL:
			if QuestManager.get_flag(&"kiln_canal") == "found":
				return "The lockbox is empty"
			return "Search the canal lockbox"
		Station.STASH:
			if QuestManager.get_flag(&"kiln_stash") == "found":
				return "The stash is scattered"
			return "Search the back-square stash"
		_:
			var state := QuestManager.state_name(&"kiln_tithe")
			if state == "completed":
				return "Inspect the kiln"
			if state == "active" and _clues_ready():
				return "Settle the kiln tithe"
			if state == "active":
				return "Inspect the cold kiln"
			if QuestManager.state_name(&"cracked_conduit") == "completed":
				return "Read the kiln notice"
			return "Inspect the kiln"


func _on_interact(_by: Node) -> void:
	if DialogueManager.is_open():
		return
	match station:
		Station.CANAL:
			_take_clue(&"kiln_canal", "canal", "The lockbox still smells of canal moss and cut crystal.")
		Station.STASH:
			_take_clue(&"kiln_stash", "stash", "A red sash and kiln ash. The tithe passed through here.")
		_:
			_use_kiln()


func _use_kiln() -> void:
	if QuestManager.state_name(&"cracked_conduit") != "completed":
		DialogueManager.start(_notice_locked())
		return
	var state := QuestManager.state_name(&"kiln_tithe")
	if state == "not_started":
		DialogueManager.start(_offer())
		return
	if state == "completed":
		DialogueManager.start(_after())
		return
	if _clues_ready():
		DialogueManager.start(_decide())
		return
	DialogueManager.start(_progress())


func _take_clue(flag_id: StringName, objective_id: StringName, line: String) -> void:
	if QuestManager.state_name(&"kiln_tithe") != "active":
		DialogueManager.start(_plain("A locked cache. Someone else's trouble, for now."))
		return
	if QuestManager.get_flag(flag_id) == "found":
		DialogueManager.start(_plain("Already searched."))
		return
	QuestManager.set_flag(flag_id, "found")
	if _clues_ready():
		QuestManager.set_objective(&"kiln_tithe", &"decide")
	elif QuestManager.get_flag(&"kiln_canal") != "found":
		QuestManager.set_objective(&"kiln_tithe", &"canal")
	else:
		QuestManager.set_objective(&"kiln_tithe", &"stash")
	Satchel.add_reagent(&"canal_moss" if station == Station.CANAL else &"kiln_ash", 1)
	DialogueManager.start(_plain(line))
	_refresh()


func _clues_ready() -> bool:
	return QuestManager.get_flag(&"kiln_canal") == "found" and QuestManager.get_flag(&"kiln_stash") == "found"


func _on_quest(_id: StringName) -> void:
	_refresh()


func _on_flag(_id: StringName, _value: String) -> void:
	_refresh()


func _refresh() -> void:
	prompt_changed.emit(get_prompt())
	var outcome := QuestManager.get_flag(&"kiln_outcome")
	var color := Color(0.55, 0.4, 0.28)
	if station == Station.KILN:
		match outcome:
			"restored":
				color = Color(1.0, 0.72, 0.28)
			"catalyzed":
				color = Color(0.62, 0.28, 0.95)
			"surrendered":
				color = Color(0.7, 0.82, 1.0)
			_:
				color = Color(0.7, 0.38, 0.18)
	elif station == Station.CANAL:
		color = Color(0.35, 0.75, 0.7) if QuestManager.get_flag(&"kiln_canal") != "found" else Color(0.3, 0.35, 0.38)
		if outcome == "catalyzed":
			color = Color(0.62, 0.28, 0.95)
	else:
		color = Color(0.85, 0.28, 0.22) if QuestManager.get_flag(&"kiln_stash") != "found" else Color(0.35, 0.3, 0.28)
		if outcome == "surrendered":
			color = Color(0.7, 0.82, 1.0)
	_paint(color)


func _paint(color: Color) -> void:
	if _mesh == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.9
	_mesh.material_override = mat
	if _light != null:
		_light.light_color = color


func _build_prop() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.55
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.8, 0.0)
	add_child(shape)
	_mesh = MeshInstance3D.new()
	if station == Station.KILN:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.55
		cyl.bottom_radius = 0.7
		cyl.height = 1.15
		_mesh.mesh = cyl
		_mesh.position = Vector3(0.0, 0.58, 0.0)
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 0.5, 0.55)
		_mesh.mesh = box
		_mesh.position = Vector3(0.0, 0.28, 0.0)
	add_child(_mesh)
	_light = OmniLight3D.new()
	_light.light_energy = 0.85
	_light.omni_range = 3.4
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 1.0, 0.0)
	add_child(_light)
	_refresh()


func _plain(text: String) -> Dialogue:
	return _dialogue("kiln_plain", "Kiln Tithe", text)


func _notice_locked() -> Dialogue:
	return _dialogue("kiln_locked", "Kiln Notice", "The yard kiln is cold. A chalk note says the tithe waits until the piazza conduit is settled.")


func _offer() -> Dialogue:
	var hook := "The conduit is settled. The kiln tithe is not."
	match QuestManager.get_flag(&"conduit_outcome"):
		"stabilized":
			hook = "The masons braced the conduit. Now their kiln tithe has gone missing."
		"siphoned":
			hook = "The Veil took the conduit overflow. Someone used that chaos to lift the kiln tithe."
		"sealed":
			hook = "The Watch sealed the conduit. The kiln tithe vanished the same night."
	var dialogue := Dialogue.new()
	dialogue.id = &"kiln_offer"
	var offer := DialogueNode.new()
	offer.id = &"offer"
	offer.speaker = "Kiln Notice"
	offer.text = "%s Search the canal lockbox and the back-square stash, then decide who the tithe belongs to." % hook
	var take := DialogueChoice.new()
	take.text = "I'll recover the tithe."
	take.next_id = &"taken"
	var start := DialogueEffect.new()
	start.kind = DialogueEffect.Kind.START_QUEST
	start.quest_id = &"kiln_tithe"
	var advance := DialogueEffect.new()
	advance.kind = DialogueEffect.Kind.ADVANCE_QUEST
	advance.quest_id = &"kiln_tithe"
	take.effects = [start, advance]
	var leave := DialogueChoice.new()
	leave.text = "Not yet."
	offer.choices = [take, leave]
	var taken := DialogueNode.new()
	taken.id = &"taken"
	taken.speaker = "Kiln Notice"
	taken.text = "Canal walk first, then the back square. The yard will still be here when you have both pieces."
	dialogue.entries = [&"offer"]
	dialogue.nodes = [offer, taken]
	return dialogue


func _progress() -> Dialogue:
	var missing := PackedStringArray()
	if QuestManager.get_flag(&"kiln_canal") != "found":
		missing.append("the canal lockbox")
	if QuestManager.get_flag(&"kiln_stash") != "found":
		missing.append("the back-square stash")
	return _dialogue("kiln_progress", "Kiln Notice", "The kiln is still cold. Still missing: %s." % " and ".join(missing))


func _decide() -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.id = &"kiln_decide"
	var node := DialogueNode.new()
	node.id = &"decide"
	node.speaker = "Kiln Tithe"
	node.text = "Ash, a cracked lock, and a red sash. The tithe can go back to the kiln, into a Veil catalyst, or into Watch custody."
	node.choices = [
		_ending_choice("Restore it to the Masons' kiln.", "restored", &"masons", 14.0, &"city_watch", 4.0, &"veil_guild", -8.0),
		_ending_choice("Sell the catalyst to the Veil.", "catalyzed", &"veil_guild", 14.0, &"city_watch", -10.0, &"masons", -6.0),
		_ending_choice("Surrender it to the Watch.", "surrendered", &"city_watch", 14.0, &"masons", 6.0, &"veil_guild", -10.0),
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
	flag.flag_id = &"kiln_outcome"
	flag.flag_value = outcome
	var done := DialogueEffect.new()
	done.kind = DialogueEffect.Kind.COMPLETE_QUEST
	done.quest_id = &"kiln_tithe"
	done.outcome_id = StringName(outcome)
	choice.effects = [flag, done, _rep(a, da), _rep(b, db), _rep(c, dc)]
	if outcome == "surrendered" and FactionManager.has_perk(&"city_watch"):
		choice.effects.append(_rep(&"city_watch", 4.0))
	return choice


func _after() -> Dialogue:
	match QuestManager.get_flag(&"kiln_outcome"):
		"restored":
			return _dialogue("kiln_after", "Kiln", "Warm gold sits in the kiln mouth. The Masons have their tithe, and the yard smells like fired stone again.")
		"catalyzed":
			return _dialogue("kiln_after", "Kiln", "The kiln stays cold. Violet residue tracks toward the canal, where the Veil boiled the tithe down.")
		"surrendered":
			return _dialogue("kiln_after", "Kiln", "A Watch seal hangs on the cold iron. The tithe sits in a locked box, and the back square keeps a blue lantern.")
		_:
			return _dialogue("kiln_after", "Kiln", "The tithe is settled.")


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
