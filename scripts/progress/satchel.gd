extends Node
## Autoload. Reagents, brewed flasks, and equipped runes.
##
## Survives a death respawn. A fresh piazza load calls [method reset]
## so a new run starts empty.

signal changed
signal toast(text: String)

const REAGENTS := {
	&"canal_moss": {"name": "Canal Moss", "tint": Color(0.28, 0.72, 0.48)},
	&"kiln_ash": {"name": "Kiln Ash", "tint": Color(0.72, 0.38, 0.18)},
	&"conduit_shard": {"name": "Conduit Shard", "tint": Color(0.95, 0.78, 0.28)},
	&"veil_nectar": {"name": "Veil Nectar", "tint": Color(0.62, 0.32, 0.92)},
	&"heartwood_resin": {"name": "Heartwood Resin", "tint": Color(0.86, 0.48, 0.16)},
	&"amber_pine": {"name": "Amber Pine", "tint": Color(0.95, 0.72, 0.22)},
}

const RECIPES := {
	"canal_moss+conduit_shard": {
		"id": &"sunleaf_tonic",
		"name": "Sunleaf Tonic",
		"effect": "Instant heal and a short regeneration.",
		"twist": "Moss cools the shard into a bright draught.",
	},
	"canal_moss+veil_nectar": {
		"id": &"quicksilver_draught",
		"name": "Quicksilver Draught",
		"effect": "Temporary bhop speed and a stronger air-dodge.",
		"twist": "Nectar thins the moss into liquid silver.",
	},
	"conduit_shard+kiln_ash": {
		"id": &"ember_oil",
		"name": "Ember Oil",
		"effect": "Melee hits ignite, and Flame arcs burn hotter.",
		"twist": "Ash wakes the shard's leftover heat.",
	},
	"kiln_ash+veil_nectar": {
		"id": &"volatile_vial",
		"name": "Volatile Vial",
		"effect": "A thrown alchemical blast around you.",
		"twist": "Nectar makes the ash catch all at once.",
	},
	"conduit_shard+veil_nectar": {
		"id": &"aether_surge",
		"name": "Aether Surge",
		"effect": "Instant mana burst and rapid mana regen.",
		"twist": "The shard drinks the nectar and rings.",
	},
	"canal_moss+kiln_ash": {
		"id": &"refractive_draught",
		"name": "Refractive Draught",
		"effect": "Empowers the Abjuration dome and cuts damage taken.",
		"twist": "Ash and moss glaze into a pale film.",
	},
	"amber_pine+heartwood_resin": {
		"id": &"heartwood_draught",
		"name": "Heartwood Draught",
		"effect": "A deep woodland heal and a longer regeneration.",
		"twist": "Resin thickens the pine sap into amber.",
	},
	"canal_moss+heartwood_resin": {
		"id": &"grove_balm",
		"name": "Grove Balm",
		"effect": "Instant heal with a short barkskin ward.",
		"twist": "Moss cools the resin into a green salve.",
	},
	"heartwood_resin+kiln_ash": {
		"id": &"ember_resin",
		"name": "Ember Resin",
		"effect": "Melee hits ignite, hotter than kiln oil.",
		"twist": "Ash wakes the resin's stored summer.",
	},
	"conduit_shard+heartwood_resin": {
		"id": &"amber_ward",
		"name": "Amber Ward",
		"effect": "Cuts damage taken and steadies the Abjuration dome.",
		"twist": "The shard sets the resin like glass.",
	},
	"heartwood_resin+veil_nectar": {
		"id": &"sap_surge",
		"name": "Sap Surge",
		"effect": "Instant mana burst and rapid mana regen.",
		"twist": "Nectar thins the resin until it rings.",
	},
	"amber_pine+canal_moss": {
		"id": &"pinewind_draught",
		"name": "Pinewind Draught",
		"effect": "Temporary bhop speed and a stronger air-dodge.",
		"twist": "Needles lift the moss into a bright wind.",
	},
	"amber_pine+kiln_ash": {
		"id": &"kindling_oil",
		"name": "Kindling Oil",
		"effect": "Melee hits ignite, and Flame arcs burn hotter.",
		"twist": "Ash catches the pine pitch at once.",
	},
	"amber_pine+conduit_shard": {
		"id": &"sunpine_tonic",
		"name": "Sunpine Tonic",
		"effect": "Instant heal and a short regeneration.",
		"twist": "The shard lights the needles gold.",
	},
	"amber_pine+veil_nectar": {
		"id": &"needle_draught",
		"name": "Needle Draught",
		"effect": "A thrown woodland burst around you.",
		"twist": "Nectar makes the needles spark.",
	},
}

