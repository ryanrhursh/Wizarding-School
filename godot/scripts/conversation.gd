class_name Conversation
extends Node
## Runs an authored conversation against the DialogueUI and GameState. `run(id)` takes either a character id
## (data: characters[id].conversation) or the id of a scene conversation (data: scenes[scene].conversations[id],
## which names its default speaker in "owner"). Node types in the data:
##   {"text", "expr", "next"}                         a spoken line, then continue
##   {"narration": "text", "next"}                    italic narration, no speaker
##   {"text", "expr", "choices": [ {text, tag, out, next} ]}   a "what do you bring?" choice; `tag` drives the bond mechanic
##   {"text", "choices": [ {text, next} ]}            a plain branching choice (no tag, no bond change)
##   "next": "end"                                    stops
## Any spoken or choice node may add "speaker": "<character id>" (default: the conversation's owner). That is how
## two characters talk in one conversation. A tagged choice changes the bond of the node's speaker.
## A tagged choice applies +1 (or +2 and the heart reveal for the loved tag), shows `out` as narration, then the
## speaker's reaction: their "loved" line, or the line for their new tier.

signal finished
signal line_started(speaker_id: String, text: String)

var ui: DialogueUI
var actors: Dictionary = {}               # id -> CharacterActor
var scene_conversations: Dictionary = {}  # id -> {owner, start, nodes}
var last_result: Dictionary = {}
var current_speaker := ""


func run(id: String) -> void:
	var conv: Dictionary
	var owner := id
	if scene_conversations.has(id):
		conv = scene_conversations[id]
		owner = String(conv.get("owner", ""))
	else:
		conv = GameState.character(id).get("conversation", {})
	var nodes: Dictionary = conv.get("nodes", {})
	var key: String = conv.get("start", "")
	var guard := 0
	while key != "" and key != "end" and nodes.has(key) and guard < 200:
		guard += 1
		var n: Dictionary = nodes[key]
		var who := String(n.get("speaker", owner))
		var next_key := String(n.get("next", "end"))
		if n.has("narration"):
			await _say(who, "", String(n.narration), "neutral")
		elif n.has("choices"):
			var picked := await _ask(who, n)
			next_key = String(picked.get("next", "end"))
		else:
			await _say(who, _name(who), String(n.get("text", "")), String(n.get("expr", "neutral")))
		key = next_key
	finished.emit()


func _name(id: String) -> String:
	return String(GameState.character(id).get("display_name", id))


func _portrait(id: String, expr: String) -> Dictionary:
	var p: Dictionary = GameState.character(id).get("portraits", {})
	return p.get(expr, p.get("neutral", {}))


func _say(id: String, speaker: String, text: String, expr: String) -> void:
	_set_talking(id, speaker != "")
	line_started.emit(id, text)
	ui.show_line(speaker, text, expr, _portrait(id, expr) if speaker != "" else {}, _name(id))
	if ui.typing:
		await ui.line_typed
	await ui.advanced
	_set_talking(id, false)


func _ask(id: String, n: Dictionary) -> Dictionary:
	var expr := String(n.get("expr", "neutral"))
	_set_talking(id, true)
	line_started.emit(id, String(n.get("text", "")))
	ui.show_line(_name(id), String(n.get("text", "")), expr, _portrait(id, expr), _name(id))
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
	var name_s := _name(id)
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


## Only the current speaker is in the talk state; everyone else idles.
func _set_talking(id: String, on: bool) -> void:
	current_speaker = id if on else ""
	for other: String in actors:
		(actors[other] as CharacterActor).play("talk" if on and other == id else "idle")
