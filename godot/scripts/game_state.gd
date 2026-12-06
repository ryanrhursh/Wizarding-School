extends Node
## Autoload "GameState": bonds, discovered loved tags, and the content loaded from data/characters.json.
## Friendship core ported from src/data.js (tiers, loved tags) and src/scenes/Pick.js (+1 / +2 and the heart marker).

signal bond_changed(id: String, old_bond: int, new_bond: int, loved: bool, tier_up: bool)

const CONTENT_PATH := "res://data/characters.json"

var content: Dictionary = {}
var bonds: Dictionary = {}   # character id -> int
var seen: Dictionary = {}    # character id -> Array[String] of loved tags the player has discovered
var log: Array[String] = []


func _ready() -> void:
	_ensure_controller_bindings()
	load_content()


## Godot 4.7's default ui_accept has no joypad button; make controller A confirm (and keep keyboard Enter / Space).
func _ensure_controller_bindings() -> void:
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept", a):
		InputMap.action_add_event("ui_accept", a)


func load_content(path: String = CONTENT_PATH) -> void:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameState: could not parse %s" % path)
		return
	content = parsed
	for id: String in content.get("characters", {}):
		bonds[id] = bonds.get(id, 0)
		seen[id] = seen.get(id, [])


func character(id: String) -> Dictionary:
	return content.get("characters", {}).get(id, {})


func bond_rules() -> Dictionary:
	return content.get("bond", {"tier_thresholds": [3, 7], "gain": 1, "loved_gain": 2})


## 0-based tier index for a bond value (thresholds from data: [3, 7] = tier 1 at 3, tier 2 at 7).
func tier_of(bond: int) -> int:
	var tier := 0
	for threshold: int in bond_rules().tier_thresholds:
		if bond >= threshold:
			tier += 1
	return tier


func tier_label(id: String, bond: int = -1) -> String:
	if bond < 0:
		bond = bonds.get(id, 0)
	var labels: Array = character(id).get("tier_labels", ["Acquaintance"])
	return labels[mini(tier_of(bond), labels.size() - 1)]


## Next tier threshold for the HUD bar, or -1 at max tier.
func next_threshold(id: String) -> int:
	var t := tier_of(bonds.get(id, 0))
	var th: Array = bond_rules().tier_thresholds
	return th[t] if t < th.size() else -1


func is_loved_known(id: String, tag: String) -> bool:
	return seen.get(id, []).has(tag)


## Apply a "what do you bring?" choice. Loved tag: +2 and the heart is revealed; otherwise +1.
func apply_choice(id: String, tag: String) -> Dictionary:
	var rules := bond_rules()
	var loved: bool = character(id).get("loved_tag", "") == tag
	var old: int = bonds.get(id, 0)
	var new_bond: int = old + (int(rules.loved_gain) if loved else int(rules.gain))
	bonds[id] = new_bond
	if loved and not seen[id].has(tag):
		seen[id].append(tag)
	var tier_up := tier_of(new_bond) > tier_of(old)
	log.append("%s %s (%+d)" % [id, tag, new_bond - old])
	bond_changed.emit(id, old, new_bond, loved, tier_up)
	return {"loved": loved, "delta": new_bond - old, "old": old, "new": new_bond, "tier_up": tier_up, "tier": tier_of(new_bond)}


func reset() -> void:
	for id: String in bonds:
		bonds[id] = 0
		seen[id] = []
	log.clear()
