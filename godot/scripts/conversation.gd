class_name Conversation
extends Node
## Runs a character's authored conversation (data/characters.json -> characters[id].conversation) against the
## DialogueUI and GameState. Node types in the data:
##   {"text", "expr", "next"}                         a spoken line, then continue
##   {"narration": "text", "next"}                    italic narration, no speaker
##   {"text", "expr", "choices": [ {text, tag, out, next} ]}   a "what do you bring?" choice; `tag` drives the bond mechanic
##   {"text", "choices": [ {text, next} ]}            a plain branching choice (no tag, no bond change)
##   "next": "end"                                    stops
## A tagged choice applies +1 (or +2 and the heart reveal for the loved tag), shows `out` as narration, then the
## character's reaction: a "loved" line, or the line for their new tier.

signal finished
signal line_started(speaker_id: String, text: String)

var ui: DialogueUI
var actors: Dictionary = {}     # id -> CharacterActor
var last_result: Dictionary = {}


func run(id: String) -> void:
	var def := GameState.character(id)
	var conv: Dictionary = def.get("conversation", {})
	var nodes: Dictionary = conv.get("nodes", {})
	var key: String = conv.get("start", "")
	var guard := 0
	while key != "" and key != "end" and nodes.has(key) and guard < 200:
		guard += 1
		var n: Dictionary = nodes[key]
		var next_key := String(n.get("next", "end"))
		if n.has("narration"):
			await _say(id, "", String(n.narration), "neutral")
		elif n.has("choices"):
			var picked := await _ask(id, n)
			next_key = String(picked.get("next", "end"))
		else:
			await _say(id, String(def.display_name), String(n.get("text", "")), String(n.get("expr", "neutral")))
		key = next_key
	finished.emit()


func _say(id: String, speaker: String, text: String, expr: String) -> void:
	var def := GameState.character(id)
	var portrait: Dictionary = def.get("portraits", {}).get(expr, def.get("portraits", {}).get("neutral", {}))
	_set_talking(id, speaker != "")
	line_started.emit(id, text)
	ui.show_line(speaker, text, expr, portrait if speaker != "" else {}, String(def.get("display_name", "")))
	if ui.typing:
		await ui.line_typed
	await ui.advanced
	_set_talking(id, false)


func _ask(id: String, n: Dictionary) -> Dictionary:
	var def := GameState.character(id)
	var expr := String(n.get("expr", "neutral"))
	var portrait: Dictionary = def.get("portraits", {}).get(expr, {})
	_set_talking(id, true)
	line_started.emit(id, String(n.get("text", "")))
	ui.show_line(String(def.display_name), String(n.get("text", "")), expr, portrait, String(def.display_name))
	if ui.typing:
		await ui.line_typed
	_set_talking(id, false)
	var choices: Array = n.choices
	var shown: Array = []
	for c: Dictionary in choices:
		shown.append({"text": c.text, "heart": c.has("tag") and GameState.is_loved_known(id, String(c.tag))})
	ui.show_choices(shown)
	var idx: int = await ui.choice_picked
	var c: Dictionary = choices[idx]
	if c.has("tag"):
		await _resolve_tag(id, c)
	return c


func _resolve_tag(id: String, c: Dictionary) -> void:
	var def := GameState.character(id)
	var r := GameState.apply_choice(id, String(c.tag))
	last_result = r
	if c.has("out"):
		await _say(id, "", String(c.out), "neutral")
	var name_s := String(def.display_name)
	var line: String
	var expr: String
	if r.loved:
		line = String(def.get("loved_line", "%s lights up. That was exactly right." % name_s))
		expr = "happy"
	else:
		line = String(def.get("tier_lines", [""])[mini(int(r.tier), def.get("tier_lines", [""]).size() - 1)])
		expr = String(c.get("expr", "neutral"))
	await _say(id, name_s, line, expr)
	if r.tier_up:
		await _say(id, "", "* Bond deepened with %s: %s." % [name_s, GameState.tier_label(id)], "neutral")


func _set_talking(id: String, on: bool) -> void:
	var a: CharacterActor = actors.get(id)
	if a:
		a.play("talk" if on else "idle")
