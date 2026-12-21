extends Node
## Autoload singleton. The player's reputation lives here, so it survives a
## scene change. The test piazza calls [method reset_reputation] on load
## because that square is a sandbox, not a saved game yet.
##
## Reputation is a single number per faction:
##   at or below [constant HOSTILE_BELOW]  -> hostile
##   at or above [constant ALLIED_AT]      -> allied
##   at or above [constant TRUSTED_AT]     -> trusted
##   otherwise                              -> neutral
## Trusted is the perk line. The first gig's winning ending (+16) crosses it.

signal reputation_changed(faction_id: StringName, value: float)

const FACTION_DIR := "res://assets/data/factions"
## One homunculus in the piazza is a -15. Crossing this line marks the faction hostile.
const HOSTILE_BELOW := -10.0
const TRUSTED_AT := 12.0
const ALLIED_AT := 20.0
const FRIENDLY_AT := 20.0

var _factions: Dictionary = {}
var _reputation: Dictionary = {}


func _ready() -> void:
	_load_factions()


func all_factions() -> Array[Faction]:
	var found: Array[Faction] = []
	for faction in _factions.values():
		found.append(faction)
	found.sort_custom(func(a: Faction, b: Faction) -> bool:
		return a.display_name < b.display_name
	)
	return found


func get_faction(faction_id: StringName) -> Faction:
	return _factions.get(faction_id) as Faction


func get_reputation(faction_id: StringName) -> float:
	return float(_reputation.get(faction_id, 0.0))


func attitude_toward_player(faction_id: StringName) -> String:
	return standing_tier(faction_id)


func standing_tier(faction_id: StringName) -> String:
	var value := get_reputation(faction_id)
	if value <= HOSTILE_BELOW:
		return "hostile"
	if value >= ALLIED_AT:
		return "allied"
	if value >= TRUSTED_AT:
		return "trusted"
	return "neutral"


func has_perk(faction_id: StringName) -> bool:
	return get_reputation(faction_id) >= TRUSTED_AT


func perk_text(faction_id: StringName) -> String:
	match String(faction_id):
		"masons":
			return "Runeforge costs less while the Masons trust you."
		"veil_guild":
			return "Flasks gain an extra charge and stronger effects."
		"city_watch":
			return "Piazza lantern recovery is faster, and Watch jobs pay a bonus."
		_:
			return ""


## Symmetric: hostile if either side says so, otherwise allied if either side says so.
func relation_between(a_id: StringName, b_id: StringName) -> String:
	var a := get_faction(a_id)
	var b := get_faction(b_id)
	if a == null or b == null:
		return "neutral"
	if b_id in a.hostile_ids or a_id in b.hostile_ids:
		return "hostile"
	if b_id in a.allied_ids or a_id in b.allied_ids:
		return "allied"
	return "neutral"


func add_reputation(faction_id: StringName, delta: float) -> void:
	if not _factions.has(faction_id):
		push_warning("No faction registered as '%s'." % String(faction_id))
		return
	if is_zero_approx(delta):
		return
	var updated := get_reputation(faction_id) + delta
	_reputation[faction_id] = updated
	reputation_changed.emit(faction_id, updated)


func reset_reputation() -> void:
	for faction_id in _reputation.keys():
		_reputation[faction_id] = 0.0
		reputation_changed.emit(faction_id, 0.0)


## [param standing_loss] is negative. Rivals of [param faction_id] gain
## [param rival_gain]; allies of the defeated faction lose half of that.
func note_defeat(faction_id: StringName, standing_loss: float, rival_gain: float) -> void:
	add_reputation(faction_id, standing_loss)
	for other in _factions.values():
		var faction := other as Faction
		if faction.id == faction_id:
			continue
		match relation_between(faction.id, faction_id):
			"hostile":
				add_reputation(faction.id, rival_gain)
			"allied":
				add_reputation(faction.id, -rival_gain * 0.5)


func _load_factions() -> void:
	var directory := DirAccess.open(FACTION_DIR)
	if directory == null:
		push_error("Faction folder missing: %s" % FACTION_DIR)
		return
	for file_name in directory.get_files():
		if file_name.ends_with(".remap"):
			file_name = file_name.trim_suffix(".remap")
		if not file_name.ends_with(".tres"):
			continue
		var faction := load("%s/%s" % [FACTION_DIR, file_name]) as Faction
		if faction == null or faction.id == StringName():
			push_warning("Skipped faction file %s" % file_name)
			continue
		_factions[faction.id] = faction
		if not _reputation.has(faction.id):
			_reputation[faction.id] = 0.0