const RUNES := {
	&"returning_edge": {
		"name": "Returning Edge",
		"slot": "sword",
		"cost": {&"conduit_shard": 1, &"veil_nectar": 1},
		"effect": "Recall cuts harder and refunds mana on hit.",
		"tint": Color(0.55, 0.82, 1.0),
	},
	&"cinderwake": {
		"name": "Cinderwake",
		"slot": "sword",
		"cost": {&"kiln_ash": 2},
		"effect": "Flame arcs leave burning embers.",
		"tint": Color(1.0, 0.42, 0.12),
	},
	&"refractive_ward": {
		"name": "Refractive Ward",
		"slot": "sword",
		"cost": {&"canal_moss": 1, &"conduit_shard": 1},
		"effect": "The Abjuration dome reflects a blocked bolt.",
		"tint": Color(0.75, 0.9, 1.0),
	},
	&"siphon_strike": {
		"name": "Siphon Strike",
		"slot": "sword",
		"cost": {&"veil_nectar": 1, &"kiln_ash": 1},
		"effect": "Melee hits restore extra mana and spark.",
		"tint": Color(0.72, 0.45, 1.0),
	},
	&"gale_step": {
		"name": "Gale Step",
		"slot": "cloak",
		"cost": {&"canal_moss": 2},
		"effect": "Air-dodge slide goes farther and surges speed.",
		"tint": Color(0.55, 0.9, 0.7),
	},
	&"sylvan_stride": {
		"name": "Sylvan Stride",
		"slot": "cloak",
		"cost": {&"amber_pine": 2},
		"effect": "Ground speed rises and the air-dodge slide runs longer.",
		"tint": Color(0.42, 0.78, 0.32),
	},
	&"heartwood_ward": {
		"name": "Heartwood Ward",
		"slot": "sword",
		"cost": {&"heartwood_resin": 1, &"amber_pine": 1},
		"effect": "Incoming hits lose a share of their bite.",
		"tint": Color(0.86, 0.55, 0.18),
	},
}

var reagents: Dictionary = {}
var flasks: Array[Dictionary] = []
var active_flask := 0
var sword_rune: StringName = &""
var cloak_rune: StringName = &""
var bench_discovered := false
var forge_discovered := false

var _buffs: Dictionary = {}


func _ready() -> void:
	reset()


func reset() -> void:
	reagents.clear()
	for id in REAGENTS.keys():
		reagents[id] = 0
	flasks.clear()
	active_flask = 0
	sword_rune = &""
	cloak_rune = &""
	bench_discovered = false
	forge_discovered = false
	_buffs.clear()
	changed.emit()


func reagent_name(id: StringName) -> String:
	var info: Dictionary = REAGENTS.get(id, {})
	return String(info.get("name", String(id)))


func reagent_count(id: StringName) -> int:
	return int(reagents.get(id, 0))


func add_reagent(id: StringName, amount: int = 1) -> void:
	if not REAGENTS.has(id) or amount == 0:
		return
	reagents[id] = maxi(0, reagent_count(id) + amount)
	changed.emit()
	if amount > 0:
		toast.emit("+%d %s" % [amount, reagent_name(id)])
		Sfx.play(&"pickup")


func recipe_key(a: StringName, b: StringName) -> String:
	var names := [String(a), String(b)]
	names.sort()
	return "%s+%s" % [names[0], names[1]]


func preview(a: StringName, b: StringName) -> Dictionary:
	if a == &"" or b == &"" or a == b:
		return {}
	return RECIPES.get(recipe_key(a, b), {})


func can_brew(a: StringName, b: StringName) -> bool:
	if preview(a, b).is_empty():
		return false
	if a == b:
		return reagent_count(a) >= 2
	return reagent_count(a) >= 1 and reagent_count(b) >= 1


func brew(a: StringName, b: StringName) -> Dictionary:
	if not can_brew(a, b):
		return {}
	var recipe: Dictionary = preview(a, b)
	add_reagent(a, -1)
	add_reagent(b, -1)
	var charges := 1
	if FactionManager.has_perk(&"veil_guild"):
		charges += 1
	var flask := {
		"id": recipe["id"],
		"name": recipe["name"],
		"effect": recipe["effect"],
		"charges": charges,
	}
	flasks.append(flask)
	if flasks.size() == 1:
		active_flask = 0
	changed.emit()
	toast.emit("Brewed %s" % recipe["name"])
	Sfx.play(&"brew")
	return flask


func cycle_flask(step: int = 1) -> void:
	if flasks.is_empty():
		return
	active_flask = posmod(active_flask + step, flasks.size())
	changed.emit()


func active() -> Dictionary:
	if flasks.is_empty() or active_flask < 0 or active_flask >= flasks.size():
		return {}
	return flasks[active_flask]


func consume_active() -> Dictionary:
	var flask := active()
	if flask.is_empty():
		return {}
	flask["charges"] = int(flask.get("charges", 1)) - 1
	var snapshot := flask.duplicate()
	if int(flask["charges"]) <= 0:
		flasks.remove_at(active_flask)
		if active_flask >= flasks.size():
			active_flask = maxi(flasks.size() - 1, 0)
	changed.emit()
	return snapshot


func rune_cost(rune_id: StringName) -> Dictionary:
	var info: Dictionary = RUNES.get(rune_id, {})
	var cost: Dictionary = (info.get("cost", {}) as Dictionary).duplicate()
	if not FactionManager.has_perk(&"masons") or cost.is_empty():
		return cost
	# Trusted masons pay one fewer reagent, never dropping below a single piece.
	var reduced := false
	for key in cost.keys():
		if int(cost[key]) > 1:
			cost[key] = int(cost[key]) - 1
			reduced = true
			break
	if not reduced and cost.size() > 1:
		cost.erase(cost.keys()[0])
	return cost


func can_craft_rune(rune_id: StringName) -> bool:
	var cost := rune_cost(rune_id)
	if cost.is_empty():
		return false
	for key in cost.keys():
		if reagent_count(key) < int(cost[key]):
			return false
	return true


func craft_rune(rune_id: StringName) -> bool:
	if not RUNES.has(rune_id) or not can_craft_rune(rune_id):
		return false
	var cost := rune_cost(rune_id)
	for key in cost.keys():
		add_reagent(key, -int(cost[key]))
	var slot := String(RUNES[rune_id]["slot"])
	if slot == "cloak":
		cloak_rune = rune_id
	else:
		sword_rune = rune_id
	changed.emit()
	toast.emit("Bound %s" % RUNES[rune_id]["name"])
	Sfx.play(&"enchant")
	return true


func clear_rune(slot: String) -> void:
	if slot == "cloak":
		cloak_rune = &""
	else:
		sword_rune = &""
	changed.emit()


func has_rune(rune_id: StringName) -> bool:
	return sword_rune == rune_id or cloak_rune == rune_id


func sword_tint() -> Color:
	if sword_rune != &"" and RUNES.has(sword_rune):
		return RUNES[sword_rune]["tint"]
	return Color(0.9, 0.9, 0.85)


func set_buff(id: StringName, duration: float, potency: float = 1.0) -> void:
	_buffs[id] = {"time": duration, "potency": potency}
	changed.emit()


func buff_left(id: StringName) -> float:
	if not _buffs.has(id):
		return 0.0
	return float(_buffs[id].get("time", 0.0))


func buff_potency(id: StringName) -> float:
	if buff_left(id) <= 0.0:
		return 0.0
	return float(_buffs[id].get("potency", 1.0))


func tick_buffs(delta: float) -> void:
	var dirty := false
	for id in _buffs.keys():
		_buffs[id]["time"] = float(_buffs[id]["time"]) - delta
		if float(_buffs[id]["time"]) <= 0.0:
			_buffs.erase(id)
			dirty = true
	if dirty:
		changed.emit()


func discover_bench() -> void:
	if bench_discovered:
		return
	bench_discovered = true
	changed.emit()
	toast.emit("Alchemist's Bench ready  —  K opens it")


func discover_forge() -> void:
	if forge_discovered:
		return
	forge_discovered = true
	changed.emit()
	toast.emit("Runeforge ready  —  G opens it")
